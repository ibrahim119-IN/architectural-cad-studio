---
name: arch-cad-workflow
description: >-
  Multi-stage engineering workflow for producing a complete, clash-checked
  architectural drawing package: floor plans, elevation, section, schedules and
  client PDFs, validated by a blocking geometric clash checker (Gate 0) and
  optionally drafted in AutoCAD. Use it when the user wants to design, draft or
  revise an actual building layout or permit/CAD package (walls, columns, doors,
  wet rooms, stairs, elevators, site utilities), or wants an existing
  plan_spec.json validated. Do not use it for general architecture questions,
  history, or quick rule-of-thumb answers.
---

# Architectural CAD Studio — 7-Stage Extensible Engineering Pipeline

**IRONCLAD RULES:**
1. NEVER write ad-hoc raw coordinates directly into CAD drawing scripts.
2. NEVER send a single entity to AutoCAD before **Gate 0 (`Validate-ArchPlan.ps1`)** — including all active custom `extensions/validators/CHK*.ps1` checks — returns **`PASS | ERRORS=0`**.
3. NEVER add movable furniture before the user signs off the Pure Architectural Package.
4. NEVER deliver a client PDF containing internal version tags (`V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`).
5. ALWAYS propose newly discovered regional rules, typologies, CAD primitives, or clash invariants as `extensions/` additions via the `evolve-cad-plugin` skill — and write them only after the user approves.
6. NEVER claim a Gate 0 result you did not actually see. If you cannot run the validator yourself, the user runs it and pastes the output.

---

## Platform Contract (Any Model, Any Harness)
This workflow is plain Markdown + scripts; it does not depend on any one AI product. Map each capability to whatever your platform offers, and use the fallback when it is missing:

| Capability the workflow needs | If your platform has it | If it does NOT |
| :--- | :--- | :--- |
| **Plugin root** | The folder that contains `plugin.json`, two levels above this `SKILL.md` (`../..`). All paths below are relative to it. | Ask the user where they cloned the repository. |
| **Parallel subagents** (Stage 2) | Start the 4 specialists in `agents/` in parallel, giving each its `agents/<name>.md` file as instructions. | Run the 4 specialists yourself as 4 separate, sequential passes, one heading per pass. Never merge them into one pass. |
| **Shell / command execution** (Gate 0, drafting, PDF merge) | Run the commands yourself and read the real output and exit code. | Give the user the exact command, ask them to run it and paste the output, and wait. |
| **Viewing images / PDF pages** (Stages 6–7) | Open every tile and page and inspect it. | Ask the user to inspect them against the checklist in `client-clean-delivery`, or to share screenshots. Mark visual QA as NOT DONE until then. |
| **Web search** (code verification) | Verify current municipal rules. | Use the user's bylaws or the matching pack in `extensions/codes/`; mark anything unverified as UNVERIFIED. |
| **Windows + AutoCAD** (Stage 5) | Use the COM drafting scripts in `./scripts/`. | Stop after Gate 0 PASS and deliver `plan_spec.json` + `validation_report.json` (+ coordinate schedules) so the user can draft in any CAD tool. |

**Runtimes:** Gate 0 needs Windows PowerShell 5.1 (`powershell.exe`, built into Windows) or PowerShell 7+ (`pwsh`, Windows/macOS/Linux). AutoCAD drafting needs Windows + AutoCAD. PDF merging needs Node.js + `pdf-lib`.

---

## Plugin Directory Layout & Extensibility Map
Relative to the plugin root (`../..` from this skill directory):
- **Native Specialist Subagents (`../../agents/`):**
  - `arch-planner` — Structural grid, flush columns, vertical stacking, straight corridors, dual-proposal trade-offs.
  - `sbc-code-auditor` — Building codes, Civil Defense / fire safety, ADA, parking, urban identity (loads `extensions/codes/`).
  - `wetzone-circulation-specialist` — Stacked MEP shafts, Neufert ergonomics, underground utilities, truck swept paths.
  - `clash-qa-auditor` — Single-source `plan_spec.json`, Gate 0 math validation, 1:20 visual tile QA, client sanitization.
- **Drop-In Extension Modules (`../../extensions/`):**
  - `extensions/codes/` — Regional/municipal building codes (includes `saudi-sbc-almadinah.md` + `_TEMPLATE.md`).
  - `extensions/templates/` — Building typology blueprints (includes `mixed-use-commercial-warehouse.md` + `_TEMPLATE.md`).
  - `extensions/blocks/` — Custom AutoCAD COM primitives & block packs (auto-loaded via `Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }`).
  - `extensions/validators/` — Custom Gate 0 geometric invariants `CHK15+` (auto-discovered by `Validate-ArchPlan.ps1`, including `CHK27_custom_design_rules.ps1`).
  - `extensions/design-rules.md` (+ `design-rules.template.md`) — Custom architect/office design rules layer (both prose preferences for agents and a machine-checked JSON block enforced by `CHK27`).
  - `extensions/i18n/` — Arabic & bilingual localization dictionary (`ar.json`) powering native AutoCAD RTL TrueType `MText` (`en` | `ar` | `bilingual`).
  - `extensions/schematic-intake/` — Stage 1.5 schema and guide for starting from an architect's hand sketch or rough `.dxf` schematic (`schematic_intent.json`).
- **Companion Skills (`../../skills/`):**
  - `client-clean-delivery` — Stage 6 & 7 visual tile QA, version-tag sanitization, and lossless vector PDF packaging.
  - `evolve-cad-plugin` — Safe protocol for ANY AI to extend this plugin during live project work.
- **Bundled References (`./references/`):**
  - [Multi-Agent Roster, Exact Prompts & Coordination Hierarchy](./references/subagents.md)
  - [Complete `plan_spec.json` Field Reference](./references/plan-spec-schema.md) + working examples in `../../examples/`
  - [Building Code, Parking, ADA, Utilities, Truck & `plan_spec.json` Checklists](./references/checklists.md)
  - [32 Real Architectural, Code & AutoCAD COM/PowerShell Fixes](./references/lessons-learned.md)
  - [Standalone Model-Agnostic Prompt for External AI Platforms](./references/portable-prompt.md)
- **Bundled Engine Scripts (`./scripts/`):**
  - `Validate-ArchPlan.ps1` — Blocking Gate 0: 14 core invariants (`CHK01`–`CHK14`) + automatic discovery of `extensions/validators/CHK*.ps1` (`CHK15`–`CHK27+`).
  - `Import-SchematicDxf.ps1` — Zero-dependency Stage 1.5 ASCII `.dxf` schematic importer: auto-detects `$INSUNITS` (`mm`/`cm`/`m`), snaps lines/closed room polylines, matches Arabic/English room labels, and generates `schematic_intent.json` + `plan_spec.draft.json`.
  - `Render-ArchPlan.ps1` — **Universal data-driven 6-page executive CAD engine** (supports `-Language en|ar|bilingual` via native RTL TrueType `MText`): runs Gate 0 and renders ANY `plan_spec.json` into a Master A1 Overview Board (`A-000` plans + Engineering Sidebar), zoomed floor plans (`A-101`, `A-102+`) with merged-wall solid poché, flush columns, doors/windows/Roshans, 3D-consistent closed-spine stairs, telescopic elevator, ADA ramps, wet zones, site utilities & truck K-turn paths, orthogonal egress paths, auto-sized room tags, green internal clear dims, 4-sided grids/dims, 3-zone Elevation + True-Cut Stepped Section + Survey Sidebar (`A-201`), 4 color-filled study graphs (`A-301`), full-page Schedules & 1:10 Construction Details (`A-401`), and `sheet_manifest.json`.
  - `Export-SheetPackage.ps1` — **Auto-framed PDF & 1:20 Visual Tile exporter**: auto-selects Portrait vs. Landscape per sheet (`Plot-WindowPdf`, verifying sheet fill ratio `>= 55%`), exports overlapping 1:20–1:30 audit tiles, runs Client-Clean filename sanitization, and merges via `merge_pdfs.mjs`.
  - `cad_helpers.ps1` — `IsQuiescent`-safe AutoCAD COM session opener, fast `0.4s` layer/style/dim setup, `Get-ArchBlockExtensionPaths`, `Plot-WindowPdf`, `Add-WrappedNotesColumn`, `Add-RuledScheduleTable`, `Add-SheetFrameAndTitleBlock`, `Get-SpecOpeningSchedule`.
  - `cad_walls_blocks.ps1` — Exact 2D coordinate-compression wall merger (`Emit-MergedWalls`, zero L/T seams) + DesignCenter CAD block importer.
  - `cad_arch_primitives.ps1` — Architectural doors (`5cm` jambs, `4.5cm` leaf, 90° arcs), windows/Roshan bays, rolling shutters, wall-mounted toilets, vanities, columns, grids, tags.
  - `cad_elev_sect.ps1` — Data-driven `Draw-SpecElevation`, `Draw-SpecSection` (with real stepped stair flights, footings, earth hatch & `Add-LevelTagStack`), `Add-RoshanBay`, and `Add-LevelTag`.
  - `cad_graphs.ps1` — Data-driven `Draw-SpecStudyGraphs` (4 framed, overflow-proof study panels computed from `plan_spec.json`), `Add-ArrowLine`, `Add-DonutSlice`.
  - `merge_pdfs.mjs` — Lossless vector multi-page PDF merger (`Node.js` + `pdf-lib`).
  - `Export-PortableBundle.ps1` — Packages this plugin for external AI tools (`Claude Code`, `Gemini CLI`, `Cursor`, `Codex`, or ZIP sharing).

---

## Mandatory 7-Stage Pipeline

### Stage 1 — Legal Extraction, Custom Design Rules, Language & Program Freeze (NO Furniture!)
1. **Load Matching Extensions & Custom `design-rules.md`:** Inspect `../../extensions/codes/` and `../../extensions/templates/` for the project's country/municipality and building typology. Also check for studio-wide `../../extensions/design-rules.md` and project-local `<project>/design-rules.md`. Always enforce the strict precedence hierarchy:
   **Legal Deed & Survey > Life Safety / Fire / ADA Code > Project `design-rules.md` > Studio `extensions/design-rules.md` > Plugin Defaults.**
2. **Confirm Drawing Language (`en` | `ar` | `bilingual`):** Set `project.language` in `plan_spec.json` (default `"en"`). When `"ar"` or `"bilingual"` is selected (or when the user requests Arabic sheets), populate optional `name_ar` on custom rooms and use `../../extensions/i18n/ar.json` + native AutoCAD RTL TrueType `MText` (`ARCH_AR` / `ARCH_AR_BOLD`).
3. **Extract Exact Legal Facts:** Pull plot area, edge lengths, setbacks, max upper overhang, neighbor zero-setback blind walls, WGS84 coordinates, True North azimuth, and street slope directly from the **Deed (`صك`)** and **Survey Report (`قرار مساحي`)**.
4. **Clarify Operational Trade-Offs Early:** Identify design vehicle size, warehouse structure, core placement vs. sprinkler trade-offs, and parking policy. When code trade-offs create two strong architectural options (e.g., **Proposal A: Central Core unsprinklered** vs. **Proposal B: Side Core + NFPA 13**), design both cleanly side by side.
5. **Freeze Movable Furniture** until the user approves the Pure Architectural Package.

### Stage 1.5 (Optional) — Manual Schematic Plan / Hand-Sketch Intake
Whenever the architect starts from a **hand-drawn sketch (`PNG`/`JPG`/`PDF`)** or a **rough CAD schematic (`.dxf`)**, run Stage 1.5 before Stage 2 so the AI refines the architect's concept instead of replacing it from scratch (see `../../extensions/schematic-intake/README.md`):
- **Path A — Hand-Drawn Image / PDF Sketch:** Inspect the sketch image visually, extract plot orientation, street side, entry, stair/elevator core position, room zoning (`locked_zones` vs `flexible_zones`), and special notes into `<project>/schematic_intent.json`. Present the extracted zone summary back to the architect and get confirmation before entering Stage 2.
- **Path B — Rough ASCII `.dxf` Schematic:** Run the deterministic zero-dependency importer:
  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass `
    -File "<plugin_root>\skills\arch-cad-workflow\scripts\Import-SchematicDxf.ps1" `
    -DxfPath "<project>\sketch.dxf" `
    -OutDir "<project>" `
    -Language "bilingual"
  ```
  This generates `<project>/schematic_intent.json` and `<project>/plan_spec.draft.json`.
- **Override Contract:** Preserve every `locked_zones` placement from `schematic_intent.json` unless it violates a Legal Deed setback or Life Safety / Fire / ADA code rule — in which case flag the exact conflict and propose the smallest adjustment that keeps the architect's concept intact.

### Stage 2 — Parallel Multi-Agent Specialist Engineering (4 Concurrent Specialists)
Run the **4 specialists** (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) — in parallel with your platform's subagent feature if it has one, otherwise as 4 strict sequential passes (see the Platform Contract above and [references/subagents.md](./references/subagents.md)):
1. **`arch-planner`** — Structural grid FIRST (`0.000 m` flush columns), straight `>= 1.80 m` corridors, productive dead-end pockets, vertical GF↔FF core stacking, rear staff passageways.
2. **`sbc-code-auditor`** — Active regional code pack audit: setbacks/overhangs, coverage, dead-end corridor (`<= 6.0 m` unsprinklered / `<= 15.0 m` NFPA 13), closed-spine fire stair (`15–20 cm` solid spine, ZERO open stairwell), 3D-consistent `UP`/`DN` arrows, direct exterior stair discharge, warehouse `1/2`-diagonal exits + separate 2-hr Fire Pump & LV Elec rooms, `1:12` ADA ramp, **OUTWARD-swinging ADA WC door**, parking math, thermal envelope, local urban identity.
3. **`wetzone-circulation-specialist`** — `0.000 m` vertically stacked corner MEP shafts (`back-to-back` wet walls, ZERO floating boxes, ZERO mystery voids), Neufert clearances, privacy sightlines, coordinated underground tanks (`Potable` vs `Septic/Bayara >= 10.0 m`, traffic-rated `NFPA 22` Fire Tank, `IC1–ICn` clear of all door swings & wheel stops), and **Design Truck envelope + swept-path K-turn + dead-center rolling shutter alignment**.
4. **`clash-qa-auditor`** — Synthesizes outputs into ONE `plan_spec.json` and enforces Gates 0–2.

### Stage 3 — Single-Source-of-Truth `plan_spec.json`
Encode ALL floor geometry (walls, columns, doors, windows, shutters, shafts, elevator, stairs, ramps, fixtures, ADA circles, corridors, driveways, rooms, egress paths) into ONE `plan_spec.json`. Every field is documented in [references/plan-spec-schema.md](./references/plan-spec-schema.md); start from `../../examples/plan_spec.example.json`.
- **Zero-Loophole Rule:** Both `Validate-ArchPlan.ps1` AND the CAD drafting script MUST read exclusively from `plan_spec.json`. Populate EVERY field in `project.tolerances`.

### Stage 4 — Gate 0: Blocking Mathematical Clash Validator (+ Custom `CHK15+` Hooks)
Before sending a single entity to AutoCAD, run:
```powershell
# Windows PowerShell 5.1:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<plugin_root>\skills\arch-cad-workflow\scripts\Validate-ArchPlan.ps1" -SpecPath "<project>\plan_spec.json" -ReportPath "<project>\validation_report.json"
# PowerShell 7+ on any OS:
pwsh -NoProfile -File "<plugin_root>/skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1" -SpecPath "<project>/plan_spec.json" -ReportPath "<project>/validation_report.json"
```
- **HARD GATE:** Proceed to Stage 5 **ONLY IF the exit code is `0` AND the output says `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0`**. Exit code `1` = FAIL.
- `CHK00_*` errors mean the spec itself is incomplete (missing tolerances, floors, walls, envelope, ids or door fields). Fix the spec; the geometry checks do not run until CHK00 passes.
- Core engine enforces `CHK01`–`CHK14` AND automatically executes every active `extensions/validators/CHK*.ps1` script.

### Stage 5 — AutoCAD COM Drafting (Data-Driven Plans + Synced Elevation + True-Cut Section A-A + 4 Study Graphs)
*Requires Windows + AutoCAD (Windows PowerShell 5.1 `powershell.exe`) and command execution. Without them, skip to delivering `plan_spec.json` + `validation_report.json` (see the Platform Contract).*
**NEVER improvise a fresh 500-line drawing script or hardcode a giant fixed landscape titleblock when `Render-ArchPlan.ps1` and `Export-SheetPackage.ps1` exist.** Run the bundled universal engine directly:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File "<plugin_root>\skills\arch-cad-workflow\scripts\Render-ArchPlan.ps1" `
  -SpecPath "<project>\plan_spec.json" `
  -OutDir "<project>" `
  -Language "en" `
  -IncludeCompanionSheets
```
*(Set `-Language "ar"` or `-Language "bilingual"`, or set `project.language` inside `plan_spec.json`, for Arabic / Bilingual RTL CAD output.)*
1. Never touch the user's open personal drawings; `Open-OrCreateDraftDoc` verifies `IsQuiescent` and refuses to overwrite a same-named drawing from another folder (review all pitfalls in [references/lessons-learned.md](./references/lessons-learned.md)).
2. If you customize a sheet on top of the engine, ALWAYS reuse `Emit-MergedWalls` (solid dark wall poché + `0.40 mm` outline), `Add-ArchDoorH/V`, `Add-RoshanBay`, `Draw-SpecElevation`, `Draw-SpecSection` (real stepped stair flights + footings, never an empty stair box), `Draw-SpecStudyGraphs` (framed, overflow-proof), `Add-WrappedNotesColumn` (Top-Left attachment `1`), `Add-RuledScheduleTable`, and `Plot-WindowPdf` (auto Portrait/Landscape so every sheet fills `75–90%` of the page).
3. Draw egress paths **exclusively** from validated `floors[].egress_paths` — NEVER draw ad-hoc diagonal lines that cut across walls. Pass `0 0.6` (`Width=0, LtScale=0.6`) to `Add-Rect` for dashed hairline elements.

### Stages 6 & 7 — Visual QA Audit & Client-Clean Delivery
Invoke the companion **`client-clean-delivery`** skill and run `Export-SheetPackage.ps1`:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File "<plugin_root>\skills\arch-cad-workflow\scripts\Export-SheetPackage.ps1" `
  -ManifestPath "<project>\sheet_manifest.json" `
  -OutPdfPath "<project>\<Project>_Proposal_A.pdf" `
  -ExportAuditTiles
```
- Inspect 100% overlapping 1:20–1:30 visual audit tiles AND every full sheet page against the visual scorecard (Sheet Fill Ratio `>= 65%`, zero text clipping, zero colliding labels/tags, stepped stairs in section, unique schedule tags).
- Run the **Client-Clean Sanitization Gate** (zero `V1..V9` / `draft` / `Validate-ArchPlan` / `14-Invariant` strings anywhere in titles, tables, filenames, or PDF metadata).

### Stage 8 (Optional, Post-Approval) — Furnishing & Self-Evolution Capture
1. **Furnishing (ONLY after user signs off Pure Architectural Package):** Insert real CAD furniture blocks, add a `CHK15_furniture_aisles.ps1` validator in `extensions/validators/` (enforcing `>= 0.75 m` aisles and zero door-swing-vs-furniture clashes), re-run Gate 0 + 1:20 tile QA.
2. **Self-Evolution Wrap-Up:** Review `## Plugin Evolution Candidates` from all 4 specialists. If this project uncovered any reusable regional code rule, typology template, CAD primitive, `CHK15+` invariant, or engineering fix, list them for the user and, only with their approval, follow **`evolve-cad-plugin`** to add them.
