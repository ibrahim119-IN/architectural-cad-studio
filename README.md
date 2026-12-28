<p align="center">
  <img src="assets/logo.svg" alt="Architectural CAD Studio Logo" width="120" height="120" />
</p>

<h1 align="center">Architectural CAD Studio (<code>arch-cad-studio</code>)</h1>

<p align="center">
  <strong>Open-Source, Extensible, Cross-AI Multi-Agent Architectural Engineering &amp; Zero-Clash CAD Workflow</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL%20v3-blue.svg" alt="License: AGPL v3" /></a>
  <img src="https://img.shields.io/badge/Works%20with-Any%20AI%20model%20%7C%20Any%20agent%20harness-0ea5e9" alt="Works with any AI model and any agent harness" />
  <img src="https://img.shields.io/badge/Gate%200-27%20Invariants%20(CHK01--CHK27)-10b981" alt="Gate 0 Architectural & Clash Validator" />
  <img src="https://img.shields.io/badge/Languages-English%20%7C%20العربية%20%7C%20Bilingual-f59e0b" alt="English, Arabic and Bilingual CAD Support" />
  <img src="https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B%20(Win%20%2F%20macOS%20%2F%20Linux)-5391FE" alt="PowerShell 5.1 and 7+" />
</p>

<p align="center">
  <strong>🌐 Documentation:</strong> English (this page) &nbsp;|&nbsp; <a href="README.ar.md"><strong>الدليل الكامل بالعربية (README.ar.md)</strong></a>
</p>

---

## Mission & Anti-Exploitation Guarantee (GNU AGPLv3)

**Built for architects and engineers everywhere — free from corporate lock-in and proprietary exploitation.**

This plugin is licensed under the **[GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE)**:
- **100% Free for Engineers, Students & Engineering Offices:** Use it freely to design, validate, and draft real architectural projects. **Your architectural drawings (`.dwg`), schedules, and client PDFs belong 100% to you.**
- **Protected Against Corporate Exploitation & Closed SaaS:** No corporation or software vendor can take this workflow, modify it, or wrap it into a proprietary paid product or cloud SaaS platform without legally releasing **all modified source code back to the engineering community under AGPLv3**.

> **بالعربية:** هذا المشروع مفتوح المصدر لكل المهندسين والمكاتب الهندسية والطلاب مجانًا تحت رخصة **GNU AGPLv3**. مخططاتك ومشاريعك التي تصممها به ملك لك 100%، وفي نفس الوقت تمنع الرخصة قانونيًا أي شركة من احتكاره أو إغلاق تعديلاته أو تحويله لمنصة مدفوعة مغلقة دون إتاحة كامل كودها مفتوحًا للجميع.

---

## Why This Exists

Standard AI coding/design prompts fail on real architectural CAD drawings: walls don't merge, columns intrude into toilets or door swings, stairs reverse direction between floors, MEP shafts float inside rooms, fire doors hit inspection chambers, and internal draft tags leak onto client PDFs.

**Architectural CAD Studio** solves this with a deterministic, field-tested **7-Stage Multi-Agent Engineering Pipeline**:
1. **4 Parallel Specialist Subagents** (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) with a strict conflict precedence hierarchy.
2. **Single-Source-of-Truth `plan_spec.json`** read identically by both the validator and the CAD generator.
3. **Blocking Mathematical Gate 0 (`Validate-ArchPlan.ps1`)** enforcing **14 core geometric invariants (`CHK01–CHK14`)** + automatic runtime discovery of **13 extension validators (`CHK15–CHK27` in `extensions/validators/`)** covering vertical stack continuity, fire enclosures, ADA door zones/grab bars, stair landing clearances, truck/sewer networks, unique schedule tags, tag bubble overlaps, sheet fill/overflow QA, **minimum clear room proportions (`CHK23`), daylighting & zero blind-boundary windows (`CHK24`), zero pass-through circulation & wet-zone privacy (`CHK25`), vertical facade window alignment (`CHK26`), and architect-defined custom `design-rules.md` enforcement (`CHK27`)**.
4. **Full Arabic & Bilingual RTL CAD Support (`v2.2.0`, `extensions/i18n/`):** Switch between `"en"`, `"ar"`, and `"bilingual"` via `project.language` or `-Language`. Translates 70+ architectural room labels, schedules (`A-401`), sheet titles, and title blocks into native connected RTL TrueType `MText` (`ARCH_AR` / `ARCH_AR_BOLD`) inside AutoCAD and vector PDFs, alongside full Arabic documentation ([`README.ar.md`](README.ar.md)).
5. **Custom Architect `design-rules.md` Layer (`v2.2.0`):** Drop your office's spatial standards into studio-wide [`extensions/design-rules.md`](extensions/design-rules.md) or project-local `<project>/design-rules.md` (with bilingual presets in `extensions/design-rules.template.md`). All 4 agents obey it under strict hierarchy (`Legal Deed & Life Safety Code > Project design-rules.md > Studio design-rules.md > Defaults`), while `CHK27_custom_design_rules.ps1` deterministically hard-blocks violations at Gate 0!
6. **Manual Schematic Plan & Hand-Sketch Intake (`v2.2.0`, Stage 1.5):** Start from your own architectural concept instead of a blank prompt! Upload a **hand-drawn sketch (`PNG`/`JPG`/`PDF`)** (Path A -> extracted & confirmed in `schematic_intent.json`) OR import a **rough ASCII `.dxf` schematic** with zero-dependency [`Import-SchematicDxf.ps1`](skills/arch-cad-workflow/scripts/Import-SchematicDxf.ps1) (Path B -> `schematic_intent.json` + `plan_spec.draft.json`). Confirmed `locked_zones` are respected by every specialist unless a legal setback or life-safety rule requires an override.
7. **Universal Pure-Architectural AutoCAD COM Drafting & Multi-Sheet Package Engine (`Render-ArchPlan.ps1` + `Export-SheetPackage.ps1`)** — produces a full consultancy deliverable for **any building typology** (Residential Villas, Multi-Storey Apartment Buildings with Basements & `typical_count`, Medical Clinics, Corporate Offices, and Mixed-Use Commercial/Warehouse) on rectangular, corner, or chamfered plots (`plot_polygon`): Master A1 Overview Board (`A-000`, auto 2×2 grid for 3+ storeys), zoomed floor plans (`A-101..N`) with exact 2D wall merger (`Emit-MergedWalls`), built-in architectural wet/kitchen assemblies (showers, tubs, Jacuzzi spas, galley kitchen counters with sinks & cooktops, washers, multi-track sliding terrace doors, exterior entry steps), outside-wall window tags, global 2D collision-free room labels, 3D-consistent stairs, telescopic elevator, ADA ramps, underground tanks, and truck paths; Roof & Drainage Plan (`A-10R`); **3D multi-plane depth-sorted Elevations** with foreground occlusion, cantilever soffit shadows, stone surrounds, glazing sheen, sun-fins, glass terrace balustrades, and pergolas + **True-Cut Sections `A-A` / `B-B`** with cut openings, interior elevations beyond, drop beams, footings, and accurate profile vs. transverse stair geometry (`A-201` / `A-202`); typology-aware 4-panel Design Study Graphs (`A-301`); and Schedules + 1:10 Construction Details (`A-401`), all with `IsQuiescent` protection, COM busy-retry (`IOleMessageFilter`), and auto Portrait/Landscape `Plot-WindowPdf` framing.
8. **100% Overlapping 1:20 Visual Tile QA + Client-Clean Sanitization Gate** & lossless vector PDF packaging.
9. **Live Data-Driven Event Log & 1080p Video Replay (`v2.1.0`, `extensions/replay/`):** Pass `-EventLogPath` to `Validate-ArchPlan.ps1` / `Render-ArchPlan.ps1` to stream every Gate 0 check, clash caught, fix, and AutoCAD entity to a `build-events/1` JSONL log — then turn it into an editorial `1920×1080 @ 30fps` multi-agent showcase film (`make_arch_film.py`) with Figma-style cursors, live counters, `PROJECT CHAT`, dual-proposal comparison, and final scorecard.
10. **Live Self-Evolution Protocol (`evolve-cad-plugin`)** allowing any AI or engineer to extend codes, typologies, CAD primitives, and clash validators during live work without breaking core scripts.

---

## Repository Structure

```text
architectural-cad-studio/
├── LICENSE                            # GNU Affero General Public License v3.0 (AGPL-3.0)
├── README.md                          # English overview & quick start
├── README.ar.md                       # Complete Arabic documentation (الدليل الكامل بالعربية)
├── CONTRIBUTING.md                    # Open-source contribution & PR checklist
├── CHANGELOG.md                       # Living SemVer evolution history
├── plugin.json                        # Native Antigravity plugin manifest
├── .claude-plugin/plugin.json         # Claude Code plugin manifest
├── gemini-extension.json              # Gemini CLI extension manifest
├── .cursor/rules/arch-cad-studio.mdc  # Cursor IDE rule adapter
├── AGENTS.md                          # Universal Codex / repo agent instructions
├── rules/AGENTS.md                    # Antigravity always-on orchestration & safety rules
├── assets/logo.svg                    # Vector plugin emblem
├── examples/                          # Working plan_spec.json examples (pass + deliberate clashes)
├── tests/Run-Tests.ps1                # One-command regression suite (PowerShell 5.1 and 7+)
├── agents/                            # 4 portable specialist definitions (name + description + prompt)
│   ├── arch-planner.md
│   ├── sbc-code-auditor.md
│   ├── wetzone-circulation-specialist.md
│   └── clash-qa-auditor.md
├── skills/
│   ├── arch-cad-workflow/             # Core 7-stage pipeline, references/ & scripts/
│   ├── client-clean-delivery/         # 1:20 visual tile QA, sanitization & vector PDFs
│   ├── event-log-replay/              # Live build-events/1 logging & 1080p multi-agent replay films
│   └── evolve-cad-plugin/             # Live AI self-evolution & safe extension protocol
├── extensions/                        # Modular Drop-In Extension Registry
│   ├── codes/                         # Regional building codes (Madinah, Riyadh Salmani, Jeddah, Dubai DM, Egypt)
│   ├── templates/                     # Building typologies (Villa, Apartment Building, Clinic/Office, Mixed-Use)
│   ├── blocks/                        # Auto-loaded PowerShell AutoCAD primitive packs
│   ├── validators/                    # Auto-discovered Gate 0 clash hooks (CHK15–CHK27+)
│   ├── i18n/                          # Arabic & bilingual CAD localization dictionary (ar.json)
│   ├── schematic-intake/              # Stage 1.5 hand-sketch & DXF schematic intent schema
│   ├── design-rules.md                # Custom studio-wide architect design rules (+ template)
│   └── replay/                        # Event log emitter (event_log.ps1) + 1080p video engine (make_arch_film.py)
└── adapters/                          # Platform adapters (claude-code, gemini-cli, cursor, antigravity, universal)
```

---

## Quick Start — Any AI Model, Any Agent Harness

The plugin is plain Markdown instructions + PowerShell/Node scripts. Nothing in it depends on a specific AI product: every step that needs a capability (subagents, running commands, viewing images, web search, AutoCAD) says what to do when the platform does not have it — including asking you to run a command and paste the output. The workflow never treats a check as passed unless the output was actually seen.

```bash
git clone https://github.com/ibrahim119-IN/architectural-cad-studio.git
```

### Any model or harness (chat apps, coding agents, multi-agent frameworks)
Give the model [`adapters/universal/PORTABLE_BOOTSTRAP.md`](adapters/universal/PORTABLE_BOOTSTRAP.md) and the path of the cloned folder (or attach the files). That is all it needs.

### Platforms that load plugins, extensions or rules automatically
| Platform type | What it reads |
| :--- | :--- |
| Plugin-based agents with `.claude-plugin/` support | `.claude-plugin/plugin.json` → `skills/` + `agents/` |
| Gemini CLI extensions | `gemini-extension.json` → `rules/AGENTS.md` (`gemini extensions link ./architectural-cad-studio`) |
| Cursor | `.cursor/rules/arch-cad-studio.mdc` (open the repository, or copy the file into your project) |
| Repository-reading agents (e.g. Codex) | `AGENTS.md` at the repository root |
| Google Antigravity | Export a bundle with Antigravity's agent tool lists, straight into the plugins folder: |

```powershell
./skills/arch-cad-workflow/scripts/Export-PortableBundle.ps1 -Target antigravity -TargetDir "$env:USERPROFILE\.gemini\config\plugins\arch-cad-studio"
```

### Try Gate 0 in 10 seconds
```powershell
# Windows (built-in PowerShell 5.1)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1 -SpecPath examples/plan_spec.example.json
# Any OS with PowerShell 7+
pwsh -NoProfile -File skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1 -SpecPath examples/column_in_door_swing.fail.json
```
Exit code `0` = PASS, `1` = FAIL. The full `plan_spec.json` field reference is in [`skills/arch-cad-workflow/references/plan-spec-schema.md`](skills/arch-cad-workflow/references/plan-spec-schema.md).

---

## Extending & Evolving the Plugin Live

Any engineer or AI agent can expand `arch-cad-studio` cleanly without touching core scripts — see [`skills/evolve-cad-plugin/SKILL.md`](skills/evolve-cad-plugin/SKILL.md) and [`CONTRIBUTING.md`](CONTRIBUTING.md):

| Extension Type | Drop-In Folder | Auto-Loaded? |
| :--- | :--- | :--- |
| New regional/municipal building code | `extensions/codes/<country>-<city>.md` | Loaded in Stage 1 & by `sbc-code-auditor` |
| New building typology blueprint | `extensions/templates/<typology>.md` | Loaded in Stage 1 & by `arch-planner` |
| New AutoCAD COM primitive pack | `extensions/blocks/<pack>.ps1` | Auto-loaded via `Get-ArchBlockExtensionPaths` |
| New Gate 0 clash check (`CHK15+`) | `extensions/validators/CHK<NN>_<slug>.ps1` | **Auto-executed by `Validate-ArchPlan.ps1`** |
| Custom architect/office design rules | `extensions/design-rules.md` or `<project>/design-rules.md` | **Read by all 4 agents + auto-enforced by `CHK27`** |
| Arabic / Bilingual CAD language pack | `extensions/i18n/ar.json` | **Auto-loaded via `-Language ar\|bilingual` or `project.language`** |
| Manual sketch / `.dxf` schematic intake | `extensions/schematic-intake/` + `Import-SchematicDxf.ps1` | Stage 1.5 before specialist planning |
| Live Event Log & 1080p Video Replay | `extensions/replay/` (`event_log.ps1`, `make_arch_film.py`) | Opt-in via `-EventLogPath` on `Validate-ArchPlan.ps1` / `Render-ArchPlan.ps1` |

---

## Requirements
- **Mathematical Gate 0 (`Validate-ArchPlan.ps1`):** Windows PowerShell 5.1 (built into Windows) or PowerShell 7+ on Windows, macOS or Linux. Zero external dependencies.
- **AutoCAD COM Drafting Scripts (`cad_*.ps1`):** Windows + Autodesk AutoCAD (tested on AutoCAD 2027).
- **Lossless Multi-Page Vector PDF Merger (`merge_pdfs.mjs`):** Node.js + `pdf-lib` (`npm install pdf-lib`).
- **Automated 1080p Event-Log Video Renderer (`extensions/replay/make_arch_film.py`, optional):** Python 3.10+ (`pip install pillow numpy matplotlib pymupdf`) + `ffmpeg`.
- **No AutoCAD?** The workflow stops after Gate 0 and hands you a validated `plan_spec.json` + report to draft in any CAD tool.

## Security
`extensions/validators/*.ps1` and `extensions/blocks/*.ps1` run automatically. Only install the plugin from a source you trust, and review any `.ps1` you add or receive in a pull request (see [`CONTRIBUTING.md`](CONTRIBUTING.md#security-review-for-code-contributions-maintainers)). The self-evolution skill only changes plugin files after you approve the exact change.

---

## Contributing

Contributions from architects, civil/MEP engineers, and AI builders are warmly welcome! Read [`CONTRIBUTING.md`](CONTRIBUTING.md), run `tests/Run-Tests.ps1`, and submit a Pull Request to share your regional building codes, typology playbooks, CAD block packs, or `CHK15+` validators with engineers worldwide.
