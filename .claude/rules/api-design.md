<!--
  PATH-SCOPED RULE — the `paths:` globs below mean this loads ONLY when Claude
  works with matching files, keeping per-layer conventions out of every-session
  context. Edit the globs to match your project's API layer, or delete this file
  if you have no API. This is the main tool for scoping conventions to a layer.
-->
---
paths:
  - "src/api/**"
  - "src/routes/**"
---

# API rules

- Every endpoint validates input with the shared schemas (ties to SRS NFR-2,
  taste.md [C7]).
- Errors use the shared envelope defined in `<path/to/errors>`.
- <Auth/authorization requirement for this layer>.
- <Versioning / pagination / rate-limit conventions>.
