---
name: client-clean-delivery
description: >-
  Visual 1:20 overlapping tile QA, client-clean version-tag sanitization, and
  lossless multi-page vector PDF packaging for Architectural CAD Studio
  deliverables. Invoke during Stages 6 and 7 before handing any DWG or PDF
  package to a client or permit office.
---

# Client-Clean QA & Standalone Vector PDF Delivery (`client-clean-delivery`)

Never hand a client a half-checked sheet or an engineering file stamped with internal iteration labels (`V6`, `draft`, `Validate-ArchPlan`, `14-Invariant`). Run these three mandatory gates before final sign-off.

---

## Gate 1 — 100% Overlapping 1:20–1:30 Visual Tile Inspection
Whole-sheet A1 previews hide 5 cm overlaps, backward faucets, misoriented stair arrows, and bad lineweights.

1. **Export High-Res Overlapping Zoom Tiles** covering 100% of every floor (`GF`, `FF`, `Roof`) with at least `1.0 m` overlap between adjacent tiles, PLUS full sheet PDFs for:
   - Sheet 00: Cover / Full Overview Sheet
   - Sheet 01: Ground Floor & Site Plan
   - Sheet 02: First Floor Plan
   - Sheet 03: Synchronized Main Elevation + True-Cut Section A-A + True North & Survey Table
   - Sheet 04: 4 Architectural Design Study Graphs (Bubble Diagram, Area/Coverage Donut, Egress/Truck Flow, Massing/Identity)
   - Sheet 05: Door/Window Schedule + Coordinated Site Utilities & Stacked MEP Shafts Schedule
2. **Inspect EVERY Tile & Final Page Visually** — open each image/PDF page with your platform's file or image viewer. If your platform cannot view images, ask the user to check each item below (or share screenshots) and report visual QA as NOT DONE until they confirm:
   - [ ] **Walls:** Seamless merged outlines (zero hairline cracks at L/T/X corners; columns flush inside walls).
   - [ ] **Doors:** 5 cm jambs, 4.5 cm leaf, crisp 90° arc; ADA WC door swings **OUTWARD**; zero swing-vs-wall, swing-vs-door, or swing-vs-fixture collisions; tags legible and centered clear of text.
   - [ ] **Wet Zones:** Vanity faucets on the wall edge pointing **INTO** the basin; `Ø1.50 m` ADA circle clear; zero floating shafts or unexplained empty voids behind vanities.
   - [ ] **Stairs & Elevator:** Solid `15–20 cm` central fire spine wall (no open stairwell); 3D-consistent `UP`/`DN` arrows + 45° break lines matching GF ascent and FF descent; clear `>= 1.50 × 1.50 m` elevator lobby.
   - [ ] **Site Utilities & Trucks:** Potable vs. Septic separation `>= 10.0 m`; every `IC` 100% clear of outward doors & wheel stops; main rolling shutter dead-center on truck driveway axis with K-turn envelope shown.
   - [ ] **Elevation & Section A-A:** True cut synced to the exact `A-A` line on both plans; zero thick-stroke polyline blobs on hairline/dashed elements (`Add-Rect` called with `0 0.6`).
   - [ ] **Typography & Dimensions:** Zero colliding labels, clipped strings, or overlapping dimension chains.
3. **Delete Temporary Tile PDFs** after all defects are fixed and re-verified.

---

## Gate 2 — Client-Clean Sanitization Scan (ZERO Internal Jargon)
Clients and permit offices should receive polished architectural proposals — never internal iteration artifacts.

Run a strict case-insensitive scan across ALL final `.ps1` generator scripts, `merge_pdfs.mjs`, exported filenames, and PDF streams for forbidden strings:
- Forbidden patterns: `\bV[1-9]\b`, `ZERO-CLASH`, `Validate-ArchPlan`, `14-Invariant`, `Clash Engine`, `FINAL_DRAFT`, `TEST_`, `AUTO-DRAFT`, `SUBAGENT`.
- Replace with clean client-facing nomenclature:
  - Example: `PROPOSAL A — CENTRAL CORE (UNSPRINKLERED)` / `PROPOSAL B — SIDE CORE (NFPA 13)`
  - Example filenames: `<Project>_Proposal_A_CentralCore.pdf`, `<Project>_Proposal_A_Plans.dwg`, `<Project>_Proposal_A_Elev_Sect.dwg`

Quick PowerShell verification check on the output folder:
```powershell
$forbidden = '(\bV[1-9]\b|ZERO-CLASH|Validate-ArchPlan|14-Invariant|Clash Engine)'
Get-ChildItem "<output_dir>" -Include "*.ps1","*.mjs" -Recurse |
  Select-String -Pattern $forbidden
```
And verify final PDF filenames & PDF metadata (Title, Author, Subject, Creator) contain ZERO forbidden patterns!

---

## Gate 3 — Lossless Multi-Page Vector PDF Packaging
1. Export each sheet from AutoCAD using `DWG To PDF.pc3` with vector lineweights preserved (NEVER rasterize to low-DPI JPGs!).
2. Merge per-proposal sheets losslessly using the bundled script:
   ```powershell
   node "<plugin_root>/skills/arch-cad-workflow/scripts/merge_pdfs.mjs" `
     "<output_dir>\<Project>_Proposal_A.pdf" `
     "<sheet00.pdf>" "<sheet01.pdf>" "<sheet02.pdf>" "<sheet03.pdf>" "<sheet04.pdf>" "<sheet05.pdf>"
   ```
3. Open every page of the merged PDF (or have the user do it, as in Gate 1) to verify page order, crisp vector zoom, margins, title block cleanliness, and zero leftover version labels.
4. List the full path of every final PDF and DWG in the closing summary (as clickable links if your interface supports them).
