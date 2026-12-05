# تقرير تدقيق وتنظيف أصول «العالم المفتوح» لـ Godot 4 (`GODOT_ASSETS_REPORT.md`)

تاريخ التوليد: `2026-12-05T11:47:14.614Z`  
مرجع Three.js الأساسي: `mustafashqair/open-world-game` فرع `tab/v50g3` (`584c75e66a69210ffee878d0824b0cfee90d726a`)  
مرجع التسليم: `tab/godot-handoff` (`f20dc6e7ced35858c4fb9d0d330ca2acea20d3f3`)  
الهدف: **Godot 4.x (`gl_compatibility`) / Android (Galaxy A14 & MatePad SE 11)** — تجهيز كامل للأصول بدون تعديل أي ملف عمل لـ wabi (`scripts/main.gd`, `project.godot`, `scenes/main.tscn`).

---

## 1. ملخص النتائج السريع (Before vs After)

| الفئة | قبل المعالجة | بعد المعالجة | الحالة |
|---|---:|---:|---|
| إجمالي ملفات `.glb` المجمّعة (`reassemble_for_godot.mjs --copy-all`) | **373** | **373** | ✅ 0 أخطاء |
| ملفات تحمل `EXT_meshopt_compression` (يرفضها Godot) | **289** | **0** | ✅ فُك ضغطها بالكامل |
| ملفات تحمل `KHR_mesh_quantization` فقط (بدون Meshopt) | **2** (`barn-v41.glb`, `barn-v41-lite.glb`) | **0** | ✅ فُك تكميمها (`dequantize`) |
| إجمالي ملفات `.glb` المُحوّلة (289 + 2 = **291** بالضبط!) | **291** | **0 معطّل** | ✅ يطابق سجل رفض Godot (291) |
| ملفات `.glb` مرّت مباشرة بدون حاجة لتحويل (`passthrough`) | **82** | **82** | ✅ صالحة كما هي |
| الهياكل العظمية (`skins`) | **188** (في 134 ملف) | **188** | ✅ مطابقة 100% |
| مقاطع الحركة (`animations`) | **1,164** (في 152 ملف) | **1,164** | ✅ مطابقة 100% بالاسم والعدد |
| الحجم الإجمالي لـ 373 `.glb` | **490.94 MB** | **879.90 MB** | Float32 قياسي لـ glTF 2.0 |
| ملفات الصوت (`.mp3`) | **19** في المستودع (0 في V71) | **23** (19 أصلي + 4 `sand-1..4.mp3` مقتطعة من `steps.mp3`) | ✅ جاهزة مع `sfx_catalog.json` |
| الخطوط العربية (`.ttf`) | 11 `.woff2` مقسّمة (0 في V71) | **4** `.ttf` موحّدة (عربي + أرقام + لاتيني) | ✅ SIL OFL 1.1، 0 محارف ناقصة |
| ملفات السماء والغلاف الجوي (`.exr`) | **5** مقسّمة (0 في V71) | **5** (`9.66 MB`، ترويسة OpenEXR صالحة) | ✅ جاهزة مع SHA-256 |

> **ملاحظة تقنية مهمة:** تفسير رقم **291** نموذجاً مرفوضاً في سجل الاستيراد القديم هو بالضبط `289` ملفاً بامتداد `EXT_meshopt_compression` + `2` ملفان بامتداد `KHR_mesh_quantization` وحده (`shops/barn-v41.glb` و`shops/barn-v41-lite.glb`). سكربت `tools/strip_meshopt_for_godot.mjs` يفك كلا الامتدادين معاً ويبقي `EXT_texture_webp` (المدعوم أصلياً في Godot 4) لتوفير ذاكرة VRAM على الهواتف.

---

## 2. روابط الحزم الجاهزة على Google Drive (مُتحقَّق منها بـ MD5)

مجلد التسليم على Google Drive (`shqyrmstfy754@gmail.com` داخل `open-world-game-backup-2026-11-25`):  
📁 **مجلد الحزمة:** https://drive.google.com/drive/folders/1JJNe5m0AA5uO78w5H8lXq6NdH1jzXi_T

| الملف | المحتوى | الحجم | MD5 (مطابق 100% مع Drive) | الرابط |
|---|---|---:|---|---|
| `godot-clean-glbs-no-meshopt.zip` | جميع الـ **373 `.glb`** النظيفة (خالية من Meshopt وQuantization) + `godot_asset_audit_manifest.json` | **839.57 MB** | `4fd970abdef97eda0d43a3e759f5e543` | https://drive.google.com/file/d/1Sklih37ai79xUHgckmr-7xQXw3FRZhr3/view?usp=drivesdk |
| `godot-audio-fonts-exr-pack.zip` | **23 `.mp3`** + `sfx_catalog.json` + **4 `.ttf`** عربية موحّدة + **5 `.exr`** للسماء | **9.79 MB** | `08ea860b319c230b4d0d5baf7f63f9cd` | https://drive.google.com/file/d/1z5Sy2RkNItCzdg-x85ew04pW1JTDISdz/view?usp=drivesdk |

> أُنشئت ملفات الـZIP بوضع `ZIP_STORED` لفك ضغط فوري وسريع، وتم التحقق من مطابقة `md5Checksum` بعد الرفع عبر resumable upload.
> لإعادة توليد نفس الحزمة محلياً في أي وقت:
> ```bash
> node tools/reassemble_for_godot.mjs --copy-all --out ./raw-assets
> node tools/strip_meshopt_for_godot.mjs --in ./raw-assets --out ./clean-glbs --manifest ./docs/godot_asset_audit_manifest.json
> ```

---

## 3. توزيع ملفات الـGLB حسب المجلد (373 نموذجاً)

| المجلد | العدد | محوّل (Meshopt/Quant) | الهياكل (`skins`) | الحركات (`animations`) | الحجم قبل | الحجم بعد |
|---|---:|---:|---:|---:|---:|---:|
| `(root)` | 1 | 1 | 1 | 4 | 0.92 MB | 1.78 MB |
| `animals` | 14 | 14 | 14 | 49 | 10.38 MB | 21.17 MB |
| `animals36` | 38 | 38 | 52 | 306 | 27.29 MB | 58.96 MB |
| `bandit` | 2 | 2 | 2 | 26 | 4.19 MB | 8.70 MB |
| `emb-unpacked` | 57 | 0 | 2 | 25 | 10.51 MB | 10.51 MB |
| `guard` | 2 | 2 | 2 | 36 | 3.69 MB | 6.37 MB |
| `horses` | 6 | 6 | 12 | 54 | 5.01 MB | 12.50 MB |
| `horses37` | 8 | 8 | 16 | 72 | 6.41 MB | 16.16 MB |
| `houses` | 12 | 4 | 0 | 0 | 15.62 MB | 19.87 MB |
| `nature` | 4 | 4 | 0 | 0 | 2.93 MB | 3.23 MB |
| `npcs` | 19 | 15 | 13 | 108 | 24.92 MB | 63.82 MB |
| `palace3d` | 4 | 4 | 0 | 0 | 78.46 MB | 136.02 MB |
| `royal-guard` | 4 | 4 | 5 | 61 | 9.69 MB | 17.42 MB |
| `shops` | 32 | 21 | 19 | 71 | 52.49 MB | 81.63 MB |
| `trees33` | 36 | 36 | 0 | 12 | 36.07 MB | 64.25 MB |
| `village` | 58 | 58 | 0 | 0 | 135.31 MB | 241.89 MB |
| `vlow4` | 41 | 41 | 32 | 203 | 39.27 MB | 74.77 MB |
| `vlow4b` | 13 | 13 | 18 | 137 | 17.52 MB | 29.02 MB |
| `wagon` | 2 | 0 | 0 | 0 | 5.88 MB | 5.88 MB |
| `weapons` | 20 | 20 | 0 | 0 | 4.42 MB | 5.95 MB |

المسجل التفصيلي لكل ملف (الحجم، الامتدادات قبل/بعد، SHA-256 قبل/بعد، أسماء جميع مقاطع الـAnimation الـ1,164) محفوظ آلياً في: `docs/godot_asset_audit_manifest.json`.

---

## 4. تشخيص مشكلة UV لعربتي التاجر (+ اكتشاف إضافي في متجر الإمدادات)

تم فحص جميع الـ **373 `.glb`** بحثاً عن أي خامة تستخدم `texCoord != 0` (`UV2`). ظهرت بالضبط **4 ملفات** فقط (ملفا عربة التاجر + ملفا متجر الإمدادات):

### أ) عربة التاجر (`wagon/merchant-wagon.glb` و`wagon/merchant-wagon-lite.glb`)
- **الحالة:** كلا الملفين **خاليان أصلاً من Meshopt** (`extensionsUsed: []`).
- **السبب الجذري الدقيق:** الخامة `MAT[2]` المسماة `"canvas"` (المطبّقة على `MESH[2] canopy` و`MESH[3] rear_curtain`) تستخدم قناتَي UV مختلفتين:
  - `baseColorTexture` (`canvas_base`) على **`TEXCOORD_0` (UV1)** — إحداثيات مكررة للقماش (نطاق `canopy`: `[-1.80, -1.42]` إلى `[4.13, 4.38]`).
  - `normalTexture` (`canvas_normal`) على **`TEXCOORD_1` (UV2)** — إحداثيات مخبوزة داخل `[0..1]` (`[0.011, -0.217]` إلى `[0.987, 0.986]` على `canopy` و`[0.402, 0.108]` إلى `[0.522, 0.308]` على `rear_curtain`).
- **لماذا يحذّر Godot؟** خامة `StandardMaterial3D` في Godot 4 تقرأ `albedo_texture` و`normal_texture` من نفس قناة `UV` (`UV1`) ولا تدعم فصل `normal_texture` على `UV2` بدون Shader.
- **الحل الموصى به في Godot 4 (خياران):**
  1. **الأدق بصرياً (ShaderMaterial بسيط لخامة `canvas` فقط):**
     ```glsl
     shader_type spatial;
     uniform sampler2D albedo_tex : source_color;
     uniform sampler2D normal_tex : hint_normal;
     void fragment() {
         ALBEDO = texture(albedo_tex, UV).rgb;
         ROUGHNESS = 0.93;
         METALLIC = 0.0;
         NORMAL_MAP = texture(normal_tex, UV2).rgb;
     }
     ```
  2. **الأسرع للهواتف (`StandardMaterial3D`):** تجاهل التحذير أو تعيين `normal_enabled = false` على خامة `canvas` في ملف `.import` للعربتين فقط.

### ب) متجر الإمدادات (`shops/supply-shop.glb` و`shops/supply-shop-lite.glb`)
- 8 خامات (`wood`, `floor`, `roof`, `counter`, `wall`, `crate`, `barrel`, `wood_in`) تحتوي `emissiveTexture` مضبوطة على `texCoord: 1` (`UV2`). يُنصح بمراجعتها بصرياً ليلاً داخل Godot أو تطبيق نفس فكرة `ShaderMaterial` إن لزم إبقاء خريطة الإضاءة الليلية على `UV2`.

---

## 5. ملفات الصوت (23 ملف MP3 — جاهزة مع `sfx_catalog.json`)

تم تضمين ملفات `v42/sfx/*.mp3` الـ22 مباشرة داخل `godot_ui_audio_kit/audio/sfx/` في Git (إجمالي ~100 KB فقط) بالإضافة إلى الحزمة الكاملة مع `v40/steps.mp3` في `godot-audio-fonts-exr-pack.zip`.

| المسار | الحجم | المدة | الترميز | SHA-256 | المصدر |
|---|---:|---:|---|---|---|
| `v40/steps.mp3` | 48,946 B | 4.049s | 44100 Hz / 1ch | `a7210e2e8ce0…` | أصلي من المستودع |
| `v42/sfx/grass-1.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `73bbef42704d…` | أصلي من المستودع |
| `v42/sfx/grass-2.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `7a8a1096fba3…` | أصلي من المستودع |
| `v42/sfx/grass-3.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `4b90b7b0874e…` | أصلي من المستودع |
| `v42/sfx/grass-4.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `1f2e19539e94…` | أصلي من المستودع |
| `v42/sfx/hit-1.mp3` | 9,762 B | 0.784s | 44100 Hz / 1ch | `8dd8500ae60c…` | أصلي من المستودع |
| `v42/sfx/hit-2.mp3` | 9,762 B | 0.784s | 44100 Hz / 1ch | `6e97d1318c7c…` | أصلي من المستودع |
| `v42/sfx/hit-3.mp3` | 9,762 B | 0.784s | 44100 Hz / 1ch | `dac953533900…` | أصلي من المستودع |
| `v42/sfx/hoof-1.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `8fba723fb000…` | أصلي من المستودع |
| `v42/sfx/hoof-2.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `c901478fef83…` | أصلي من المستودع |
| `v42/sfx/hoof-3.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `15bd0f315ae3…` | أصلي من المستودع |
| `v42/sfx/hoof-4.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `6f602259c6f4…` | أصلي من المستودع |
| `v42/sfx/snort-1.mp3` | 9,135 B | 0.731s | 44100 Hz / 1ch | `42dac8516b38…` | أصلي من المستودع |
| `v42/sfx/stone-1.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `3f19295524a4…` | أصلي من المستودع |
| `v42/sfx/stone-2.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `711d5695e0a6…` | أصلي من المستودع |
| `v42/sfx/stone-3.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `dfe0eff99646…` | أصلي من المستودع |
| `v42/sfx/stone-4.mp3` | 2,866 B | 0.209s | 44100 Hz / 1ch | `dc3c5d41c3af…` | أصلي من المستودع |
| `v42/sfx/swing-1.mp3` | 4,433 B | 0.340s | 44100 Hz / 1ch | `67527be0ad45…` | أصلي من المستودع |
| `v42/sfx/swing-2.mp3` | 4,433 B | 0.340s | 44100 Hz / 1ch | `8c2205f0cbdd…` | أصلي من المستودع |
| `v42/sfx/sand-1.mp3` | 2,760 B | 0.313s | 44100 Hz / 1ch | `44e0f376551c…` | v40/steps.mp3 (2600ms..2880ms) |
| `v42/sfx/sand-2.mp3` | 2,760 B | 0.313s | 44100 Hz / 1ch | `e2b0b31b3f42…` | v40/steps.mp3 (2950ms..3230ms) |
| `v42/sfx/sand-3.mp3` | 2,760 B | 0.313s | 44100 Hz / 1ch | `dc41f19c9d97…` | v40/steps.mp3 (3300ms..3580ms) |
| `v42/sfx/sand-4.mp3` | 2,760 B | 0.313s | 44100 Hz / 1ch | `f98799734c3c…` | v40/steps.mp3 (3650ms..3929ms) |

---

## 6. الخطوط العربية المحوّلة إلى `.ttf` (SIL OFL 1.1)

حُوّلت خطوط `vendor/fonts/*.woff2` (التي كانت مقسّمة لـ subsets منفصلة للعربية واللاتينية وبصيغة Variable Font) إلى **4 ملفات `.ttf` ثابتة وموحّدة** تحتوي العربية والأرقام العربية والغربية وعلامات الترقيم اللاتينية في ملف واحد بدون أي محارف ناقصة (`missing=[]`):

| الملف | الحجم | الرخصة | SHA-256 |
|---|---:|---|---|
| `fonts/ArefRuqaa-Bold.ttf` | 120,448 B | SIL Open Font License 1.1 (OFL-1.1) | `35c026eac7fe…` |
| `fonts/Cairo-Bold.ttf` | 73,600 B | SIL Open Font License 1.1 (OFL-1.1) | `bbfd8172a4db…` |
| `fonts/Cairo-Regular.ttf` | 73,440 B | SIL Open Font License 1.1 (OFL-1.1) | `29714feeb603…` |
| `fonts/NotoNaskhArabic-SemiBold.ttf` | 180,580 B | SIL Open Font License 1.1 (OFL-1.1) | `d3117a46dd38…` |

---

## 7. ملفات السماء والغلاف الجوي (`.exr`)

| المسار | الحجم | التحقق | SHA-256 |
|---|---:|---|---|
| `v41/atmo/higher_order_scattering.exr` | 3,583,044 B | `762f3101` (صالح) | `ba8a7e76db3f…` |
| `v41/atmo/irradiance.exr` | 2,253 B | `762f3101` (صالح) | `ca1cbc656480…` |
| `v41/atmo/scattering.exr` | 4,094,331 B | `762f3101` (صالح) | `6e6331c196f3…` |
| `v41/atmo/single_mie_scattering.exr` | 1,949,394 B | `762f3101` (صالح) | `ece93d6c6aca…` |
| `v41/atmo/transmittance.exr` | 27,977 B | `762f3101` (صالح) | `aef6aba1a70a…` |

---

## 8. وحدة الواجهة العربية والصوت الجاهزة للتركيب (`godot_ui_audio_kit/`)

أُضيفت بالكامل في هذا الفرع تحت `godot_ui_audio_kit/` دون المساس بأي ملف لـ wabi:
- `godot_ui_audio_kit/ui/arabic_theme.tres`
- `godot_ui_audio_kit/ui/game_hud.tscn` + `game_hud.gd` (RTL + تحكم لمس متعدد الأصابع + وضع عرض مستقل `demo_mode`)
- `godot_ui_audio_kit/ui/virtual_joystick.gd`
- `godot_ui_audio_kit/ui/minimap_hud.gd` (بإحداثيات `v50g3` الدقيقة)
- `godot_ui_audio_kit/audio/audio_manager.gd` + `sfx_catalog.json` + 22 ملف MP3
- `godot_ui_audio_kit/fonts/*.ttf` (4 خطوط عربية موحّدة)
- `godot_ui_audio_kit/tests/test_ui_audio_kit.gd` + `README.md`
