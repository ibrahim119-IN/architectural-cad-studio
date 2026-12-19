---
name: evolve-cad-plugin
description: >-
  Self-Evolution and Extension Protocol for Architectural CAD Studio
  (arch-cad-studio). Use this skill whenever an AI agent discovers a new
  regional/municipal building code, a new building typology, a reusable CAD
  primitive/block, a new mathematical clash invariant (CHK15+), or a field
  troubleshooting lesson during live architectural work — or when the user asks
  to expand, upgrade, or customize the plugin safely without breaking core
  functionality.
---

# Plugin Self-Evolution & Safe Extension Protocol (`evolve-cad-plugin`)

This plugin is architected to **grow smarter with every real project** — regardless of which AI model or agent platform is running it.

> **User approval is mandatory.** Changing the plugin changes how every future project is checked. Never write, rename, or delete files in the plugin folder on your own initiative: first show the user exactly what you propose to add (file path + full content or a diff) and wait for an explicit "yes". New `.ps1` files are executable code that Gate 0 runs automatically — say so when you propose one.

Follow this strict engineering contract whenever adding new capabilities so you **never break backward compatibility** or bloat core instructions.

---

## 1. Choose the Right Extension Point (Zero Core Hacks!)

| What You Discovered During Live Work | Exact Target Location (Relative to Plugin Root) | Auto-Loaded? |
| :--- | :--- | :--- |
| New country / city building code or urban identity (e.g., Riyadh, Jeddah, Dubai DM, Egypt, IBC) | `extensions/codes/<country>-<city>.md` (clone `_TEMPLATE.md`) | Read in Stage 1 & by `sbc-code-auditor` |
| New building typology blueprint (e.g., `residential-villa.md`, `medical-clinic.md`, `mosque.md`, `mixed-tower.md`) | `extensions/templates/<typology>.md` (clone `_TEMPLATE.md`) | Read in Stage 1 & by `arch-planner` |
| New reusable AutoCAD COM primitive or DesignCenter block wrapper (e.g., `hospital_beds.ps1`, `furniture_pack.ps1`, `parking_ramps.ps1`) | `extensions/blocks/<pack_name>.ps1` (clone `_TEMPLATE.ps1`) | **YES — Auto-loaded via `Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }`!** |
| New mathematical clash check for Gate 0 (e.g., `CHK15_furniture_aisles.ps1`, `CHK16_ramp_headroom.ps1`, `CHK17_ic_door_clearance.ps1`) | `extensions/validators/CHK<NN>_<slug>.ps1` (clone `_TEMPLATE_CHK15.ps1`) | **YES — Auto-executed by `Validate-ArchPlan.ps1`!** |
| New field bug, architectural trap, or AutoCAD/PowerShell fix | Append numbered item to `skills/arch-cad-workflow/references/lessons-learned.md` | Referenced by all agents |
| New specialist discipline (e.g., Structural Engineer, MEP/HVAC Specialist, Landscape/Facade Designer) | `agents/<specialist-name>.md` (portable frontmatter: `name` + `description` only) + a matching copy in `adapters/antigravity/agents/` | Discovered by platforms that read `agents/`; others run it as a sequential pass |

---

## 2. Hard Safety Rules Before Modifying Anything
1. **Extend, Don't Mutate Core Unless Fixing a Proven Bug:** Prefer dropping a modular file into `extensions/` over rewriting core `Validate-ArchPlan.ps1` (`CHK01`–`CHK14`) or `cad_arch_primitives.ps1`.
2. **Never Leave Broken Templates Active:** Files starting with `_` (like `_TEMPLATE.ps1` or `_TEMPLATE_CHK15.ps1`) are automatically skipped by loaders. Give real active extensions clean non-underscore names (e.g., `CHK15_furniture_aisles.ps1`, `furniture_primitives.ps1`).
3. **Respect PowerShell 5.1 Compatibility:** Any `.ps1` extension MUST run cleanly on **Windows PowerShell 5.1** (no PowerShell 7+ syntax like `??`, `&&`, ternary `?:`; never shadow `$host` or `R`; always cast `[double]` in `[Math]::Min/Max`; never call raw `exit` inside dot-sourced files — use `return` or `Add-Err`!).
4. **Respect `plugin.json` Strict Schema:** When bumping `"version"` in `plugin.json`, **NEVER** add unknown top-level keys (valid keys only: `name`, `displayName`, `version`, `description`, `logo`, `suggestedPrompts`, `author`, `homepage`, `repository`, `disabled`).
5. **Respect `rules/AGENTS.md` Budget:** Keep `rules/AGENTS.md` plain markdown (NO YAML frontmatter) and ultra-concise (`< 3 KB`) so it never bloats unrelated conversations. Put detailed domain rules inside `extensions/` or `skills/`.

---

## 3. Step-by-Step Self-Evolution Workflow

### Step A — Propose, Get Approval, Then Author the Modular Extension
- Show the user the proposed file(s) and wait for approval (see the note at the top).
- Copy the matching `_TEMPLATE` file in `extensions/<category>/`.
- Fill in concrete, verifiable rules, exact dimensions/units (`meters`), citations, or deterministic PowerShell code.
- Update `extensions/README.md` index table so every future AI immediately sees the new module.

### Step B — Update Version & Evolution Log
1. Bump `"version"` in `plugin.json` using **SemVer**:
   - **PATCH (`1.0.x`)**: Bug fix, lesson learned, checklist clarification.
   - **MINOR (`1.x.0`)**: New regional code pack, typology template, CAD block pack, `CHK15+` validator, or specialist agent.
   - **MAJOR (`x.0.0`)**: Breaking change to `plan_spec.json` schema or core pipeline stages.
2. Add a concise dated entry in `CHANGELOG.md` explaining **what was added, why (which real project triggered it), and how it was verified**.

### Step C — Mandatory Regression Verification (BLOCKING!)
Run the bundled regression suite from the plugin root (works on Windows PowerShell 5.1 and PowerShell 7+):
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<plugin_root>/tests/Run-Tests.ps1"
# or: pwsh -NoProfile -File "<plugin_root>/tests/Run-Tests.ps1"
```
It checks, and must end with `ALL TESTS PASSED` and exit code `0`:
1. Every manifest (`plugin.json`, `.claude-plugin/plugin.json`, `gemini-extension.json`, `adapters/*`) parses as JSON and carries the **same version**.
2. Every `.ps1` in the repository parses with zero syntax errors.
3. `AGENTS.md` and `rules/AGENTS.md` are identical, and portable `agents/*.md` keep the `name` + `description`-only frontmatter.
4. Gate 0 returns PASS for every `examples/*.pass.json` and FAIL with the expected check id for every `examples/*.fail.json` — including any new `CHK15+` validator you added.

When you add a new `CHK15+` validator, also add an `examples/<name>.fail.json` that it must catch.
Bump `"version"` in **every** manifest listed in step 1 — the suite fails if they differ.

---

## 4. Reporting an Evolution to the User
After evolving the plugin during a project, briefly inform the user in 2–3 lines:
- What new capability/extension was added (with a clickable `file:///` link).
- The new plugin version (`v1.x.y`).
- Confirmation that `tests/Run-Tests.ps1` passed.
