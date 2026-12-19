# Residential Villa Typology Playbook (`SBC 1101` / Multi-Storey Family Villa)

Use this template when designing detached, semi-detached, or luxury multi-storey residential villas (Ground + First/Typical + Penthouse/Roof Annex, optional Basement).

## 1. Spatial Privacy & Functional Zoning Hierarchy
1. **Site Perimeter & Threshold:**
   - Separate **Guest Entrance** (leading to Majlis / Reception + Guest WC) from **Family Entrance** and **Car Garage / Shaded Parking Bay** (`>= 3.20 x 5.50 m` per car; 2 stalls minimum under SBC 1101).
   - Place optional **Guard / Driver Room** (`>= 2.30 x 3.20 m`) + attached **Guard WC** (`>= 1.30 x 2.00 m`) near the main street gate without obstructing car turning clearance.
2. **Ground Floor (Social + Service Core):**
   - **Public Zone:** Formal Reception / Majlis (`18–30 m2`) + Dining Room (`16–24 m2`) + Guest Wash Lobby & WC (`>= 1.30 x 2.20 m`, buffered away from direct sightlines into Family Living).
   - **Heart / Family Zone:** Open Family Living Hall (`35–75 m2`) with garden/courtyard outlook + Main Kitchen (`12–20 m2`) positioned adjacent to Dining and Service corridor.
   - **Service & Ground Suite:** Maid Room (`9–12 m2`) + Maid WC + Laundry (`4–7 m2`) tucked along the side setback; optional Ground-Floor Elder/Guest Bedroom (`18–30 m2`) with accessible bath.
3. **First / Typical Floor (Private Wing):**
   - Master Bedroom Suite (`22–32 m2` + Walk-in Dressing `7–10 m2` + Master Bath `6–10 m2`), 2–4 Secondary Bedrooms (`15–24 m2`), Family Lounge, and Pantry/Kitchenette.
   - Align EVERY wet room vertically (`<= 0.05 m`) over GF wet zones using continuous corner MEP shafts (`CHK15`).
4. **Penthouse / Roof Annex (`<= 50%` of roof area per local municipal rule):**
   - Roof Majlis / Home Cinema / Master Retreat + Service Store + Open Landscaped Roof Terraces (`1.5%` waterproof screed slope to floor drains).

## 2. Structural Grid, Core & Circulation Rules
- Establish a calm `4.0–5.5 m` column grid aligned flush (`0.000 m`) inside `20–25 cm` exterior insulated walls and `15–20 cm` interior partitions.
- Central U-staircase (`flight width >= 1.15 m`, risers `16.0–17.5 cm`, treads `>= 28 cm`) wrapping an optional home passenger lift (`1.60 x 1.80 m` shaft clear).
- Set `project.typology: "villa"` and `project.include_roof_plan: true` in `plan_spec.json` so `Render-ArchPlan.ps1` generates residential zoning graphs, villa elevation/sections (A-A & B-B), and Roof Drainage Plan (`A-10R`).
