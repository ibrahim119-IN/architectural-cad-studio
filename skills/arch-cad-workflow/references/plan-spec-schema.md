# `plan_spec.json` — Complete Field Reference

`plan_spec.json` is the single source of truth read by both Gate 0 (`Validate-ArchPlan.ps1`) and the CAD drafting scripts.
Start from [`examples/plan_spec.example.json`](../../../examples/plan_spec.example.json) (a two-storey shop + office that passes Gate 0) and extend it.

## Conventions
- **Units:** meters. **Axes:** plan X to the right, plan Y up (north of the drawing), origin anywhere you like.
- **Rect:** an object with `x1, y1, x2, y2` where `x2 > x1` and `y2 > y1` (axis-aligned bounding box).
- **ids:** every element needs an `id` that is unique on its floor. Floor ids must be unique in the file.
- Unknown keys are ignored, so you can store your own metadata (e.g. `"_notes"`).

## Top Level
| Field | Required | Meaning |
| :--- | :--- | :--- |
| `schema_version` | recommended | `"6.0"` |
| `option_code` | optional | Proposal letter, e.g. `"A"`, `"B"` |
| `project` | **yes** | See below |
| `floors` | **yes** | Non-empty array of floors |
| `site` (or `_site`) | optional | Site data read by `CHK19` & `Render-ArchPlan.ps1`: `streets` `[{ side: "S"|"N"|"E"|"W", width_m, name }]` (supports corner / multi-street plots), `street_width_m`, `north_azimuth_deg`, `section_AA_x`, `section_BB_y` (triggers Side Elevation & Cross-Section `A-202`), `parking` `[{ x1,y1,x2,y2 }]`, `neighbors` `{ N, E, W, S }`, `truck` `{ L, W, R_outer, ref_point, wheelbase, front_overhang, rear_overhang, path_fwd, path_rev, path_out }`, `sewer_route` `[[x,y],...]`, `sewer_branches` `[[[x,y],...],...]`, `inspection_chambers` `[{ id, cx, cy, s, cover }]`, `tanks` `[{ id, x1, y1, x2, y2, depth_m }]` |
| `sheet_layout` (or `_sheet_layout`) | optional | Sheet framing metadata checked by `CHK22`: `{ min_fill_ratio: 0.55, sheets: [{ id, paper_w, paper_h, content_w, content_h, items: [{ id, x1, y1, x2, y2 }] }] }` |

## `project`
| Field | Required | Meaning |
| :--- | :--- | :--- |
| `name`, `deed`, `survey` | optional | Labels / document references |
| `plot_bounds` | recommended | Rect of the legal plot bounding box |
| `plot_polygon` | optional | Ordered `[[x,y], ...]` vertices for non-rectangular, chamfered, corner, or irregular plots; used for exact Shoelace plot area, legal boundary drawing, angled edge dimensioning, and Survey Coordinates table |
| `typology` | optional | `"villa"`, `"residential"`, `"clinic"`, `"office"`, or `"mixed_use"` (auto-inferred from room names if omitted); drives Elevation styling, Study Graph panels, and BUA program breakdown |
| `code_profile` | optional | Custom code rules object `{ name, max_gf_coverage_pct, max_ff_coverage_pct, max_egress_m, parking_ratio_desc, parking_demand_count }` used by Study Graphs & Survey Notes |
| `facade_palette` | optional | Custom elevation/material ratio object `{ style_title, primary_label, primary_pct, accent1_label, accent1_pct, accent2_label, accent2_pct, notes: [...] }` |
| `setbacks` | optional | 4-sided setback object `{ N, S, E, W }` in meters (falls back to `front_setback_y` / `front_setback_x`) |
| `include_roof_plan` | optional | `true` automatically adds Sheet `A-10R` (Roof & Drainage Plan) |
| `ground_floor_id` | optional | Floor entered from `EXTERIOR` (default `"GF"`). All other floors are entered from the vertical core. |
| `front_setback_y` | optional | Y of the front setback line (informational) |
| `ff_max_overhang_y` | needed if any window has `roshan_depth_m` | Lowest Y a projecting Roshan/bay may reach (CHK14C) |
| `tolerances` | **yes — every field below** | Thresholds used by the checks |

### `project.tolerances` (all mandatory, positive numbers)
| Field | Typical | Used by |
| :--- | :--- | :--- |
| `wall_join_m` | `0.002` | wall merging |
| `col_align_m` | `0.06` | CHK14A column stacking between floors |
| `min_wall_nib_m` | `0.10` | CHK03 solid wall on both sides of an opening |
| `min_sliver_gap_m` | `0.20` | sliver detection |
| `col_fixture_clearance_m` | `0.02` | CHK05 column vs fixture |
| `default_door_approach_m` | `0.85` | CHK02 clear approach on both sides of a door |
| `ada_pull_approach_m` / `ada_push_approach_m` | `1.50` / `1.20` | CHK02 for `is_ada` doors |
| `ada_pull_latch_m` | `0.45` | CHK02 pull-side latch clearance |
| `min_toilet_side_m` | `0.40` | CHK09D toilet centerline to side |
| `ada_toilet_wall_side_min_m` / `ada_toilet_wall_side_max_m` | `0.405` / `0.455` | CHK09D ADA toilet side wall |
| `ada_toilet_clear_width_m` / `ada_toilet_clear_depth_m` | `1.525` / `1.42` | CHK09E ADA transfer space |
| `min_fixture_front_m` | `0.60` | CHK09E clear space in front of fixtures |
| `max_egress_travel_m` | `23.0` | egress reference value |
| `allowed_wall_thicknesses_m` | `[0.15, 0.20, 0.25, 0.30]` | CHK12D (non-empty list) |
| `min_flight_width_m` | optional, default `1.12` | CHK18 (half of it must stay clear on a landing a door swings over) |

## Floor
| Field | Required | Meaning |
| :--- | :--- | :--- |
| `id` | **yes** | e.g. `GF`, `FF`, `B1`, `F2` |
| `ffl_m` | recommended | Finished floor level (negative for basements, e.g. `-3.20`). Floors are paired bottom-to-top by `ffl_m` for stacking checks (CHK14A/B); without it, file order is used. |
| `floor_to_floor_h_m` | needed if the floor has stairs | Used for riser height (CHK12B), Elevation, and Section stacking |
| `typical_count` | optional | Integer `>= 1` (default `1`) for repeated typical floors in multi-storey buildings; multiplies BUA, opening schedule quantities, and stacks repeated storeys automatically in Elevation & Section |
| `is_basement` | optional | `true` marks a subterranean floor (also auto-detected when `ffl_m < -0.1`); excluded from above-grade Elevation & GF coverage while drawn below grade in Section with basement slab/footings |
| `allowed_envelope_rects` | **yes, non-empty** | Rects where building is allowed (plot minus setbacks, plus legal overhangs). Every wall and column must lie inside their union (CHK14C). |
| `walls` | **yes, non-empty** | Rects of solid wall. Thickness = the shorter side; must be in `allowed_wall_thicknesses_m`. Leave a gap in the wall where an opening is. Optional `_fire_rating` (e.g. `"2HR"`); once any wall has one, every wall around a stair or 2-hr room must have one (CHK16). |
| `columns` | optional | `{ id, cx, cy, w, d }` — center + size along X (`w`) and Y (`d`) |
| `doors` | optional | See Doors |
| `windows` | optional | Rect + `id`, `tag`, `orientation` (`H`/`V`), `host_type`; optional `roshan_depth_m` |
| `rolling_shutters` | optional | Same shape as windows |
| `shafts` | optional | Rect + `id`, `stack_id` (same `stack_id` on consecutive floors must line up within 5 cm; a stack must continue on every floor above it — CHK15) |
| `elevator` | optional object | `id`, `shaft_clear` (rect), `cab` (rect), `counterweight` (rect), `lobby_clear` (rect, ≥ 1.50 × 1.50), `door_opening` (rect + `orientation`) |
| `stairs` | optional | `{ id, total_risers, enclosure_clear: rect, flights: [rect + id, width_m, tread_m], landings: [rect + id] }` |
| `ramps` | optional | Rect + `id`, `run_axis` (`X`/`Y`), `rise_m`, `clear_width_m`, `top_landing` (rect), `bot_landing` (rect) |
| `fixtures` | optional | See Fixtures |
| `ada_circles` | optional | `{ id, cx, cy, radius_m }` (radius 0.75 for a Ø1.50 m turning circle) |
| `corridors` | optional | `{ id, min_width_m, rects: [rect] }` |
| `driveways` | optional | Rect + `id` |
| `rooms` | optional | `{ id, name, rects: [rect], requires_access: true/false, is_outdoor?: true/false, label_pos?: { x, y } }` — clear interior (or open roof terrace/garden when `is_outdoor: true`, excluded from indoor BUA & section cut slabs); used for reachability (CHK13) and collision-free room labels (`Find-ClearRoomLabelPos`). On non-ground floors, room ids containing `STAIR`, `CORRIDOR`, `ELEV` or `CORE` are the entry points. |
| `egress_paths` | optional | `{ id, points: [[x,y], ...], max_length_m }` — must not cut walls/columns; length ≤ `max_length_m` (CHK14D). CAD renderers must draw egress arrows strictly from this array. |
| `annotations` | optional | `{ id, x, y, text, height_m, max_width_m, allow_wall_overlap? }` — checked for pairwise label overlap and wall overlap by `CHK22`. |

## Doors
| Field | Required | Values |
| :--- | :--- | :--- |
| `id`, `tag` | **yes** | `tag` is the label on the drawing (`D1`, `FD2`, `FE1` …) |
| `x1, y1, x2, y2` | **yes** | The opening rect (the gap in the host wall, full wall thickness) |
| `orientation` | **yes** | `H` = door in a wall running along X; `V` = in a wall running along Y |
| `type` | **yes** | `single`, `double`, `gate`, `sliding`, `portal` |
| `swing` | swinging doors | `H`: `UP` / `DOWN`. `V`: `LEFT` / `RIGHT` (the side the leaf opens towards) |
| `hinge` | `single` doors | `H`: `LEFT` / `RIGHT`. `V`: `TOP` / `BOT` |
| `host_type` | optional | `wall` (default), `storefront` or `gate` (skips the nib check) |
| `is_ada` | optional | `true` enables ADA approach, latch and clear-width checks |
| `connects` | optional | `[roomIdA, roomIdB]`, use `EXTERIOR` for outside (CHK13) |
| `tag_pos` | optional | `{ x, y, r }` door tag bubble (CHK12E) |
| `spec_desc` | optional | Custom door/window/shutter specification description shown verbatim in Sheet `A-401` and `A-000` opening schedules |
| `jamb_m`, `leaf_thick_m` | optional | Defaults `0.05`, `0.045` |

Two ground-floor doors tagged `FE1` and `FE2`, plus an envelope rect with `id: "GF_WAREHOUSE"`, enable the warehouse exit-separation check.

## Fixtures
| Field | Meaning |
| :--- | :--- |
| `id`, `kind` | Built-in architectural fixture kinds rendered in plan: `toilet`, `vanity` (1 or 2 oval basins + mirror line on `TOP`/`BOT`/`LEFT`/`RIGHT`), `shower` (tiled walk-in shower tray + drain + diagonal slope lines + glass screen), `tub` / `bathtub` (built-in alcove bathtub), `jacuzzi` / `spa` (recessed spa tub with bench + jets + drain), `kitchen_counter` (countertop slab + double stainless sink + 4-burner cooktop; optional booleans `with_sink`, `with_cooktop`), `washer` / `laundry` (washer/dryer unit), `counter`, or any custom kind |
| `body_rect` | Rect of the fixture body |
| `wall_face` | Which side of the fixture the backing wall is on: `TOP`, `BOT`, `LEFT`, `RIGHT` |
| `anchor_x` / `anchor_y` | Wall face coordinate (`anchor_y` for TOP/BOT, `anchor_x` for LEFT/RIGHT) |
| `is_ada`, `transfer_side` | ADA toilet; `transfer_side` = `LEFT`/`RIGHT`. The ADA transfer-space check currently runs for `wall_face: TOP` only; other faces produce a `CHK09E_ADA_NOT_CHECKED` warning. |
| `grab_bars` | Optional array of rects |

## Gate 0 Results
- Exit code `0` and `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0` = pass. Exit code `1` = fail.
- `CHK00_*` = the spec itself is incomplete or malformed; geometry checks do not run until it is fixed.
- `CHK01`–`CHK14` = core geometric clash invariants; `CHK15`–`CHK22` = stack, fire, ADA, landing, truck/sewer & schedule/layout validators; `CHK23`–`CHK26` = architectural design quality invariants (room proportions, daylighting & blind-wall ban, pass-through & WC privacy adjacency, vertical facade window alignment).
- `-ReportPath` writes the same result as JSON (`status`, `errors[]`, `warnings[]`, `extensions_loaded`).
