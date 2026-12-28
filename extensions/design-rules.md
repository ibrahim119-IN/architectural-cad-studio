# Custom Studio Design Rules (`extensions/design-rules.md`)
# القواعد التصميمية المخصصة للمهندس والمكتب

> Edit this file to inject your own studio or personal architectural rules across all projects, OR drop a project-specific `design-rules.md` inside any project folder next to `plan_spec.json`.

## Precedence Hierarchy (هرم الأولويات الإلزامي)
1. **Legal Deed / Survey & Life Safety / Fire / ADA Code** (ALWAYS wins — never overridden).
2. **Project-Local `<project>/design-rules.md`** (overrides studio defaults for this specific project).
3. **Studio-Wide `extensions/design-rules.md`** (this file — your office/personal architectural standards).
4. **Plugin Built-In Defaults**.

*If any custom rule below conflicts with Life Safety, Fire Egress, ADA, or Deed Setbacks, the specialist agents MUST flag the conflict to the architect and propose a compliant alternative rather than silently violating code or ignoring your rule.*

---

## 1. Qualitative Studio Preferences (read by all 4 AI specialists in Stage 1 & 2)

Add plain English or Arabic bullet points below (examples commented out — uncomment or write your own):

- **Language & Presentation:** Match user prompt language (`en`, `ar`, or `bilingual` in `plan_spec.json` -> `project.language`).
<!-- Examples (uncomment to activate):
- **خصوصية المجلس (Majlis Privacy):** افصل مجلس الرجال تماماً عن الصالة العائلية مع مدخل ومغاسل مستقلة بدون خط نظر مباشر.
- **المطبخ والخدمات (Kitchen & Service):** اربط المطبخ التحضيري بمدخل خدمات جانبي وافصله عن صالة الاستقبال.
- **اتجاه الفتحات (Orientation):** قلل الفتحات على الواجهة الغربية ووجّه الصالات الرئيسية نحو الشمال أو الفناء الداخلي.
- **نسب الغرف:** لا تقل غرفة النوم الرئيسية عن 4.20 × 5.00 م، وغرف النوم الفرعية عن 3.60 × 4.00 م.
-->

---

## 2. Optional Machine-Checked Rules for Gate 0 (`CHK27_custom_design_rules.ps1`)

Set `"enabled": true` below (or inside a project-local `design-rules.md`, or inline inside `plan_spec.json` under `project.design_rules`) to enforce these thresholds deterministically at **Gate 0**:

```json
{
  "enabled": false,
  "min_corridor_width_m": 1.80,
  "max_room_aspect_ratio": 2.50,
  "min_room_widths_m": {
    "MAJLIS": 4.00,
    "MASTER": 3.80,
    "BEDROOM": 3.40,
    "LIVING": 3.80,
    "KITCHEN": 2.60
  },
  "min_room_areas_m2": {
    "MAJLIS": 20.0,
    "MASTER": 18.0
  },
  "forbid_direct_door_between": [
    ["MAJLIS", "LIVING"],
    ["WC", "MAJLIS"],
    ["WC", "DINING"]
  ],
  "required_rooms": [],
  "min_wfr_pct": 10.0
}
```

See [design-rules.template.md](./design-rules.template.md) for ready-to-copy presets (Saudi Villa, Commercial Office, Apartment Building, Arabic Bilingual Studio).
