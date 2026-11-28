# دليل بنية لعبة «العالم المفتوح» وخارطة النقل من Three.js إلى Godot 4
# Open-World Game — Complete Architecture, Logic & Godot 4 Migration Guide

> **المرجع البرمجي الموثّق (Source of Truth):** فرع `tab/v50g3` @ commit `584c75e66a69210ffee878d0824b0cfee90d726a` في المستودع `mustafashqair/open-world-game` (أمام `main @ e9d41bb` بـ 13 commit).  
> كل رقم وإحداثية ومسار ملف وإصدار مكتبة في هذا الدليل مستخرج مباشرةً من الكود الفعلي (`index.html` و `v50g3/code/part-000..002.txt` و `vendor/` و `assets.json` و `tools/`).

---

## 1. نظرة عامة على المستودع وبنية الملفات (Repository & Build Overview)

### إحصائيات المستودع الفعلي (`tab/v50g3 @ 584c75e`)
- **إجمالي الملفات المتعقَّبة في Git:** **864 ملفاً** بحجم إجمالي **609.69 MB** (تُضاف إليها ملفات هذا الفرع `tab/godot-handoff`: هذا الدليل + سكربت التجميع + تقارير الأداء والباتش).
- **بنية المجلدات الأساسية:**

| المجلد / الملف | عدد الملفات | الحجم | الوصف |
|---|---:|---:|---|
| `index.html` | 1 | 285 KB | غلاف HTML/CSS/SVG، واجهة البداية والـHUD العربي، `importmap`، معترض `window.fetch` لإعادة تجميع ملفات `.0/.1/...`، ومحمّل `v50g3/code/part-00{0,1,2}.txt`. |
| `v50g3/code/part-000..002.txt` | 3 | 2.09 MB | **كود اللعبة الفعلي الحالي** (11,946 سطر JavaScript / ES Module واحد مقسّم لـ 3 أجزاء لتجاوز قيود حجم الملف الواحد على الاستضافة). |
| `large-files/` | 86 | 182.59 MB | **31 ملفاً أكبر من 3 MB** (مثل `palace3d/palace-v13.glb` و `palace-garden-v15.glb` وملفات `.exr` للغلاف الجوي) مقسّمة لأجزاء `.part000..` (~2.67 MB لكل جزء) مع `manifest.json` وتحقّق SHA-256. |
| `village/`, `shops/`, `trees33/`, `animals36/`, `landmarks/`, `houses/`, `npcs/`, `horses37/`, `royal-guard/`, `guard/`, `bandit/`, `weapons/`, `armour/`, `wagon/`, `crowd/`, `city/`, `nature/` | ~510 | ~315 MB | مجسمات GLB (منها 218 ملف `.glb` جاهز مباشر + **72 مجسماً مقسّماً بصيغة `.0/.1/...`**) + أنسجة `.webp` (117 ملف) + وحدات JS فرعية (`nature-v41v.js`, `hunt.js`, `shops/*.js`). |
| `vlow4/`, `vlow4b/` | 53 | 48.33 MB | نسخ مخفّفة (low-poly / decimated GLBs) تُستخدم تلقائياً على إعداد «منخفضة جدا» (`vlow`) عبر `GLB42`. |
| `v42/` | 31 | 10.10 MB | يتضمن **`v42/emb/e-000.txt .. e-012.txt`** (حزمة ثنائية مضمّنة بحجم 10.02 MB تحتوي **57 مجسم GLB**)، بالإضافة إلى 18 ملف صوتي في `v42/sfx/*.mp3`. |
| `v41/` | 30 | 21.28 MB | `v41/env-libs.js` (حزمة `@takram/three-atmosphere` + `postprocessing` + `astronomy-engine`) + جداول تبعثر الغلاف الجوي + أنسجة ماء/سماء. |
| `vendor/` | 55 | 6.93 MB | كل المكتبات والخطوط العربية محلياً للعمل بدون إنترنت (Three.js r170, Howler, three.quarks, Rapier, Recast, WOFF2 fonts). |
| `v42u/..v50g2/` | ~58 | ~35 MB | أرشيف نسخ سابقة من الكود (للمقارنة والرجوع فقط؛ النسخة الفعّالة هي `v50g3/`). |
| `tools/` | 7 | 40 KB | `join_large_files.py` + `reassemble_for_godot.mjs` (جديد) + أدوات القياس `tools/h/{bench,prof,px,live}.mjs` + سكربتات النشر `pub*.py`. |
| `docs/` | — | — | `v50g2-NOTES.md`، أبحاث الأداء `docs/research/`، والملفات المضافة هنا: `GODOT_PORT_GUIDE.md`، `v50g4-BASELINE.md`، `v50g4-p12-NOTES.md`، `v50g4-p12.patch`، `v50g5wf2-notes/PUBLISH-v50g5wf2.md`. |

### ⚠️ معلومة حرجة جداً قبل الاستيراد إلى Godot: 3 صيغ تقسيم ثنائية في المستودع!
المجسمات في المستودع ليست كلها ملفات `.glb` عادية جاهزة للسحب مباشرة، بل هناك **3 آليات تقسيم/تعبئة** (مجموعها **160 ملفاً بحجم 332.13 MB**):

1. **الصيغة 1 — `large-files/manifest.json` (31 ملفاً / 182.58 MB):**  
   ملفات > 3 MB مقسّمة إلى `.part000`, `.part001`, ... (أبرزها القصر `palace3d/palace-v13.glb` و `palace-v13-lite.glb`، والحديقة `palace-garden-v15.glb` و `-lite.glb`، وخرائط الغلاف الجوي `.exr`، ومجسمات القرويين `npcs/vwork/*.glb`).
2. **الصيغة 2 — أجزاء `*.0 / *.1 / ... / *.5` في جدول `index.html` (72 ملف GLB / 139.53 MB):**  
   مقسمة عند الرفع على الاستضافة وتُجمع وقت التشغيل داخل المتصفح عبر معترض `window.fetch` في `index.html` — تشمل 15 حيواناً في `animals36/`، 16 محلاً في `shops/`، 12 شجرة في `trees33/`، 5 شخصيات في `npcs/`، 4 بيوت في `houses/`، 4 خيول في `horses37/`، 4 حراس ملكيين، 4 عناصر قرى، 2 قاطع طريق، 2 حرس، 2 حشد، 2 عربة تاجر. **لا يوجد ملف `.glb` كامل بجانبها في Git!**
3. **الصيغة 3 — الحزمة المضمّنة `v42/emb/e-000.txt .. e-012.txt` (57 ملف GLB / 10.02 MB):**  
   كانت سابقاً Base64 داخل الكود ثم جُمعت في ملف ثنائي واحد مقسم لـ 13 جزءاً ومفهرساً بالإزاحات في `EMB42.I` داخل `v50g3/code/part-000.txt` (تضم: `guard`, `male`, `female`, `wolf`, `donkey`, `houseA..F`, `wall`, `cCastle`, `cGate`, `cBarracks`, `cTemple`, `cFort`, `cInn`, `cSaw`, `cStall`, `cMill`, `vMill`, `viking`, `berserk`, `tent`, `campfire`, `fire`, `forge`, `foodApple/Bread/Steak/Bottle/Pot`, `nhA..F`, `wlS/G/Q/C/R`, `pSt0..2`, `pCt0..2`, `pWell`, `pBench`, `pLamp`, `pT1..4`).

### سكربت التجميع الفوري لـ Godot (`tools/reassemble_for_godot.mjs`)
أضفنا سكربت Node.js (>= 18، صفر مكتبات خارجية) يجمع الصيغ الثلاث كلها (160 ملفاً) ويتحقق من SHA-256 والحجم وترويسة `glTF` السحرية، ويدمج كود `v50g3` في ملف واحد قابل للبحث (`reference-code/v50g3-full.mjs`):

```bash
git clone -b tab/godot-handoff https://github.com/mustafashqair/open-world-game.git
cd open-world-game

# الخيار الأفضل لـ Godot: يخرج مجلداً نظيفاً godot-ready/ بكل الأصول مجمّعة + الأصول المستقلة كلها
node tools/reassemble_for_godot.mjs --copy-all

# أو تجميع الأجزاء الـ 160 فقط في ./godot-ready/ بدون نسخ الملفات المستقلة:
node tools/reassemble_for_godot.mjs

# أو فك الأجزاء في مكانها داخل المستودع (لتشغيل نسخة الويب محلياً):
node tools/reassemble_for_godot.mjs --in-place
```

> **ملاحظة حول الملفات الإضافية خارج Git:** صور التصميم الـ 20 للقرويين (`npc3d-a-*.png` + `npcs-batch-nov10/*.png`, ~18.1 MB) وملفات النسخ الاحتياطي السابقة مرفوعة على Google Drive الخاص بك في مجلد `open-world-game-backup-2026-11-25` لتبقى شجرة Git سريعة وخفيفة.

---

## 2. المكتبات والاعتماديات الفعلية (Exact Libraries & Dependencies)

كل المكتبات مخزّنة محلياً داخل `vendor/` (اللعبة تعمل 100% أوفلاين بدون CDN خارجي).

### أ) المكتبات الأساسية النشطة افتراضياً (Core Runtime Libraries)

| المكتبة | الإصدار الفعلي | المسار في المستودع | الدور الفعلي في اللعبة |
|---|---|---|---|
| **Three.js** | **r170** (`REVISION = '170'`) | `vendor/three170/build/three.module.js` | محرك الرسم ثلاثي الأبعاد (WebGL2/WebGL)، المشهد، الكاميرا، الإضاءة، الـInstancedMesh، الهيكل العظمي (`SkinnedMesh`, `AnimationMixer`). |
| **GLTFLoader** | Three.js r170 JSM | `vendor/three170/examples/jsm/loaders/GLTFLoader.js` | تحميل جميع مجسمات `.glb` عبر غلاف `GLB42` الموحّد. |
| **MeshoptDecoder** | Three.js r170 JSM | `vendor/three170/examples/jsm/libs/meshopt_decoder.module.js` | فك ضغط `EXT_meshopt_compression` المستخدم بكثافة في المجسمات. |
| **DRACOLoader** | Three.js r170 JSM + WASM | `vendor/three170/examples/jsm/loaders/DRACOLoader.js` + `libs/draco/gltf/draco_decoder.{js,wasm}` | فك ضغط هندسة `KHR_draco_mesh_compression`. |
| **KTX2Loader + Basis** | Three.js r170 JSM + WASM | `vendor/three170/examples/jsm/loaders/KTX2Loader.js` + `libs/basis/basis_transcoder.{js,wasm}` | جاهز ومربوط في `GLB42` لتحويل أنسجة KTX2/BasisU للـGPU (مُعدّ لمرحلة التحسين). |
| **SkeletonUtils** | Three.js r170 JSM | `vendor/three170/examples/jsm/utils/SkeletonUtils.js` (`clone as skClone`) | استنساخ مجسمات الشخصيات والحيوانات ذات العظام بدون تشارك نفس الهيكل. |
| **RoomEnvironment** | Three.js r170 JSM | `vendor/three170/examples/jsm/environments/RoomEnvironment.js` | توليد `CHARENV` (بيئة IBL خفيفة للمجسمات عبر `PMREMGenerator`). |
| **CSM + CSMShader** | Three.js r170 JSM | `vendor/three170/examples/jsm/csm/{CSM,CSMFrustum,CSMShader}.js` | ظلال متتالية (Cascaded Shadow Maps — 3 شرائح حتى 250م على `medium`/`high`؛ مطفأة على `low`/`vlow`). |
| **Water** | Three.js r170 JSM | `vendor/three170/examples/jsm/objects/Water.js` | ماء عاكس بخريطة نورمال متحركة ولمعان شمس (`v41-test`؛ مطفأ الانعكاس على `low`/`vlow`). |
| **Howler.js** | **v2.2.4** | `vendor/howler/howler.min.js` و `howler.core.min.js` | تشغيل أصوات الخطوات (`v40/steps.mp3`)، والنظام الاختياري `SFX42` (`?sfx=howler`, 18 ملف في `v42/sfx/`). |
| **@takram/three-atmosphere + pmndrs/postprocessing + astronomy-engine** | حزمة مدمجة | `v41/env-libs.js` (275 KB) + `v41/atmo/*.exr` | سماء وغلاف جوي فيزيائي (Bruneton precomputed scattering) + معالجة لاحقة (bloom/vignette/SMAA/tone-mapping على الجودات الأعلى) + حساب موقع الشمس/القمر (Don Cross MIT). |
| **الخطوط العربية المحلية** | WOFF2 (OFL) | `vendor/fonts/fonts.css` + 11 ملف `.woff2` | **Aref Ruqaa** (عناوين الرقعة وشاشة البداية)، **Cairo** (واجهة وأزرار)، **Noto Naskh Arabic** (نصوص وحوارات). |

### ب) مكتبات اختيارية مدمجة ومطفأة افتراضياً (Feature-Flagged Optional Libraries)
موجودة في `vendor/` لكنها **لا تتحمّل ولا تعمل** إلا عند تفعيل مفتاح URL أو `localStorage`:

| المكتبة | الإصدار | المسار | مفتاح التفعيل | البديل الافتراضي النشط فعلياً |
|---|---|---|---|---|
| **three.quarks** (`quarks.core` + `three.quarks`) | `0.15.6` / `0.15.7` | `vendor/quarks/{quarks.core,three.quarks}.esm.js` | `?fx=quarks` أو `ow_fx='quarks'` | جسيمات مخصصة خفيفة (مطر/شرر/دخان) أو بدون `FX42`. |
| **Rapier 3D (WASM)** | `@dimforge/rapier3d-compat` | `vendor/rapier/rapier.es.js` (2.06 MB) | `?phys=rapier` (`PHYS42`) / `?combat=rapier` (`HIT42`) | فيزياء مخصصة خفيفة `v10` + فحص تصادم كروي/صندوقي `pushOut` ومخروط ضربة. |
| **Recast Navigation (WASM)** | `@recast-navigation/{core,generators,wasm}` | `vendor/recast/{core.mjs,generators.mjs,recast-navigation.wasm-compat.js}` | `?nav=recast` أو `ow_nav='recast'` (`NAV42`) | شبكة إشغال مخصصة 1م + خوارزمية **A* مخصصة** بخلايا 1.5م داخل المدينة (والقرى). |

### ج) الوحدات البرمجية الداخلية (Project ES Modules)
- `v50g3/code/part-000.txt` (699 KB) + `part-001.txt` (845 KB) + `part-002.txt` (552 KB) ← تُدمج في `<script type="module">` واحد (11,946 سطر).
- `nature/nature-v41v.js` (و `nature.js`) — توزيع الصخور والنباتات الشامية حسب الخلايا (64م).
- `animals36/hunt.js` (2,048 سطر، `class WolfHunt`) — ذكاء اصطناعي متكامل لمطاردة الذئب للأيل (ترصد، مطاردة، هروب، تغذية).
- `shops/stable-v6-horses.js` — خيول الإسطبل وحركاتها.
- `shops/blacksmith-v7-fire-g38.js` — نار الكور وحركات الحدّاد (`PumpBellows`, `HammerTwoHand`, `Walk`, `Idle`).
- `shops/food-v5-fire.js` — نار فرن محل الطعام.
- `shops/supply-daylight.js` — إضاءة النهار الداخلية لمحل المؤن.
- `offline-ui42.js` + `sw.js` — PWA Service Worker (`ow-offline-v50g3`) وتنزيل الأصول بالخلفية عبر Background Fetch API.

### د) الأنظمة المكتوبة بالكامل بـ JavaScript صافي (ZERO External Library)
عند النقل إلى Godot، هذه الأنظمة هي **منطق اللعبة الأصلي** الذي ستعيد بناءه بـ GDScript + عقد Godot المدمجة:
- مولّد التضاريس الإجرائي (`terrainLib` — يعمل داخل Web Worker وفي الخيط الرئيسي)، وبث القطع (`Chunk Streaming` + `Floating Origin`).
- فيزياء اللاعب الثابتة (`v10` fixed-step 60 Hz، الانزلاق على الجدران `moveCollide`/`pushOut`، صعود الدرج `STEP_UP = 0.45m`، مقاومة المنحدرات `SLOPE_MAX = 1.2`).
- نظام القتال (سيوف، صد بالدرع، تفادي `dodge`، أقواس ونبال `ARROWS`، حساب الضرر، شريط الصحة والدم).
- الذكاء الاصطناعي للقرويين (`VWORK`، الحرس، الشهود، قطّاع الطرق، تجنب القصر `NPCK`، الحيوانات `FAUNA`، ركوب الخيل `V19`/`HORSEFIX`).
- بناء أزقة وكتل المدينة الإجرائية (`V18`/`V20` بأطلس واجهات 8×8 مرسوم بـ Canvas 2D) والسور (`V16`).
- الخريطة المصغرة وخريطة العالم الكاملة (`MAP20` — Canvas 2D بطابع الرق القديم).
- أنظمة تحسين الأداء (`CULL23`, `PERF46`, `MERGE48`, `REA`, `WARM2`, `G50`, `PRF`).

---

## 3. معمارية المحرك وحلقة اللعب الرئيسية (Engine Architecture & Main Loop)

### تسلسل الإقلاع (Boot Sequence)
1. **`index.html`:** يضبط CSS/HUD العربي (RTL)، يسجّل `importmap`، يثبّت معترض `window.fetch` (إعادة المحاولة 3 مرات + تجميع أجزاء `.0/.1/...` الـ 72 في الذاكرة)، ثم يجلب `v50g3/code/part-000..002.txt` بالتوازي ويحقنها كـ ES module واحد.
2. **التهيئة السريعة:**
   - يقرأ `localStorage['ow_settings2']` ويطبّق `lowAuto()` (إذا RAM ≤ 4 GB أو GPU من عائلة `Mali-G5x/G31/G70-72` أو `Adreno 5xx/6xx` أو `PowerVR` يبدأ تلقائياً على `vlow`).
   - يبني حقول العالم `WORLD = buildWorldFields(5000, 5000, WORLD_REG, 1.2)` + الطرق `buildRoads` + `ANX50.init` (تسوية أرضية القصر والملحق الملكي).
   - يشغّل `EMB42` لجلب `v42/emb/e-000..012.txt` وفك الـ 57 نموذجاً (ومع `EMBFREE` على `low`/`vlow` يُحرَّر الـ ArrayBuffer فور الانتهاء لتوفير 10 MB RAM).
   - يحمّل النماذج (`loadModels`), الأشجار (`loadTreeModels`), ويبني أول 12+ قطعة تضاريس عبر Web Workers (`updateChunks`).
3. **التسخين المسبق (`WARM2` + `G50`):**
   - قبل تفعيل زر «لعب» (`#sgPlay`)، «يزور» النظام المدينة وأقرب قرية تحت شاشة البداية لجمع الشيدرات مسبقاً (وعلى `vlow` يجمع أيضاً نسخ Lambert الخفيفة للشخصيات والحيوانات + يثبّت 4 أضواء نقطية دائمة عبر `G2L` حتى لا يعيد WebGL ترجمة الشيدرات أثناء المشي).
   - شاشة البداية تعرض تحليقاً سينمائياً حياً فوق المدينة والقصر؛ أما على `vlow` فتستخدم صورتين ثابتتين (`v50g3/menu1.jpg` و `menu2.jpg`) بحركة Ken Burns.

### حلقة الإطار الرئيسية `frame(rafTime)` (السطور L11210–L11238)
ترتيب التنفيذ في كل إطار بالضبط (مع أسماء قياسات البروفايلر `PRF`):
1. **تحديد معدل الإطارات (`cap5`):** على `vlow` (أو أثناء `G50` ما لم يكن `?fcap=0`) يتخطى الإطار إذا مضى أقل من `25 ms` (في باتش `v50g4-p12` الاختياري استُبدل بجدولة rAF-stride لـ 30fps ثابتة + DRS على `vlow`).
2. **حساب الزمن:** `rawDt = clock.getDelta()` (للـFPS والـHUD والخريطة)، و `dt = uiLock() ? 0 : Math.min(0.05, rawDt)` (للمحاكاة).
3. **`physicsAdvance(dt)` (`physics`):** خطوة ثابتة `PHYS.dt = 1/60s` (بحد أقصى `PHYS.max = 4` خطوات فرعية بالإطار) مع interpolation لموضع اللاعب وتطبيق Floating Origin.
4. **`updateCamera(dt)` + `PMQ.tick(dt)` (`camera`):** كاميرا الشخص الثالث + فحص اصطدام الكاميرا بالجدران (`camRayHit`).
5. **اللاعب (`player`):** تحديث موضع `avatar`، `updateCombat(dt)`، `updateAnim(dt)`.
6. **الكيانات والقتال (`creatures`):** `updateWolves`, `updateBandits`, `updateMounts`, `updateAnimals`, `updateArrows`.
7. **البيئة (`env`):** تحريك مستوى الماء ليتبع اللاعب، `updateEnv(dt)` (دورة الليل/النهار + الطقس)، `V20.tick(dt)` (ضوء الغروب وحشد VAT)، `goldSave20(dt)`.
8. **بث القطع (`chunks`):** كل `0.25s` يستدعي `updateChunks()` + `pump()` لتحميل القرى/المدينة تدريجياً.
9. **الجودة التلقائية والـHUD:** تحديث `fpsReal` كل 400ms (أو 1s)، وإذا `S.auto` مفعل و `fpsShown < 24` لأربع ثوانٍ متتالية يستدعي `stepDown()`.
10. **الخريطة (`mmp`):** `mmpTick(rawDt)` (على `vlow` يُرسم 3×/ثانية بدل 10×/ثانية عبر `?g2mm=0`) + `wmTick` إن كانت خريطة العالم مفتوحة.
11. **الطبيعة والحيوانات والقرى (`f_fauna`, `trees`, `villages`, `npck`, `vwork`, `fauna_shops`):** تحديث `FAUNA`، `T33` (LOD الأشجار)، القرى والـNPCs (`v_npcs` مع تخفيف التحديث على `vlow`: أقرب 6 كل إطار، <30م كل إطارين، 30–80م كل 6 إطارات، >80م متجمد ومخفي)، `NPCK`، `VWORK`، والمحلات.
12. **ما قبل الرسم والرسم (`c_warm2`, `c_cull23`, `render`):**
    - `CULL23.before()`: إحباط ما خارج الكاميرا (Frustum + Distance Culling) لنسخ InstancedMesh والشخصيات (على `vlow` يمسح المشهد كل 45 إطاراً بدل 15).
    - `REA`: تجميد `matrixAutoUpdate = false` على الكائنات الثابتة بعد 3 ثوانٍ من «لعب»، وخفض معدل تحديث الـ`AnimationMixer` لغير أقرب 6 شخصيات.
    - `renderer.render(scene, camera)` (أو `postprocessing` على الجودات العالية).

### جدول إعدادات الجودة (`PRESETS` — السطور L173–L180)

| الإعداد | الاسم العربي | `pr` (PixelRatio) | `view` (نصف قطر القطع ×128م) | `shadow` (حجم الظل) | `veg` (العشب) | `wq` (الماء) | `fx` | `pop` (كثافة NPCs) | تحسينات خاصة |
|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| `vlow` | منخفضة جدا | `0.55` | `3` (~384م) | `0` (مطفأ) | `0` | `1` (بلا انعكاس) | `0.3` | `0.35` | نماذج `vlow4/`، حد أنسجة 256/512، ضباب المدينة 80م، `est50far`، 4 أضواء ثابتة، `cap5=25ms`، `matrixAutoUpdate=false` |
| `low` | منخفض | `0.75` | `4` (~512م) | `0` (مطفأ) | `0.2` | `1` | `0.3` | `0.4` | حد أنسجة 512/512، `anim6`، `embfree` |
| `medium` | متوسط | `1.50` | `6` (~768م) | `1024` (CSM) | `0.6` | `2` | `0.6` | `0.7` | ظلال CSM 1024، ماء متوسط |
| `high` | عالٍ | `2.00` | `9` (~1152م) | `2048` (CSM) | `1.0` | `3` | `1.0` | `1.0` | أنسجة `-hq`، ظلال 2048، انعكاس ماء، خيار غيوم حجمية |
| `ultra` | فائق | `2.50` | `13` (~1664م) | `4096` (CSM) | `1.5` | `4` | `1.0` | `1.0` | أقصى مدى رؤية وكثافة |

---

## 4. خريطة العالم، التضاريس، المناطق والبيئة (World, Terrain & Environment)

### الأبعاد والأصل العائم (World Scale & Floating Origin)
- **البذرة الثابتة:** `CFG.SEED = 20260927`.
- **أبعاد العالم الفعلية:** `CFG.HW = 5000`, `CFG.HH = 5000` ← أي **10 كم × 10 كم** (`x ∈ [-5000, +5000]`, `z ∈ [-5000, +5000]`)، مع مستوى بحر `CFG.SEA = 0` وحاجز حدودي 500م خارج الساحل.
- **حجم قطعة التضاريس (Chunk):** `CFG.CH = 128 m × 128 m`. القطع البعيدة خارج شبكة `3×3` حول اللاعب تُدمج في شبكة واحدة لتقليل نداءات الرسم.
- **الأصل العائم (`ORG`):** تُحفظ إحداثيات العالم الحقيقية كأرقام `(x, z)` وتُطرح منها `ORG.x, ORG.z` عند وضع الكائنات في `THREE.Scene` لتجنب اهتزاز دقة الفاصلة العائمة (`float32` jitter) بعيداً عن `(0, 0)`.

### خريطة المناطق الـ 6 (`WORLD_REG`)
مخزّنة كخريطة ASCII بدقة `164 × 149` خلية (L273)، تُضاعف إلى `328 × 298` بترشيح Bilinear + Gaussian (`σ=4`, `rad=10`) + حقل مسافة الساحل Chamfer (`sd`):
- `0`: **البحر (Sea)**
- `1`: **المنطقة الطبيعية (Natural / Green Plains & Forests)** — مركز الجزيرة وتضم المدينة والغابات والقرى والبحيرات.
- `2`: **المنطقة الصحراوية (Desert)** — شرق الجزيرة.
- `3`: **المنطقة الجليدية (Ice/Snow)** — شمال الجزيرة.
- `4`: **المنطقة الحمراء (Red / Volcanic Lava)** — غرب الجزيرة (بقع وخطوط حمم متوهجة برتقالية).
- `5`: **المنطقة السوداء (Black / Obsidian)** — جنوب-غرب الجزيرة.

### معادلة ارتفاع التضاريس (`LIB.height(x, z)` — L553–L566)
1. ارتفاع أساسي مسطح `3.0 m` + تموّج بضوضاء متعددة الترددات (`FLAT_AMP = 1.2 m` مضروبة بوزن المنطقة `ak`: طبيعية `1.0`، صحراوية `1.25`، جليدية `0.50`، حمراء `0.83`، سوداء `0.67`):
   ```
   h = 3 + 1.2 * ak * (0.75 * noise(x*0.0066, z*0.0066) + 0.25 * noise(x*0.0182 + 40, z*0.0182))
   ```
2. **بحيرات ضحلة** في المنطقة الطبيعية (`q[1] > 0.55`, `sd > 100`, بعيداً عن المدينة `dc > 600`): حفر حتى `-5 m`.
3. **الجبال (`mtnAmt`):** سلاسل جبلية إجرائية مع صخور وجروف (`cliffsFor`, شبكة 22م، 11 نوع صخرة بارتفاعات `CLIFF_H`).
4. **تسوية الملحق الملكي (`ANX50.pad` / `WD.pal3d`):** يسوّي منطقة القصر والحديقة إلى منسوب واحد `L0` بانتقال ناعم بعرض 12م.
5. **الشاطئ والبحر:** عند `0 ≤ sd < 50` ينحدر الارتفاع بنعومة (`smoothstep`) من `h` إلى `-3 m`؛ وعند `sd < 0` يتعمق البحر حتى `-45 m`.

### الإحداثيات الفعلية للمعالم الرئيسية `(x, z)` (متحقق منها من التشغيل الحي)

| المعلم / المنطقة | الإحداثيات `(x, z)` بالمتر | التفاصيل المعمارية |
|---|---|---|
| **مركز المدينة (`CITY`)** | `(28.0, -607.0)` | مشتقة من `WORLD_CITY_UV = [0.5028, 0.4393]`. نصف قطر المدينة الداخلية `150m`، والسور الخارجي الموسّع (`CITY2X`) بنصف قطر **`210m`** + منطقة محجوزة بلا قرى/أشجار `CITY_ZONE_R = 600m`. |
| **نقطة بداية اللاعب (`SPAWN`)** | `(28.0, -347.0)` | `CITY.z + 200 + CITY_DR(60)` — جنوب السور مباشرة أمام البوابة الجنوبية. |
| **السوق (`MKX, MKZ` / نقطة القياس)** | مركز `(28, -589)` / قياس `(58.0, -632.0)` | صفّان من المحلات (`MK_N` شمال يواجه الجنوب: أدوات، أسلحة، متجر عام، صيدلية، مخبز، أقمشة، فاكهة×2؛ `MK_S` جنوب يواجه الشمال: حدّاد، أسلحة، أدوات، توابل، أقمشة، توابل) + محل المؤن وعربة التاجر. |
| **الإسطبل (`STABLE_AT`)** | `(4.0, -479.0)` و `(52.0, -479.0)` | `cx ± 24, cz + 128` قرب البوابة الجنوبية، بطول 30م وخيول حية. |
| **القصر الملكي والحديقة (`ANX50` + `EST50`)** | المركز `(28.0, -769.0)` (`cz - 162`)، الصندوق `x: [-28..+84]`, `z: [-839..-644]` | ملحق شمالي مسوّر (`A.x = 68, zN = -245`) يضم `palace-v13.glb` + `palace-garden-v15.glb` (أو نسخ `-lite` / `est50far`)، مغلق ببوابة جنوبية وحرس ملكي + منطقة حظر كاملة للـNPCs (`NPCK`). |
| **قرية تل الأمل (`VWORK`)** | `(-706.6, +160.0)` | أقرب قرية عاملة بنظام `VWORK` (قرويون يعملون بالحفر والطرق والحمل والجلوس)، وبقية القرى موزعة إجرائياً على شبكة 1100م بتباعد ≥ 900م. |
| **الغابة (نقطة القياس)** | `(288.0, -467.0)` | شرق-جنوب شرق المدينة، تضم أشجار `T33` ومخيمات قطّاع الطرق والذئاب والغزلان. |
| **شبكة الطرق (`buildRoads`)** | 9 طرق رئيسية | مبنية بـ A* على شبكة 100م تتجنب البحر والبحيرات ثم تنعيم Catmull-Rom كل 25م: `main-ice`, `main-red`, `main-black`, `main-desert` من البوابات الأربع + 5 طرق رابطة بين المناطق. |

### الإضاءة ودورة الليل/النهار والطقس (`updateEnv`, `NIGHT35`, `v40`, `v41`)
- **دورة اليوم الكاملة:** `15 دقيقة` حقيقية (`ENV.T` من 0 إلى 24 بمعدل `24 / 900` ساعة/ثانية).
- **الطقس التلقائي (كل 90–210 ثانية):** `clear` (66%)، `cloudy` (14%)، `fog` (6%)، `rain` (11%)، `storm` (3% مع ومضات برق `ENV.flash`).
- **تلوين المناطق (`REGTINT`):** يتغير لون الضباب والسماء تدريجياً حسب أوزان المنطقة الحالية حول اللاعب.
- **الإضاءة الليلية (`NIGHT35`):** فوانيس الشوارع تضيء بهالات دافئة (`0xffad5c`) وأضواء نقطية محدودة حول اللاعب (4 ثابتة على `vlow` عبر `G2L`) + إضاءة القصر والجامع.

---

## 5. الأصول ثلاثية الأبعاد، التكرار والحركات (3D Assets, Instancing & Animations)

- **فهارس الأصول:** `assets.json` يحتوي **600 ملف** (للحاسوب والجودة العالية، منها 114 ملف `-hq` للأنسجة والمجسمات عالية الدقة)، بينما `assets-phone.json` يحتوي **529 ملفاً** مخصصة للموبايل.
- **محمّل `GLB42` الموحّد:** يضبط Meshopt + Draco + KTX2 تلقائياً، يعيد المحاولة حتى 4 مرات عند أخطاء الشبكة، ويقوم على الموبايل بتصغير الصور تلقائياً وقت التحميل (`TCAP`: حد `256px` للمباني و`512px` للشخصيات على `vlow`؛ `512px` على `low`) عبر `createImageBitmap` مع تحرير الصورة الأصلية.
- **تبديل النماذج الخفيفة (`VLOW4` / `VLOW4B`):** على `vlow`، يُعاد توجيه طلبات الحيوانات/الحرس/القرويين/القصر تلقائياً إلى مجلدي `vlow4/` و `vlow4b/`.
- **تجميع الرسم (Batching & Instancing):**
  - **أزقة وبيوت المدينة (`V18`/`V20`):** مدمجة بالقطاعات مع أطلس واجهات 8×8 مرسوم بـ Canvas 2D + فتحات أبواب وشبابيك محفورة في المستوى القريب فقط (`LOD16`).
  - **الأشجار (`T33`):** 3 أنواع معتمدة فقط (`pine` صنوبر v4، `maple` قيقب v6، `willow` صفصاف v4 قرب الماء)، كل منها بـ 3 مستويات تفصيل (LOD0/1/2) + لوحة ثنائية مخبوزة (`Billboard`) للبعيد عبر `InstancedMesh`.
  - **الحشد الإضافي (`V20` VAT Crowd):** شخصيات حشد مخبوزة بتقنية Vertex Animation Texture في 4 نداءات رسم فقط.
  - **دمج الأجسام الثابتة (`MERGE48`):** يدمج الشبكات الثابتة المتشاركة بنفس المادة في نداء رسم واحد.
  - **التبديل المتأخر (`LATE42`):** أي شخصية ظهرت مؤقتاً بشكل إجرائي قبل وصول ملف GLB تتبدل تلقائياً فور اكتمال التحميل.
- **الهيكل العظمي والحركات:** استنساخ بـ `SkeletonUtils.clone` + `THREE.AnimationMixer` + نظام ترادف أسماء الحركات `ANIM_ALIAS` (يمسح بادئة `Armature|` قبل المطابقة).
- **حقوق وترخيص الأصول (`CREDITS.txt`):**
  - حركات المشي والوقوف للقرويين: **100STYLE Dataset** (Ian Mason et al., 2022 — **CC BY 4.0**).
  - حركات العمل للقرويين وأدواتهم: **Kevin Iglesias — Human Basic Motions FREE / Human Crafting Animations FREE** (Unity Asset Store EULA — راجع الترخيص عند الاستخدام التجاري خارج Unity/الاستخدام المستقل).
  - خامات القرية: **Poly Haven (CC0)**.

---

## 6. اللاعب، الفيزياء، الكاميرا، القتال والاقتصاد (Player, Physics, Camera & Combat)

### الفيزياء والحركة (`v10` Fixed-Step @ 60 Hz)
- **المتغيرات الثابتة:**
  - `PL_R = 0.36 m` (نصف قطر تصادم اللاعب؛ `0.78 m` عند ركوب الحصان `MNT.on`).
  - `WALK = 1.5 m/s`، `RUN = 9.5 m/s`، السباحة `×0.5`، الهجوم `×0.35`، التفادي `11.0 m/s`.
  - `GRAV = 24.0 m/s²`، `STEP_UP = 0.45 m` (أقصى ارتفاع درجة يُصعد مشياً بلا قفز)، `SLOPE_MAX = 1.2` (~50° أقصى ميل للصعود، وبعده ينزلق اللاعب).
  - `SUB_STEP = Math.min(0.2, PL_R * 0.5) = 0.18 m`: تقسيم كل حركة أفقية إلى خطوات فرعية ≤ 0.18م لمنع اختراق الجدران الرفيعة (`tunneling`) مع إلغاء مركّبة السرعة العمودية على الجدار للانزلاق السلس.
- **الكاميرا (`CAM`):** شخص ثالث بمسافة افتراضية `dist = 6 m`، ميل `pitch ∈ [-0.35, 1.3]`، تبديل الكتف `shoulder = ±1`، مع `camRayHit` لمنع دخول الكاميرا داخل الجدران.

### التحكم (لوحة المفاتيح / الفأرة / اللمس)
- **الحاسوب:** `WASD`/الأسهم (حركة)، `Shift` (ركض)، `Space` (قفز)، الفأرة مع `PointerLock` (توجيه)، `LMB` أو `J` (هجوم)، `RMB` أو `K` (رمي/قوس، أو صد بالدرع مع `btn20`)، `C` أو `Left Ctrl` (تفادي/دحرجة)، `E` (تفاعل/حوار/شراء)، `Q` (تبديل الكتف/الصد)، `Esc` (إغلاق القوائم).
- **الجوال (Touch):** مقبض افتراضي يسار (`#stick` نصف قطره 40px؛ سحب > 90% يفعّل الركض تلقائياً)، منطقة التفاف يمين (`#look` بحساسية ×1.3)، وأزرار `#bAtk` (هجوم)، `#bJump` (قفز)، `#bTalk` (تفاعل)، `#bRun` (تبديل الركض)، وزر الصد (يظهر مع الدرع فقط).

### القتال والمعدات والمحلات
- **حالة البداية (`ST`):** `hp = 100`، `dmg = 25` (بدون سيف في v32: السيف يُشترى من الحدّاد)، `armor = 0`، `gold = 25`.
- **آليات القتال:**
  - **الهجوم (`doAttack`):** يصدر ضجيجاً بمدى `30 m` (`makeNoise(30)`).
  - **التفادي (`doDodge`):** سرعة `11 m/s` مع `0.55 s` مناعة ضد الضرر (`ST.iframe = 0.55`).
  - **القوس/النبال (`doShoot`):** يطلق سهماً بسرعة `45 m/s` بعمر `3 s`، مع تأخير مطابقة لحركة الشد `P22.BOW_REL`.
  - **الضرر الوارد (`hurt`):** `hp -= n * (1 - 0.2 * ST.armor) * gearRed()` مع مناعة `0.4 s` وتقليل إضافي عند الصد الاتجاهي بالدرع (`__btn20.blockDmg`). عند `hp <= 0` يعود اللاعب إلى `SPAWN`.
- **المعدات الـ 37 (لدى الحدّاد `smith`):**
  - **7 سيوف (`WEAPONS`):** من «سيف خفيف» (ضرر 26، سعر 20 ذهب) حتى «سيف مزدوج اليد» (ضرر 50، `two: true`).
  - **4 أقواس ونبال (`RANGED`):** قوس متوسط (24، cd 0.45s)، قوس طويل (30، 0.55s)، نبال خفيف (34، 0.75s)، قوس نبل (42، 0.95s).
  - **2 جعبتا سهام (`QUIVERS`):** سهام (+6)، سهام النبال (+8).
  - **7 دروع يدوية (`SHIELDS`):** تخفيض ضرر من `12%` (دائري) حتى `36%` (أسطوري).
  - **7 خوذ (`HELMS`):** تخفيض من `5%` حتى `17%` (ملكية).
  - **5 دروع جسد (`BODYS`):** تخفيض من `10%` حتى `27%` (ملكي).
  - **5 أطقم كاملة (`SETS`):** تملأ خانتي الخوذة والدرع معاً، تخفيض من `16%` حتى `40%` (طقم ملكي).
- **المحلات (`SHOPS`):** 10 أنواع (`general`, `bakery`, `pharm`, `cloth`, `fruit`, `weapon`, `tools`, `spice`, `pottery`/الإسطبل، `smith`/الحدّاد) تبيع الطعام/الجرعات (`+15..+50 HP`) وصقل السيف (`+8 dmg` حتى 3 مستويات) والخيول (`120 / 180 / 250` ذهب).

---

## 7. الـNPCs، القرى، الحرس، قطّاع الطرق، الحيوانات والخيول

- **القرى و `VWORK`:** تُولَّد القرى على شبكة 1100م في المنطقة الطبيعية. في «قرية تل الأمل» `(-706.6, 160.0)` يعمل نظام `VWORK` بحركات عمل يومية (حفر، طرق، حمل، قطف، حديث، جلوس، وتثبيت طرف الثوب `v50f`).
- **ملاحة المدينة ومنع دخول القصر:**
  - شبكة إشغال بدقة `1 m` للمدينة + `A*` بخلايا `1.5 m` (تمر عبر أزقة `4.8–6 m`).
  - نظام `NPCK` يبقي جميع الـNPCs خارج صندوق القصر والحديقة تماماً.
- **الحرس وأمن القصر:** حراس بسيف/رمح (`guard/`) + حرس ملكي (`royal-guard/`). عند رصد مخالفة أو تسلل يظهر مؤشر تعجب لمدة `SPOT_T = 1.4 s` ثم المطاردة وتجمّع الحرس القريبين (`guardsCrowd`).
- **قطّاع الطرق (`CAMPS`):** مخيمات في الغابات (خيام + نار مخيم)، كمائن نهارية، سرقة، تجنّب القرى، وحركات كاملة (`Idle/Walk/Sneak/Run/CombatIdle/Attack/Hit/Death` من `bandit.glb`).
- **الحيوانات (`FAUNA` + `animals36/hunt.js`):**
  - أكثر من **20 نوعاً/لوناً**: أبقار وثيران (`cow`, `bull`)، أغنام وكباش (`sheep`, `ram`, `fluffysheep`)، دجاج وإوز (`rooster`, `goose`)، طاووس حديقة القصر (`peacock`)، غربان على أسطح المدينة (`crow`, `raven`)، نسور (`eagle`)، 4 ألوان غزلان/أيائل (`stag-brown/red/black/olive`)، و5 ألوان ذئاب (`wolf-grey/black/white/red/olive`).
  - الذئاب والغزلان في البرية تشغّل محرك الصيد `WolfHunt` (`animals36/hunt.js`, 2048 سطر).
- **الخيول والركوب (`MOUNT_DEF`, `V19`, `HORSEFIX`):** 3 خيول للشراء من الإسطبل — الكميت (`walk 5 / run 10.5`, 120 ذهب)، الأشهب (`5.2 / 11.5`, 180 ذهب)، الأدهم (`5.4 / 12.5`, 250 ذهب) — مع ركض مائل للأمام واستدعاء بالصفير يتتبع مسار A* للالتفاف حول الجدران (`HORSEFIX`).
- **ملاحظة سلوك الليل (`v50g5wf2`):** على نسخة الاختبار التجريبية (`v50g5wf2`) أُضيف إصلاح عودة الباعة إلى بيوتهم ليلاً (`?keeperwalk=0` — موثق في `docs/v50g5wf2-notes/PUBLISH-v50g5wf2.md`)؛ في `tab/v50g3` الأساسي كان الباعة البعيدون (>80م) يتجمدون ليلاً بسبب التجميد بعيد المدى. في Godot، اجعل جدول حركة الـNPCs اليومي (مثل العودة للبيت ليلاً) يعمل كمحاكاة خفيفة (positions-only) حتى لو كان الـMesh مخفياً عن الكاميرا!

---

## 8. الواجهة العربية، الخريطة، الصوت، الحفظ ومفاتيح التشغيل

### الواجهة العربية (RTL UI) والخريطة (`MAP20`)
- واجهة HTML/CSS/SVG كاملة بطابع «ذهبي + كحلي» وإعدادات بطابع «الصحراء» (`dir="rtl"`).
- داخل تبويب المعدات يوجد معاينة ثلاثية الأبعاد حية للشخصية (`#doll`, `window.__doll`) ترسم فقط عندما تكون النافذة مفتوحة.
- **الخريطة المصغّرة والخريطة الكاملة (`MAP20`):** مرسومة على `<canvas>` ثنائي الأبعاد بطابع الرق القديم مع تظليل تضاريس وخطوط كنتور وطرق ومبانٍ وعلامات، وتعمل بميزانية خلفية صغيرة كي لا تسبب تقطيعاً.

### الصوت (`Audio`)
- **19 ملف `.mp3` جاهزة** (إجمالي ~120 KB):
  - `v40/steps.mp3` (48.9 KB — sprite لخطوات الحجر/العشب/الرمل).
  - `v42/sfx/`: `grass-1..4.mp3`، `stone-1..4.mp3`، `hoof-1..4.mp3`، `snort-1.mp3`، `swing-1..2.mp3`، `hit-1..3.mp3`.
- في Godot ستنتقل مباشرة إلى `AudioStreamPlayer` / `AudioStreamPlayer3D` + `AudioStreamRandomizer` بدون أي حاجة لـ Howler.

### مفاتيح الحفظ (`localStorage` — 19 مفتاحاً)
| المفتاح | الغرض |
|---|---|
| `ow_settings2` | إعدادات الجودة الحالية (`preset`, `auto`, `fps`, `pr`, `view`, `shadow`, `veg`, `wq`, `fx`, `pop`). |
| `ow_gear_v32` | الأسلحة المملوكة والسلاح المجهَّز حالياً (`{ v: 1, w: [...], cur }`). |
| `ow_gold_v20` | رصيد الذهب المحفوظ. |
| `ow_horse_v19` | الحصان المملوك وحالته. |
| `ow_quality`, `ow_q_applied`, `ow_q_prev` | تفضيل فئة الرسوم (`high` / `mobile` / `auto`). |
| `ow_vlow_v50d3`, `ow_lowauto_v50d2` | علامات التحديد التلقائي لمرة واحدة للأجهزة الضعيفة. |
| `ow_v40_steps`, `ow_v41_clouds` | تفعيل/إيقاف صوت الخطوات والغيوم الحجمية. |
| `ow_fx`, `ow_phys`, `ow_nav`, `ow_sfx`, `ow_combat` | تفعيل الوحدات الاختيارية (`quarks`, `rapier`, `recast`, `howler`). |
| `ow_offline_ok_*`, `ow_offline_pending_*` | حالة تنزيل ملفات الأوفلاين. |

### أبرز مفاتيح الرابط (URL Debug & Kill-Switch Flags — 70 مفتاحاً في الكود)
- **القياس والتشخيص:** `?hud=1` (شريط أداء حي)، `?prof=1` (بروفايلر `PRF.fr` لكل نظام)، `?shaderlog=1`، `#debug` (إظهار أسهم الأبواب ودوائر التصادم).
- **مفاتيح الإيقاف والتجربة:** `?v50g=0` (إلغاء شاشة البداية)، `?v50g2=0` / `?v50g3=0` / `?v50g5=0`، `?palace3d=0`، `?city2=0`، `?npckeep=0`، `?vwork=0`، `?vil4=0`، `?fcap=0`، `?perf=0`، `?merge=0`، `?warm2=0`، `?vmdl=0`، `?texcap=N`، `?v40=off`، `?water=0`، `?atmo=0`، `?csm=0`، `?clouds=1`.
- **تفعيل الوحدات الاختيارية:** `?fx=quarks`، `?phys=rapier`، `?nav=recast`، `?sfx=howler`، `?combat=rapier`.
- **مفاتيح باتش `v50g4-p12` (في `docs/v50g4-p12.patch`):** `?v50g4=0`، `?pace=0`، `?drs=0`.

---

## 9. خارطة النقل العملية من Three.js إلى Godot 4 (Three.js → Godot 4 Migration)

### أ) الخبر الأفضل: نظام الإحداثيات والمقياس متطابقان 100%!
- **Three.js و Godot 4** يستخدمان نفس نظام الإحداثيات تماماً: **يميني (Right-Handed)، المحور `Y+` للأعلى، والأمام `-Z`، والوحدة = 1 متر**.
- هذا يعني أن جميع إحداثيات العالم (`CITY`, `SPAWN`, `VILLAGES`, `ANX50`, `STABLE_AT`) ومعادلة `LIB.height(x, z)` وجميع مجسمات الـ`.glb` ستعمل في Godot 4 **بدون قلب محاور ولا تحويل مقياس**!

### ب) جدول التحويل المباشر 1-إلى-1 (Three.js → Godot 4)

| العنصر في Three.js (`v50g3`) | المقابل المباشر في Godot 4 | ملاحظات عملية |
|---|---|---|
| `THREE.Scene` + `Group` | `Node3D` + شجرة مشاهد `.tscn` | قسّم العالم لمشاهد فرعية: `City.tscn`, `PalaceEstate.tscn`, `Village.tscn`, `Player.tscn`, `NPC.tscn`. |
| `GLTFLoader` (Meshopt / Draco) | استيراد `.glb` المدمج في Godot 4 | Godot 4 يدعم glTF 2.0 + Meshopt + Draco افتراضياً! شغّل `reassemble_for_godot.mjs --copy-all` أولاً ثم اسحب المجلد إلى `res://assets/`. |
| `InstancedMesh` (الأشجار `T33`، زينة الأزقة، الفوانيس) | `MultiMeshInstance3D` | ممتاز جداً على الموبايل؛ قلّل نداءات الرسم بدمج كل شجرة/فانوس داخل القطاع في `MultiMesh` واحد. |
| `SkinnedMesh` + `AnimationMixer` + `SkeletonUtils.clone` | `Skeleton3D` + `AnimationPlayer` / `AnimationTree` | أنشئ مشهداً موروثاً (Inherited Scene) لكل نوع شخصية أو حيوان؛ أعد استخدام `AnimationLibrary` عبر `BoneMap` (Humanoid Retargeting). |
| `terrainLib` Web Worker + `Chunk Streaming (128m)` | `ArrayMesh` (أو إضافة **Terrain3D** / **HTerrain**) + `WorkerThreadPool` | يمكنك ترجمة `LIB.height` و `WORLD_REG` مباشرة إلى GDScript/C# أو خبز Heightmap + Splatmap بدقة 2048/4096 من نفس الدالة! |
| `ORG` (Floating Origin) | تحريك جذر العالم (`WorldRoot`) أو تفعيل **`double` precision** (في بناء مخصص) — لـ 10×10 كم يكفي **تحريك بسيط عند `> 2000 m`** | في حدود `±5000 m` دقة `float32` ~`0.0005 m`، لذا Floating Origin بسيط (نقل العالم عند تجاوز 2 كم من `(0,0)`) يحل المشكلة تماماً. |
| `v10` Fixed-Step (`1/60s`) + `moveCollide` + `STEP_UP` | `CharacterBody3D` داخل `_physics_process(delta)` (60 Hz افتراضياً) | `move_and_slide()` مع `floor_max_angle = deg_to_rad(50)` (`SLOPE_MAX = 1.2`) + `ShapeCast3D` صغير لصعود الدرج `0.45 m`. |
| `CAM` (كاميرا الشخص الثالث + `camRayHit`) | `SpringArm3D` + `Camera3D` | `SpringArm3D` يحل تصادم الكاميرا بالجدران تلقائياً بدون كود يدوي! |
| `L.solid` / `*_collider` في `palace-v13.glb` | `StaticBody3D` + `CollisionShape3D` (في Godot أضف اللاحقة `-colonly` أو أنشئ `CollisionShape` من عقد `*_collider` عبر `EditorScenePostImport`) | ملاحظة ذهبية: سكربت `EditorScenePostImport` قصير يحوّل كل عقدة تنتهي بـ `_collider` في `palace-v13.glb` تلقائياً إلى مصادم غير مرئي! |
| شبكة A* في المدينة (`1.5m`) / `NAV42` Recast | `NavigationRegion3D` + `NavigationAgent3D` | Godot 4 يدمج **Recast/Detour أصلياً بلغة C++**! أسرع بكثير من JS/WASM ويدعم تجنب العوائق (`avoidance`). |
| `V17` + `v40` CSM + `v41` Atmosphere | `WorldEnvironment` (`ProceduralSkyMaterial` أو `PhysicalSkyMaterial`) + `DirectionalLight3D` (ظلال 3-split CSM على العالي، ومطفأة على `vlow`) | لا حاجة لـ `takram/three-atmosphere` الثقيل على الموبايل؛ `PhysicalSkyMaterial` المدمج في Godot يعطي شروقاً وغروباً وليلاً ممتازاً. |
| `Water.js` | `MeshInstance3D` + `ShaderMaterial` ماء بسيط (تجنّب Planar Reflection على الأجهزة الضعيفة) | على `vlow`/`low` استعمل Normal scroll + Fresnel فقط لتجنب مضاعفة نداءات الرسم. |
| `CULL23` + `LOD16` + `est50far` | `GeometryInstance3D.visibility_range_end` + **HLOD / VisibilityNotifier3D** + **Occlusion Culling** (`OccluderInstance3D`) | Godot 4 يدعم `visibility_range_begin/end` و `LOD` مدمجاً بالمحرك بـ C++ بدون حلقة JS كل 45 إطاراً! |
| `Howler.js` + `v42/sfx/*.mp3` | `AudioStreamPlayer3D` + `AudioStreamRandomizer` | يدعم التخفيف المسافي (3D attenuation) وتغيير النبرة العشوائي (`pitch_scale`) تلقائياً. |
| HTML/CSS RTL HUD + `Aref Ruqaa`/`Cairo`/`Noto Naskh` | عقد `Control` مع `layout_direction = RTL` + ملفات `.woff2`/`.ttf` نفسها (Godot 4 يدعم **HarfBuzz + ICU BiDi** للغة العربية بالكامل!) | تأكد من تفعيل `TextServerAdvanced` (الافتراضي في Godot 4) واختيار `text_direction = RTL`. |
| `MAP20` (خريطة الرق Canvas 2D) | `SubViewport` أو `TextureRect` مع خريطة مخبوزة مسبقاً + أيقونات `Control` | خبز صورة التضاريس والطرق مرة واحدة كـ `Texture2D` يزيل قفزات `mmp` (التي كانت تصل 32ms في المتصفح!). |
| `localStorage` (19 مفتاحاً) | `ConfigFile` (`user://settings.cfg`) + JSON (`user://save.json`) | سريع ومستقر على Android و Desktop. |

### ج) إعدادات Godot 4 الموصى بها لـ Galaxy A14 (Mali-G52 / 4 GB RAM) و MatePad SE 11
بناءً على قياسات المرحلة 0 الفعلية (`docs/v50g4-BASELINE.md` — حيث كانت الأنسجة 719–804 والمثلثات 311k–392k و`est50far` مرئية من 1050م):
1. **المحرّك الرسومي (Renderer):** اختر **Mobile (Vulkan)** أو **Compatibility (OpenGL ES 3.0)** — **لا تستخدم Forward+** على Galaxy A14. (اختبر الاثنين على A14 الحقيقي؛ غالباً Compatibility أو Mobile بدون Post-Processing أثبت على Mali-G52).
2. **ضغط الأنسجة (VRAM):** فعّل **VRAM Compressed (ETC2 / ASTC)** لجميع الأنسجة في إعدادات الاستيراد، وحدّد الحد الأقصى لحجم النسيج `512px` على الإعداد المنخفض (يحل تلقائياً مشكلة الـ 719–804 نسيج غير مضغوط التي عانت منها نسخة WebGL!).
3. **قفل الفريمات وقياس الدقة:**
   - استهدف 30fps نظيفة على الأجهزة الضعيفة (`Engine.max_fps = 30` + `DisplayServer.VSYNC_ENABLED`) أو 60fps على الأجهزة القوية.
   - فعّل `rendering/scaling_3d/scale` (`0.55`–`0.75` مع Bilinear أو FSR 1.0) لخفض عبء تعبئة البكسل على Mali-G52 مع بقاء نصوص الـUI العربية حادة 100% على دقة الشاشة الأصلية!
4. **إصلاح مشاكل الأداء التي اكتشفناها في المرحلة 0 من أول يوم:**
   - اضبط `visibility_range_end` على نموذج القصر البعيد (`est50far`) ليكون `≤ 450 m` بدلاً من ظهوره من `1,050 m` داخل القرية (وفّر فوراً ~61,000 مثلث و+85 نسيج!).
   - فعّل **Baked Occlusion Culling** لأسوار وبيوت المدينة لإخفاء ما خلف الجدران تلقائياً.
   - قسّم تحديثات ذكاء الـNPCs على عدة إطارات (Time-slicing) حتى لا تظهر قفزات دورية (التي كانت 35ms في `c_cull23` و32ms في `mmp`).

### د) ترتيب النقل العملي المقترح (Step-by-Step Migration Order)
1. **الخطوة 1 — تجميع الأصول واستيرادها:** شغّل `node tools/reassemble_for_godot.mjs --copy-all`، أنشئ مشروع Godot 4 (Mobile/Compatibility)، واضبط `EditorScenePostImport` لتحويل `*_collider` إلى `StaticBody3D` وتفعيل ضغط ETC2/ASTC.
2. **الخطوة 2 — التضاريس والأصل العائم + اللاعب والكاميرا:** انقل `WORLD_REG` و `LIB.height(x, z)`، ابنِ `CharacterBody3D` بثوابت `v10` (`WALK=1.5`, `RUN=9.5`, `GRAV=24`, `STEP_UP=0.45`) + `SpringArm3D` + مقبض اللمس العربي.
3. **الخطوة 3 — المدينة، القصر، السوق، القرية (تل الأمل):** ضع المعالم بنفس إحداثيات الجدول في القسم 4، استخدم `MultiMeshInstance3D` للأشجار والفوانيس والزينة، وأضف `Occlusion Culling` و `visibility_range`.
4. **الخطوة 4 — الـNPCs، الملاحة، الحيوانات، والقتال:** استبدل A* بـ `NavigationRegion3D` + `NavigationAgent3D`، انقل جدول المعدات الـ 37 (`WEAPONS`..`SETS`) والمحلات الـ 10 (`SHOPS`) ونظام الحرس وقطّاع الطرق و`WolfHunt` والخيول.
5. **الخطوة 5 — الواجهة العربية RTL والخريطة والصوت والحفظ:** انقل خطوط `Aref Ruqaa`/`Cairo`/`Noto Naskh` وملفات `v42/sfx/*.mp3`، اخبز الخريطة المصغرة كـ `Texture2D`، واربط `user://save.json`.
6. **الخطوة 6 — الاختبار المبكر على Galaxy A14 الحقيقي:** صدّر APK تجريبي مبكراً بعد الخطوة 3 وراقب `Performance.get_monitor()` (Draw Calls ≤ 100، Triangles ≤ 150k، Frame time ≤ 33.3 ms).
