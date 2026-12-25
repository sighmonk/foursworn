## Summary

<!-- What changed, why, and which files or documents are affected. -->

Closes #

## Verification

<!-- Real commands and their results. Say explicitly what could not be run or failed. -->

- `.\scripts\validate.ps1` -> exit 0

## Checklist

- [ ] `.\scripts\validate.ps1` passes before commit
- [ ] `index.toml` and generated docs are refreshed when shipped files changed
- [ ] Docs updated when behaviour, config or commands changed
- [ ] No jars, `.mrpack`, `dist/`, logs, `options.txt` or secrets are committed
