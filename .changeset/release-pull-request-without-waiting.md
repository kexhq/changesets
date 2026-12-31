---
bump: minor
---

The release pull request is updated as soon as something is merged, without waiting for CI. A release is still published only when CI has passed. If you already use the workflow, change `types: [completed]` to `types: [requested, completed]` in `.github/workflows/changesets.yml`.
