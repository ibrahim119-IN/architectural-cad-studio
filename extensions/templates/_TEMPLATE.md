# Building Typology Blueprint — <TYPOLOGY NAME>

> **Clone this file** to `extensions/templates/<typology-slug>.md` whenever solving a new building category (e.g., `residential-villa.md`, `medical-clinic.md`, `mosque.md`, `industrial-factory.md`). Register it in `extensions/README.md`, bump `plugin.json` MINOR version, and log it in `CHANGELOG.md`.

- **Typology:** `<e.g., Modern Saudi Residential Villa / Outpatient Medical Clinic>`
- **Typical Plot Size Range:** `<e.g., 300–600 m²>`
- **Default Structural Grid:** `<e.g., 4.20–5.50 m RC bays>`

---

## 1. Core Spatial Program & Zoning Rules
- **Public / Front Zone:** `<rooms, access, privacy buffers>`
- **Private / Core / Rear Zone:** `<rooms, vertical core, service access>`
- **Upper Floors / Roof:** `<rooms, terraces, MEP penthouse>`

## 2. Vertical Core & Wet-Zone Stacking Pattern
- Describe optimal GF ↔ FF stacking of stairs, elevator, kitchens, bathrooms, and corner MEP shafts (`0.000 m` alignment).

## 3. Common Design Trade-Offs (Dual-Proposal Opportunities)
- **Proposal A:** `<trade-off priority A>`
- **Proposal B:** `<trade-off priority B>`

## 4. Typology-Specific Clash Traps & Custom Validators
- List high-risk geometry/ergonomic pitfalls for this typology and any linked `extensions/validators/CHK*.ps1` scripts.
