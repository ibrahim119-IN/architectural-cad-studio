# Extension Registry — `arch-cad-studio`

This directory holds **modular, drop-in extensions** that any AI agent (or human architect) can add during live project work **without modifying core plugin files**.

To add a new module safely, follow `skills/evolve-cad-plugin/SKILL.md`.

---

## Active Extension Index

### 1. Regional & Municipal Building Codes (`extensions/codes/`)
| File | Jurisdiction / Scope | Status |
| :--- | :--- | :--- |
| [saudi-sbc-almadinah.md](./codes/saudi-sbc-almadinah.md) | Saudi Building Code (SBC 201/601/701/801), NFPA 13/20/22, MOMRAH Parking & Al-Madinah Urban Identity | Active (`v1.2.0`) |
| [saudi-sbc-riyadh-salmani.md](./codes/saudi-sbc-riyadh-salmani.md) | Saudi Building Code (SBC 1101/201/601/801), Riyadh Municipality & Salmani / Najdi Urban Identity | Active (`v1.5.0`) |
| [saudi-sbc-jeddah.md](./codes/saudi-sbc-jeddah.md) | Saudi Building Code (SBC 1101/201/601/801), Jeddah Municipality Coastal / Hijazi Identity & Groundwater Rules | Active (`v1.5.0`) |
| [uae-dubai-dm.md](./codes/uae-dubai-dm.md) | Dubai Municipality Building Regulations, UAE Fire & Life Safety Code & Al Sa'fat Green Building Standards | Active (`v1.5.0`) |
| [egypt-building-code.md](./codes/egypt-building-code.md) | Egyptian Unified Building Law 119/2008, NUCA New Cities Setbacks & Egyptian Fire Protection Code (ECP) | Active (`v1.5.0`) |
| [_TEMPLATE.md](./codes/_TEMPLATE.md) | Reusable template for adding any new country/municipality code pack (IBC, Eurocode, Qatar QCS, etc.) | Template |

### 2. Building Typology Blueprints (`extensions/templates/`)
| File | Building Typology | Status |
| :--- | :--- | :--- |
| [mixed-use-commercial-warehouse.md](./templates/mixed-use-commercial-warehouse.md) | Ground-Floor Retail Shops + Upper Office HQ + Rear Warehouse & Maneuvering Yard (Dual-Proposal Pattern A/B) | Active (`v1.0.0`) |
| [residential-villa-sbc1101.md](./templates/residential-villa-sbc1101.md) | Detached / Corner Residential Villa (GF + First/Typical + Penthouse/Annex, Majlis/Living Zoning, Guard & Garage) | Active (`v1.5.0`) |
| [residential-apartment-building.md](./templates/residential-apartment-building.md) | Multi-Storey Residential Apartment Building (Basement Parking + GF Lobby/Units + `typical_count` Repeated Floors + Roof) | Active (`v1.5.0`) |
| [medical-clinic-office.md](./templates/medical-clinic-office.md) | Medical Clinic / Polyclinic & Commercial Office Building (Patient/Staff Segregation, Accessible Toilets, MEP Shafts) | Active (`v1.5.0`) |
| [_TEMPLATE.md](./templates/_TEMPLATE.md) | Reusable template for new typologies (Mosque, School, Hotel, Logistics Hub, Industrial Plant) | Template |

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
| [CHK15_stack_continuity.ps1](./validators/CHK15_stack_continuity.ps1) | `CHK15_STACK_DISCONTINUOUS` | A wet stack must continue on every floor above it (vent to roof) | Active (`v1.2.0`) |
| [CHK16_fire_rated_enclosures.ps1](./validators/CHK16_fire_rated_enclosures.ps1) | `CHK16_ENCLOSURE_UNRATED` | Opt-in: walls around stairs and 2-hr rooms must carry `_fire_rating` | Active (`v1.2.0`) |
| [CHK17_ada_door_zone_and_grabs.ps1](./validators/CHK17_ada_door_zone_and_grabs.ps1) | `CHK17_ADA_ZONE_BLOCKED`, `CHK17_ADA_GRAB_BAR` | ADA door clear zones free of shafts/fixtures; ADA side grab bar >= 1.07 m within 0.305 m of the rear wall | Active (`v1.2.0`) |
| [CHK18_stair_door_landing.ps1](./validators/CHK18_stair_door_landing.ps1) | `CHK18_STAIR_DOOR_LANDING` | A door swinging onto a stair landing leaves >= half the stair width clear | Active (`v1.2.0`) |
| [CHK19_site_truck_and_sewer.ps1](./validators/CHK19_site_truck_and_sewer.ps1) | `CHK19_TRUCK_*`, `CHK19_SEWER_*`, `CHK19_CHAMBER_UNDER_TRUCK`, `CHK19_STACK_NO_BRANCH` | Truck path reference point, bend radii, parked body past the shutter; sewer chambers at bends, D400 under trucks, a branch per stack, no pipe under pump/LV rooms | Active (`v1.2.0`) |
| [CHK20_unique_schedule_tags.ps1](./validators/CHK20_unique_schedule_tags.ps1) | `CHK20_INCONSISTENT_TAG_SIZE` | Every door, window, or shutter sharing a schedule tag (`D2`, `W1`, `SF1`) must have consistent width & height across all floors | Active (`v1.3.0`) |
| [CHK21_tag_badges_and_clashes.ps1](./validators/CHK21_tag_badges_and_clashes.ps1) | `CHK21_WINDOW_TAG_CLASH`, `CHK21_TAG_OVERLAP` | Window/shutter tag bubbles clear of walls & columns; zero pairwise overlaps between any two tag bubbles on the same floor | Active (`v1.3.0`) |
| [CHK22_annotations_and_layout.ps1](./validators/CHK22_annotations_and_layout.ps1) | `CHK22_LABEL_OVERLAP`, `CHK22_LABEL_HITS_WALL`, `CHK22_SHEET_UNDERFILLED`, `CHK22_CONTENT_OUTSIDE_SHEET` | Opt-in annotation collision checks + sheet fill-ratio (`>= 55%`) and border-overflow protection | Active (`v1.3.0`) |
| [_TEMPLATE_CHK15.ps1](./validators/_TEMPLATE_CHK15.ps1) | `CHK15+` | Drop-in template for custom geometric or code invariants (e.g., furniture aisles, hospital corridors, parking stalls) | Template |
