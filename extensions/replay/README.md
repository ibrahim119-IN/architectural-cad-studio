# Data-Driven Event Log & Automated Replay Film Engine (`extensions/replay/`)

This official `arch-cad-studio` extension turns any live **Gate 0 + AutoCAD COM** architectural build into a clean, editorial **`1920×1080 @ 30fps`** multi-agent replay film — driven 100% by real logged geometry, real Gate 0 check results, and real AutoCAD entity handles (zero faked animations).

---

## Architecture (Two Clean, Decoupled Layers)

### 1. Live Event Logger (`event_log.ps1`, schema: `build-events/1`)
Pure Windows PowerShell 5.1, zero external dependencies, crash-safe (never aborts a CAD build):
- **Gate 0 Hook:** Pass `-EventLogPath "<run.events.jsonl>"` to `Validate-ArchPlan.ps1` to log every invariant (`CHK01`–`CHK14` + active `CHK15+` extensions), clash caught, and validation timing.
- **AutoCAD COM Hook:** Source `event_log.ps1` (auto-exposed by `cad_helpers.ps1`) and call `Start-ArchEventLog`, `Enter-ArchPhase`, `Log-ArchEntity` (recording real AutoCAD `.Handle` + exact world `geom`), `Log-ArchMessage`, `Exit-ArchPhase`, and `Close-ArchEventLog`.

### 2. Universal Replay Film Renderer (`make_arch_film.py`)
Pure Python (`Pillow + NumPy + Matplotlib + PyMuPDF`) + `FFmpeg`:
- Reads your live `*.events.jsonl`, `plan_spec.json`, `validation_report.json` (and optional second proposal `--events-b` / `--spec-b` / `--report-b` + real AutoCAD exported PDF/PNG sheets `--sheets-a` / `--sheets-b`).
- Renders a 6-scene Light Swiss Editorial 1080p film:
  1. **Title Card** with animated architectural site/building wireframe trace.
  2. **Program & Code Brief Cards** derived strictly from `plan_spec.json`.
  3. **Live Multi-Agent Canvas:** Color-coded specialist cursors (`PLANNER`, `SBC-CODE`, `WET-MEP`, `CLASH-QA`, `AUTOCAD`) drawing Ground Floor & First Floor element-by-element from `*.events.jsonl`, with live counters (`ENTITIES`, `MESSAGES`, `GATE 0 CHECKS`, `CLASHES OPEN`), sparkline, and real `PROJECT CHAT` feed.
  4. **Dual-Proposal Side-by-Side Comparison** (automatically enabled when Proposal A & B are both supplied!).
  5. **Real AutoCAD Deliverables Showcase** (Elevation, True-Cut Section A-A, and 4 Design Study Graphs rendered straight from AutoCAD exported PDFs/PNGs).
  6. **Gate 0 & QA Scorecard** computed strictly from `validation_report.json` and `*.events.jsonl`.

---

## Quick Usage

```powershell
# 1. Run Gate 0 with live event logging
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File ".\skills\arch-cad-workflow\scripts\Validate-ArchPlan.ps1" `
  -SpecPath ".\plan_spec_optA.json" `
  -ReportPath ".\validation_optA.json" `
  -EventLogPath ".\run_optA.events.jsonl" `
  -ProposalId "A"

# 2. Preview key still frames first (fast 3-second QA check!)
python ".\extensions\replay\make_arch_film.py" `
  --events-a ".\run_optA.events.jsonl" --spec-a ".\plan_spec_optA.json" --report-a ".\validation_optA.json" `
  --events-b ".\run_optB.events.jsonl" --spec-b ".\plan_spec_optB.json" --report-b ".\validation_optB.json" `
  --out ".\video\arch_replay_1080p.mp4" `
  --stills "1:2.5,2:3.0,3:15.0,4:4.0,5:5.0,6:6.0"

# 3. Render full 1920x1080 @ 30fps MP4
python ".\extensions\replay\make_arch_film.py" `
  --events-a ".\run_optA.events.jsonl" --spec-a ".\plan_spec_optA.json" --report-a ".\validation_optA.json" `
  --events-b ".\run_optB.events.jsonl" --spec-b ".\plan_spec_optB.json" --report-b ".\validation_optB.json" `
  --pdf-a ".\Proposal_A.pdf" --pdf-b ".\Proposal_B.pdf" `
  --out ".\video\arch_replay_1080p.mp4"
```

## Dependencies
- **Event Logger:** Windows PowerShell 5.1 (zero dependencies).
- **Video Renderer:** Python 3.10+ (`pip install pillow numpy matplotlib pymupdf`) + `ffmpeg` (auto-detected from `PATH`, `FFMPEG_EXE`, or Windows WinGet packages).
