# Extension Registry — `arch-cad-studio`

This directory holds **modular, drop-in extensions** that any AI agent (or human architect) can add during live project work **without modifying core plugin files**.

To add a new module safely, follow `skills/evolve-cad-plugin/SKILL.md`.

---

## Active Extension Index

### 1. Regional & Municipal Building Codes (`extensions/codes/`)
| File | Jurisdiction / Scope | Status |
| :--- | :--- | :--- |
| [saudi-sbc-almadinah.md](./codes/saudi-sbc-almadinah.md) | Saudi Building Code (SBC 201/601/701/801), NFPA 13/20/22, MOMRAH Parking & Al-Madinah Urban Identity | Active (`v1.0.0`) |
| [_TEMPLATE.md](./codes/_TEMPLATE.md) | Reusable template for adding any new country/municipality code pack (Riyadh, Jeddah, UAE/DM, Egypt, IBC, Eurocode, etc.) | Template |

### 2. Building Typology Blueprints (`extensions/templates/`)
| File | Building Typology | Status |
| :--- | :--- | :--- |
| [mixed-use-commercial-warehouse.md](./templates/mixed-use-commercial-warehouse.md) | Ground-Floor Retail Shops + Upper Office HQ + Rear Warehouse & Maneuvering Yard (Dual-Proposal Pattern A/B) | Active (`v1.0.0`) |
| [_TEMPLATE.md](./templates/_TEMPLATE.md) | Reusable template for new typologies (Residential Villa, Clinic, Mosque, Warehouse, Office Tower, Hotel) | Template |

### 3. CAD Primitive & Block Packs (`extensions/blocks/`)
Auto-loaded at runtime whenever a CAD drafting script runs `Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }` after sourcing `cad_helpers.ps1` (any `*.ps1` NOT starting with `_`).

| File | Description | Status |
| :--- | :--- | :--- |
| [_TEMPLATE.ps1](./blocks/_TEMPLATE.ps1) | Drop-in PowerShell 5.1 AutoCAD COM primitive pack template | Template |

### 4. Custom Gate 0 Clash Validators (`extensions/validators/`)
Auto-discovered and executed at runtime by `Validate-ArchPlan.ps1` (any `*.ps1` NOT starting with `_`).

| File | Check IDs | Description | Status |
| :--- | :--- | :--- | :--- |
| [README.md](./validators/README.md) | — | Contract & helper API exposed to custom `CHK15+` validators | Docs |
| [_TEMPLATE_CHK15.ps1](./validators/_TEMPLATE_CHK15.ps1) | `CHK15+` | Drop-in template for custom geometric or code invariants (e.g., furniture aisles, hospital corridors, parking stalls) | Template |
