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

## Security Review for Code Contributions (Maintainers)
Files in `extensions/validators/` and `extensions/blocks/` are **executable PowerShell that runs automatically** on every user's machine (Gate 0 loads every non-underscore validator; drafting scripts load every block pack). Before merging any `.ps1`:
- Read every line. Reject network access (`Invoke-WebRequest`, `Net.WebClient`, `Start-BitsTransfer`), process launching (`Start-Process`, `cmd /c`), `Invoke-Expression`, encoded/obfuscated strings, registry or environment changes, and any file write or delete outside the project output folder.
- Validators should only read `$spec` and call `Add-Err` / `Add-Warn`.
- Prefer small, single-purpose files that are easy to review.

---

## Pull Request Checklist (Mandatory Before Submitting)

1. **Zero Client / Private Data:** Never commit real client names, deed numbers, survey IDs, GPS coordinates, local machine paths, or private drawings.
2. **Keep Core Backwards-Compatible:** Prefer modular files inside `extensions/` over modifying core `CHK01–CHK14` logic.
3. **PowerShell 5.1 + 7 Compatibility:** All `.ps1` files must run under both Windows PowerShell 5.1 and PowerShell 7+ (no `??`, `&&`, ternary `?:`, or `Sort-Object -Stable`; never shadow `$host` or alias `R`; never call raw `exit` inside extensions).
4. **Platform-Neutral Instructions:** Skills, agents, and references must not depend on one AI product's tool names. Describe the capability ("run this command", "open each PDF page") and give the fallback when the platform lacks it. Portable `agents/*.md` frontmatter holds only `name` and `description`; platform-specific variants go in `adapters/<platform>/`.
5. **Run the Regression Suite Before Opening a PR:**
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/Run-Tests.ps1
   # or on any OS: pwsh -NoProfile -File tests/Run-Tests.ps1
   ```
   A new `CHK15+` validator must come with an `examples/<name>.fail.json` that it catches.
6. **Update Indexes & Changelog:** Register new extensions in `extensions/README.md` and note your change in `CHANGELOG.md`.
7. **License Agreement:** All contributions are submitted under the same **GNU AGPLv3** license (`LICENSE`).
