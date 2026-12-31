# changesets

[Tey](https://github.com/kexhq/kex) package change and release manager. It keeps the
version, the changelog and the GitHub releases of your package up to date. Works like
[Changesets](https://github.com/changesets/changesets) for JavaScript.

## Getting started

You will need Kex 0.4.1 or newer and the [GitHub CLI](https://cli.github.com). Log in
with `gh auth login`, then add this to your `package.kex`:

```ruby
group :dev do
  tey("changesets", git: "https://github.com/kexhq/changesets", tag: "~> 0.3")
end

command("change", run: "tey plugin changesets:add", description: "Add a changeset")
command("release", run: "tey plugin changesets:release", description: "Open the release pull request")
command("publish", run: "tey plugin changesets:publish", description: "Publish the release")
```

Run `tey install` and approve the plugin.

## Commands

| Command | |
| --- | --- |
| `tey change --bump patch --message "..."` | adds a changeset |
| `tey release` | opens the release pull request, or updates it |
| `tey release --preview true` | only shows the next version and its changes |
| `tey publish` | creates the tag and the GitHub release |
| `tey publish --preview true` | only shows the release notes |

On Linux, add `--unconfined` to these commands. Tey can sandbox plugins only on macOS.

## Adding a changeset

A changeset is a small file that describes a change. This command creates one in the
`.changeset` folder:

```sh
tey change --bump patch --message "Fix parsing of dates before 1970."
```

```md
---
bump: patch
---

Fix parsing of dates before 1970.
```

Commit it with your code. You can edit the file, or create it by hand.

The bump decides the next version:

| Bump | Used for | Example |
| --- | --- | --- |
| `patch` | bug fixes | 1.2.3 → 1.2.4 |
| `minor` | new features | 1.2.3 → 1.3.0 |
| `major` | breaking changes | 1.2.3 → 2.0.0 |

If there are more changesets, the biggest bump is used. Changes that don't affect your
users, like refactoring, don't need a changeset.

## Releasing

Run this once, and commit the file it creates:

```sh
tey generate changesets:gh-workflow
```

It adds a small workflow, `.github/workflows/changesets.yml`. From then on:

1. A pull request without a changeset gets a comment as a reminder, unless it only changes
   documentation, specs or files for tools. It doesn't block the merge.
2. When changesets are merged, the release pull request opens automatically, without
   waiting for CI. It raises the version in `package.kex`, adds the changesets to
   `CHANGELOG.md` and deletes their files. It's updated when more are merged.
3. Merge it when you want to release. When CI has passed, the tag and the GitHub release
   are created.

The workflow runs when your CI starts and when it finishes, and expects that it's called
`CI`. If it has another name, change it in the file. Your CI also has to run on pull requests, or there are no reminders.

The workflow runs `tey install` with the `install-options` in the file. The generator writes
`--approve-plugins` there, because Tey can ask to approve a plugin, and nobody can answer in
a workflow. This approves every plugin in your `package.kex`.

No extra token is needed. In the settings of your repository, under **Actions**,
**General**, turn on **Allow GitHub Actions to create and approve pull requests**.

On the release pull request, CI waits until you approve it, because a workflow opened it.
You can also merge without it: CI runs again after the merge, and nothing is published if it
fails.

A release has everything that is on the default branch, also changes without a changeset. If
one was forgotten, add it in any later pull request before the release.

To change the text of a release, edit the changesets on the default branch. You can also
edit `CHANGELOG.md` in the release pull request, but only right before you merge it: the
next update overwrites it.

### Without changesets

If you don't want to write a changeset for every change, a release can list the merged
pull requests instead:

```yaml
    with:
      install-options: --approve-plugins
      changes-from: history
```

The GitHub release then has GitHub's own "What's Changed" list, with links and authors.
`CHANGELOG.md` has the titles:

```md
### Merged pull requests

- Fix parsing of dates before 1970 (#12)
- Add a shorter way to write weeks (#11)
```

- The changelog leaves out changes that only touch documentation, specs or files for tools.
  GitHub lists every pull request, but you can
  [hide some by their label](https://docs.github.com/en/repositories/releasing-projects-on-github/automatically-generated-release-notes#configuring-automatically-generated-release-notes).
- Commits without a pull request are only in the changelog, with their first line.
- The next version is a patch. For a `minor` or `major` one, add a changeset. Its text comes
  first in both. In the changelog, it also replaces the title of its pull request.
- There are no reminders.

Users read these titles, so write them for your users. A change of `package.kex` is always
listed, even if it only updates a tool.

By hand, use `--changes-from history` with both `tey release` and `tey publish`.

### By hand

You can also do it from your own machine, with or without the workflow. `tey release`
opens the pull request, and `tey publish` creates the release after the merge. CI does
start on a pull request that you open this way.

### CI

A release is published only if CI has passed for the merged commit, so your CI has to run
on pushes to the default branch:

```yaml
on:
  push:
    branches: [main]
  pull_request:
```

Install your dependencies with `tey install --approve-plugins` there. Tey asks for the
approval again when the version of your package, Kex or Erlang changes, and nobody can
answer in CI.

### Setting the version by hand

If the version in `package.kex` isn't released yet, `tey release` uses it as it is. This
is how you start a pre-release, like `1.0.0-rc.1`. The next one will be `1.0.0-rc.2`,
until you set the version to `1.0.0`.

### Version in other files

If the version is in other files too, list them with `--version-files`, separated by commas:

```sh
tey release --version-files src/greet/version.kex
```

In the workflow, add them like this:

```yaml
jobs:
  changesets:
    uses: kexhq/changesets/.github/workflows/package.yml@main
    with:
      install-options: --approve-plugins
      version-files: src/greet/version.kex
```

The version has to appear exactly once in each file.

## Development

```sh
tey test                    # runs the specs
script/check-commands.sh    # runs a whole release in a temporary repository
script/check-own-release.sh # does the same with a copy of changesets itself
```

changesets releases itself, through the small package in `release/`. Add a changeset from
there:

```sh
cd release
tey plugin changesets:add --bump patch --message "What changed"
```

If a broken version gets on `main`, it can't release its own fix. Then set the version,
write the changelog, and create the tag and the GitHub release by hand.

## License

[MIT](LICENSE)
