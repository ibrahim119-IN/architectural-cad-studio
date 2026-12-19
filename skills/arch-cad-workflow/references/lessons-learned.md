# Battle-Tested Engineering Post-Mortem & Troubleshooting Playbook (21 Real Bugs Solved)

Every single pitfall below was hit during real AutoCAD 2027 commercial/mixed-use project delivery and solved deterministically. Review this list BEFORE starting any new project so you never repeat a single mistake.

---

## PART 1: Architectural, Code & Coordination Pitfalls (12 Real Defects Solved)

### 1. Unmerged Wall Seams at L-Corners & T-Junctions
- **Symptom:** Drawing separate wall rectangles leaves ugly crisscrossing internal strokes at every corner and T-junction.
- **Root Cause:** Emitting raw wall boxes directly to AutoCAD instead of computing a geometric 2D union.
- **Verified Fix:** Collect all wall rectangles in `New-WallCollector` / `Add-WallSeg`, then emit via **`Emit-MergedWalls`** (`scripts/cad_walls_blocks.ps1`), which performs coordinate compression, horizontal merged solid fills (`A-WALL-PATT`), and directed half-edge boundary tracing into crisp closed polylines (`A-WALL`) with zero internal seams.

### 2. Primitive Bathroom Fixtures & Chopped/Misaligned Doors
- **Symptom:** Generic circles/ovals for toilets/basins, faucets floating away from walls, doors missing jambs or frames looking severed.
- **Verified Fix:** Import authentic **Autodesk DesignCenter CAD blocks** (`Toilet - top`, `Sink - Oval top`, `Faucet - Bathroom top`, `Sink-single - 30 in top`, `Tree - palm elevation`, `Car - sedan  side`), normalize all sub-entity layers/colors to `0` / `ByBlock`, place faucets strictly on the wall edge pointing INTO the basin, and draw true architectural door assemblies (`5 cm` solid jambs + `4.5 cm` leaf + true 90° swing arc + threshold).

### 3. Walls Bisecting Doors & Columns Intruding into Openings/Cores/Fixtures
- **Symptom:** Ad-hoc manual coordinate edits caused a partition wall to run into the middle of a bathroom door, and columns to protrude into windows, vanities, and the elevator shaft.
- **Verified Fix:** Enforce **Single-Source-of-Truth `plan_spec.json`** + **Blocking Gate 0 (`scripts/Validate-ArchPlan.ps1`)** running **14 mathematical clash invariants** (`CHK01`–`CHK14`). NEVER allow CAD scripts to draw coordinates not validated by Gate 0 (`PASS | ERRORS=0`). Use flush `0.20 × 0.60 m` columns inside `20 cm` demising walls so structural columns never protrude into adjacent rooms or corridors.

### 4. Reversed Staircase Ascent Direction & Unsafe Open Stairwell (`فانوس السلم`)
- **Symptom:** GF and FF `UP`/`DN` arrows conflicted in 3D, landing label overlapped turning arrow, and a `0.80 m` wide open center stairwell violated Civil Defense closed fire-stair practice.
- **Verified Fix:**
  - Standardize 3D-consistent counter-clockwise flight arrows: **GF** starts `UP (24R)` on Right flight (`+Y`) up to crisp **45° double architectural break/cut lines** with Left flight dashed `ABOVE`; **FF** has `DN` on Left flight directly facing `FD2` descending to GF exterior exit `FE3`, and `UP` on Right flight to roof.
  - Replace the open central well with a **solid `15–20 cm` central fire spine wall** (merged seamlessly by `Emit-MergedWalls`).
  - Place horizontal turning arrow at `$my - 0.18` and mid-landing text cleanly above at `$my + 0.28`.

### 5. Floating MEP Shaft Boxes & Unexplained Empty Voids Behind Vanities
- **Symptom:** A shaft dropped in the middle of a retail shop, and rectangular voids sat unlabeled behind shop WC vanities.
- **Verified Fix:** Cluster wet rooms `back-to-back` across demising walls so ALL shafts (`0.000 m` GF↔FF stacked) hide cleanly inside wet-room corners, and extend every vanity flush against the structural wall with zero empty mystery boxes.

### 6. Missing/Uncoordinated Underground Utilities & `IC1` Inside Door Swing
- **Symptom:** Only the fire tank was drawn (missing Potable Water Tank & Septic Tank / Bayara), and Inspection Chamber `IC1` initially landed directly inside the outward swing of Fire Pump door `FD1`, while `IC2–IC4` labels touched wheel stops and Grid 4.
- **Verified Fix:**
  - Always coordinate ALL 3 buried tanks: **Potable Water Tank (`25 m³`)**, **Septic Tank / Bayara (`20 m³`)** separated by **`>= 10.0 m`** clear (`SBC 701`), and **Traffic-Rated U.G. Fire Water Tank (`45 m³`, NFPA 22)**.
  - Route gravity sewer (`160 mm uPVC`) through `IC1–IC4` positioned mathematically clear of ALL outward door swings, parking wheel stops, driveway centerlines, and grid lines.

### 7. Impossible Truck Maneuvering & Offset Warehouse Rolling Shutter
- **Symptom:** 5 rear staff bays filled the yard leaving no room for a truck to turn around, and the main warehouse shutter was offset from the `4.54 m` side driveway while `FE2` sat right in the truck's straight path.
- **Verified Fix:**
  - Compute exact MOMRAH parking requirements (`1/45–50 m²`) and keep only the required rear bays (`3` bays `S1–S3` on NW side) to free a **`14.7 × 11.0 m` open turning apron**.
  - Align the main `4.00 × 4.50 m` shutter (`RS2`) **dead-center on the side driveway axis (`E–F`)** and relocate `FE2` out of the driveway while maintaining `>= 1/2` diagonal separation (`13.25 m >= 12.65 m`) from `FE1`.
  - Plot the exact Design Vehicle (`Dina 6.50 × 2.30 m, R = 6.80 m`) envelope + `3-Point K-Turn` swept path directly on the GF plan.

### 8. Inward-Swinging ADA WC Door & Cramped L-Shaped Executive Office
- **Symptom:** Inward ADA WC door risks trapping a fallen wheelchair user; putting `CEO WC` inside the CEO suite chopped the CEO office into a cramped `14.1 m²` L-shape while the corridor end sat wasted.
- **Verified Fix:**
  - Swing the ADA WC door **OUTWARD (`لبرا`)** into the Wash Vestibule (`>= 0.45 m` pull-side latch clearance, `1.74 m` arc separation from vestibule entry door, inward Staff WC door clear of its toilet) so the `Ø1.50 m` turning circle stays 100% clear.
  - Move `CEO WC` into the dead corridor-end pocket (`1.50 × 1.80 m` accessed privately from inside CEO Office), restoring the CEO Office to a full **`18.3 m²` pure rectangle**.

### 9. Dead-End Corridor Exceeding `6.0 m` Unsprinklered Limit & Missing Rear Staff Access
- **Symptom:** Side-core layout created an `11.4 m` dead-end corridor (exceeding `6.0 m` unsprinklered limit in `SBC 201 Sec. 1020.4`), and staff parking in the rear yard had to walk around to the street entrance.
- **Verified Fix:**
  - Always check dead-end corridor length against `6.0 m` (unsprinklered) vs `15.0 m` (`NFPA 13` sprinklered).
  - When the client wants to compare trade-offs, deliver **Proposal A (Central Core: dead-end `<= 5.95 m` unsprinklered pass + symmetric facade)** AND **Proposal B (Side Core: 3 contiguous shops + explicit `NFPA 13` sprinkler note)** — BOTH equipped with a **1-HR Direct Rear Staff Passageway** opening straight onto the rear parking courtyard.

### 10. Unwanted 1:10 Door-Frame Construction Details Cluttering Architectural Sheets
- **Symptom:** Generic 1:10 wall/frame detail boxes wasted sidebar space on concept/permit architectural plans.
- **Verified Fix:** Omit generic 1:10 frame details unless explicitly requested; use the sidebar slot for a high-value **`COORDINATED SITE UTILITIES (TANKS / BAYARA) & MEP SHAFTS`** schedule.

### 11. Elevation Thick-Stroke Blob (`Add-Rect` Parameter Order Bug) & Section Desync
- **Symptom:** `Add-Rect $ms ... "A-SECT-BEYD" 0.6` rendered a giant `0.60 m` thick gray blob on the West Elevation because the 6th positional argument of `Add-Rect` is `$Width`, NOT `$LtScale`! Also section dims collided with setback text and tank labels overflowed dashed boxes.
- **Verified Fix:** Always pass **`0 0.6`** (`Width=0, LtScale=0.6`) to `Add-Rect` for dashed hairline rectangles. Always draw explicit Section Cut Line `A-A` on BOTH GF and FF plans and cut every crossed element honestly. Visually inspect Page 4 at full resolution.

### 12. Internal Draft/Version Jargon Leaking Into Client Deliverables
- **Symptom:** Titles, schedules, sheet numbers, filenames, and PDF metadata showed `V5` / `V6`, `Validate-ArchPlan`, `14-Invariant Clash Engine`.
- **Verified Fix:** Run a mandatory **Stage 7 Client-Clean Sanitization Gate** — grep all scripts and PDF metadata for version tags (`V\d`, `draft`, `Validate-ArchPlan`, `14-Invariant`), output clean standalone PDFs (`Proposal_A_*.pdf`, `Proposal_B_*.pdf`), and confirm zero leaks by opening and reading every final page.

---

## PART 2: AutoCAD COM & Windows PowerShell 5.1 Technical Pitfalls (9 Real Bugs Solved)

### 13. `Ensure-Layer` Hanging `11.6 Minutes` on Brand-New Empty DWGs!
- **Symptom:** Running on an existing DWG took 30 seconds, but running on a brand-new empty DWG froze for over 11 minutes!
- **Root Cause:** Wrapping `$Doc.Layers.Item($Name)` inside `Invoke-Retry` (`35 retries × 500 ms = 17.5 s`) caused **40 missing layers × 17.5 s = 700 seconds** of sleeping while retrying an expected `Key not found` exception!
- **Verified Fix (already applied in `scripts/cad_helpers.ps1`):** NEVER wrap an expected-miss lookup in `Invoke-Retry`:
  ```powershell
  try { $lay = $Doc.Layers.Item($Name) } catch { $lay = Invoke-Retry { $Doc.Layers.Add($Name) } }
  ```

### 14. AutoCAD Busy (`IsQuiescent = False` / `RPC_E_CALL_REJECTED`) on User's Open Drawing
- **Symptom:** AutoCAD COM rejects `Documents.Add` or entity edits when the user has an active command running in another open tab (e.g., their own drawing).
- **Verified Fix:** NEVER touch, cancel, or close the user's own drawing! Check `$acad.GetAcadState().IsQuiescent` and `IsWindowEnabled`. If busy, ask the user to press `Esc` twice in AutoCAD. Also NEVER call `$doc.Activate()` if `$acad.ActiveDocument.Name -eq $doc.Name`, and pre-seed new DWGs from a blank template (`Copy-Item`) so AutoCAD uses fast `Documents.Open()` instead of `Documents.Add` + `SaveAs`.

### 15. `while ($ms.Count -gt 0) { $ms.Item(0).Delete() }` Throwing `Object was erased`
- **Symptom:** Clearing ModelSpace forward from index `0` intermittently fails in AutoCAD COM when linked entities (e.g., hatches + boundary polylines) auto-delete.
- **Verified Fix:** Always clear ModelSpace in **reverse order** with `try/catch`:
  ```powershell
  for ($i = $ms.Count - 1; $i -ge 0; $i--) { try { $ms.Item($i).Delete() } catch {} }
  ```

### 16. PowerShell 5.1 `[Math]::Min([int], [double])` Truncating Decimals to `0`
- **Symptom:** `[Math]::Min(0, 0.3)` or mixed int/double calls in PowerShell 5.1 silently picked the `Int32` overload and rounded `0.3` down to `0`!
- **Verified Fix:** Explicitly cast BOTH operands to `[double]`: `[Math]::Min([double]$a, [double]$b)`.

### 17. PowerShell 5.1 Reserved Variable `$host` & Built-in Alias `R` (`Invoke-History`)
- **Symptom:** Naming a parameter `$host` collided with automatic `$Host`, and naming a helper function `R` collided with PowerShell's built-in `R` (`Invoke-History`) alias!
- **Verified Fix:** Always use `$hostType` and `MkRect`.

### 18. `exit 0` Inside `[scriptblock]::Create(...)` Killing the Parent Script
- **Symptom:** Invoking `Validate-ArchPlan.ps1` in-process via `& ([scriptblock]::Create(...))` exited the entire CAD builder whenever `exit 0` ran!
- **Verified Fix:** Never call `exit` in reusable helper/validator scripts — `throw` on failure and return cleanly on success.

### 19. Passing `[bool]$false` to `powershell.exe -File` Failing String-to-Bool Conversion
- **Symptom:** `powershell.exe -File script.ps1 -Flag $false` passes the literal string `"False"`, throwing `Cannot convert value "System.String" to type "System.Boolean"`.
- **Verified Fix:** Avoid passing boolean flags via `-File` (use `[switch]`, string/int modes like `-Tiles "0"`, or set script defaults directly).

### 20. `npm.ps1` Blocked by Windows Execution Policy & Shell Chaining
- **Symptom:** Running `npm` fails under Restricted ExecutionPolicy, and `&&` / `||` fail in Windows PowerShell 5.1.
- **Verified Fix:** Always invoke `npm.cmd` and `node` directly; chain commands with `;` and check `$LASTEXITCODE`.

### 21. Arabic Font Glitches in AutoCAD Vector PDF Exports
- **Symptom:** AutoCAD's built-in vector PDF plotter reverses/disconnects Arabic ligatures in `MText`.
- **Verified Fix:** Keep CAD drawing labels in crisp `Arial` (`ARCH_EN` / `ARCH_BOLD`) English for guaranteed crisp vector PDFs, while writing all project reports, review notes, and client communications in fluent Arabic.

### 22. Section Note Naming Elements the Cut Never Crosses
- **Symptom:** `section_note` said cut A-A passed through the rolling shutter, but the cut X never crossed the shutter's X range, and it missed the lift and stair too.
- **Verified Fix:** Before drafting, check the section X against every element named in the note; when the core is not cut, add a second section through it.

### 23. Stopped Grid Column Under an Executive Office
- **Symptom:** A GF column could not continue into the FF GM office without breaking its "pure rectangle", and the GF wet stack below had no FF continuation.
- **Verified Fix:** Bury the column in the wall between the office and a private strip (ante-room + en-suite WC) and place the en-suite over the existing GF stack; merge a neighbouring shop WC into the same stack through the demising wall.

### 24. Truck Path Read From the Wrong Reference Point
- **Symptom:** A K-turn that worked for the rear-axle midpoint was infeasible when read as the front axle, and the parked truck still overhung the shutter line.
- **Verified Fix:** Declare `ref_point` and vehicle geometry in the spec; `CHK19` checks the bend radii and that the parked body clears the shutter.

### 25. AutoCAD COM Plot: `PlotType = 4` Before `SetWindowToPlot` Throws `Invalid input`
- **Symptom:** Setting `$layout.PlotType = 4` (window) before any window exists raised `COMException: Invalid input`.
- **Verified Fix:** Call `$layout.SetWindowToPlot($ll, $ur)` first, then `$layout.PlotType = 4`, then `$doc.Plot.PlotToFile($pdf)` (with `BACKGROUNDPLOT = 0`).

### 26. Wrapped Note MText Overlapping the Next Note
- **Symptom:** Sheet notes placed with bottom-left attachment (`7`) grew upwards when they wrapped and overprinted the note above.
- **Verified Fix:** Use top-left attachment (`1`) for stacked notes and step down by the estimated wrapped line count.

### 27. `GetActiveObject` Missing in PowerShell 7
- **Symptom:** `[Runtime.InteropServices.Marshal]::GetActiveObject("AutoCAD.Application")` fails in `pwsh` 7 (.NET Core has no such method).
- **Verified Fix:** Run all AutoCAD COM scripts with Windows PowerShell 5.1 (`powershell.exe`).

### 28. Hardcoded Drafting Scripts Force Agents to Improvise Crude One-Shot Sheets
- **Symptom:** When a plugin bundles only low-level drawing helpers plus elevation/graph routines hardcoded to an earlier plot (`22.79 × 40.00 m`), agents working on a new plot (`24.00 × 36.00 m`) abandon the library and improvise crude wireframe scripts from scratch — losing wall poché, Roshan mashrabiya detailing, stepped section stairs, and tight sheet framing.
- **Verified Fix:** Use the universal data-driven engines bundled in `scripts/Render-ArchPlan.ps1`, `scripts/Export-SheetPackage.ps1`, `Draw-SpecElevation`, `Draw-SpecSection`, and `Draw-SpecStudyGraphs` — all parameterized strictly from `plan_spec.json`.

### 29. Single Fixed Landscape Border Shrinks Plans to 25% of the Page
- **Symptom:** Plotting tall sites (`24 × 36 m`), compact upper floors (`19 × 12.5 m`), and schedule tables inside one giant fixed landscape A1/A3 frame with a wide right sidebar leaves 50–70% blank white void and shrinks schedule typography to illegible 4 pt text.
- **Verified Fix:** Frame every sheet tightly to its actual content bounding box (`Get-SpecFloorBounds` + compact bottom title strip `Add-SheetFrameAndTitleBlock`) and plot with `Plot-WindowPdf` (`Rotation = -1` auto-selecting Portrait vs. Landscape) so every page fills `75–90%` of the printable area. Validate planned sheet fill ratios with `CHK22`.

### 30. Duplicate Opening Schedule Tags With Conflicting Dimensions
- **Symptom:** The Door/Window Schedule listed `D2` three separate times with widths `0.90`, `1.00`, and `1.10 m`, and `W1` three times (`2.00`, `2.40`, `2.60 m`), creating ambiguous tender documents.
- **Verified Fix:** Enforce one size per tag (`D2A`, `D2B`, `D2C`; `W1A`, `W1B`, `W1C`) via Gate 0 validator `CHK20_unique_schedule_tags.ps1` and build schedules automatically via `Get-SpecOpeningSchedule`.

### 31. Ad-Hoc Egress Lines Cutting Solid Walls & Overlapping Tag Bubbles
- **Symptom:** Drawing red egress arrows directly in a CAD script (instead of reading `floors[].egress_paths`) produced diagonal lines slashing through solid shop and warehouse walls, while unvalidated window/door tag bubbles stacked on top of walls and each other.
- **Verified Fix:** Draw egress polylines exclusively from validated `floors[].egress_paths` (checked by `CHK14D`) and enforce window/shutter tag clearance + pairwise tag separation via `CHK21_tag_badges_and_clashes.ps1`.

### 32. Level Tag Collisions, Empty Section Stair Boxes & Chart Label Overflow
- **Symptom:** Adjacent elevations (`+0.00` street and `+0.15` GF FFL) overprinted each other; Section A-A rendered the staircase as a blank white rectangle; horizontal bar labels on Sheet A-301 overflowed past the chart frame into the titleblock; right-sidebar notes clipped outside the sheet border.
- **Verified Fix:** Use `Add-LevelTagStack` (automatic vertical staggering with cranked leaders), `Draw-SpecSection` (renders real stepped flights, mid-landing, footings, and grade hatch), `Draw-SpecStudyGraphs` (reserves fixed right-side label margin inside each panel), `Add-WrappedNotesColumn` (Top-Left attachment `1` with overflow check), and enforce `CHK22` + the mandatory visual scorecard in `client-clean-delivery`.

### 33. PowerShell 5.1 `[PSCustomObject]@{ key = @($genericList) }` Crash (`Argument types do not match`)
- **Symptom:** Wrapping a `System.Collections.Generic.List[object]` with `@($list)` inside a `[PSCustomObject]@{ ... }` literal passes AST parsing cleanly yet crashes at runtime in Windows PowerShell 5.1 with `Argument types do not match`.
- **Verified Fix:** Always convert `List[T]` via `$list.ToArray()` when embedding it in `[PSCustomObject]@{ ... }`, and back every rendering script with both runtime unit tests and live AutoCAD smoke tests.

### 34. Summing `allowed_envelope_rects` Causes `> 100%` Coverage & Phantom Slabs Across Open Yards
- **Symptom:** Zoning envelopes (`BUILDABLE` covering the whole site behind the front setback PLUS `GF_WAREHOUSE` nested inside it) overlap by design. Summing their areas directly produced `109.7%` GF coverage and `0.0%` open site on A-301, while drawing cut slabs across `allowed_envelope_rects` put a continuous concrete slab across an open maneuvering courtyard in Section A-A.
- **Verified Fix:** Compute built areas and section slab spans strictly from true built geometry (`rooms[] + walls[] + shafts[] + cores[]`) using 2D coordinate compression (`Get-SpecBuiltAreaMetrics` and `Get-SpecSectionSpans`).

### 35. ESM `pdf-lib` Missing Next to `merge_pdfs.mjs` on Fresh Machines
- **Symptom:** Running `node merge_pdfs.mjs` inside a plugin folder that does not commit `node_modules/` throws `ERR_MODULE_NOT_FOUND: Cannot find package 'pdf-lib'`.
- **Verified Fix:** Ship `scripts/package.json`, support `ARCH_PDFLIB_DIR` and a persistent user cache (`%LOCALAPPDATA%\arch-cad-studio\pdfmerge`) in `merge_pdfs.mjs`, and auto-provision `pdf-lib` once inside `Export-SheetPackage.ps1`.


