# Changelog

## 0.1.0

- The first release.
- `tey plugin changesets:add` adds a changeset: what changed, and if it's a patch, minor or major change.
- `tey plugin changesets:release` opens the release pull request, with the new version and the changelog.
- `tey plugin changesets:publish` creates the tag and the GitHub release, if CI has passed.
- `tey generate changesets:gh-workflow` adds a GitHub workflow that does the last two automatically, and reminds of a missing changeset on pull requests.
