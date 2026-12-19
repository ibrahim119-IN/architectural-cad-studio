# Multi-Storey Residential Apartment Building Playbook (`SBC 201`)

Use this template for multi-family apartment buildings (Basement Parking + Ground + N Typical Floors + Roof Annex).

## 1. Vertical Stacking & Repetition (`typical_count`)
- Model the basement (`ffl_m: -3.20`, `is_basement: true`), Ground Floor (`ffl_m: 0.45`), ONE Typical Apartment Floor with `typical_count: N` (e.g. `typical_count: 3`), and optional Roof/Annex.
- `Render-ArchPlan.ps1` automatically multiplies `typical_count` in BUA/FAR schedules, Door/Window quantities, Elevations, and Sections while keeping plans legible.

## 2. Core, Egress & Parking Standards
- **Basement Parking:** `1:8` (12.5%) max ramp slope with `1:16` transition aprons at top and bottom, `6.00 m` two-way driving aisle, `2.50 x 5.00 m` stalls, structural columns aligned to 2-bay or 3-bay parking modules (`5.5–8.0 m`).
- **Life Safety (SBC 201):** Enclosed 1-hr/2-hr fire stair (`width >= 1.12 m`), max dead-end corridor `<= 6.0 m` (unsprinklered) or `<= 15.0 m` (NFPA 13), max common path `<= 23.0 m` (`30.0 m` sprinklered), outward-swinging fire doors on smoke-sealed lobbies.
- **Wet Walls & Lightwells:** Group apartment kitchens and bathrooms back-to-back along continuous vertical MEP shafts (`CHK15`) or compliant internal lightwells (`>= 2.50 x 2.50 m`).
- Set `project.typology: "residential"` and `project.include_roof_plan: true`.
