<p align="center">
  <img src="assets/logo.svg" alt="Architectural CAD Studio Logo" width="120" height="120" />
</p>

<h1 align="center">Architectural CAD Studio (<code>arch-cad-studio</code>)</h1>

<p align="center">
  <strong>Open-Source, Extensible, Cross-AI Multi-Agent Architectural Engineering &amp; Zero-Clash CAD Workflow</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL%20v3-blue.svg" alt="License: AGPL v3" /></a>
  <img src="https://img.shields.io/badge/AI%20Platforms-Antigravity%20%7C%20Claude%20Code%20%7C%20Gemini%20CLI%20%7C%20Cursor%20%7C%20Codex-0ea5e9" alt="Cross-AI Compatible" />
  <img src="https://img.shields.io/badge/Gate%200-14%20Core%20Invariants%20%2B%20CHK15%2B%20Hooks-10b981" alt="Gate 0 Clash Validator" />
</p>

---

## Mission & Anti-Exploitation Guarantee (GNU AGPLv3)

**Built for architects and engineers everywhere — free from corporate lock-in and proprietary exploitation.**

This plugin is licensed under the **[GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE)**:
- **100% Free for Engineers, Students & Engineering Offices:** Use it freely to design, validate, and draft real architectural projects. **Your architectural drawings (`.dwg`), schedules, and client PDFs belong 100% to you.**
- **Protected Against Corporate Exploitation & Closed SaaS:** No corporation or software vendor can take this workflow, modify it, or wrap it into a proprietary paid product or cloud SaaS platform without legally releasing **all modified source code back to the engineering community under AGPLv3**.

> **بالعربية:** هذا المشروع مفتوح المصدر لكل المهندسين والمكاتب الهندسية والطلاب مجانًا تحت رخصة **GNU AGPLv3**. مخططاتك ومشاريعك التي تصممها به ملك لك 100%، وفي نفس الوقت تمنع الرخصة قانونيًا أي شركة من احتكاره أو إغلاق تعديلاته أو تحويله لمنصة مدفوعة مغلقة دون إتاحة كامل كودها مفتوحًا للجميع.

---

## Why This Exists

Standard AI coding/design prompts fail on real architectural CAD drawings: walls don't merge, columns intrude into toilets or door swings, stairs reverse direction between floors, MEP shafts float inside rooms, fire doors hit inspection chambers, and internal draft tags leak onto client PDFs.

**Architectural CAD Studio** solves this with a deterministic, field-tested **7-Stage Multi-Agent Engineering Pipeline**:
1. **4 Parallel Specialist Subagents** (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) with a strict conflict precedence hierarchy.
2. **Single-Source-of-Truth `plan_spec.json`** read identically by both the validator and the CAD generator.
3. **Blocking Mathematical Gate 0 (`Validate-ArchPlan.ps1`)** enforcing **14 deterministic geometric invariants (`CHK01–CHK14`)** + automatic runtime discovery of community **`CHK15+` custom validators** (`extensions/validators/`).
4. **Seamless AutoCAD COM Drafting Engine** (exact 2D coordinate-compression wall merger with zero L/T seams, `IsQuiescent` protection for user's open drawings, DesignCenter sanitary blocks, synchronized Elevations, True-Cut Sections, and 4 Design Study Graphs).
5. **100% Overlapping 1:20 Visual Tile QA + Client-Clean Sanitization Gate** & lossless vector PDF packaging.
6. **Live Self-Evolution Protocol (`evolve-cad-plugin`)** allowing any AI or engineer to extend codes, typologies, CAD primitives, and clash validators during live work without breaking core scripts.

---

## Repository Structure

```text
architectural-cad-studio/
├── LICENSE                            # GNU Affero General Public License v3.0 (AGPL-3.0)
├── CONTRIBUTING.md                    # Open-source contribution & PR checklist
├── CHANGELOG.md                       # Living SemVer evolution history
├── plugin.json                        # Native Antigravity plugin manifest
├── .claude-plugin/plugin.json         # Claude Code plugin manifest
├── gemini-extension.json              # Gemini CLI extension manifest
├── .cursor/rules/arch-cad-studio.mdc  # Cursor IDE rule adapter
├── AGENTS.md                          # Universal Codex / repo agent instructions
├── rules/AGENTS.md                    # Antigravity always-on orchestration & safety rules
├── assets/logo.svg                    # Vector plugin emblem
├── agents/                            # 4 Native Specialist Subagents
│   ├── arch-planner.md
│   ├── sbc-code-auditor.md
│   ├── wetzone-circulation-specialist.md
│   └── clash-qa-auditor.md
├── skills/
│   ├── arch-cad-workflow/             # Core 7-stage pipeline, references/ & scripts/
│   ├── client-clean-delivery/         # 1:20 visual tile QA, sanitization & vector PDFs
│   └── evolve-cad-plugin/             # Live AI self-evolution & safe extension protocol
├── extensions/                        # Modular Drop-In Extension Registry
│   ├── codes/                         # Regional building codes (includes Saudi SBC + Al-Madinah)
│   ├── templates/                     # Building typologies (includes Mixed-Use Commercial/Warehouse)
│   ├── blocks/                        # Auto-loaded PowerShell AutoCAD primitive packs
│   └── validators/                    # Auto-discovered Gate 0 clash hooks (CHK15+)
└── adapters/                          # Reference cross-AI adapter templates
```

---

## Quick Start Across AI Platforms

### 1. Google Antigravity (Native Plugin)
Clone directly into your Antigravity plugins directory:
```powershell
git clone https://github.com/ibrahim119-IN/architectural-cad-studio.git "$env:USERPROFILE\.gemini\config\plugins\arch-cad-studio"
```
All **3 skills**, **4 native specialist subagents**, and **`rules/AGENTS.md`** activate automatically.

### 2. Claude Code
```bash
git clone https://github.com/ibrahim119-IN/architectural-cad-studio.git
claude --plugin-dir ./architectural-cad-studio
```

### 3. Gemini CLI
```bash
git clone https://github.com/ibrahim119-IN/architectural-cad-studio.git
gemini extensions link ./architectural-cad-studio
```

### 4. Cursor IDE
Copy `.cursor/rules/arch-cad-studio.mdc` into your project workspace (or open this repository directly).

### 5. OpenAI Codex / ChatGPT / Claude / LangGraph / CrewAI
Pass [`adapters/universal/PORTABLE_BOOTSTRAP.md`](adapters/universal/PORTABLE_BOOTSTRAP.md) along with the cloned repository path.

---

## Extending & Evolving the Plugin Live

Any engineer or AI agent can expand `arch-cad-studio` cleanly without touching core scripts — see [`skills/evolve-cad-plugin/SKILL.md`](skills/evolve-cad-plugin/SKILL.md) and [`CONTRIBUTING.md`](CONTRIBUTING.md):

| Extension Type | Drop-In Folder | Auto-Loaded? |
| :--- | :--- | :--- |
| New regional/municipal building code | `extensions/codes/<country>-<city>.md` | Loaded in Stage 1 & by `sbc-code-auditor` |
| New building typology blueprint | `extensions/templates/<typology>.md` | Loaded in Stage 1 & by `arch-planner` |
| New AutoCAD COM primitive pack | `extensions/blocks/<pack>.ps1` | Auto-loaded via `Get-ArchBlockExtensionPaths` |
| New Gate 0 clash check (`CHK15+`) | `extensions/validators/CHK<NN>_<slug>.ps1` | **Auto-executed by `Validate-ArchPlan.ps1`** |

---

## Requirements (For Automated AutoCAD Drafting & PDF Merge)
- **Mathematical Gate 0 (`Validate-ArchPlan.ps1`):** Windows PowerShell 5.1+ (zero external dependencies).
- **AutoCAD COM Drafting Scripts (`cad_*.ps1`):** Windows + Autodesk AutoCAD (tested on AutoCAD 2027).
- **Lossless Multi-Page Vector PDF Merger (`merge_pdfs.mjs`):** Node.js + `pdf-lib` (`npm install pdf-lib`).

---

## Contributing

Contributions from architects, civil/MEP engineers, and AI builders are warmly welcome! Read [`CONTRIBUTING.md`](CONTRIBUTING.md) and submit a Pull Request to share your regional building codes, typology playbooks, CAD block packs, or `CHK15+` validators with engineers worldwide.
