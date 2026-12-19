# Regional Building Code Pack — Saudi Arabia (SBC) & Al-Madinah Al-Munawwarah

- **Jurisdiction:** Kingdom of Saudi Arabia — Al-Madinah Al-Munawwarah Municipality (Amana / Balady)
- **Primary Codes Referenced:** SBC 201 (General Building), SBC 601 (Energy Conservation), SBC 701 (Sanitary/Plumbing), SBC 801 (Fire Code), NFPA 13 / 20 / 22, MOMRAH Parking & Commercial Street Guidelines, Al-Madinah Urban Identity Code (`كود العمارة المدينية`).
- **Status:** Field-verified on Al-Madinah commercial/office/warehouse projects (`v1.0.0`).

---

## 1. Zoning, Setbacks, Coverage & Projections
- **Mandatory Front Setback (40 m Commercial Street):** `6.00 m` clear from front street property line (`0.000 m` encroachment by columns, ramp curbs, or gate piers).
- **Zero-Setback Neighbor Boundaries:** `0.00 m` allowed where permitted by zoning, strictly as **2-hr fire-rated blind walls** (ZERO windows or openings facing adjacent plots).
- **Coverage Caps (Standard Commercial/Mixed-Use):** Ground Floor BUA `<= 60%` of plot area; First Floor BUA `<= 70%` (verify exact plot zoning on Balady Survey Report).
- **Max Legal Upper Projection (Roshan / Bay):** `<= 1.25 m` into front setback above Ground Floor (check exact street-width allowance on Survey Report).
- **Street Width Other Than 40 m:** The `6.00 m` setback above is written for a 40 m street. For any other width (e.g. 30 m) take the setback and projection limits from the Balady Survey Report (`القرار المساحي`) — never carry the 40 m values over silently; record the source in Stage 1.
- **Side Driveway / Truck Gate:** Keep **open to sky** (no upper-floor bridging beam over truck lane unless clear height `>= 5.00 m` is verified for design vehicles).

## 2. Life Safety, Egress & Fire Protection (SBC 201 Ch. 10 & SBC 801)
- **Single-Exit 2-Story Group B (Office):** Permitted ONLY when occupant load `<= 29` AND common path of egress travel `<= 23.0 m` (unsprinklered).
- **Dead-End Corridor Cap (SBC 201 Sec. 1020.4):**
  - **Unsprinklered:** STRICTLY `<= 6.00 m` (design a Central Core layout if corridors would otherwise exceed `6.0 m`).
  - **Automatic Sprinklered (NFPA 13):** Up to `<= 15.00 m` permitted ONLY when full NFPA 13 sprinkler coverage is explicitly required and annotated on plans & fire notes.
- **Enclosed 1-Hr Fire Stair:**
  - MUST use a **solid `15–20 cm` central fire spine wall** between flights — NEVER an open smoke stairwell ("فانوس").
  - Riser `14.5–17.8 cm`, tread `>= 28.0 cm`, clear flight width `>= 1.12 m` (`1.20 m` preferred), landing depth `>=` flight width, 3D-consistent `UP`/`DN` arrows + 45° break lines.
  - MUST discharge directly to the exterior (`FE3`) or via a continuous 1-hr fire-rated exit passageway at Ground Floor.
- **Occupant Load for the Single-Exit Test:** Count meeting / training rooms as assembly (`1.4 m²` net per person, unconcentrated tables and chairs), not as office area, unless a posted occupant limit is shown on the plan and accepted by the permit office.
- **Doors Onto Stair Landings:** A door swinging onto a landing must leave `>= 1/2` of the required stair width clear at every leaf position (checked by `CHK18`).
- **Exits Into Walled Yards:** When exits (`FE*`) discharge into a walled service yard whose only street opening is a vehicle gate, provide an outward-swinging pedestrian gate / wicket (`>= 0.90 m` clear, panic hardware) to the public way.
- **Rated Enclosures:** Give every wall around stairs and 2-hr rooms an explicit `_fire_rating` in `plan_spec.json`, and note rated slabs over 2-hr rooms (checked by `CHK16`).
- **Warehouse (Group S):**
  - Minimum `2` remote outward-swinging panic exits separated by `>= 1/2` of the warehouse diagonal (unsprinklered) or `>= 1/3` (sprinklered).
  - **2-Hr Fire Pump Room (NFPA 20)** and **2-Hr LV Electrical Room** MUST be separate fire compartments opening strictly **outward to the exterior** with ZERO internal doors or openings into the warehouse.

## 3. Accessibility (SBC 201 Ch. 11 & EN 81-70)
- **Entry Ramp:** Slope `<= 1:12`, clear width `>= 1.20 m`, level top & bottom landings `>= 1.50 × 1.20 m`, continuous dual handrails, curb-free path from ADA parking hatched aisle.
- **ADA Parking Bay:** `2.40 m` stall + `1.20 m` hatched access aisle (`3.60 m` total width) × `5.50 m` length.
- **ADA Elevator:** Cab `>= 1.40 m` deep (along entry axis) × `>= 1.10 m` wide (`1.45 × 1.20 m` preferred); clear front lobby `>= 1.50 × 1.50 m`.
- **ADA Doors & Restroom:**
  - Structural width `>= 1.05 m` (`>= 0.90 m` net clear); `>= 0.45 m` pull-side latch clearance; `>= 1.50 m` pull / `>= 1.20 m` push approach depth.
  - **ADA WC Door MUST swing OUTWARD** so a fallen user cannot block rescue and the internal `Ø1.50 m` turning circle stays 100% unobstructed.
  - Toilet centerline `0.45 m` from solid grab-bar side wall (`1.525 × 1.42 m` clear transfer zone, L-bar + rear bar + fold-down bar).

## 4. Parking & Vehicle Maneuvering (MOMRAH / Balady)
- **Retail Shops:** Typically `1 bay / 45–50 m²` net commercial area.
- **Offices:** `1 bay / 45–50 m²` standard (note: strict high-density commercial street interpretations can demand `1 / 20–25 m²` — ALWAYS verify exact ratio with the local Al-Madinah permit office!).
- **Warehouse:** Minimum `1` dedicated truck loading bay + maneuvering apron (`>= 6.0 m` clear aisle; `>= 14 × 11 m` unobstructed K-turn apron for a `6.50 × 2.30 m` Medium Box Truck / Dina with `R = 6.80 m`).
- **Report Both Ratios:** Report required parking on net AND gross areas; if they differ in bay count, flag it for permit-office confirmation.
- **Truck Path Definition:** Store the path as the rear-axle midpoint (`ref_point: rear_axle_mid`) with `wheelbase`, `front_overhang`, `rear_overhang`; the parked truck must end fully behind the shutter line (checked by `CHK19`).
- **Shutter Alignment:** Align main warehouse rolling shutter **dead-center** with the side driveway axis.

## 5. Plumbing, Underground Utilities & Thermal Envelope (SBC 701 & SBC 601)
- **Potable vs. Septic Separation (SBC 701):** Traffic-rated RC Potable Water Tank (`>= 15 m³`) MUST maintain **`>= 10.0 m` clear horizontal separation** from the 2-chamber RC Septic Tank / Bayara (`بيارة`).
- **Fire Water Tank (NFPA 22):** Dedicated `>= 40 m³` RC tank (traffic-rated if under rear maneuvering yard), adjacent to Fire Pump Room suction.
- **Inspection Chambers (`IC1–ICn`):** Connected via `160 mm uPVC` gravity lines (`1–2%` slope), positioned 100% clear of all outward door swings (especially Fire Pump `FD1`), wheel stops, and structural grids.
- **Sewer Network Rules:** A chamber at every change of direction; a branch from every stack; no pipe under fire-pump or LV rooms; `D400` covers/slabs wherever a chamber or tank lies in a vehicle swept path (checked by `CHK19`).
- **Thermal Envelope (SBC 601):** `30 cm` insulated exterior wall assembly (`U <= 0.34 W/m²·K`), Low-E Double Glazing (`SHGC <= 0.25`), insulated roof (`U <= 0.20`).

## 6. Al-Madinah Urban Identity (`الهوية العمرانية للمدينة المنورة`)
- **Base / Plinth (Ground Floor):** Dark Madinah Basalt stone cladding (`<= 20%` of facade area).
- **Body / Upper Floors:** Warm Ivory / Desert Sand Stucco (`>= 80%` of facade area).
- **Architectural Elements:** Contemporary Madinah **Roshan bays** (`projection <= 1.25 m`) with laser-cut geometric Mashrabiya screens; recessed, unified commercial shopfront signage bands; vertical window proportions.
- **Roof Screening:** Full architectural parapet concealing all rooftop HVAC chillers/units from street sightlines.

## 7. Mandatory Permit Office Confirmations
- Verify exact permitted use (commercial + warehouse coexistence) on the official Balady Survey Report (`القرار المساحي`).
- Verify exact street slope benchmarks (elevation variation along the 40 m road frontage) and exact urban-identity sub-zone tier from WGS84 survey coordinates.
