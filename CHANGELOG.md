# Changelog

## 0.4.0

- A release can list the merged pull requests, without changesets. Set `changes-from: history` in the workflow, or use `--changes-from history` with `tey release` and `tey publish`.
- The release pull request is updated as soon as something is merged, without waiting for CI. A release is still published only when CI has passed. If you already use the workflow, change `types: [completed]` to `types: [requested, completed]` in `.github/workflows/changesets.yml`.

## 0.3.1

- The workflow has a setting `install-options`, and doesn't approve plugins by itself anymore. If you already use it, add `install-options: --approve-plugins` under `with:` in `.github/workflows/changesets.yml`.

## 0.3.0

- `--text` is now called `--message`: `tey change --bump patch --message "What changed"`.
- The shared workflow has a setting `directory`, for a package that depends on changesets from another folder.

## 0.2.0

- `--also` is now called `--version-files`, and `also:` in the workflow is `version-files:`. If you use them, rename them in `package.kex` and in `.github/workflows/changesets.yml`.
- The release notes don't repeat the Kex version a package needs when a change already says it.

## 0.1.1

- The reminder says that a change without a changeset is still released, when to use `minor` and `major`, and that a changeset can be added later.
- The README says how CI runs on the release pull request.

## 0.1.0

- The first release.
- `tey plugin changesets:add` adds a changeset: what changed, and if it's a patch, minor or major change.
- `tey plugin changesets:release` opens the release pull request, with the new version and the changelog.
- `tey plugin changesets:publish` creates the tag and the GitHub release, if CI has passed.
- `tey generate changesets:gh-workflow` adds a GitHub workflow that does the last two automatically, and reminds of a missing changeset on pull requests.
