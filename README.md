# changesets

[Tey](https://github.com/kexhq/kex) package change and release manager.

You write down what changed while you're changing it, and the release collects it:
the new version, the changelog and the release notes.

It's based on the idea of [Changesets](https://github.com/changesets/changesets)
for JavaScript.

## Add it to your package

You need Kex 0.4.1 or newer, and [`gh`](https://cli.github.com) logged in to GitHub.
Add this to your `package.kex`:

```ruby
group :dev do
  tey("changesets", git: "https://github.com/kexhq/changesets", tag: "~> 0.1")
end
```

Then run `tey install`. Tey asks if the plugin may write in your project and run
`git` and `gh`. It's in the `dev` group, so people who use your package don't get
it.

Commit `tey.lock` too: your answer is saved there, so CI doesn't have to ask. If your
package doesn't keep its `tey.lock`, use `tey install --approve-plugins` in CI.

CI also has to run when something is pushed to your default branch, because a release
is only published if CI passed there.

## Say what changed

When you change something your users will notice, add a changeset:

```sh
tey plugin changesets:add --bump patch --text "Dates before 1970 work again."
```

This writes a small file, which you commit with your change:

```md
---
bump: patch
---

Dates before 1970 work again.
```

You can also write or edit the file yourself. The bump is one of these:

| Bump | When | 1.2.3 becomes |
| --- | --- | --- |
| `patch` | you fixed something | 1.2.4 |
| `minor` | you added something | 1.3.0 |
| `major` | people have to change their code | 2.0.0 |

## Release

1. Open the release pull request:

   ```sh
   tey plugin changesets:release
   ```

   It raises the version in `package.kex`, moves the changesets to `CHANGELOG.md`
   and deletes their files. It uses the changesets that are already merged, not the ones
   on your branch. If you merge more later, run it again to update the pull request.

2. Merge the pull request, and wait for CI.

3. Publish it:

   ```sh
   tey plugin changesets:publish
   ```

   This creates the tag and the GitHub release, with your texts as the notes. It
   stops if CI didn't pass.

To see what would happen first, add `--preview true` to `release` or `publish`.

Everything runs as you, so there's no token to set up, and CI runs on the release
pull request like on any other.

## Good to know

- **Editing the texts:** edit the changesets on your default branch, not the
  release pull request. Running `release` again replaces what's in there.
- **The version is in another file too:** name it with `--also`. The version has to
  be in it exactly once. Separate more files with commas.

  ```sh
  tey plugin changesets:release --also src/greet/version.kex
  ```

- **Picking the version yourself:** set it in `package.kex`. A version that isn't
  released yet is used as it is.
- **Pre-releases:** `1.0.0-rc.1` is followed by `1.0.0-rc.2`. Set the version
  yourself when it's time for `1.0.0`.
- **Shorter commands:** give them a name in your `package.kex`:

  ```ruby
  command("change", run: "tey plugin changesets:add", description: "Say what changed")
  command("release", run: "tey plugin changesets:release", description: "Open the release pull request")
  command("publish", run: "tey plugin changesets:publish", description: "Publish the release")
  ```

- **On Linux:** add `--unconfined` to each command. Tey can only limit what a
  plugin does on macOS for now.

## Developing

```sh
tey test                    # the specs
script/check-commands.sh    # the commands, in a throwaway repository
```

## License

[MIT](LICENSE)
