# Architectural CAD Engineering Checklists & `plan_spec.json` Reference

## 1. Saudi Building Code (SBC 201 / 601 / 701 / 801) & Municipality (MOMRAH / Balady) Reference

### A. Site, Setbacks, Coverage & Local Urban Identity
- **Legal Data Extraction:** Extract exact dimensions, boundary neighbors, setbacks, max overhang, WGS84 coordinates, True North azimuth, and street slope notes directly from the official Deed (`صك`) and Balady Survey Report (`قرار مساحي`).
- **Setbacks & Overhangs:** Zero structural column, wall, ramp curb, or gate pier encroachment into mandatory front setback. Upper projections (including Roshan/Mashrabiya boxes) MUST remain strictly inside maximum permitted overhang (`e.g. <= 1.25 m`). Zero-setback neighbor boundaries MUST be 2-hr solid blind walls with zero openings.
- **Coverage Caps:** Commercial/mixed-use typical limits: GF BUA `<= 60%`, FF BUA `<= 70%` (always confirm local municipality plan rules).
- **Local Urban Identity (e.g., Al-Madinah Al-Munawwarah Guidelines):**
  - Base (`<= 20%` facade accent): Al-Madinah Black Basalt stone cladding.
  - Primary Body (`>= 80%` light neutral): Warm Ivory / Sand Stucco (approved RAL palette).
  - Contemporary Roshan / Mashrabiya bays (`<= 1.25 m` total projection, sill `+0.95 m`).
  - Uniform recessed commercial signage band (`~0.75–0.80 m` height).
  - 100% of roof HVAC/MEP units concealed behind `>= 1.50 m` parapet.

### B. Life Safety, Egress & Civil Defense (`SBC 201 Ch. 10 / SBC 801 / NFPA 13, 20, 22`)
- **Single-Exit 2-Story Group B (Offices):** Permitted ONLY when occupant load `<= 29` (`Area / 14 m²/person`) and total common path `<= 23.0 m` unsprinklered (`30.0 m` sprinklered) per `Table 1006.3.3(2)`.
- **Dead-End Corridors (`SBC 201 Sec. 1020.4 / 1020.5`):**
  - **Unsprinklered MAX = `6.00 m` (20 ft)** -> Achieved cleanly via a **Central Vertical Core** splitting the corridor into `<= 6.0 m` branches!
  - **Sprinklered MAX = `15.00 m` (50 ft)** -> Required if using a **Side Vertical Core** with a long corridor (`> 6.0 m`), explicitly specifying **NFPA 13 automatic sprinklers**.
  - *Note:* The `1/2` (unsprinklered) or `1/3` (sprinklered) diagonal rule (`SBC 201 Sec. 1007.1.1`) governs **separation between TWO exits**, NOT dead-end corridor length.
- **Closed-Spine 1-HR Fire Escape Stair (`SBC 801`):**
  - **NO wide open central stairwell (`فانوس`)** — separate the two flights with a **solid `15–20 cm` central fire spine wall** (prevents vertical smoke chimney effect & saves building width).
  - Riser `14.5–17.8 cm` (target `17.5 cm`: `24R = 4.20 m`), tread `>= 28.0 cm`, flight width `>= 1.12 m` (`1.15–1.25 m` target), top & bottom landing depth `>=` flight width.
  - **3D-Consistent Ascent/Descent Convention (Counter-Clockwise):**
    - GF (`+0.30 -> +4.50`): Starts `UP (24R)` on **RIGHT flight (`+Y`)** to crisp 45° double architectural break/cut line (step 7–8); upper return & LEFT flight dashed `ABOVE (+2.4->+4.5)`.
    - FF (`+4.50`): **LEFT flight (`DN`)** directly facing fire door `FD2` descends `+Y` to mid-landing -> turns right -> descends Right flight `-Y` directly out GF exterior fire exit `FE3` (or 1-hr exit passageway); **RIGHT flight (`UP`)** rises `+Y` to 45° double break line toward roof penthouse.
    - Keep mid-landing text strictly **above** the horizontal turning arrow (`$turnY = $my - 0.18`, label at `$my + 0.28`) so no line crosses text.
  - Single-exit stair MUST discharge directly to the exterior (`FE3`) or via a 1-hr fire-rated exit passageway (`SBC 201 Sec. 1024`) — NEVER solely through an unprotected interior lobby.
- **Warehouse (`Group S`):**
  - `>= 2` remote outward panic exits (`>= 1.10 m`) separated by `>= 1/2` building diagonal (`unsprinklered`).
  - **Strictly Separate** 2-hr Fire Pump Room (`>= 1.20 m` outward door) and 2-hr LV Electrical Room (`>= 1.00 m` outward door) opening ONLY to the exterior (zero openings into warehouse).

### C. Accessibility (`SBC 201 Ch. 11 / EN 81-70`)
- **ADA Ramp:** Slope `<= 1:12` (e.g. `+0.30 m` rise = `3.60 m` exact run), clear width `>= 1.20 m`, top & bottom level landings `>= 1.50 × 1.20 m`, dual handrails + edge curbs, curb-free link to ADA parking aisle (`2.40 m` stall + `1.20 m` hatched aisle = `3.60 m`).
- **Accessible Route / Arcade:** Continuous `>= 1.50 m` clear shaded arcade.
- **ADA Elevator (`EN 81-70`):** Cab interior `>= 1.40 m` DEEP along entry direction × `>= 1.10 m` WIDE (`1.45 × 1.20 m` target); clear door `>= 0.90 m`; unobstructed lobby `>= 1.50 × 1.50 m` on every floor (`H` North-opening or `V` side-opening supported).
- **ADA Doors:** Structural opening `>= 1.05 m` (`>= 0.90 m` net clear at 90° with `5 cm` jambs + `4.5 cm` leaf), `>= 0.45 m` pull-side latch clearance, `>= 1.50 m` pull / `>= 1.20 m` push approach depth.
- **ADA Accessible WC:** Interior `>= 2.20 × 2.00 m`, **OUTWARD-SWINGING DOOR (`لبرا`)** (prevents fallen user from trapping themselves + keeps interior 100% clear!), WC centerline `0.45 m` from solid grab-bar side wall, `1.525 × 1.42 m` clear transfer space, L-bar + rear bar + drop-down bar, `100%` unobstructed `Ø1.50 m` turning circle, high clerestory window (`sill >= 1.70 m`) NEVER behind toilet/grab bars.

### D. Parking Supply (MOMRAH) & Truck Maneuvering
- **MOMRAH Standard Rates:**
  - Retail shops: `1` car / `45–50 m²` (min `1` per shop).
  - Administrative offices: `1` car / `45–50 m²` standard commercial (note: stricter MOMRAH urban office zones can request `1/20–25 m²` — flag for local permit office verification).
  - Warehouses: Primarily truck loading/unloading bay + service space.
- **Parking vs. Truck Apron Balance:** Keep only the minimum required rear staff bays tucked to one side (`e.g. 3 bays`) so the remaining rear yard (`>= 14.5 × 11.0 m`) opens up for truck maneuvering — AND always provide a **direct rear staff entrance/passageway** from rear parking into the office core!
- **Design Truck & Shutter Alignment:**
  - State the exact **Design Vehicle** on the drawing (e.g., Saudi Medium Box Truck / Dina: `6.50 m L × 2.30 m W`, outer turning radius `R = 6.80 m`).
  - Align the main warehouse rolling shutter (`4.00 × 4.50 m`) **dead-center with the open-to-sky side driveway (`>= 4.50 m` clear, motorized sliding gate, NO top beam)** so trucks can drive/back straight in without zig-zagging.
  - Plot both the aligned truck envelope and the **3-Point K-Turn Swept Path** arrows for forward exit.

### E. Wet-Zones, Stacked MEP Shafts & Underground Site Utilities (`SBC 701 / NFPA 22`)
- **Vertically Stacked MEP Shafts (`0.000 m` alignment):** Place every shaft inside wet-room corners (`back-to-back` wet walls). ZERO floating shaft boxes inside retail spaces. ZERO unlabeled empty voids behind vanities.
- **Sanitary Ergonomics (Neufert):** WC `>= 0.40–0.45 m` side / `>= 0.60 m` front; vanity `0.50–0.52 m` deep, faucets strictly on wall edge pointing INTO basin, `>= 0.75 m` standing zone; public/staff WCs behind Wash Vestibule / privacy baffle.
- **Underground Utilities Coordination:**
  - **Potable Water Tank (`25 m³`, Traffic-Rated RC):** Front setback under parking for direct street tanker fill.
  - **Septic Tank / Bayara (`20 m³`, 2-Chamber RC):** Opposite side of front setback/driveway apron with **`>= 10.0 m` clear horizontal separation from Potable Water Tank (`SBC 701`)** + future street sewer stub.
  - **Fire Water Tank (`45 m³`, NFPA 22):** Rear courtyard with **Traffic-Rated Heavy RC Top Slab** (allows trucks to turn freely above it), piped to 2-hr Fire Pump & Street FDC.
  - **Gravity Sewer (`160 mm uPVC`) & Inspection Chambers (`IC1–IC4`):** Place every `IC` completely clear of ALL outward door swings (especially Fire Pump `FD1`), parking wheel stops, and structural grid lines.

### F. Thermal Envelope (`SBC 601 Climate Zone 1`)
- Exterior walls: `30 cm` insulated masonry (`10 cm block + 8 cm XPS + 10 cm block`, `U ≈ 0.30 <= 0.34 W/m²K`).
- Glazing: `24 mm` Low-E DGU (`U <= 2.67`, `SHGC <= 0.25`).
- Warehouse roof: `100 mm` PIR insulated sandwich panel.

---

## 2. Elevation & Longitudinal Section Synchronization Checklist
1. Place an explicit **Section Cut Line `A-A`** (with direction arrows) at the exact same `X` (or `Y`) coordinate on **BOTH** GF and FF plans.
2. Cut Section `A-A` with **100% geometric honesty** through the exact elements crossed at that coordinate (steps, arcade columns/drop beam, shop storefront, FF Roshan sill `+0.95 m`, open portals vs solid walls vs doors, rear windows, underground tanks beyond, yard wall, warehouse rolling shutter cut + overhead drum box, tapered steel portal rafters, strip footings, dashed drop ceilings).
3. Sync the **West/Main Elevation** to the exact grid piers, shop bays, office portal location, 1:12 ADA ramp w/ dual handrails, Roshan sill height (`+0.95 m`), recessed signage band, sliding gate (`+3.00 m`), and crisp **hairline** (`Width=0, LtScale=0.6`) background warehouse silhouette.
4. Verify zero overlaps between datum level tags, vertical height dimensions, room labels, and underground tank callouts.

---

## 3. Minimal `plan_spec.json` Schema (Single Source of Truth)
> The complete field-by-field reference is in [plan-spec-schema.md](./plan-spec-schema.md); working examples are in `examples/` at the plugin root.
```json
{
  "schema_version": "6.0",
  "option_code": "A",
  "project": {
    "name": "...", "deed": "...", "survey": "...",
    "plot_bounds": { "x1": 0, "y1": 0, "x2": 22.79, "y2": 40.0 },
    "front_setback_y": 6.0, "ff_max_overhang_y": 4.75,
    "tolerances": {
      "wall_join_m": 0.002, "col_align_m": 0.06, "min_wall_nib_m": 0.10, "min_sliver_gap_m": 0.20,
      "col_fixture_clearance_m": 0.02, "default_door_approach_m": 0.85,
      "ada_pull_approach_m": 1.50, "ada_push_approach_m": 1.20, "ada_pull_latch_m": 0.45,
      "min_toilet_side_m": 0.40, "ada_toilet_wall_side_min_m": 0.405, "ada_toilet_wall_side_max_m": 0.455,
      "ada_toilet_clear_width_m": 1.525, "ada_toilet_clear_depth_m": 1.42,
      "min_fixture_front_m": 0.60, "max_egress_travel_m": 23.0,
      "allowed_wall_thicknesses_m": [0.15, 0.20, 0.25, 0.30]
    }
  },
  "floors": [
    {
      "id": "GF | FF", "ffl_m": 0.30, "floor_to_floor_h_m": 4.20,
      "wcs_origin": { "x": 0.0, "y": 0.0 },
      "allowed_envelope_rects": [], "walls": [], "columns": [],
      "doors": [], "windows": [], "rolling_shutters": [], "shafts": [],
      "elevator": {}, "stairs": [], "ramps": [], "fixtures": [],
      "ada_circles": [], "corridors": [], "driveways": [],
      "rooms": [], "egress_paths": []
    }
  ]
}
```
*CRITICAL:* Every field inside `project.tolerances` is mandatory. Gate 0 refuses (with `CHK00_*` errors) a spec that has missing tolerances, no floors, a floor with no walls or no `allowed_envelope_rects`, missing/duplicate ids, or invalid door fields.

---

## 4. Client-Clean Delivery & Visual QA Gate (Stage 7)
1. **100% Tile-by-Tile Visual Inspection:** Export overlapping A3 zoom tiles covering 100% of every floor + full A1 sheet + Elevation/Section + Graphs + Schedules; inspect EVERY page (with an image/PDF viewer, or by the user).
2. **Zero Internal Jargon Sanitization:** Grep all drawing scripts, sheet titles, table headers, title blocks, PDF metadata (`merge_pdfs.mjs`), and output filenames to verify **ZERO** occurrences of `V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`, or `Clash Engine`.
3. **Standalone Multi-Page Vector PDFs:** Deliver each proposal in its own clean, standalone 6-page vector PDF (`Overview, GF Plan, FF Plan, Elevation & Section A-A + North/Coords, 4 Design Study Graphs, Engineering Schedules & Utilities`) + clean-named DWGs, and delete temporary zoom tile PDFs.
