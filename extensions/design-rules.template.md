# Custom Design Rules Template (`design-rules.template.md`)
# قالب القواعد التصميمية المخصصة للمكتب والمشاريع

Copy this file as **`<your-project>/design-rules.md`** (for one project) or replace **`extensions/design-rules.md`** (for all future projects).
All 4 specialist agents (`arch-planner`, `sbc-code-auditor`, `wetzone-circulation-specialist`, `clash-qa-auditor`) read it automatically during Stage 1 & Stage 2, and Gate 0 (`CHK27_custom_design_rules.ps1`) enforces the JSON block when `"enabled": true`.

---

## Preset A — Saudi / Gulf Luxury Villa (فيلا سكنية — خصوصية عالية)

### Qualitative Rules (قواعد معمارية وتصميمية)
- **فصل المجالس (Strict Gender & Guest Privacy):** مجلس الرجال في الواجهة الأمامية بمدخل مستقل ودورة مياه ومغاسل خاصة، بدون أي اتصال بصري مباشر مع الصالة العائلية أو الدرج العائلي.
- **الصالة العائلية والمطبخ:** الصالة العائلية مفتوحة على الحديقة الخلفية أو الفناء مع إضاءة طبيعية واسعة، والمطبخ الرئيسي مع مطبخ تحضيري (Dirty Kitchen) ومستودع ومدخل خدمة جانبي.
- **اللغة والإخراج:** إخراج اللوحات باللغة العربية أو ثنائي اللغة (`"language": "bilingual"`).
- **أولوية التوجيه المناخي:** استخدام كاسرات شمس أو رواشين على الواجهتين الجنوبية والغربية.

```json
{
  "enabled": true,
  "min_corridor_width_m": 1.60,
  "max_room_aspect_ratio": 2.40,
  "min_room_widths_m": {
    "MAJLIS": 4.20,
    "MASTER": 4.00,
    "BEDROOM": 3.50,
    "LIVING": 4.00,
    "DINING": 3.50,
    "KITCHEN": 2.80
  },
  "min_room_areas_m2": {
    "MAJLIS": 24.0,
    "MASTER": 20.0
  },
  "forbid_direct_door_between": [
    ["MAJLIS", "LIVING"],
    ["MAJLIS", "KITCHEN"],
    ["WC", "MAJLIS"],
    ["WC", "DINING"],
    ["WC", "KITCHEN"]
  ],
  "required_rooms": ["MAJLIS", "LIVING", "KITCHEN"],
  "min_wfr_pct": 10.0
}
```

---

## Preset B — Corporate Office / Commercial Mixed-Use (مبنى إداري وتجاري)

### Qualitative Rules
- Keep main office circulation spine `>= 2.00 m` clear and laser-straight from elevator lobby to fire stair.
- Boardroom & Executive Office MUST sit on the primary street-facing facade with natural daylight.
- Separate Pantry and Wet Core behind a dedicated acoustic vestibule.

```json
{
  "enabled": true,
  "min_corridor_width_m": 2.00,
  "max_room_aspect_ratio": 2.60,
  "min_room_widths_m": {
    "OFFICE": 3.20,
    "BOARDROOM": 3.80,
    "MEETING": 3.60,
    "SHOP": 4.00
  },
  "forbid_direct_door_between": [
    ["WC", "RECEPTION"],
    ["WC", "BOARDROOM"],
    ["WC", "PANTRY"]
  ],
  "required_rooms": [],
  "min_wfr_pct": 10.0
}
```
