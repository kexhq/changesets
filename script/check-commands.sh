#!/usr/bin/env bash
# Uses the plugin the way a package does: adds a change, opens the release pull
# request, merges it and publishes. Git is real, with a local repository as
# `origin`; `gh` is a stand-in that writes down what it was asked.
#
#   script/check-commands.sh
#
# TEY_PLUGIN_FLAGS is passed to `tey plugin`. On Linux it has to be
# `--unconfined`, since Tey has a sandbox for plugins only on macOS.
set -euo pipefail

plugin="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
export GH_LOG="$work/gh.log" PATH="$work/bin:$PATH"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com

cat > "$work/bin/gh" <<'GH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_LOG"
case "$1 $2" in
  "repo view") echo "you/greet main" ;;
  "pr list")   if [ -e "$GH_LOG.pr" ]; then echo 1; fi ;;
  "pr create") touch "$GH_LOG.pr"; echo "https://github.test/pull/1" ;;
  "run list")  printf 'CI\tcompleted\t%s\n' "$(cat "$GH_LOG.ci" 2>/dev/null || echo success)" ;;
  "api --paginate")
    case "$3" in
      */files)    cat "$GH_LOG.files" ;;
      */comments) if [ -e "$GH_LOG.comment" ]; then echo 77; fi ;;
    esac ;;
  "api repos/{owner}/{repo}/issues/5/comments") touch "$GH_LOG.comment" ;;
  "api -X")
    case "$3" in
      DELETE) rm "$GH_LOG.comment" ;;
      *)      echo "https://github.test/pull/1" ;;
    esac ;;
  "pr edit")   echo "gh pr edit does not work everywhere" >&2; exit 1 ;;
  "release create") echo "https://github.test/releases/$3" ;;
esac
GH
chmod +x "$work/bin/gh"

fail() { echo "FAILED: $1" >&2; cat "$work/out" >&2; exit 1; }
# Runs a command of the plugin and keeps what it printed.
run() { tey plugin "changesets:$1" "${@:2}" ${TEY_PLUGIN_FLAGS:-} > "$work/out" 2>&1; }
says() { grep -qF -- "$1" "$work/out" || fail "expected: $1"; }

git init -q --bare -b main "$work/origin.git"
git init -q -b main "$work/greet"
cd "$work/greet"
git remote add origin "$work/origin.git"
cat > package.kex <<KEX
package "greet" do
  version("0.1.0")
  kex(">= 0.4.1")

  group :dev do
    tey("changesets", path: "$plugin")
  end
end
KEX
echo 'install greet 0.1.0' > INSTALL
mkdir src
printf 'module Greet do\n  let hello = "Hello!"\nend\n' > src/greet.kex
tey install --approve-plugins > "$work/out" 2>&1 || fail "tey install"
# The workflow that does the rest automatically.
tey generate changesets:gh-workflow ${TEY_PLUGIN_FLAGS:-} > "$work/out" 2>&1 || fail "tey generate"
grep -q "uses: kexhq/changesets/.github/workflows/package.yml" .github/workflows/changesets.yml || fail "no workflow was written"
git add -A && git commit -qm "First" && git tag v0.1.0
git push -q origin main v0.1.0

run release || fail "release without changesets"
says "nothing to release"

run add --bump huge --text "x" && fail "a bump that does not exist was taken"
run add --bump patch --text "Says hello again." || fail "add"
run add --bump minor --text "Greets \"everybody\"." || fail "add"
[ -f .changeset/says-hello-again.md ] || fail "no changeset was written"
git push -q origin main:changesets    # a branch of the user's, with a name close to ours
git checkout -qb topic && git add -A && git commit -qm "Greet" && git push -q origin topic:main
git fetch -q

run release --preview true || fail "release --preview"
says "Greet 0.2.0"
[ "$(git branch --show-current)" = topic ] || fail "preview changed the branch"

echo "not committed" >> INSTALL
run release --version-files INSTALL && fail "released over uncommitted changes"
says "commit or stash"
git checkout -q INSTALL

run release --version-files package.kex && fail "a file without the version was taken"
[ "$(git branch --show-current)" = topic ] || fail "a failed release left its branch"
[ -z "$(git status --porcelain)" ] || fail "a failed release left files behind"

# As in the workflow: installing rewrote tey.lock, and that is hidden from Git.
echo >> tey.lock && git update-index --skip-worktree tey.lock
run release --version-files INSTALL || fail "release"
[ "$(git branch --show-current)" = topic ] || fail "release did not go back to the branch"
grep -q 'pr create --base main --head changesets-release --title Release Greet 0.2.0' "$GH_LOG" || fail "no pull request"
git fetch -q
released() { git show "origin/changesets-release:$1"; }
released package.kex | grep -q 'version("0.2.0")' || fail "the version was not raised"
released INSTALL | grep -q 'greet 0.2.0' || fail "--version-files was not raised"
[ "$(released tey.lock)" = "$(git show main:tey.lock)" ] || fail "tey.lock is in the release"
released CHANGELOG.md | grep -qF -- '- Greets "everybody".' || fail "the changelog is wrong"
git ls-tree -r --name-only origin/changesets-release | grep -q '^.changeset/' && fail "the changesets are still there"

run release --version-files INSTALL || fail "releasing again"
says "Updated https://github.test/pull/1"
grep -q "api -X PATCH repos/you/greet/pulls/1 -f title=Release Greet 0.2.0" "$GH_LOG" || fail "the pull request was not updated"

run publish || fail "publish before the merge"
says "nothing to publish"

# Merged, and something else after it: the merge is what gets released.
git fetch -q
git checkout -q --detach origin/main
git merge -q --no-ff -m "Merge the release" origin/changesets-release
merge="$(git rev-parse HEAD)"
echo later > later && git add later && git commit -qm "Later" && git push -q origin HEAD:main

echo failure > "$GH_LOG.ci"
run publish && fail "published although CI failed"
says "CI did not pass: CI"
rm "$GH_LOG.ci"

run publish || fail "publish"
says "https://github.test/releases/v0.2.0"
grep -q "release create v0.2.0 --target $merge --title Greet 0.2.0" "$GH_LOG" || fail "released the wrong commit"

git push -q origin "$merge:refs/tags/v0.2.0"
run publish || fail "publishing twice"
says "already published"
printf 'modified\tsrc/greet.kex\n' > "$GH_LOG.files"
run remind --pull-request 5 || fail "remind"
says "Reminded"
run remind --pull-request 5 || fail "reminding twice"
says "already there"
printf 'modified\tsrc/greet.kex\nadded\t.changeset/a.md\n' > "$GH_LOG.files"
run remind --pull-request 5 || fail "remind with a changeset"
says "Removed the reminder"
[ ! -e "$GH_LOG.comment" ] || fail "the reminder is still there"

# A version set by hand is released as it is, and the pull request says so.
grep -q "so the version stays the same" "$GH_LOG" && fail "said that a raised version stays the same"
sed 's/version("0.2.0")/version("1.0.0-rc.1")/' package.kex > "$work/package.kex" && cp "$work/package.kex" package.kex
run add --bump major --text "Greets in a new way." || fail "add"
git add -A && git commit -qm "Start 1.0.0" && git push -q origin HEAD:main
run release || fail "release with the version set by hand"
grep -q "Release Greet 1.0.0-rc.1" "$GH_LOG" || fail "the version set by hand was changed"
grep -q "1.0.0-rc.1 isn't released yet, so the version stays the same" "$GH_LOG" || fail "did not say why the version stays"

echo "The commands work."
