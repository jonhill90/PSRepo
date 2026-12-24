# PSRepo

Reusable PowerShell functions and administration utilities (`central-hub STD-0009`, `library` archetype).

## Current Layout

| Path | What it holds |
|---|---|
| `Functions/Enable-WinRM/` | WinRM remote management enablement function |
| `Functions/McAfee/` | Legacy ePO system query and removal helpers |
| `Functions/PowerCLI/` | VMware PowerCLI folder path helper |
| `Functions/Printer/` | Printer migration helpers |
| `Functions/SolarWinds/` | Legacy SolarWinds node query, creation, and removal helpers |
| `Tools/` | Interactive and silent software uninstall menu scripts |
| [AGENTS.md](AGENTS.md) | Agent rules, hygiene constraints, and validation commands |

## Planned Direction

Future modernization will package reusable PowerShell modules with manifests (`*.psd1`/`*.psm1`), `PSScriptAnalyzer` and Pester CI checks, and private feed publishing while keeping organization-specific logic out of this public repository (`central-hub D-0013`).
