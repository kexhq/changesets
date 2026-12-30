# changesets

[Tey](https://github.com/kexhq/kex) package change and release manager.

When you change something in your package, you write a sentence about it. When you
release, those sentences become your changelog and your release notes, and the new
version is worked out for you.

The idea comes from [Changesets](https://github.com/changesets/changesets), which does
this for JavaScript packages.

## Install

You need Kex 0.4.1 or newer, and the [GitHub CLI](https://cli.github.com) (`gh`),
logged in.

Add this to your `package.kex`:

```ruby
group :dev do
  tey("changesets", git: "https://github.com/kexhq/changesets", tag: "~> 0.1")
end
```

Then run `tey install`. It asks if changesets can write files in your project and run
`git` and `gh`. Say yes, and commit `tey.lock`, which remembers your answer.

People who use your package won't get changesets, because it's in the `dev` group.

## When you change something

Run this before you commit:

```sh
tey plugin changesets:add --bump patch --text "Dates before 1970 work again."
```

It creates a small file in `.changeset`. Commit it together with your change. It's just
text, so you can edit it or write it by hand:

```md
---
bump: patch
---

Dates before 1970 work again.
```

For `--bump`, pick one of these:

| | | |
| --- | --- | --- |
| `patch` | you fixed something | 1.2.3 → 1.2.4 |
| `minor` | you added something | 1.2.3 → 1.3.0 |
| `major` | people have to change their code | 1.2.3 → 2.0.0 |

Not every change needs one. If your users won't notice it, skip it.

## When you want to release

First, open a pull request for the release:

```sh
tey plugin changesets:release
```

It has the new version and the updated changelog. Did you merge something else in the
meantime? Run the command again, and the pull request is updated.

When you're happy with it, merge it and wait for CI. Then:

```sh
tey plugin changesets:publish
```

That's it: your release is on GitHub, with its tag and notes.

If you'd like to look before you do anything, add `--preview true` to either command.

## Shorter commands

Those names are long. You can add your own to `package.kex`:

```ruby
command("change", run: "tey plugin changesets:add", description: "Say what changed")
command("release", run: "tey plugin changesets:release", description: "Open the release pull request")
command("publish", run: "tey plugin changesets:publish", description: "Publish the release")
```

Now it's `tey change`, `tey release` and `tey publish`.

## Questions

**It says there are no changesets, but I just added one.**
Merge it first. A release only has what's on your default branch.

**It says no CI ran.**
Your CI has to run on pushes to the default branch too, not only on pull requests.
Nothing is published until it passes there.

**`tey install` fails in CI.**
Nobody is there to say yes to the question. Commit your `tey.lock`, or use
`tey install --approve-plugins` in CI.

**I'm on Linux, and it doesn't start.**
Add `--unconfined` to the command. Tey can only limit what a plugin does on macOS, so
on Linux you have to allow it to run without limits.

**There's a typo in the release pull request.**
Fix it in the changeset on your default branch, and run `release` again. If you fix it
in the pull request, the next `release` overwrites it.

**My version is in another file too.**
Tell `release` about it, and it changes that one as well. The version has to be in the
file exactly once. For more files, put commas between them.

```sh
tey plugin changesets:release --also src/greet/version.kex
```

**I want to pick the version myself.**
Change it in `package.kex`. If that version isn't released yet, it's the one you get.

**What about pre-releases?**
After `1.0.0-rc.1` comes `1.0.0-rc.2`. When you're ready for `1.0.0`, set it yourself.

## Working on changesets

```sh
tey test                    # runs the specs
script/check-commands.sh    # tries a whole release in a temporary project
```

## License

[MIT](LICENSE)
