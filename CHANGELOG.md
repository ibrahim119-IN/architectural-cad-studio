# Changelog — Architectural CAD Studio (`arch-cad-studio`)

All notable changes, new regional code packs, building typologies, CAD primitives, clash invariants (`CHK15+`), and field-tested troubleshooting lessons are documented here.
Every change — by a person or an AI agent — MUST append an entry under the appropriate SemVer release.

---

## [1.2.0] — Field Lessons From a Madinah Mixed-Use Project (Retail + HQ + Warehouse)
### New Gate 0 validators (`extensions/validators/`)
- `CHK15_stack_continuity` — a wet stack that stops below the top floor fails (a shop stack ended under the GM office).
- `CHK16_fire_rated_enclosures` — opt-in: walls around stairs and 2-hr rooms need `_fire_rating` (a stair/pantry wall and the wall at the pump/LV rooms were unrated).
- `CHK17_ada_door_zone_and_grabs` — ADA door clear zones must be free of shafts and fixtures; ADA side grab bar >= 1.07 m (a shaft sat in the accessible WC door zone; the bar was 0.80 m).
- `CHK18_stair_door_landing` — a door swinging onto a stair landing must leave half the stair width clear (1.00 m leaves left 0.55 m).
- `CHK19_site_truck_and_sewer` — truck path reference point, bend radius, parked body past the shutter; sewer chambers at bends, D400 under truck paths, a branch per stack, no pipes under pump/LV rooms.
### Code pack, schema & lessons
- `saudi-sbc-almadinah.md`: meeting rooms as assembly in the single-exit test, both parking ratios, pedestrian gate for walled yards, rated enclosures, sewer rules, truck path definition, setbacks for streets other than 40 m.
- `plan-spec-schema.md`: optional `site` block, `_fire_rating`, `min_flight_width_m`.
- `lessons-learned.md`: items 22–27 (section notes, stopped columns under executive offices, truck reference point, COM window plotting order, wrapped MText notes, `GetActiveObject` in PowerShell 7).
### Verified
- The five validators flag every defect the specialist reviews found in the project's pre-review spec and pass its final spec (`PASS | ERRORS=0 | EXTENSIONS=5`).
- New examples, one per validator: `stack_not_continued`, `stair_wall_unrated`, `ada_grab_bar_short`, `stair_door_blocks_landing`, `truck_path_no_ref_point`.

## [1.1.0] — Portable Across Any Model & Harness, Hardened Gate 0
### Gate 0 (`Validate-ArchPlan.ps1`)
- New `CHK00` spec completeness gate: an empty or incomplete `plan_spec.json` (no floors, no walls, no buildable envelope, missing tolerances, missing/duplicate ids, invalid door fields, invalid JSON) now FAILS instead of passing.
- Exit code is now the machine-readable result (`0` = PASS, `1` = FAIL) with clean output on both Windows PowerShell 5.1 and PowerShell 7+ (Windows/macOS/Linux).
- Floors are no longer limited to `GF`/`FF`: stacking checks run for every consecutive floor pair (ordered by `ffl_m`); `project.ground_floor_id` sets the floor entered from outside.
- ADA toilets on a wall face other than `TOP` now raise a `CHK09E_ADA_NOT_CHECKED` warning instead of being skipped silently.

### Portability
- `agents/*.md` use portable frontmatter (`name` + `description`); Antigravity tool lists moved to `adapters/antigravity/agents/` (`Export-PortableBundle.ps1 -Target antigravity`).
- Skills, references and adapters describe capabilities instead of one platform's tool names, with a fallback for each missing capability (no subagents, no shell, no image viewer, no web search, no AutoCAD) and a rule never to report a result that was not seen.
- Narrowed the `arch-cad-workflow` trigger description to real drawing/permit-package work.

### Docs, Examples & Tests
- Added `skills/arch-cad-workflow/references/plan-spec-schema.md` (every field) and working `examples/` (one passing spec, five deliberate failures).
- Added `tests/Run-Tests.ps1`: manifest versions, `.ps1` syntax, mirrored files, portable frontmatter, Gate 0 against every example, and exporter safety.

### Safety
- `evolve-cad-plugin` now proposes changes and writes plugin files only after the user approves.
- `Export-PortableBundle.ps1` refuses targets inside the plugin, drive roots, the home folder, and non-empty folders it did not create (it no longer deletes the target folder unconditionally).
- `cad_helpers.ps1` refuses to reuse a same-named drawing the user has open from another folder.
- Added a security review checklist for `.ps1` contributions to `CONTRIBUTING.md`; removed leftover internal version tags from drafting scripts.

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
