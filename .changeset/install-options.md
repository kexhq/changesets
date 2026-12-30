---
bump: patch
---

The workflow has a setting `install-options`, and doesn't approve plugins by itself anymore. If you already use it, add `install-options: --approve-plugins` under `with:` in `.github/workflows/changesets.yml`.
