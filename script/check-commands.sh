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

cp "$plugin/script/fake-gh.sh" "$work/bin/gh"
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
grep -q "install-options: --approve-plugins" .github/workflows/changesets.yml || fail "the workflow has no install options"
grep -qF "types: [requested, completed]" .github/workflows/changesets.yml || fail "the workflow does not run when CI starts"
git add -A && git commit -qm "First" && git tag v0.1.0
git push -q origin main v0.1.0

run release || fail "release without changesets"
says "nothing to release"

run add --bump huge --message "x" && fail "a bump that does not exist was taken"
run add --bump patch --message "Says hello again." || fail "add"
run add --bump minor --message "Greets \"everybody\"." || fail "add"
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

# CI is still running on the merge, and there is already something for the next release.
pushes="$(git rev-parse origin/changesets-release)"
run release --changes-from history || fail "release before the last one is published"
says "Greet 0.2.0 is not published yet"
[ "$(git ls-remote origin refs/heads/changesets-release | cut -f1)" = "$pushes" ] || fail "prepared a release too early"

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

# The text can come from the history: the pull requests merged since v0.2.0.
merge_pull_request() { # number, title, file
  git checkout -q -b "pull-$1" && echo "$2" >> "$3" && git add "$3" && git commit -qm "wip"
  git checkout -q --detach HEAD~1
  git merge -q --no-ff -m "Merge pull request #$1 from you/pull-$1" -m "$2" "pull-$1"
}
merge_pull_request 7 "Greet in Hungarian" src/hungarian.txt
merge_pull_request 8 "Explain greeting" README.md
git push -q origin HEAD:main
run release || fail "release without changesets, but with changes"
says "There are no changesets on main"
run release --changes-from commits && fail "a source that does not exist was taken"
says "has to be changesets or history"
run release --changes-from history || fail "release from the history"
git fetch -q
released package.kex | grep -q 'version("0.2.1")' || fail "the history did not raise a patch"
released CHANGELOG.md > "$work/out"
says "- Greet in Hungarian (#7)"
says "- Later"
grep -q "Explain greeting\|wip\|Merge pull" "$work/out" && fail "the history lists too much"
# The release has GitHub's list instead of the one in the changelog.
git checkout -q -b released && git merge -q --no-ff -m "Merge the release" origin/changesets-release
git push -q origin HEAD:main
run publish --changes-from history --preview true || fail "publish from the history"
says "tey add greet --git https://github.com/you/greet --tag v0.2.1"
says "* Greet in Hungarian by @you in https://github.test/pull/7"
says "**Full Changelog**"
grep -q "Release Greet 0.2.1\|New Contributors\|Merged pull requests\|(#7)" "$work/out" && fail "the release lists too much"
grep -q "generate-notes -f tag_name=v0.2.1 -f target_commitish=$(git rev-parse HEAD) -f previous_tag_name=v0.2.0" "$GH_LOG" || fail "asked GitHub for the wrong list"
git push -q origin HEAD:refs/tags/v0.2.1
merge_pull_request 9 "Greet in German" src/german.txt

run add --bump minor --message "Greets in every language." || fail "add"
git add -A && git commit -qm "Greet in every language" && git push -q origin HEAD:main
run release --changes-from history --preview true || fail "preview of the history with a changeset"
says "Greet 0.3.0"
says "- Greets in every language."
says "- Greet in German (#9)"
git rm -q .changeset/greets-in-every-language.md && git commit -qm "Remove it" && git push -q origin HEAD:main

# A version set by hand is released as it is, and the pull request says so.
grep -q "so the version stays the same" "$GH_LOG" && fail "said that a raised version stays the same"
sed 's/version("0.2.1")/version("1.0.0-rc.1")/' package.kex > "$work/package.kex" && cp "$work/package.kex" package.kex
run add --bump major --message "Greets in a new way." || fail "add"
git add -A && git commit -qm "Start 1.0.0" && git push -q origin HEAD:main
run release || fail "release with the version set by hand"
grep -q "Release Greet 1.0.0-rc.1" "$GH_LOG" || fail "the version set by hand was changed"
grep -q "1.0.0-rc.1 isn't released yet, so the version stays the same" "$GH_LOG" || fail "did not say why the version stays"

echo "The commands work."
