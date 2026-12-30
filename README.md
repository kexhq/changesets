# tey-release-package

A GitHub Action that releases a [Tey](https://github.com/kexhq/kex) package. You start it by hand, and it creates the tag
and the release for the version in `package.kex`.

Add `.github/workflows/release.yml` to your package:

```yaml
name: Release

on:
  workflow_dispatch:
    inputs:
      notes:
        description: What's new, at the top of the release notes
        required: false
      draft:
        description: Create a draft, so you can edit the notes first
        type: boolean
        default: false
      dry-run:
        description: Only check, and show the notes
        type: boolean
        default: false

permissions:
  contents: write
  actions: read

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: kexhq/tey-release-package@v1
        with:
          notes: ${{ inputs.notes }}
          draft: ${{ inputs.draft }}
          dry-run: ${{ inputs.dry-run }}
```

To release:

1. Raise the version in `package.kex` in a normal pull request, and merge it.
2. Wait until CI passes on the default branch.
3. Go to **Actions**, **Release**, **Run workflow**.

## When it stops

Nothing is released if:

- the person who started it isn't a maintainer or an admin of the repository
- it wasn't started on the default branch
- the version already has a tag or a draft
- CI didn't pass on this commit, is still running, or never ran for the push
- your own check fails

So the best way to protect your releases is a good CI. If your package generates
files or adds commands to Tey, try them there the way a new user would.

## Settings

| Input | |
| --- | --- |
| `check` | a command to run before the release, in your package's folder. It gets `RELEASE_VERSION` and `RELEASE_TAG` |
| `notes` | Markdown for the top of the release notes |
| `draft` | creates a draft. The tag is created when you publish it |
| `dry-run` | checks everything and shows the notes, but releases nothing |
| `kex-version` | the Kex to install, `latest` by default |
| `token` | the token that creates the release, the workflow's own by default |

It also has two outputs, `version` and `tag`.

The release notes say which Kex the package needs and how to add it to a project.
Below that is GitHub's list of the merged pull requests.

A version like `1.0.0-rc.1` is released as a pre-release.

## Developing

The checks are in `release.kex`, and `release.spec.kex` tests them:

```sh
kex release.spec.kex
```

## License

See [LICENSE](LICENSE).
