# Contributing to Architectural CAD Studio (`arch-cad-studio`)

Welcome! This project exists **for architects and engineers everywhere** — free from proprietary vendor lock-in and protected under the **GNU Affero General Public License v3.0 (AGPL-3.0)**.

Because it is licensed under **AGPLv3**:
- **Individual engineers, students, researchers, and engineering offices** are 100% free to use it in real projects (your architectural plans, DWGs, and client PDFs belong strictly to you).
- **Companies and SaaS platforms** cannot take this work, close it off, or monetize modified cloud versions without releasing their full source code back to the engineering community under AGPLv3.

---

## High-Impact Contributions Needed From Engineers & AI Agents

Every contribution drops cleanly into `extensions/` without modifying core engine scripts:

1. **Regional & Municipal Building Code Packs (`extensions/codes/`):**
   - Clone `extensions/codes/_TEMPLATE.md` to add your city/country code (e.g., Riyadh, Jeddah, Dubai DM, Egypt, UK Part B/M, IBC, Eurocode, India NBC).
2. **Building Typology Blueprints (`extensions/templates/`):**
   - Clone `extensions/templates/_TEMPLATE.md` for residential villas, outpatient clinics, mosques, schools, hotels, industrial warehouses, or high-rise towers.
3. **Custom Gate 0 Clash Validators (`extensions/validators/CHK15+`):**
   - Clone `extensions/validators/_TEMPLATE_CHK15.ps1` to encode mathematical clash/ergonomic checks (e.g., furniture aisle widths, hospital corridor turning radii, basement parking ramp clearances).
   - `Validate-ArchPlan.ps1` auto-discovers every non-underscore `CHK*.ps1` script!
4. **CAD Primitive & Block Packs (`extensions/blocks/`):**
   - Clone `extensions/blocks/_TEMPLATE.ps1` to contribute reusable AutoCAD COM primitives or DesignCenter block wrappers.
5. **Real-World Engineering & CAD Pitfalls (`skills/arch-cad-workflow/references/lessons-learned.md`):**
   - Share field-verified architectural, code, or CAD automation bugs and their deterministic fixes.

---

## Pull Request Checklist (Mandatory Before Submitting)

1. **Zero Client / Private Data:** Never commit real client names, deed numbers, survey IDs, GPS coordinates, local machine paths, or private drawings.
2. **Keep Core Backwards-Compatible:** Prefer modular files inside `extensions/` over modifying core `CHK01–CHK14` logic.
3. **PowerShell 5.1 Compatibility:** All `.ps1` files must parse cleanly under Windows PowerShell 5.1 (no `??`, `&&`, or ternary `?:`; never shadow `$host` or alias `R`; never call raw `exit` inside extensions).
4. **Verify Syntax & JSON Before Opening a PR:**
   ```powershell
   # Validate JSON manifests
   Get-ChildItem -Recurse -Filter "*.json" | ForEach-Object { $null = Get-Content -Raw $_.FullName | ConvertFrom-Json }

   # Parse-check all PowerShell scripts
   Get-ChildItem -Recurse -Filter "*.ps1" | ForEach-Object {
     $errs = $null
     [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$errs)
     if ($errs.Count -gt 0) { throw "Syntax error in $($_.FullName): $($errs[0].Message)" }
   }
   ```
5. **Update Indexes & Changelog:** Register new extensions in `extensions/README.md` and note your change in `CHANGELOG.md`.
6. **License Agreement:** All contributions are submitted under the same **GNU AGPLv3** license (`LICENSE`).
