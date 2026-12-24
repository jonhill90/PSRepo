# PSRepo: agent orientation

*(`CLAUDE.md` is a symlink to this file; edit `AGENTS.md` only.)*

**What this is:** public PowerShell functions and tools library (`central-hub STD-0009`, `library` archetype).

## Hard Rules

1. **Public repository hygiene (`central-hub D-0013`).** Never commit credentials, API tokens, internal server names, private IPs, real Active Directory domains, or employer-specific identifiers. Parameterize all host, credential, and endpoint inputs.
2. **Module packaging for new code.** Package new reusable PowerShell modules with a manifest (`<ModuleName>.psd1`), module script (`<ModuleName>.psm1`), approved PowerShell verb-noun function names, and Pester tests under `tests/`.
3. **Preserve existing scripts unless explicitly tasked.** Do not remove or break existing scripts under `Functions/` or `Tools/` without explicit scope.
4. **No empty placeholder directories.** Create `docs/` or `tests/` directories only when real files arrive.
5. **Branch + PR discipline.** Work on a short-lived branch off `master`, keep commits SSH-signed with zero `Co-authored-by` trailers, and run syntax/analyzer checks before merging.

## Where to Look

| Need | Location |
|---|---|
| Human overview and script inventory | [README.md](README.md) |
| Reusable functions by capability/tool | `Functions/` |
| Standalone administration scripts | `Tools/` |

## Validation

```bash
pwsh -NoProfile -Command 'Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$errors); if ($errors) { throw "$($_.FullName): $errors" } }'
```
