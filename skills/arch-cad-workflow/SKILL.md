---
name: arch-cad-workflow
description: >-
  Complete, extensible, multi-agent engineering workflow for designing,
  validating, and drafting zero-clash architectural floor plans, elevations,
  sections, design study graphs, and client-clean vector PDF packages in
  AutoCAD (or any CAD tool). Use this skill whenever the user asks to design,
  draft, revise, or review an architectural layout, floor plan, permit package,
  or CAD drawing (commercial, residential, office, warehouse, or mixed-use) —
  ESPECIALLY before drawing any walls, columns, doors, bathrooms, stairs,
  elevators, tanks, or furniture.
---

# Architectural CAD Studio — 7-Stage Extensible Engineering Pipeline

**IRONCLAD RULES:**
1. NEVER write ad-hoc raw coordinates directly into CAD drawing scripts.
2. NEVER send a single entity to AutoCAD before **Gate 0 (`Validate-ArchPlan.ps1`)** — including all active custom `extensions/validators/CHK*.ps1` checks — returns **`PASS | ERRORS=0`**.
3. NEVER add movable furniture before the user signs off the Pure Architectural Package.
4. NEVER deliver a client PDF containing internal version tags (`V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`).
5. ALWAYS capture newly discovered regional rules, typologies, CAD primitives, or clash invariants back into `extensions/` using the `evolve-cad-plugin` skill.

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
  - `extensions/validators/` — Custom Gate 0 geometric invariants `CHK15+.ps1` (auto-discovered by `Validate-ArchPlan.ps1`).
- **Companion Skills (`../../skills/`):**
  - `client-clean-delivery` — Stage 6 & 7 visual tile QA, version-tag sanitization, and lossless vector PDF packaging.
  - `evolve-cad-plugin` — Safe protocol for ANY AI to extend this plugin during live project work.
- **Bundled References (`./references/`):**
  - [Multi-Agent Roster, Exact Prompts & Coordination Hierarchy](./references/subagents.md)
  - [Building Code, Parking, ADA, Utilities, Truck & `plan_spec.json` Checklists](./references/checklists.md)
  - [21 Real Architectural, Code & AutoCAD COM/PowerShell Fixes](./references/lessons-learned.md)
  - [Standalone Model-Agnostic Prompt for External AI Platforms](./references/portable-prompt.md)
- **Bundled Engine Scripts (`./scripts/`):**
  - `Validate-ArchPlan.ps1` — Blocking Gate 0: 14 core invariants (`CHK01`–`CHK14`) + automatic discovery of `extensions/validators/CHK*.ps1`.
  - `cad_helpers.ps1` — `IsQuiescent`-safe AutoCAD COM session opener, fast `0.4s` layer/style/dim setup, `Get-ArchBlockExtensionPaths`, lines/rects/hatches/labels.
  - `cad_walls_blocks.ps1` — Exact 2D coordinate-compression wall merger (`Emit-MergedWalls`, zero L/T seams) + DesignCenter CAD block importer.
  - `cad_arch_primitives.ps1` — Architectural doors (`5cm` jambs, `4.5cm` leaf, 90° arcs), windows/Roshan bays, rolling shutters, wall-mounted toilets, vanities, columns, grids, tags.
  - `cad_elev_sect.ps1` — Synchronized Elevation, Roshan bay, level tag, and True-Cut Section helpers.
  - `cad_graphs.ps1` — Vector arrows, donut charts, and 4 Design Study Graph primitives.
  - `merge_pdfs.mjs` — Lossless vector multi-page PDF merger (`Node.js` + `pdf-lib`).
  - `Export-PortableBundle.ps1` — Packages this plugin for external AI tools (`Claude Code`, `Gemini CLI`, `Cursor`, `Codex`, or ZIP sharing).

---

## Mandatory 7-Stage Pipeline

### Stage 1 — Legal Extraction, Extension Matching & Program Freeze (NO Furniture!)
1. **Load Matching Extensions:** Inspect `../../extensions/codes/` and `../../extensions/templates/` for the project's country/municipality and building typology. If none match, proceed with base rules + web/code verification and plan to add the new pack via `evolve-cad-plugin`.
2. **Extract Exact Legal Facts:** Pull plot area, edge lengths, setbacks, max upper overhang, neighbor zero-setback blind walls, WGS84 coordinates, True North azimuth, and street slope directly from the **Deed (`صك`)** and **Survey Report (`قرار مساحي`)**.
3. **Clarify Operational Trade-Offs Early:** Identify design vehicle size, warehouse structure, core placement vs. sprinkler trade-offs, and parking policy. When code trade-offs create two strong architectural options (e.g., **Proposal A: Central Core unsprinklered** vs. **Proposal B: Side Core + NFPA 13**), design both cleanly side by side.
4. **Freeze Movable Furniture** until the user approves the Pure Architectural Package.

### Stage 2 — Parallel Multi-Agent Specialist Engineering (4 Concurrent Specialists)
Spawn all **4 specialist subagents in parallel** (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) via `invoke_subagent` (or run sequentially as 4 strict passes on single-agent platforms; see [references/subagents.md](./references/subagents.md)):
1. **`arch-planner`** — Structural grid FIRST (`0.000 m` flush columns), straight `>= 1.80 m` corridors, productive dead-end pockets, vertical GF↔FF core stacking, rear staff passageways.
2. **`sbc-code-auditor`** — Active regional code pack audit: setbacks/overhangs, coverage, dead-end corridor (`<= 6.0 m` unsprinklered / `<= 15.0 m` NFPA 13), closed-spine fire stair (`15–20 cm` solid spine, ZERO open stairwell), 3D-consistent `UP`/`DN` arrows, direct exterior stair discharge, warehouse `1/2`-diagonal exits + separate 2-hr Fire Pump & LV Elec rooms, `1:12` ADA ramp, **OUTWARD-swinging ADA WC door**, parking math, thermal envelope, local urban identity.
3. **`wetzone-circulation-specialist`** — `0.000 m` vertically stacked corner MEP shafts (`back-to-back` wet walls, ZERO floating boxes, ZERO mystery voids), Neufert clearances, privacy sightlines, coordinated underground tanks (`Potable` vs `Septic/Bayara >= 10.0 m`, traffic-rated `NFPA 22` Fire Tank, `IC1–ICn` clear of all door swings & wheel stops), and **Design Truck envelope + swept-path K-turn + dead-center rolling shutter alignment**.
4. **`clash-qa-auditor`** — Synthesizes outputs into ONE `plan_spec.json` and enforces Gates 0–2.

### Stage 3 — Single-Source-of-Truth `plan_spec.json`
Encode ALL floor geometry (walls, columns, doors, windows, shutters, shafts, elevator, stairs, ramps, fixtures, ADA circles, corridors, driveways, rooms, egress paths) into ONE `plan_spec.json` (schema in [references/checklists.md](./references/checklists.md)).
- **Zero-Loophole Rule:** Both `Validate-ArchPlan.ps1` AND the CAD drafting script MUST read exclusively from `plan_spec.json`. Populate EVERY field in `project.tolerances`.

### Stage 4 — Gate 0: Blocking Mathematical Clash Validator (+ Custom `CHK15+` Hooks)
Before sending a single entity to AutoCAD, run:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File "<plugin_dir>\skills\arch-cad-workflow\scripts\Validate-ArchPlan.ps1" `
  -SpecPath "<project>\plan_spec.json" `
  -ReportPath "<project>\validation_report.json"
```
- **HARD GATE:** Proceed to Stage 5 **ONLY IF `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0`**!
- Core engine enforces `CHK01`–`CHK14` AND automatically executes every active `extensions/validators/CHK*.ps1` script.

### Stage 5 — AutoCAD COM Drafting (Plans + Synced Elevation + True-Cut Section A-A + 4 Study Graphs)
Load `./scripts/cad_helpers.ps1` (run `Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }` if custom primitives exist in `extensions/blocks/`), `cad_walls_blocks.ps1`, `cad_arch_primitives.ps1`, `cad_elev_sect.ps1`, and `cad_graphs.ps1`:
1. Never touch the user's open personal drawings; verify `IsQuiescent` first (review all 9 AutoCAD COM/PowerShell pitfalls in [references/lessons-learned.md](./references/lessons-learned.md)).
2. Draft seamless merged walls (`Emit-MergedWalls`), solid closed-spine fire stair, Autodesk DesignCenter sanitary blocks, auto-counted Door & Window Schedule, and Coordinated Site Utilities & MEP Shafts table.
3. Draft the companion sheet (`Elevation + Longitudinal Section A-A + True North & Survey Coords + 4 Design Study Graphs`) strictly synced to the exact **Section Cut Line `A-A`** on both GF & FF plans. Pass `0 0.6` (`Width=0, LtScale=0.6`) to `Add-Rect` for dashed hairline elements.

### Stages 6 & 7 — Visual QA Audit & Client-Clean Delivery
Invoke the companion **`client-clean-delivery`** skill:
- Export and inspect 100% overlapping 1:20–1:30 visual audit tiles + every full sheet.
- Run the **Client-Clean Sanitization Gate** (zero `V1..V9` / `draft` / `Validate-ArchPlan` / `14-Invariant` strings anywhere in titles, tables, filenames, or PDF metadata).
- Merge each proposal into its own clean standalone vector PDF via `node scripts/merge_pdfs.mjs`.

### Stage 8 (Optional, Post-Approval) — Furnishing & Self-Evolution Capture
1. **Furnishing (ONLY after user signs off Pure Architectural Package):** Insert real CAD furniture blocks, add a `CHK15_furniture_aisles.ps1` validator in `extensions/validators/` (enforcing `>= 0.75 m` aisles and zero door-swing-vs-furniture clashes), re-run Gate 0 + 1:20 tile QA.
2. **Self-Evolution Wrap-Up:** Review `## Plugin Evolution Candidates` from all 4 subagents. If this project uncovered any reusable regional code rule, typology template, CAD primitive, `CHK15+` invariant, or engineering fix, invoke **`evolve-cad-plugin`** to upgrade the plugin cleanly for all future projects!
