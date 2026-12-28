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
| [CHK23_room_proportions_and_min_dims.ps1](./validators/CHK23_room_proportions_and_min_dims.ps1) | `CHK23_ROOM_TOO_NARROW`, `CHK23_ROOM_ASPECT_RATIO` | Enforces realistic minimum clear room widths by function (Master/Bedroom/Living/Dining/Kitchen/Maid/Bath/WC) and flags bowling-alley proportions (`> 2.75:1`) | Active (`v2.0.0`) |
| [CHK24_daylight_and_blind_walls.ps1](./validators/CHK24_daylight_and_blind_walls.ps1) | `CHK24_WINDOW_ON_BLIND_BOUNDARY`, `CHK24_HABITABLE_NO_DAYLIGHT`, `CHK24_LOW_WFR` | Hard-blocks exterior windows on zero-setback neighbor walls, hard-blocks windowless residential habitable rooms, and checks Window-to-Floor Ratio (`>= 8%`) | Active (`v2.0.0`) |
| [CHK25_architectural_adjacency_and_circulation.ps1](./validators/CHK25_architectural_adjacency_and_circulation.ps1) | `CHK25_PASSTHROUGH_VIOLATION`, `CHK25_WC_OPENS_TO_PUBLIC`, `CHK25_OUTWARD_CORRIDOR_SWING` | Hard-blocks pass-through ("railroad") circulation through kitchens/bedrooms/WCs, blocks WCs opening directly into kitchens/dining/reception, and warns on outward room swings into corridors | Active (`v2.0.0`) |
| [CHK26_opening_quality_and_alignment.ps1](./validators/CHK26_opening_quality_and_alignment.ps1) | `CHK26_FACADE_WINDOW_DRIFT` | Checks vertical facade window rhythm across stacked floors on the same exterior wall plane (warns on awkward `0.15–0.80 m` horizontal drift) | Active (`v2.0.0`) |
| [CHK27_custom_design_rules.ps1](./validators/CHK27_custom_design_rules.ps1) | `CHK27_CUSTOM_*` | Enforces architect-defined custom rules (`min_corridor_width_m`, `min_room_widths_m`, `min_room_areas_m2`, `max_room_aspect_ratio`, `forbid_direct_door_between`, `required_rooms`) from `plan_spec.json`, `<project>/design-rules.md`, or `extensions/design-rules.md` | Active (`v2.2.0`) |
| [_TEMPLATE_CHK15.ps1](./validators/_TEMPLATE_CHK15.ps1) | `CHK15+` | Drop-in template for custom geometric or code invariants (e.g., furniture aisles, hospital corridors, parking stalls) | Template |

### 5. Event Log & Data-Driven Replay Engine (`extensions/replay/`)
Opt-in via `-EventLogPath` on `Validate-ArchPlan.ps1` and `Render-ArchPlan.ps1`.

| File | Description | Status |
| :--- | :--- | :--- |
| [README.md](./replay/README.md) | Event log schema (`build-events/1`) and 1080p replay CLI guide | Docs |
| [event_log.ps1](./replay/event_log.ps1) | Zero-dependency PowerShell 5.1 streaming JSONL build event logger | Active (`v2.1.0`) |
| [make_arch_film.py](./replay/make_arch_film.py) | Universal 1920x1080 @ 30fps editorial multi-agent replay & dual-proposal film renderer | Active (`v2.1.0`) |

### 6. Custom Architect Design Rules (`extensions/design-rules.md`)
Write your office or project-specific spatial preferences in plain Markdown + an optional fenced JSON block auto-enforced by `CHK27_custom_design_rules.ps1`.

| File | Description | Status |
| :--- | :--- | :--- |
| [design-rules.md](./design-rules.md) | Studio-wide custom design rules layer (opt-in JSON block disabled by default for zero false positives) | Active (`v2.2.0`) |
| [design-rules.template.md](./design-rules.template.md) | Bilingual starter template with Saudi Luxury Villa & Commercial Office rule presets | Template (`v2.2.0`) |

### 7. Localization & Arabic RTL Dictionary (`extensions/i18n/`)
Enables native Arabic (`ar`) and Bilingual (`bilingual`) room names, schedule headers, sheet titles, and title blocks using TrueType RTL `MText` (`ARCH_AR` / `ARCH_AR_BOLD`).

| File | Description | Status |
| :--- | :--- | :--- |
| [ar.json](./i18n/ar.json) | Arabic architectural dictionary (UI/titleblock/schedule strings + 70+ room translations) | Active (`v2.2.0`) |
| [README.md](./i18n/README.md) | Guide for switching `-Language en|ar|bilingual` and adding custom languages | Docs (`v2.2.0`) |

### 8. Manual Schematic & Hand-Sketch Intake (`extensions/schematic-intake/`)
Stage 1.5 contract for starting from an architect's hand-drawn sketch (`PNG`/`JPG`/`PDF`) or rough `.dxf` schematic (`Import-SchematicDxf.ps1`).

| File | Description | Status |
| :--- | :--- | :--- |
| [README.md](./schematic-intake/README.md) | Stage 1.5 workflow (Path A visual sketch extraction + Path B deterministic `.dxf` import) | Docs (`v2.2.0`) |
| [schematic_intent.schema.json](./schematic-intake/schematic_intent.schema.json) | JSON Schema for `schematic-intent/1` (`locked_zones` vs `flexible_zones`) | Active (`v2.2.0`) |
| [schematic_intent.example.json](./schematic-intake/schematic_intent.example.json) | Example confirmed villa schematic intent with Arabic/English zones | Example (`v2.2.0`) |
