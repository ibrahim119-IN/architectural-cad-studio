---
name: event-log-replay
description: >-
  Records live data-driven architectural build events (build-events/1 JSONL)
  during Gate 0 mathematical validation and AutoCAD COM drafting, and renders
  editorial 1920x1080 multi-agent replay showcase films with Figma-style agent
  cursors, live KPI counters, project chat, dual-proposal comparison, and Gate 0
  scorecards. Use whenever the user asks to record, replay, or generate a video
  of an architectural CAD workflow or live design session.
---

# Data-Driven Event-Log Replay & Video Showcase (`event-log-replay`)

Every frame, element trace, chat message, and counter in the generated film MUST come **strictly from real logged events (`*.events.jsonl`) and real validation reports (`validation_report.json`)** — NEVER fake numbers or disconnected animations.

---

## Privacy & Disk Safety Rules (Mandatory Before Recording)
1. **Sanitize Client Info First:** If the video is meant for public sharing (GitHub, LinkedIn, YouTube, portfolio), NEVER record real client names, deed numbers, Balady survey IDs, local office names, or exact parcel GPS coordinates into the event log or exported PDFs.
2. **Check Disk Space:** 1080p rendering pipes raw RGB frames to `FFmpeg` (compact MP4 output, typically 10–40 MB), but always check free disk space and write output videos to a drive with generous free space (`>= 1 GB`).

---

## Step-by-Step Pipeline

### Step 1 — Emit Live `*.events.jsonl` During Gate 0 & AutoCAD Drafting
1. Pass `-EventLogPath "<dir>\run.events.jsonl"` (plus optional `-ProposalId "A"`) to `skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1`.
2. In your AutoCAD drafting script (after loading `cad_helpers.ps1`), dot-source `extensions/replay/event_log.ps1` (or call `Get-ArchEventLogPath`) and record each drafting phase cleanly:
   - `Start-ArchEventLog -Path $evPath -Run $runName -Proposal "A" -SpecPath $specPath -TargetDwg $dwgPath -Append`
   - `Enter-ArchPhase "GF Structural Grid & Columns" -Actor "PLANNER" -Level "GF"`
   - `Log-ArchEntity -Kind "column" -Actor "PLANNER" -Level "GF" -Id $c.id -Geom (New-ArchGeomRect ...) -ComObj $acadObj`
   - `Log-ArchMessage -From "SBC-CODE" -To "ALL" -Text "Dead-end corridor 5.95m <= 6.00m (unsprinklered OK)"`
   - `Exit-ArchPhase`
   - `Close-ArchEventLog -SavedDwg $dwgPath -Status "PASS"`

### Step 2 — Fast Visual QA via `--stills` (Always Inspect Before Full Render!)
Before spending time encoding every frame, render 1 still per scene and visually inspect every PNG with your image viewer:
```powershell
python "<plugin_dir>\extensions\replay\make_arch_film.py" `
  --events-a "<dir>\run_optA.events.jsonl" `
  --spec-a "<dir>\plan_spec_optA.json" `
  --report-a "<dir>\validation_optA.json" `
  --out "<dir>\video\showcase_1080p.mp4" `
  --stills "1:2.5,2:3.0,3:10.0,3:28.0,4:4.0,5:5.0,6:6.0"
```
Fix any text clipping, overlap, margin, or color contrast issues caught in the stills!

### Step 3 — Render Full `1920×1080 @ 30fps` Film & Spot-Check Output
Run `make_arch_film.py` without `--stills` (passing optional `--events-b / --spec-b / --report-b` for dual-proposal comparison and `--pdf-a / --pdf-b` to showcase real AutoCAD exported Elevations, Section A-A, and Design Study Graphs).
Inspect the final `.mp4` frames with your video/image viewer to verify crisp typography, smooth agent cursors, accurate counters, and zero privacy leaks!
