# Changelog — Architectural CAD Studio (`arch-cad-studio`)

All notable changes, new regional code packs, building typologies, CAD primitives, clash invariants (`CHK15+`), and field-tested troubleshooting lessons are documented here.
Every AI agent that evolves this plugin during live project work MUST append an entry under the appropriate SemVer release.

---

## [1.0.0] — Initial Extensible Plugin Release
### Core Architecture
- Packaged the complete 7-stage Zero-Clash Architectural CAD Workflow as a standalone, extensible Antigravity plugin (`arch-cad-studio`) with cross-AI adapters (`Claude Code`, `Gemini CLI`, `Cursor`, `Codex`, and universal single/multi-agent AI prompts).
- Registered 4 native specialist subagents:
  - `arch-planner` (Structural Grid, Space Planning & Vertical Core)
  - `sbc-code-auditor` (Building Code, Fire/Life Safety, Parking & ADA)
  - `wetzone-circulation-specialist` (Wet-Zones, Stacked MEP Shafts, Underground Utilities & Truck Ergonomics)
  - `clash-qa-auditor` (Single-Source JSON, Gate 0 Math Validation, 1:20 Visual QA & Client Sanitization)
- Added 3 modular skills:
  - `arch-cad-workflow` (Main 7-stage engineering pipeline + bundled scripts & references)
  - `evolve-cad-plugin` (Self-evolution & extension protocol for live AI upgrades)
  - `client-clean-delivery` (1:20 visual tile QA, version-tag sanitization & lossless vector PDF packaging)

### Deterministic Engineering Engine
- Bundled `Validate-ArchPlan.ps1` (14-invariant mathematical clash validator `CHK01`–`CHK14`) upgraded with **auto-discovery plugin hooks** (`extensions/validators/CHK*.ps1`) so any AI can add `CHK15+` invariants without editing core engine logic.
- Bundled AutoCAD COM drafting library (`cad_helpers.ps1` with fast `0.4s` layer setup & `IsQuiescent` protection + `Get-ArchBlockExtensionPaths`, `cad_walls_blocks.ps1` with seamless `Emit-MergedWalls`, `cad_arch_primitives.ps1`, `cad_elev_sect.ps1`, `cad_graphs.ps1`) and lossless `merge_pdfs.mjs`.
- Bundled `Export-PortableBundle.ps1` to generate clean portable packages for external AI platforms or team sharing.

### Pre-Seeded Extensions & Field Lessons
- `extensions/codes/saudi-sbc-almadinah.md` — Saudi Building Code (SBC 201/601/701/801), NFPA 13/20/22, MOMRAH Parking, and Al-Madinah Urban Identity rules.
- `extensions/templates/mixed-use-commercial-warehouse.md` — Dual-proposal pattern (Proposal A: Central Core unsprinklered `<= 6 m` dead-end vs. Proposal B: Side Core NFPA 13 `<= 15 m`) with synchronized Elevation, Section A-A, and 4 Design Study Graphs.
- `references/lessons-learned.md` — 21 field-verified architectural, code, and AutoCAD COM / PowerShell 5.1 fixes captured from live production delivery.
