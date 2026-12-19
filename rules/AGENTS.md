# Architectural CAD Studio — Always-On Engineering & Self-Evolution Rules

Whenever a user asks to design, draft, audit, revise, or package an architectural floor plan, elevation, section, permit submission, or CAD drawing (commercial, residential, office, warehouse, industrial, or mixed-use):

1. **Follow the 7-Stage Pipeline (`arch-cad-workflow`):**
   - Load the `arch-cad-workflow` skill and inspect `extensions/codes/` + `extensions/templates/` for any matching regional code or building typology before drafting.
   - Coordinate all 4 specialist subagents (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) in parallel during Stage 2 (or sequentially as 4 passes on single-agent platforms).
   - Keep movable furniture frozen until the user approves the Pure Architectural Package.

2. **Gate 0 Is Mandatory & Blocking:**
   - Encode ALL architectural geometry in ONE single-source-of-truth `plan_spec.json` read by both the validator and CAD drawing generator.
   - NEVER send geometry to AutoCAD before `Validate-ArchPlan.ps1` (including any custom `extensions/validators/CHK*.ps1` hooks) returns `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0`.

3. **Protect User CAD Drawings:**
   - NEVER close, overwrite, edit, or steal focus from the user's open personal `.dwg` files. Always verify AutoCAD `IsQuiescent` before running COM commands.

4. **Deliver Client-Clean Output (`client-clean-delivery`):**
   - Perform 100% overlapping 1:20–1:30 visual tile inspection before delivery.
   - NEVER leave internal draft or version jargon (`V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`, `Clash Engine`) inside final client sheet titles, tables, filenames, or PDF metadata.

5. **Continuous Self-Evolution (`evolve-cad-plugin`):**
   - Whenever a live project uncovers a new municipal/regional code rule, building typology, reusable CAD primitive, clash invariant (`CHK15+`), or AutoCAD/engineering pitfall, invoke the `evolve-cad-plugin` skill to package that discovery cleanly into `extensions/` or `references/lessons-learned.md`, bump `plugin.json` version, update `CHANGELOG.md`, and run a Gate 0 regression test — without breaking existing core scripts.
