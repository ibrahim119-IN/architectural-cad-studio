<div dir="rtl">

<p align="center">
  <img src="assets/logo.svg" alt="شعار Architectural CAD Studio" width="120" height="120" />
</p>

<h1 align="center">Architectural CAD Studio (<code>arch-cad-studio</code>)</h1>

<p align="center">
  <strong>استوديو معماري مفتوح المصدر وقابل للتوسّع — يعمل بأربعة وكلاء هندسيين متوازيين، وبوابة فحص رياضي (Gate 0) تضم 27 قاعدة هندسية، ومحرك رسم أوتوكاد تلقائي خالٍ من التعارضات.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL%20v3-blue.svg" alt="License: AGPL v3" /></a>
  <img src="https://img.shields.io/badge/Gate%200-27%20قاعدة%20(CHK01--CHK27)-10b981" alt="Gate 0" />
  <img src="https://img.shields.io/badge/اللغات-العربية%20%7C%20English%20%7C%20ثنائي%20اللغة-f59e0b" alt="اللغات" />
  <img src="https://img.shields.io/badge/الإصدار-v2.2.0-0ea5e9" alt="v2.2.0" />
</p>

<p align="center">
  <strong>🌐 اللغة:</strong> العربية (هذه الصفحة) &nbsp;|&nbsp; <a href="README.md"><strong>English Documentation (README.md)</strong></a>
</p>

---

## الرسالة وضمان الحماية من الاستغلال التجاري (GNU AGPLv3)

**مبني للمهندسين والمعماريين والطلاب في كل مكان — مجانًا وبعيدًا عن احتكار الشركات.**

تعمل هذه الأداة تحت رخصة **[GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE)**:
- **مجانية 100% للمهندسين والمكاتب الهندسية والطلاب:** يمكنك استخدامها بحرية كاملة لتصميم وفحص ورسم مشاريعك الحقيقية. **ملفات الأوتوكاد (`.dwg`) والجداول والـ PDF التي تنتجها ملك لك بنسبة 100%.**
- **حماية قانونية ضد الاستغلال التجاري المغلق:** تمنع الرخصة أي شركة من أخذ هذا الورك فلو أو تعديله أو تحويله لمنصة سحابية مدفوعة مغلقة (SaaS) دون إتاحة كامل الكود المعدّل مفتوح المصدر للمجتمع الهندسي تحت نفس الرخصة.

---

## الجديد في الإصدار `v2.2.0` (استجابةً لاقتراحات مجتمع المهندسين)

1. **دعم كامل للغة العربية وثنائية اللغة (`en` | `ar` | `bilingual`):**
   - قاموس معماري عربي مدمج ([`extensions/i18n/ar.json`](extensions/i18n/ar.json)) يضم أكثر من **70 مسمى فراغ معماري** وعناوين اللوحات والجداول والخرطوشة.
   - رسم نصوص عربية متصلة وسليمة من اليمين إلى اليسار (RTL) مباشرة داخل الأوتوكاد وملفات الـ PDF باستخدام خطوط TrueType (`ARCH_AR` / `ARCH_AR_BOLD` مع `ARABIC_CHARSET = 178`).
   - التفعيل بضغطة واحدة عبر `"language": "ar"` أو `"bilingual"` داخل `plan_spec.json` أو عبر `-Language ar` في سطر الأوامر.

2. **طبقة قواعد التصميم المخصصة (`design-rules.md`) + فحص إلزامي `CHK27`:**
   - أضف قواعد مكتبك أو أسلوبك التصميمي الخاص في [`extensions/design-rules.md`](extensions/design-rules.md) (لكل المشاريع) أو في `<project>/design-rules.md` (لمشروع واحد فقط)، مع قوالب جاهزة للفلل السعودية والمكاتب التجارية في [`extensions/design-rules.template.md`](extensions/design-rules.template.md).
   - يحترم الوكلاء الأربعة قواعدك وفق أولوية صارمة لا تقبل التنازل:
     **الصك والقرار المساحي > كود السلامة والحريق وذوي الإعاقة > `design-rules.md` الخاص بالمشروع > `extensions/design-rules.md` للمكتب > افتراضات الأداة.**
   - يقوم الفاحص [`CHK27_custom_design_rules.ps1`](extensions/validators/CHK27_custom_design_rules.ps1) بالتحقق الرياضي الصارم في **Gate 0** من أقل عرض للممرات، أقل عرض ومساحة للغرف، نسب الأبعاد، منع الأبواب المباشرة بين فراغات محددة (مثل المجلس والمطبخ أو الحمام)، والتحقق من وجود الفراغات الإلزامية.

3. **البدء من سكتش يدوي أو مخطط ابتدائي (`Stage 1.5 — Manual Schematic Intake`):**
   - لأن البداية المعمارية الصحيحة غالبًا ما تكون من **سكتش يدوي يضعه المعماري**:
     - **المسار A (صورة سكتش يدوي `PNG` / `JPG` / `PDF`):** يقرأ الذكاء الاصطناعي السكتش ويستخرج منه التوزيع الوظيفي (`locked_zones` مقابل `flexible_zones`) داخل ملف `schematic_intent.json` ويعرضه عليك للتأكيد قبل بدء التطوير الهندسي.
     - **المسار B (ملف `.dxf` مبدئي):** سكربت [`Import-SchematicDxf.ps1`](skills/arch-cad-workflow/scripts/Import-SchematicDxf.ps1) يقرأ الخطوط والبولي لاين والنصوص العربية/الإنجليزية تلقائيًا، يكتشف وحدات الرسم (`mm`/`cm`/`m`)، ويولّد `schematic_intent.json` + `plan_spec.draft.json` فورًا بدون أي مكتبات خارجية.
   - تلتزم كل التخصصات بالحفاظ على مواقع الفراغات المقفلة (`locked_zones`) من سكتشك إلا في حال وجود مخالفة صريحة للارتداد النظامي أو كود السلامة.

---

## منهجية العمل الهندسي (7 مراحل + المرحلة 1.5 للسكتش اليدوي)

1. **المرحلة 1 — استخلاص الصك والقرار المساحي وتحميل الكود والقواعد المخصصة:** تحميل كود المدينة المناسب (`extensions/codes/` — المدينة المنورة، الرياض السلماني، جدة، دبي، مصر)، وقالب المبنى (`extensions/templates/`)، وملف `design-rules.md`، وتحديد لغة اللوحات (`en`/`ar`/`bilingual`).
2. **المرحلة 1.5 (اختياري) — استقبال السكتش اليدوي أو الـ DXF الابتدائي:** تثبيت رؤية المعماري في `schematic_intent.json`.
3. **المرحلة 2 — تشغيل 4 وكلاء هندسيين بالتوازي:**
   - **`arch-planner`**: الشبكة الإنشائية، الأعمدة الغاطسة داخل الحوائط (`0.000 م`)، استقامة الممرات، التطابق الرأسي بين الأدوار، وتقسيم الخصوصية (عام / شبه خاص / خاص).
   - **`sbc-code-auditor`**: فحص الارتدادات والبروزات، مسارات الهروب والنهايات الميتة، سلالم الحريق، اشتراطات ذوي الإعاقة (`ADA`)، المواقف، والعزل والهوية العمرانية.
   - **`wetzone-circulation-specialist`**: مناور الصرف والتغذية المتطابقة رأسيًا، أرجونوميكس الحمامات والمطابخ (نيوفرت)، الخزانات الأرضية (مسافة `≥ 10 م` بين خزان المياه والبيارة)، وحركة ومناورة الشاحنات.
   - **`clash-qa-auditor`**: توحيد التصميم في `plan_spec.json` وإدارة بوابة الفحص `Gate 0` والمراجعة البصرية.
4. **المرحلة 3 و 4 — مصدر واحد للحقيقة + بوابة الفحص الرياضي الإلزامي (`Gate 0`):**
   - فحص تلقائي لـ **27 قاعدة رياضية وهندسية (`CHK01–CHK27`)** — يُمنع إرسال أي خط إلى الأوتوكاد قبل ظهور **`PASS | ERRORS=0`**.
5. **المرحلة 5 — الرسم التلقائي داخل الأوتوكاد (`Render-ArchPlan.ps1`):**
   - إنتاج باقة استشارية كاملة: اللوحة الشاملة `A-000`، المساقط التفصيلية بحوائط مدمجة بدون فواصل (`A-101+`)، مخطط السطح والميول (`A-10R`)، الواجهات ثلاثية المستويات والقطاعات المعمارية الحقيقية (`A-201`/`A-202`)، لوحة دراسات التصميم والرسوم البيانية (`A-301`)، وجداول الأبواب والشبابيك والمساحات والتفاصيل `1:10` (`A-401`).
6. **المرحلة 6 و 7 — المراجعة البصرية 1:20 وتصدير PDF نظيف للعميل (`Export-SheetPackage.ps1`):**
   - فحص بلاطات تكبير `1:20` تغطي 100% من المشروع + بوابة تنقية تمنع تسرب أي كلمات داخلية (`V1..V9` أو `draft`) إلى ملفات العميل.
7. **التسجيل الحي وإنتاج فيديو توثيقي 1080p (`extensions/replay/`):**
   - تمرير `-EventLogPath` لتسجيل كل فحص وكل عنصر يُرسم لحظيًا وإنتاج فيديو عرض معماري `1920×1080` ببيانات حقيقية 100%.

---

## التشغيل السريع (يعمل مع أي نموذج ذكاء اصطناعي وأي منصة)

```bash
git clone https://github.com/ibrahim119-IN/architectural-cad-studio.git
```

### 1. تجربة بوابة الفحص الرياضي (Gate 0) في 10 ثوانٍ
```powershell
# مثال ناجح ثنائي اللغة (عربي / إنجليزي) مع قواعد تصميم مخصصة:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1 -SpecPath examples/arabic_bilingual_villa.pass.json

# مثال يلتقط مخالفة قواعد التصميم المخصصة (CHK27):
powershell.exe -NoProfile -ExecutionPolicy Bypass -File skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1 -SpecPath examples/custom_design_rules.fail.json
```

### 2. استيراد سكتش DXF مبدئي (المرحلة 1.5)
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File skills/arch-cad-workflow/scripts/Import-SchematicDxf.ps1 `
  -DxfPath "path\to\my_sketch.dxf" `
  -OutDir "output\my_project" `
  -Language "bilingual"
```

### 3. الرسم داخل الأوتوكاد بالعربية أو ثنائي اللغة
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File skills/arch-cad-workflow/scripts/Render-ArchPlan.ps1 `
  -SpecPath examples/arabic_bilingual_villa.pass.json `
  -OutDir "D:\my_arabic_output" `
  -Language "bilingual" `
  -IncludeCompanionSheets
```

### 4. تشغيل حزمة الاختبارات الشاملة
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/Run-Tests.ps1
```

---

## التثبيت على منصات الذكاء الاصطناعي المختلفة

| المنصة | طريقة الربط |
| :--- | :--- |
| **Google Antigravity** | `./skills/arch-cad-workflow/scripts/Export-PortableBundle.ps1 -Target antigravity -TargetDir "$env:USERPROFILE\.gemini\config\plugins\arch-cad-studio" -Force` |
| **Claude Code** | يقرأ `.claude-plugin/plugin.json` تلقائيًا (`skills/` + `agents/`) |
| **Gemini CLI** | `gemini extensions link ./architectural-cad-studio` |
| **Cursor** | يقرأ `.cursor/rules/arch-cad-studio.mdc` تلقائيًا |
| **Codex / أي نموذج آخر** | أعطه ملف [`adapters/universal/PORTABLE_BOOTSTRAP.md`](adapters/universal/PORTABLE_BOOTSTRAP.md) ومسار المجلد |

---

## المساهمة والتطوير المفتوح

نرحّب بمساهمات كل المهندسين المعماريين والمدنيين ومهندسي الـ MEP! يمكنك إضافة كود مدينتك في `extensions/codes/`، أو قوالب تصميم جديدة في `extensions/templates/`، أو قواعد فحص جديدة `CHK28+` في `extensions/validators/` ومشاركتها عبر Pull Request (راجع [`CONTRIBUTING.md`](CONTRIBUTING.md)).

</div>
