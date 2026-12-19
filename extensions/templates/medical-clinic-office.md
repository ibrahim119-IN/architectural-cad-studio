# Medical Clinic & Corporate Office Typology Playbook

Use this template for outpatient polyclinics, dental/medical centers, and standalone corporate offices.

## 1. Medical / Clinic Key Standards
- **Vertical Transport:** At least one stretcher-capable elevator (`shaft_clear >= 1.80 x 2.40 m`, door opening `>= 1.10 m`).
- **Corridors & Doors:** Clinical corridors `>= 1.80–2.40 m` clear; consultation/exam room doors `>= 1.00 m` clear; ADA patient toilets on every floor with outward-swinging doors (`is_ada: true`, `Ø1.50 m` turning circle, grab bars `>= 1.07 m`).
- **Clean/Dirty Separation:** Separate patient reception & waiting (`>= 1.5 m2/seat`) from staff circulation, sterilization/utility rooms, and clinical waste holding.
- **Parking:** Typically `1 stall / 30 m2` clinical GFA (`project.code_profile.parking_ratio_desc: "MOH (1/30 m2)"`).

## 2. Corporate Office Key Standards
- Open-plan or modular `4.5–6.0 m` structural bays, `>= 1.80 m` straight corridors, dedicated IT/Server room, Boardroom, Pantry, and gender-separated wet zones with stacked corner shafts.
- Set `project.typology: "clinic"` or `"office"`.
