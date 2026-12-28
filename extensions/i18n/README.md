# Internationalization & Arabic CAD Language Packs (`extensions/i18n/`)

Architectural CAD Studio supports **English (`en`)**, **Arabic (`ar`)**, and **Bilingual Arabic + English (`bilingual`)** deliverables directly from a single `plan_spec.json`.

## Usage in `plan_spec.json`
Set `"language"` inside `"project"`:
```json
{
  "project": {
    "name": "فيلا سكنية — الرياض",
    "name_en": "Residential Villa — Riyadh",
    "language": "bilingual"
  }
}
```
Optional per-room Arabic override: add `"name_ar": "مجلس رجال"` on any room object in `floors[].rooms[]` (if omitted, the engine automatically resolves standard English room labels via `extensions/i18n/ar.json`).

## AutoCAD RTL Rendering Notes
- `Setup-ArchStylesAndLayers` creates dedicated TrueType Arabic text styles (`ARCH_AR` and `ARCH_AR_BOLD`) using `Arial` with `ARABIC_CHARSET (178)` so AutoCAD `MText` and `AutoCAD PDF (High Quality Print).pc3` render connected right-to-left Arabic glyphs cleanly with zero `????` artifacts.
- `Add-Label` automatically switches to `ARCH_AR` / `ARCH_AR_BOLD` whenever a string contains Unicode Arabic characters (`\u0600-\u06FF`).
- To add another language (e.g. French, Turkish, Urdu), copy `ar.json` to `<lang>.json` and reference `"language": "<lang>"`.
