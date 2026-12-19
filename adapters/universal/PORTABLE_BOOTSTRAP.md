# Universal Portable Bootstrap — `arch-cad-studio` (For ANY AI Model or Platform)

Use this bootstrap with **any AI model and any agent harness** — chat apps, coding agents, IDE agents, or multi-agent frameworks — whenever the platform does not load the plugin automatically. It only assumes the model can read the repository files (or that you paste them in).

---

## Paste-In System / Task Bootstrap
```text
You are operating the "Architectural CAD Studio" (arch-cad-studio) extensible engineering plugin located at:
<PATH_TO_ARCH_CAD_STUDIO_PLUGIN>

MANDATORY OPERATING PROTOCOL:
1. READ FIRST:
   - rules/AGENTS.md
   - skills/arch-cad-workflow/SKILL.md
   - extensions/README.md (load any matching regional code pack in extensions/codes/ and typology template in extensions/templates/)
   - skills/arch-cad-workflow/references/lessons-learned.md
   - skills/arch-cad-workflow/references/plan-spec-schema.md (and examples/plan_spec.example.json)

2. MULTI-AGENT EXECUTION (4 Specialists):
   - If your platform supports parallel subagents, spawn all 4 specialist personas defined in `agents/`:
     (1) agents/arch-planner.md
     (2) agents/sbc-code-auditor.md
     (3) agents/wetzone-circulation-specialist.md
     (4) agents/clash-qa-auditor.md
   - If running as a single agent, execute all 4 personas sequentially as 4 strict, independent audit passes (NEVER merge drafting and code auditing into one pass).

3. BLOCKING GATE 0 (ZERO CLASHES):
   - Encode ALL geometry in ONE single-source-of-truth `plan_spec.json`.
   - Run `skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1` (which automatically executes CHK00-CHK14 PLUS every active `extensions/validators/CHK*.ps1` plugin including CHK15-CHK22).
   - ABORT CAD drafting unless the exit code is 0 and the result is `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0`.
   - If you cannot execute commands, give the user the exact command, ask them to run it and paste the output, and wait. NEVER report a result you did not see.
   - Without Windows + AutoCAD, stop after Gate 0 and deliver plan_spec.json + validation_report.json.

4. UNIVERSAL DATA-DRIVEN CAD RENDERING & CLIENT-CLEAN DELIVERY:
   - Draft ALL floor plans, schedules, 1:10 details, elevation, true-cut section, and study graphs via `skills/arch-cad-workflow/scripts/Render-ArchPlan.ps1 -SpecPath <plan_spec.json> -OutDir <out> -IncludeCompanionSheets` (Windows PowerShell 5.1 `powershell.exe`). NEVER improvise unframed custom CAD scripts from scratch.
   - Export auto-framed vector PDFs + overlapping 1:20 visual QA tiles via `skills/arch-cad-workflow/scripts/Export-SheetPackage.ps1 -ManifestPath <out>/sheet_manifest.json -OutPdfPath <final.pdf> -ExportAuditTiles`.
   - Follow `skills/client-clean-delivery/SKILL.md`: inspect EVERY rendered sheet and 1:20 zoom tile (or have the user inspect them if you cannot view images), pass the visual QA scorecard, and sanitize ALL internal version jargon (`V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`).

5. SELF-EVOLUTION DURING LIVE WORK:
   - Whenever this project uncovers a new regional code rule, building typology, reusable CAD primitive, custom clash check (`CHK15+`), or AutoCAD/engineering lesson, propose it to the user; only after approval follow `skills/evolve-cad-plugin/SKILL.md` to add a clean module to `extensions/`, bump the version in every manifest, log in `CHANGELOG.md`, and run `tests/Run-Tests.ps1`.
```
