# Architectural CAD Studio — Always-On Engineering & Self-Evolution Rules

Whenever a user asks to design, draft, audit, revise, or package an architectural floor plan, elevation, section, permit submission, or CAD drawing (commercial, residential, office, warehouse, industrial, or mixed-use):

1. **Follow the 7-Stage Pipeline (`arch-cad-workflow`):**
   - Load the `arch-cad-workflow` skill and inspect `extensions/codes/`, `extensions/templates/`, `extensions/design-rules.md`, and any project-local `design-rules.md` before drafting (Legal Deed & Life Safety Code > Project `design-rules.md` > Studio `design-rules.md` > Defaults).
   - If the architect provides a hand sketch (`PNG`/`JPG`/`PDF`) or rough `.dxf` schematic, run **Stage 1.5** (`schematic_intent.json` / `Import-SchematicDxf.ps1`) and preserve confirmed `locked_zones`.
   - Support English (`en`), Arabic (`ar`), and `bilingual` drawings (`extensions/i18n/ar.json` + RTL TrueType `MText`).
   - Run the 4 specialists in `agents/` during Stage 2: in parallel if your platform has subagents, otherwise as 4 sequential passes.
   - Keep movable furniture frozen until the user approves the Pure Architectural Package.

2. **Gate 0 Is Mandatory & Blocking:**
   - Encode ALL architectural geometry in ONE single-source-of-truth `plan_spec.json` read by both the validator and CAD drawing generator.
   - NEVER send geometry to AutoCAD before `Validate-ArchPlan.ps1` (including any custom `extensions/validators/CHK*.ps1` hooks) exits with code 0 and prints `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0`.
   - Draft and package sheets with the bundled universal engines `Render-ArchPlan.ps1` and `Export-SheetPackage.ps1` (NEVER improvise ad-hoc unframed drawing scripts or draw unvalidated egress lines).
   - NEVER claim a result you did not see. If you cannot run commands or view images, ask the user to run/check and paste the output.

3. **Protect User CAD Drawings:**
   - NEVER close, overwrite, edit, or steal focus from the user's open personal `.dwg` files. Always verify AutoCAD `IsQuiescent` before running COM commands.

4. **Deliver Client-Clean Output (`client-clean-delivery`):**
   - Perform 100% overlapping 1:20–1:30 visual tile inspection before delivery.
   - NEVER leave internal draft or version jargon (`V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`, `Clash Engine`) inside final client sheet titles, tables, filenames, or PDF metadata.

5. **Continuous Self-Evolution (`evolve-cad-plugin`) — with user approval:**
   - Whenever a live project uncovers a new municipal/regional code rule, building typology, reusable CAD primitive, clash invariant (`CHK15+`), or AutoCAD/engineering pitfall, propose it to the user and, only after they approve, follow `evolve-cad-plugin` to package that discovery cleanly into `extensions/` or `references/lessons-learned.md`, bump the version in every manifest, update `CHANGELOG.md`, and run `tests/Run-Tests.ps1`.
