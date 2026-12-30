#!/usr/bin/env bash
# Lets a copy of changesets release itself, the way its workflow does. Git is
# real, with a local repository as `origin`; `gh` is a stand-in.
#
#   script/check-own-release.sh
#
# TEY_PLUGIN_FLAGS is as in check-commands.sh.
set -euo pipefail

plugin="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin" "$work/copy"
export GH_LOG="$work/gh.log" PATH="$work/bin:$PATH"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
cp "$plugin/script/fake-gh.sh" "$work/bin/gh"
chmod +x "$work/bin/gh"

fail() { echo "FAILED: $1" >&2; cat "$work/out" >&2; exit 1; }
# Runs a command of the plugin from `release/` and keeps what it printed.
run() { (cd release && tey plugin "changesets:$1" "${@:2}" ${TEY_PLUGIN_FLAGS:-}) > "$work/out" 2>&1; }
says() { grep -qF -- "$1" "$work/out" || fail "expected: $1"; }
versionIn() { sed -n 's/^  version("\(.*\)")$/\1/p'; }

(cd "$plugin" && git ls-files -z --cached --others --exclude-standard | tar --null -T - -cf -) | tar -xf - -C "$work/copy"
git init -q --bare -b main "$work/origin.git"
git init -q -b main "$work/copy"
cd "$work/copy"
git remote add origin "$work/origin.git"
rm -rf .changeset
old="$(versionIn < package.kex)"
new="${old%.*}.$((${old##*.} + 1))"
tey install --approve-plugins > "$work/out" 2>&1 || fail "tey install"
git add -A && git commit -qm "First" && git tag "v$old"
git push -q origin main "v$old"

run add --bump patch --message "Releases itself." || fail "add"
[ -f .changeset/releases-itself.md ] || fail "the changeset is in the wrong folder"
git add -A && git commit -qm "Change" && git push -q origin main

run release || fail "release"
git fetch -q
released() { git show "origin/changesets-release:$1"; }
[ "$(released package.kex | versionIn)" = "$new" ] || fail "the version was not raised to $new"
[ "$(released release/package.kex)" = "$(cat release/package.kex)" ] || fail "release/package.kex was changed"
released CHANGELOG.md | grep -qF -- "- Releases itself." || fail "the changelog is wrong"

git merge -q --no-ff -m "Merge the release" origin/changesets-release
git push -q origin main
run publish || fail "publish"
grep -q "release create v$new --target $(git rev-parse HEAD) --title Changesets $new" "$GH_LOG" || fail "released something else"
echo "It can release itself."
