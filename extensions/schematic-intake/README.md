# Manual Schematic & Hand-Sketch Intake (`extensions/schematic-intake/`)
# استيعاب الكروكي اليدوي والمخطط المبدئي (Stage 1.5)

Starting from an architect's own hand sketch or rough schematic plan is often faster and preserves the designer's spatial concept far better than generating a blank-sheet layout from scratch.

**Architectural CAD Studio (`v2.2.0+`)** supports **two direct manual schematic paths** in **Stage 1.5** (between Stage 1 Legal Extraction and Stage 2 Specialist Engineering):

---

## Path A — Hand Sketch Image or PDF (`PNG / JPG / PDF`)

1. The architect uploads a photo/scan of a pen-on-paper sketch, tablet sketch (Procreate / Morpholio Trace / Concepts), or bubble diagram alongside the deed/survey.
2. In **Stage 1.5**, the AI inspects the sketch visually and writes a structured **`schematic_intent.json`** following [schematic_intent.schema.json](./schematic_intent.schema.json):
   - **`locked_zones[]`**: Spaces, orientations, entrances, core positions, and privacy boundaries the architect explicitly sketched and wants **PRESERVED** (e.g., *"Men Majlis at South-West street corner"*, *"Central stair + elevator core"*, *"Rear courtyard & driveway on East edge"*).
   - **`flexible_zones[]`**: Secondary spaces, shaft positions, and exact wall thicknesses the 4 Stage 2 specialists may optimize to guarantee zero clashes (`Gate 0`).
   - **`architect_override_policy`**: Defaults to `"preserve_unless_code_violation"` — agents MUST NOT silently move a locked zone! If a locked zone violates fire egress, ADA, setbacks, or structure, the agent flags the exact conflict and asks the architect to approve the smallest code-compliant adjustment.
3. **Confirmation Gate:** The AI presents a concise Zoning & Adjacency Summary Table to the architect and waits for confirmation (`confirmed_by_architect = true`) before Stage 2 engineering begins.

---

## Path B — Rough CAD `.dxf` Schematic (`Import-SchematicDxf.ps1`)

If the architect already drafted a rough schematic `.dxf` (room boxes, rough walls, text labels in `mm`, `cm`, or `m`), run the zero-dependency PowerShell importer first:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File "<plugin_root>\skills\arch-cad-workflow\scripts\Import-SchematicDxf.ps1" `
  -DxfPath "<project>\my_sketch.dxf" `
  -OutDir "<project>" `
  -FloorId "GF" `
  -Language "bilingual"
```

What `Import-SchematicDxf.ps1` does deterministically:
1. Auto-detects DXF `$INSUNITS` (`mm` / `cm` / `m`) or infers scale from overall extents.
2. Extracts plot boundary, wall segments (`LINE` & `LWPOLYLINE`), closed room rectangles/polygons, and Arabic/English `TEXT`/`MTEXT` room labels.
3. Snaps rough schematic coordinates cleanly onto a `0.05 m` architectural grid and shifts the plot cleanly to `(0, 0)` (or keeps coordinates with `-KeepOrigin`).
4. Outputs TWO ready files:
   - **`schematic_intent.json`** — Every extracted room recorded as a locked architectural zone for Stage 1.5 review.
   - **`plan_spec.draft.json`** — A structured draft `plan_spec` skeleton ready for the 4 Stage 2 specialists (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) to add flush structural columns, code-compliant doors/windows/stairs/MEP shafts, and pass blocking **Gate 0** before drafting clean consultancy sheets in AutoCAD!
