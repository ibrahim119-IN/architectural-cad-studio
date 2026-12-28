# Changelog — Architectural CAD Studio (`arch-cad-studio`)

All notable changes, new regional code packs, building typologies, CAD primitives, clash invariants (`CHK15+`), and field-tested troubleshooting lessons are documented here.
Every change — by a person or an AI agent — MUST append an entry under the appropriate SemVer release.

---

## [2.2.0] — Arabic & Bilingual RTL CAD, Custom `design-rules.md` Layer & Manual Schematic/Sketch Intake
### Why (Community-Requested Feature Release)
Inspired directly by architect community feedback, `v2.2.0` adds the three capabilities real architectural offices need most when integrating AI into daily design production: (1) full **Arabic & Bilingual** drawings and docs, (2) a plug-in **`design-rules.md`** layer for encoding office-specific design rules without editing core code, and (3) **Manual Schematic / Hand-Sketch Intake (Stage 1.5)** so architects can lead with their own hand sketch or rough `.dxf` concept instead of letting the AI guess from scratch.

### 1. Full Arabic & Bilingual CAD Support (`en` | `ar` | `bilingual`)
- **Localization Dictionary (`extensions/i18n/ar.json` + `extensions/i18n/README.md`):** 70+ Arabic architectural room translations plus localized sheet titles, schedule headers, and title-block metadata.
- **Native AutoCAD RTL TrueType `MText` (`cad_helpers.ps1`, `Render-ArchPlan.ps1`):** Added `ARCH_AR` and `ARCH_AR_BOLD` TrueType `Arial` (`ARABIC_CHARSET = 178`) text styles, auto-switching in `Add-Label` whenever Arabic Unicode (`[\u0600-\u06FF]`) is detected, plus `-Language en|ar|bilingual` CLI override and `project.language` / room `name_ar` support.
- **Full Arabic Documentation (`README.ar.md`):** Complete native Arabic overview, quick start, workflow guide, and extension map linked directly from `README.md`.

### 2. Custom Architect `design-rules.md` Layer + Blocking `CHK27` Gate 0 Enforcement
- **Studio-Wide & Project-Local Rules (`extensions/design-rules.md`, `extensions/design-rules.template.md`):** Bilingual Markdown guide + optional fenced JSON block (with ready presets for Saudi Luxury Villas and Commercial Offices; disabled by default in the starter file for zero false positives).
- **Deterministic Gate 0 Validator (`extensions/validators/CHK27_custom_design_rules.ps1`):** Auto-enforces `min_corridor_width_m`, `min_room_widths_m`, `min_room_areas_m2`, `max_room_aspect_ratio`, `forbid_direct_door_between`, and `required_rooms` across priority order: `plan_spec.json:project.design_rules` > `<project>/design-rules.md` > `extensions/design-rules.md`.
- **Multi-Agent Precedence Contract:** Updated all 4 specialists (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) and `rules/AGENTS.md` to enforce **Legal Deed & Life Safety Code > Project `design-rules.md` > Studio `design-rules.md` > Plugin Defaults**.

### 3. Manual Schematic Plan & Hand-Sketch Intake (Stage 1.5)
- **Stage 1.5 Schema & Guide (`extensions/schematic-intake/README.md`, `schematic_intent.schema.json`, `schematic_intent.example.json`):** Supports **Path A** (hand-drawn `PNG`/`JPG`/`PDF` visual zone extraction into `schematic_intent.json` with explicit architect confirmation) and **Path B** (rough `.dxf` schematic import), preserving confirmed `locked_zones` unless a legal setback or life-safety rule forces an override.
- **Zero-Dependency ASCII DXF Schematic Importer (`skills/arch-cad-workflow/scripts/Import-SchematicDxf.ps1`):** Pure PowerShell 5.1/7+ parser that reads `LINE`, `LWPOLYLINE`, `TEXT`, and `MTEXT`, auto-detects `$INSUNITS` (`mm`/`cm`/`m`), snaps geometry to a clean grid, matches Arabic/English room labels to closed zones, and outputs `schematic_intent.json` + `plan_spec.draft.json`.
- **Examples & Regression Verification:** Added `examples/custom_design_rules.fail.json`, `examples/arabic_bilingual_villa.pass.json`, automated i18n / `CHK27` / `Import-SchematicDxf.ps1` tests in `tests/Run-Tests.ps1`, and verified live AutoCAD RTL Arabic/Bilingual PDF rendering visually.

---

## [2.1.0] — Live Event Log (`build-events/1`) & Automated Multi-Agent Replay Video Engine
### Why
Engineers and open-source teams needed an authentic, zero-faking way to inspect, audit, and showcase how the 4 specialist agents, Gate 0 mathematical validator (`CHK01–CHK26`), and AutoCAD COM collaborate live on real projects. `v2.1.0` introduces a decoupled **Event Log + Editorial Video Replay** extension so any run can automatically produce a `1920×1080 @ 30fps` showcase film straight from real build data.

### New Capabilities
- **Live Event Logger (`extensions/replay/event_log.ps1`):** Zero-dependency PowerShell 5.1 streaming logger (`schema: "build-events/1"`) recording `run_start`, `phase_start`, `check_pass`, `check_fail`, `check_warn`, `created`, `note`, `phase_end`, and `run_end` with timestamps, actors (`PLANNER`, `AUTOCAD`, `SBC-CODE`, `WET-MEP`, `CLASH-QA`), exact world geometry, and crash-safe flushing.
- **Native Gate 0 & AutoCAD Instrumentation (`Validate-ArchPlan.ps1`, `Render-ArchPlan.ps1`, `cad_helpers.ps1`):** Added optional `-EventLogPath` (plus `-ProposalId` / `-RunName`) flags — 100% backwards-compatible when omitted. Logs all 26 core + extension checks (`CHK01–CHK26`) and every wall, column, shaft, door, window/Roshan, shutter, stair, elevator, ramp, fixture, ADA circle, parking bay, underground tank, IC, truck turning path, egress path, room, grid, elevation, section, and graph as AutoCAD drafts them.
- **Universal 1080p Editorial Replay Renderer (`extensions/replay/make_arch_film.py`):** Self-contained Python (`Pillow + NumPy + PyMuPDF + FFmpeg`) renderer producing a 6-scene Light Swiss Editorial film directly from `*.events.jsonl`, `plan_spec.json`, `validation_report.json`, and exported vector PDFs — featuring Figma-style specialist cursors, live KPI counters (`ENTITIES`, `MESSAGES`, `CLASHES CAUGHT`, `CLASHES OPEN`), synced opposite-floor inset, real `PROJECT CHAT`, optional side-by-side **Proposal A vs Proposal B** comparison, real AutoCAD deliverables reveal, `--stills` fast visual QA mode, and final Gate 0 scorecard.
- **Dedicated Skill (`skills/event-log-replay/SKILL.md`):** Guides any AI model/harness through privacy sanitization, live event logging, `--stills` QA, and full 1080p encoding.
- **Detached Single-Storey Wing Fix (`CHK15_stack_continuity.ps1`):** Refined vertical stack continuity to allow wet stacks in detached single-storey wings (e.g., rear warehouses or guard rooms outside the upper floor's `allowed_envelope_rects`) to vent cleanly through their own roof while still catching all discontinuous stacks beneath upper floors.
- **Regression Tests (`tests/Run-Tests.ps1`):** Added automated Gate 0 `-EventLogPath` JSONL schema/integrity validation and verified `100% PASS` across the full suite.

---

## [2.0.0] — True Architectural Intelligence, True-Cut Sections, 3D Multi-Plane Facades & Rich Plan Drafting
### Why
Field evaluation of `v1.5.0` against real residential villas and multi-storey apartment buildings showed that while geometric clash checks (`CHK01–CHK22`) prevented wall/column/door collisions, the tool still needed real **architectural design intelligence** (preventing pass-through rooms, windowless bedrooms, blind-wall windows, and outward bathroom swings) and a major leap in **section accuracy, 3D facade realism, and built-in architectural plan detailing**. `v2.0.0` is a ground-up pure-architectural milestone solving all four weaknesses end-to-end.

### 1. Architectural Space-Planning & Design Quality Gate 0 Validators (`CHK23–CHK26`)
- **`CHK23_room_proportions_and_min_dims.ps1`:** Enforces minimum clear widths by room function (Master `>= 3.20m`, Bedroom `>= 2.75m`, Living/Reception/Majlis `>= 3.20m`, Dining `>= 2.80m`, Kitchen `>= 2.00m`, Maid `>= 1.90m`, Bath `>= 1.50m`, WC `>= 1.05m`) and warns on bowling-alley aspect ratios (`> 2.75:1`).
- **`CHK24_daylight_and_blind_walls.ps1`:** Hard-blocks exterior windows placed within `0.35m` of zero-setback neighbor walls (`CHK24_WINDOW_ON_BLIND_BOUNDARY`), hard-blocks residential habitable rooms with zero exterior daylight (`CHK24_HABITABLE_NO_DAYLIGHT`), and warns when Window-to-Floor Ratio `< 8%` (`CHK24_LOW_WFR`).
- **`CHK25_architectural_adjacency_and_circulation.ps1`:** Hard-blocks pass-through ("railroad") layouts where independent rooms can only be reached by walking through a Kitchen, Bedroom, or Bathroom (`CHK25_PASSTHROUGH_VIOLATION`), blocks WCs opening directly into Kitchen/Dining/Reception/Majlis (`CHK25_WC_OPENS_TO_PUBLIC`), and warns when standard interior doors swing outward into corridors (`CHK25_OUTWARD_CORRIDOR_SWING`).
- **`CHK26_opening_quality_and_alignment.ps1`:** Checks vertical facade window rhythm across stacked floors on the same exterior wall plane and flags awkward `0.15–0.80m` horizontal drift (`CHK26_FACADE_WINDOW_DRIFT`).
- **Upgraded `arch-planner` Space-Planning Grammar:** Added Rules 7–10 (3-zone privacy hierarchy, zero pass-through circulation, furniture-aware inward corner doors, mandatory setback daylighting & vertical facade alignment) across both `agents/arch-planner.md` and `adapters/antigravity/agents/arch-planner.md`.

### 2. True-Cut Architectural Sections (`cad_elev_sect.ps1`)
- **True Cut Openings (`2C`):** Subtracts cut doors (lintel above + double-line jamb/leaf below, leaving open portals cleanly open!) and cut windows (solid spandrel below + double low-E glazing panes + cut lintel above) directly intersected by `SectionX`.
- **True Interior Elevations Beyond (`2A`):** Projects interior doors and windows up to `5.20m` behind the cut plane in `A-SECT-BEYD`, with cut-room labels placed cleanly in the upper clear wall band above door lintels.
- **True Stair Section Geometry:** Distinguishes flights running ALONG the section display axis (stepped profile cut + 16cm concrete waist slab + 95cm handrail + mid-landing RC slab) vs PERPENDICULAR (transverse flat landing + horizontal riser elevation beyond — eliminating fake diagonal steps on flat landings).
- **True Structural & Underground Assemblies:** RC drop beams (`45cm`) at cut walls, `8cm` finish screed line, continuous RC tie beams + isolated RC footings with blinding concrete, stepped `-0.05m` outdoor terrace slabs with `1.10m` laminated glass balustrades, `10cm` XPS insulated roof slab + parapet copings, aligned vertical floor-height dimensions, and strict section proximity filtering so front-yard tanks never project inside subterranean basements.

### 3. True 3D Multi-Plane Architectural Elevations (`cad_elev_sect.ps1`)
- **Painter's-Algorithm 3D Depth-Sorted Massing (`Get-FloorElevationPlanes`):** Clusters coplanar wall planes within `0.55m` depth / `0.65m` span (eliminating choppy 20cm window-gap vertical seams), distinguishes foreground vs recessed planes by lineweight hierarchy, renders cantilever soffit cast-shadow hatches under projecting upper bays, identifies true detached Guard Houses by room name (`H=3.10m`), and **occludes background windows & ashlar courses behind closer foreground masses** (zero X-ray bleed-through).
- **Architectural Facade Details:** Recessed stone window surrounds + projecting sills + lintel shadows + double mullions + transoms + 45° glazing sheen + Salmani/villa vertical sun-fins (`Draw-ElevWindow`), stone entrance portals + cantilevered canopies + carved double doors + exterior entry steps + panoramic multi-track sliding terrace doors (`Draw-ElevDoor`), `1.10m` laminated glass terrace balustrades (`Draw-ElevGlassRailing`), window-avoiding wooden louvered terrace pergolas (`Draw-ElevPergola`), shaded residential carports, and flanking scale trees (`Draw-ElevTreeVector`).

### 4. Rich Pure-Architectural Plan Drafting & COM Resilience (`cad_arch_primitives.ps1`, `Render-ArchPlan.ps1`, `cad_helpers.ps1`)
- **Built-In Wet-Zone & Kitchen Assemblies:** Added `Draw-ShowerTray`, `Draw-Bathtub`, `Draw-JacuzziSpa`, `Draw-KitchenCounter` (double stainless sink + 4-burner cooktop), `Draw-LaundryWasher`, `BOT` wall-face support for `Place-VanityWithBasin`, `Draw-SlidingGlassDoorH/V` (multi-track sliding terrace glass doors distinct from commercial driveway gates), and `Draw-EntryStepsH/V` (exterior porch steps outside GF main entry).
- **Cleaner Plan Annotations:** Exterior window tags (`W1..W6`) auto-place outside exterior walls (never cluttering small bathrooms inside), compact door badges scale text proportionally for `< 5m²` wet rooms, compact shaft IDs fit strictly inside `0.50m` shafts, residential villas display `"MAIN STAIR"` + inner stair handrails + subtle compound boundary wall lines.
- **AutoCAD COM Busy Resilience (`cad_helpers.ps1`):** Registered `IOleMessageFilter` (`ArchCadComFilter`) to transparently retry transient Windows `RPC_E_CALL_REJECTED` calls during heavy multi-sheet exports.
- **Tests & Live Verification:** Added 3 `CHK24–CHK25` deliberate fail fixtures (`window_on_blind_boundary`, `bedroom_no_daylight`, `kitchen_passthrough`) + `v2.0.0` unit tests in `tests/Run-Tests.ps1`; visually audited all 24 sheets across Maged Villa (9p), Al-Yasmin Residential B1+GF+3×TYP (9p), and Madinah 24×36 Mixed-Use Regression (6p) with `ERRORS=0 | WARNINGS=0`.

## [1.5.0] — Pure-Architectural Universal Typology Engine (Villas, Multi-Storey, Irregular Plots & Roof/Side-Section Sheets)
### Why
`v1.4.0` achieved full V6 visual parity on mixed-use commercial/warehouse projects, but several presentation details (Al-Madinah facade/zoning text, rectangular-only plots, single Front Elevation / Section A-A, and 1-row `A-000` layout) assumed a 2-storey rectangular commercial plot. `v1.5.0` generalizes the entire pure-architectural drafting engine to handle **any building typology, plot shape, storey count, or regional code** out-of-the-box.

### Pure-Architectural Engine Upgrades
- **100% Typology & Code-Agnostic Profile Engine (`cad_helpers.ps1`, `cad_graphs.ps1`, `cad_elev_sect.ps1`):** Added `Get-SpecProfile` reading `project.typology` (`villa`, `residential`, `clinic`, `office`, `mixed_use`), `project.code_profile`, `project.facade_palette`, 4-sided `project.setbacks`, and multi-street `site.streets[]`. Study Graphs (`A-301`), Elevations (`A-201`/`A-202`), Survey Notes, and BUA Donut charts dynamically adapt to each project (e.g., Residential Villa Social/Private/Service/Core breakdown and SBC 1101 limits — zero hardcoded commercial shop or warehouse text on residential villas).
- **Non-Rectangular / Chamfered Plots & Corner Streets (`cad_helpers.ps1`, `Render-ArchPlan.ps1`, `cad_elev_sect.ps1`):** Added `Get-PolygonArea` (exact Shoelace area for `project.plot_polygon`), legal polygon boundary drafting with angled chamfer dimension callouts, 4-sided setback drawing, multi-street cross-sections for corner plots, and polygon survey vertices in the Elevation/Section Survey Coordinates table.
- **Basements & Multi-Storey `typical_count` Stacking:** Added `is_basement` / `ffl_m < -0.1` and `typical_count` support across `Get-SpecBuiltAreaMetrics`, `Get-SpecOpeningSchedule` (accurate quantity multipliers + custom `spec_desc`), `Draw-SpecElevation` (above-grade expansion of repeated typical floors + terrace railings), and `Draw-SpecSection` (subterranean basement slab/footings + negative datum tags + full stacked tower section). Also added `is_outdoor: true` support so open roof terraces (`Roof 01`/`Roof 02`) are excluded from indoor BUA and section cut slabs.
- **Roof & Drainage Plan (`A-10R`) + Secondary Side Elevation & Cross-Section B-B (`A-202`):** Added `Draw-SpecRoofPlan` (`-IncludeRoofPlan` or `project.include_roof_plan`) with merged roof parapet, lower terrace outline, 1.5% slope arrows, `RD-1..RD-4` roof drains, stair/lift penthouse roof, and concealed HVAC/solar pad. Added `-IncludeSecondaryElevSect` (or `site.section_BB_y` / corner plots) to generate Sheet `A-202` with Side Elevation + Cross-Section B-B and dual `A-A`/`B-B` cut lines on all floor plans.
- **2×2 Master Board Layout (`A-000`) & Global 2D Room Label Collision Solver (`Find-ClearRoomLabelPos`):** Automatically switches `A-000` to a balanced 2-column × 2-row architectural board when `floors >= 3` (maintaining high sheet fill ratio instead of skinny strips), and routes room labels through a 13-candidate global solver avoiding fixtures, MEP shafts, ADA circles, tag bubbles, door swing arcs, egress polylines, and previously placed labels.
- **7 New Pure-Architectural Extension Packs (`extensions/`):**
  - Typologies: `residential-villa-sbc1101.md`, `residential-apartment-building.md`, `medical-clinic-office.md`
  - Regional Codes: `saudi-sbc-riyadh-salmani.md`, `saudi-sbc-jeddah.md`, `uae-dubai-dm.md`, `egypt-building-code.md`

## [1.4.0] — Full V6 Consultancy-Grade Visual Parity Engine (6-Page Executive Package)
### Why
Side-by-side comparison of `v1.3.1` output against our reference V6 consultancy deliverable (`Madinah_Plot676_Proposal_A_CentralCore.pdf`) showed that while `v1.3.1` fixed crashes and framing, half of V6's architectural presentation craft had remained unported inside bespoke project scripts. `v1.4.0` ports 100% of V6's executive visual language into the universal data-driven plugin engine for ANY `plan_spec.json`.

### New V6-Parity Drafting & Presentation Capabilities
- **Full 6-Page Executive Package (`Render-ArchPlan.ps1`):** Automatically composes a Master A1 Overview Board (`A-000` Page 1: GF + FF + V6 Right Engineering Sidebar with Zoning Summary, Opening Schedule, Utilities/MEP Shafts & Consultancy Title Block), followed by Zoomed GF (`A-101` Page 2), Zoomed Upper Floor(s) (`A-102+` Page 3), 3-Zone Elevation/Section/Survey Sidebar (`A-201` Page 4), Color-Filled 4-Panel Study Graphs (`A-301` Page 5), and Full-Page Schedules + 1:10 Construction Details (`A-401` Page 6).
- **V6 Architectural Assemblies (`cad_arch_primitives.ps1`):** Added `Draw-SpecStair` (3D-consistent closed-spine fire stair: solid lower treads -> 45° double cut line -> dashed gray upper/return treads + `UP`/`DN` split), `Draw-SpecElevator` (telescopic double-panel sliding doors + cab + counterweight), `Draw-SpecRamp` (`bot_landing`/`top_landing` + dual handrails + elevation labels), and `Draw-SlidingGateH`/`Draw-SlidingGateV`.
- **Site & Plan Polish (`Render-ArchPlan.ps1`):** Multi-lane commercial street cross-section & benchmark/FDC note, rotated neighbor plot boundary labels, FF `"1.25m MAX LEGAL FRONT PROJECTION"` & X-crossed `"OPEN TO SKY (DRIVEWAY BELOW)"` box, green internal room clear dimensions (`A-ANNO-IDIM`), full 4-sided grid bubbles & continuous bay chains, color-coded underground tanks with manholes & chamber dividers, Design Truck body silhouette + 3-Point K-Turn directional arrowheads, and rolling shutter dimension callouts.
- **V6 Elevation, Section & Survey Sidebar (`cad_elev_sect.ps1`):** Chamfered Al-Madinah heritage Office HQ arch portal, decorative parapet crown frieze cutouts, ADA ramp elevation, top Roshan callout leader, Autodesk DesignCenter Palm Tree & Sedan Side Elevation in Section A-A, dashed drop ceilings, concealed roof HVAC unit, steel warehouse roof truss web struts + PIR roof note, green vertical clear-height dimensions, perimeter yard wall beyond, and `Draw-SpecElevSectSidebar` (giant True North Compass + Survey Coordinates Table + Urban Identity Notes + Title Block).
- **V6 4-Panel Color-Filled Study Graphs (`cad_graphs.ps1`):** Solid color-filled 2-tier zoning cards + MEP/Rear links, vertical `0%–100%` benchmark gridlines with 5 compliance bars (honest `PASS`/`CHECK` limit labels), 4-slice BUA Donut chart (`Warehouse / Upper HQ / Commercial Shops / Core`), and Al-Madinah Facade Color Ratio bar + 3-bar Parking & Truck Capacity Study.
- **Hardening & Small-Plot Reliability:** Full PowerShell 5.1 `Set-StrictMode -Version Latest` compatibility across all rendering & export scripts (no single-item `if { @(...) }` unwraps, supports `corridors[].rects[]`, eliminates mid-render AutoCAD DWG switching, dynamic plan header sizing for compact plots, and `OutputPdfPath` alias on `Export-SheetPackage.ps1`).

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
