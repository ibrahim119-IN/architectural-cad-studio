# Changelog — Architectural CAD Studio (`arch-cad-studio`)

All notable changes, new regional code packs, building typologies, CAD primitives, clash invariants (`CHK15+`), and field-tested troubleshooting lessons are documented here.
Every change — by a person or an AI agent — MUST append an entry under the appropriate SemVer release.

---

## [1.3.1] — Live AutoCAD Smoke-Test Hardening, Built-Area Engine & Full V6 Parity
### Why (Verified Live AutoCAD COM Audit on 24×36 m Mixed-Use Package)
A live isolated AutoCAD COM execution and 5-sheet visual PDF audit of `v1.3.0` exposed two blocking runtime crashes (PowerShell 5.1 `[PSCustomObject]@{ sheets = @($list) }` error and missing `pdf-lib` resolution in `merge_pdfs.mjs`) plus seven data/visual defects (109.7% GF coverage from summing overlapping `allowed_envelope_rects`, courtyard cut-slab artifacts, collapsed `(0,0)` underground tanks, `RS1` rolling shutter mislabeled as Low-E glass with 0.95 m sill, wrapped title-block overlaps, missing auto tag badges, and unrendered `_site.parking` / North Arrow / Section A-A cut lines).

### Fixes & Upgrades
- **`Render-ArchPlan.ps1`:** Fixed PowerShell 5.1 crash (`$sheets.ToArray()`); added full `H` + `V` support for double doors, rolling shutters, portals, gates, Roshans, and `X`/`Y`-running stairs; auto-imports Autodesk DesignCenter sanitary blocks with graceful vector fallback; auto-places non-colliding door/window/shutter tag badges when `tag_pos` is omitted; added obstacle-aware room label placement; renders `_site.parking`, `_site.tanks` (`rect` or flat coords), `_site.street_width_m`, `_site.north_azimuth_deg`, `_site.section_AA_x`, and truck paths on distinct layer `A-SITE-SETB`; upgraded Sheet `A-401` with Zoning/Built-Up Area Schedule, Underground Utilities Schedule, and 1:10 Construction Details (`Draw-V4ConstructionDetails`).
- **`Export-SheetPackage.ps1` + `merge_pdfs.mjs` + `scripts/package.json`:** Auto-provisions `pdf-lib` once in `%LOCALAPPDATA%\arch-cad-studio\pdfmerge` (or local `node_modules`) so lossless vector PDF merging works out-of-the-box; expanded Gate 2 Client-Clean sanitizer to scan manifest titles and `plan_spec.json` labels in addition to output filenames.
- **`cad_helpers.ps1` + `cad_arch_primitives.ps1`:** Added `Add-ArchDoubleDoorV`, `Add-RollingShutterV`, `Get-RectUnionArea`, `Get-SpecFloorBuiltRects`, `Get-SpecBuiltAreaMetrics`, `Get-SpecSectionSpans`, `Get-TankRect`, `Get-SpecStreetSide`, `Add-NorthArrow`, and `Add-SectionCutLine`; fixed `Add-SheetFrameAndTitleBlock` dynamic single-line title scaling (zero subtitle overlap) and `Get-SpecOpeningSchedule` rolling shutter (`SILL=0.00`) / storefront defaults & ordered floor lists.
- **`cad_elev_sect.ps1` + `cad_graphs.ps1`:** Replaced raw envelope summing with `Get-SpecBuiltAreaMetrics` and `Get-SpecSectionSpans` (exact built coverage, open site, and zero courtyard slabs); added dynamic 1..N storey support, S/N/W/E street orientation detection, elevation grid bubbles/signage/dimensions, roof stair penthouse in elevation & section, and underground tank rendering in section.
- **Entry-Point Wiring, Examples & Tests:** Wired `Render-ArchPlan.ps1` and `Export-SheetPackage.ps1` explicitly into `rules/AGENTS.md`, `AGENTS.md`, `agents/clash-qa-auditor.md`, `adapters/universal/PORTABLE_BOOTSTRAP.md`, and `portable-prompt.md`; added `examples/plan_spec.example.json`; appended lessons #33–#35; added Section 7 unit & contract tests to `tests/Run-Tests.ps1`.

## [1.3.0] — Universal Data-Driven Sheet/Rendering Engine & Presentation QA Gates
### Why (Field Post-Mortem on Cross-Harness Mixed-Use Delivery)
After `v1.2.0`, Gate 0 validated architectural geometry cleanly, yet cross-harness CAD runs still produced poor PDFs because the plugin lacked a generic data-driven renderer and auto-framed sheet exporter (`cad_elev_sect.ps1` and `cad_graphs.ps1` were still hardcoded to an earlier plot). Improvised one-shot drafting scripts squeezed upper floors into 25% of a fixed landscape canvas, clipped notes and chart labels past borders, repeated inconsistent schedule tags (`D2`/`W1` with 3 different widths), drew ad-hoc wall-cutting egress lines, and left section stairs as blank boxes.

### Universal Data-Driven Drafting & Sheet Packaging (`skills/arch-cad-workflow/scripts/`)
- **`Render-ArchPlan.ps1`** — Universal plan & companion-sheet generator reading ANY validated `plan_spec.json`: runs Gate 0 automatically, drafts seamless merged walls with solid poché (`Emit-MergedWalls`), flush columns, 5 cm-jamb architectural doors, Roshan bays, closed-spine stairs with 45° break lines, ADA elevator/ramps, wet zones, MEP shafts, site utilities/truck paths, validated egress polylines, auto-sized room tags, auto grids/dimensions, auto-synced schedules, synced elevation, true-cut stepped section, 4 study graphs, and `sheet_manifest.json`.
- **`Export-SheetPackage.ps1`** — Reads `sheet_manifest.json`, auto-selects Portrait vs. Landscape per sheet via `Plot-WindowPdf` (`SetWindowToPlot` before `PlotType = 4`, `PlotWithLineweights = true`, checking fill ratio `>= 55%`), exports overlapping 1:20–1:30 visual audit tiles (`-ExportAuditTiles`), enforces Client-Clean filename sanitization, and merges losslessly via `merge_pdfs.mjs`.
- **`cad_helpers.ps1`** — Added `Get-SpecFloorBounds`, `Add-WrappedNotesColumn` (Top-Left attachment `1` with line-wrap & overflow protection), `Add-RuledScheduleTable`, `Add-SheetFrameAndTitleBlock` (compact bottom title strip), `Plot-WindowPdf`, and `Get-SpecOpeningSchedule`.
- **`cad_elev_sect.ps1`** — Added generic `Draw-SpecElevation`, `Draw-SpecSection` (with real stepped stair flights, mid-landing, footings, grade hatch & underground tanks), and `Add-LevelTagStack` (automatic leader staggering so `+0.00` and `+0.15` never overlap).
- **`cad_graphs.ps1`** — Added generic `Draw-SpecStudyGraphs` (4 framed, strictly border-clamped study panels computed live from `plan_spec.json`).

### New Gate 0 Presentation & Schedule Validators (`extensions/validators/`)
- **`CHK20_unique_schedule_tags.ps1`** — Rejects duplicate opening tags (`D2`, `W1`, `SF1`) with conflicting widths or heights (`CHK20_INCONSISTENT_TAG_SIZE`).
- **`CHK21_tag_badges_and_clashes.ps1`** — Extends `CHK12E` to window/shutter tag bubbles (`CHK21_WINDOW_TAG_CLASH`) and catches pairwise overlapping tag circles (`CHK21_TAG_OVERLAP`).
- **`CHK22_annotations_and_layout.ps1`** — Opt-in label collision checks (`CHK22_LABEL_OVERLAP`, `CHK22_LABEL_HITS_WALL`) and sheet fill-ratio / border-overflow validation (`CHK22_SHEET_UNDERFILLED`, `CHK22_CONTENT_OUTSIDE_SHEET`).

### Skills, Docs & Regression Suite
- Updated `arch-cad-workflow/SKILL.md`, `client-clean-delivery/SKILL.md` (explicit visual QA scorecard), `plan-spec-schema.md`, `lessons-learned.md` (#28–#32), and `extensions/README.md`.
- Added 4 regression fixtures: `examples/two_storey_clean.pass.json` (`PASS` across `CHK00`–`CHK22`), `inconsistent_door_tag.fail.json`, `overlapping_tag_badges.fail.json`, and `sheet_underfilled_and_clipped.fail.json`.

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
