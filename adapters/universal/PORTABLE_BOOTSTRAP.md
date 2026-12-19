# Universal Portable Bootstrap — `arch-cad-studio` (For ANY AI Model or Platform)

Use this bootstrap instruction in **ChatGPT, Claude, Gemini, OpenAI Codex, LangGraph, CrewAI, AutoGen, or custom IDE agents** when running outside native Antigravity plugin discovery.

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

2. MULTI-AGENT EXECUTION (4 Specialists):
   - If your platform supports parallel subagents, spawn all 4 specialist personas defined in `agents/`:
     (1) agents/arch-planner.md
     (2) agents/sbc-code-auditor.md
     (3) agents/wetzone-circulation-specialist.md
     (4) agents/clash-qa-auditor.md
   - If running as a single agent, execute all 4 personas sequentially as 4 strict, independent audit passes (NEVER merge drafting and code auditing into one pass).

3. BLOCKING GATE 0 (ZERO CLASHES):
   - Encode ALL geometry in ONE single-source-of-truth `plan_spec.json`.
   - Run `skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1` (which automatically executes CHK01-CHK14 PLUS any active `extensions/validators/CHK*.ps1` plugins).
   - ABORT CAD drafting unless result is `ARCH CLASH VALIDATION RESULT: PASS | ERRORS=0`.

4. VISUAL QA & CLIENT-CLEAN DELIVERY:
   - Follow `skills/client-clean-delivery/SKILL.md`: inspect 100% overlapping 1:20 zoom tiles, sanitize ALL internal version jargon (`V1..V9`, `draft`, `Validate-ArchPlan`, `14-Invariant`), and package standalone lossless vector PDFs via `scripts/merge_pdfs.mjs`.

5. SELF-EVOLUTION DURING LIVE WORK:
   - Whenever this project uncovers a new regional code rule, building typology, reusable CAD primitive, custom clash check (`CHK15+`), or AutoCAD/engineering lesson, follow `skills/evolve-cad-plugin/SKILL.md` to add a clean module to `extensions/`, bump `plugin.json` SemVer, log in `CHANGELOG.md`, and run the AST + Gate 0 regression test.
```
