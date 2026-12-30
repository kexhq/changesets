# changesets

[Tey](https://github.com/kexhq/kex) package change and release manager. It keeps the
version, the changelog and the GitHub releases of your package up to date. Works like
[Changesets](https://github.com/changesets/changesets) for JavaScript.

## Getting started

You will need Kex 0.4.1 or newer and the [GitHub CLI](https://cli.github.com). Log in
with `gh auth login`, then add this to your `package.kex`:

```ruby
group :dev do
  tey("changesets", git: "https://github.com/kexhq/changesets", tag: "~> 0.1")
end

command("change", run: "tey plugin changesets:add", description: "Add a changeset")
command("release", run: "tey plugin changesets:release", description: "Open the release pull request")
command("publish", run: "tey plugin changesets:publish", description: "Publish the release")
```

Run `tey install` and approve the plugin.

## Commands

| Command | |
| --- | --- |
| `tey change --bump patch --text "..."` | adds a changeset |
| `tey release` | opens the release pull request, or updates it |
| `tey release --preview true` | only shows the next version and its changes |
| `tey publish` | creates the tag and the GitHub release |
| `tey publish --preview true` | only shows the release notes |

On Linux, add `--unconfined` to these commands. Tey can sandbox plugins only on macOS.

## Adding a changeset

A changeset is a small file that describes a change. This command creates one in the
`.changeset` folder:

```sh
tey change --bump patch --text "Fix parsing of dates before 1970."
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

1. Run `tey release`. It opens a pull request that raises the version in `package.kex`,
   adds the changesets to `CHANGELOG.md` and deletes their files. Only merged changesets
   are included. If you merge more of them, run it again.
2. Merge the pull request.
3. When CI has passed on the default branch, run `tey publish`.

To change the text of a release, edit the changesets on the default branch and run
`tey release` again. It overwrites the pull request, so don't edit that directly.

### CI

`tey publish` only works if CI has passed for the merged commit, so your workflow has to
run on pushes to the default branch:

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

If the version is in other files too, list them with `--also`, separated by commas:

```sh
tey release --also src/greet/version.kex
```

The version has to appear exactly once in each file.

## Development

```sh
tey test                    # runs the specs
script/check-commands.sh    # runs a whole release in a temporary repository
```

## License

[MIT](LICENSE)
