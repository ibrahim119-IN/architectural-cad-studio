# Custom Gate 0 Clash Validators (`extensions/validators/`)

`Validate-ArchPlan.ps1` automatically discovers and executes every `*.ps1` script placed in this directory whose filename does **NOT** start with `_` (for example: `CHK15_furniture_aisles.ps1`, `CHK16_ic_door_clearance.ps1`, `CHK17_hospital_corridors.ps1`).

## Runtime Environment Exposed to Every Custom Validator
When `Validate-ArchPlan.ps1` dot-sources your extension script, the following variables and geometric helpers are already in scope:

- **`$spec`** — Full parsed JSON object from `plan_spec.json`
- **`$tol`** — `$spec.project.tolerances`
- **`$floorsById`** — Hashtable mapping floor IDs (`"GF"`, `"FF"`, etc.) to their floor objects
- **`Add-Err <CheckId> <Floor> <Entities> <Message>`** — Records a **blocking ERROR** (causes Gate 0 to FAIL and abort CAD drafting)
- **`Add-Warn <CheckId> <Floor> <Entities> <Message>`** — Records a non-blocking warning
- **Geometric Helpers:**
  - `New-RectObj $x1 $y1 $x2 $y2`
  - `Expand-Rect $rect $pad`
  - `Test-RectOverlap $rectA $rectB [$eps]`
  - `Get-RectOverlapArea $rectA $rectB`
  - `Get-RectOverlapDims $rectA $rectB`
  - `Test-RectInsideAny $rect $containerRects [$eps]`

## Guardrails for Custom Validators
1. **Graceful Optional Fields:** Always check `if ($null -eq $fl.your_array) { continue }` so your custom check never crashes older `plan_spec.json` files that don't include that optional array!
2. **Run on PowerShell 5.1 and 7+:** No PowerShell 7-only syntax (`??`, `&&`, `?:`, `Sort-Object -Stable`). Always cast `[double]` in `[Math]::Min/Max`.
3. **Never Call `exit`:** Use `Add-Err` / `Add-Warn` and `return` so all other custom validators still run and report every defect in a single pass.
4. **Read-Only:** A validator only reads `$spec` and reports with `Add-Err` / `Add-Warn`. No network, no process launching, no file writes — validators run automatically on every user's machine (see the security review in `CONTRIBUTING.md`).
5. **Update Index & Regression Test:** Follow `skills/evolve-cad-plugin/SKILL.md`: register your check in `extensions/README.md`, add an `examples/<name>.fail.json` it must catch, bump the version in every manifest, log in `CHANGELOG.md`, and run `tests/Run-Tests.ps1`.
