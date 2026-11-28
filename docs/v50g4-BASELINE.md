# v50g4 — Phase 0 Baseline (`tab/v50g3` @ `584c75e`)

**Date:** 2026-11-25 (UTC)  
**Scope:** Phase 0 baseline measurement ONLY — zero code changes, zero git commits/pushes, zero publishing.  
**Repository:** `mustafashqair/open-world-game` (local read-only copy `/tmp/ow_check`, working tree clean).

---

## 1. Exact Measured Build & Environment

### Git & Build Fingerprints
- **Branch:** `tab/v50g3` (matches `origin/tab/v50g3` exactly at measurement time; `origin/main` is at `e9d41bbba849dac22b134055e502ed928d08b5a7`)
- **Commit:** `584c75e66a69210ffee878d0824b0cfee90d726a` (`Merge PR #40 (mistral/gc7c) into tab/v50g3 — Mustafa OK 12:03 Nov 8`)
- **Active code loaded by `index.html` (line 1221):** `v50g3/code/part-000.txt`, `part-001.txt`, `part-002.txt`
- **Large assets:** All 31 split assets from `large-files/manifest.json` (182.6 MB total) were assembled into a separate temporary overlay directory with SHA-256 verification (31/31 matched) and served via a local static HTTP server (`Cache-Control: no-store`, 0 HTTP 404s across all runs), leaving `/tmp/ow_check` completely untouched.

| File | Size (bytes) | MD5 |
|---|---:|---|
| `index.html` | 291,790 | `0d9acd3cffc43c1a26a5187fca2fb3b6` |
| `v50g3/code/part-000.txt` *(active)* | 698,738 | `70935aaa04648ae52c0156463e0501bc` |
| `v50g3/code/part-001.txt` *(active)* | 844,858 | `ede5873905d8439647e07c66e0f4b485` |
| `v50g3/code/part-002.txt` *(active)* | 552,015 | `88acf35786cc04f1955e66b50fb6ebeb` |
| `v50g2/code/part-000.txt` *(inactive)* | 678,861 | `6f9df9d4e335458affd1d7bbec820c89` |
| `v50g2/code/part-001.txt` *(inactive)* | 703,925 | `dd4c769fa6416f6fefff29c7397e3799` |
| `v50g2/code/part-002.txt` *(inactive)* | 697,072 | `0078eef6d47e29754fd19690f327d44d` |
| `v50g/code/part-000.txt` *(inactive)* | 676,501 | `64fda3c0aee5fdb39063b96b3cd0fa66` |
| `v50g/code/part-001.txt` *(inactive)* | 701,559 | `614c7cbbac7f524fe3a9c2d6ecd714fd` |
| `v50g/code/part-002.txt` *(inactive)* | 694,431 | `233b97867455feaddd711ded40f8dbd3` |

### Emulation & Hardware Environment
- **Browser:** Headless Chromium 1140 (Playwright), SwiftShader software WebGL (`--use-gl=angle --use-angle=swiftshader --enable-unsafe-swiftshader`), `--renderer-process-limit=1`, `--js-flags=--max-old-space-size=2048`, `--enable-precise-memory-info`.
- **Galaxy A14 Emulation (`tools/h/bench.mjs` defaults):**
  - User-Agent: `SM-A145F` (Android 13, Chrome 130 Mobile)
  - Viewport: `800×360` CSS, `deviceScaleFactor=2`, `isMobile=true`, `hasTouch=true`, `navigator.deviceMemory=4`
  - CPU Throttling: CDP `Emulation.setCPUThrottlingRate` = **4×** (`THR=4`)
  - Service workers blocked (`serviceWorkers: 'block'`), `auto: false` (adaptive quality disabled so presets stay fixed).
- **Host:** 16-core Linux VM, ~13 GiB available RAM, 1 Chrome process at a time (zero cross-browser contention).
- **Verified rendering:** All runs exited with 0 page/console errors (`errs=[]`), loaded `v50g3` fully, clicked `#sgPlay`, and rendered real 3D frames (verified via `bench_*_last.jpg` screenshots showing avatar, city wall, terrain, HUD4 overlay, and minimap).

---

## 2. Harness & Instrumentation Findings (Read Before Comparing Tables)

Two quirks in the current repository tools/code were observed during Phase 0 (not modified):

1. **`tools/h/bench.mjs` `PRESET=high` falls back to `medium` render parameters:**  
   `bench.mjs` writes only `{ preset: 'high', auto: false, fps: true }` into `ow_settings2` and forces `ow_q_applied='mobile'`. In `v50g3/code/part-000.txt` (lines 181–185), `S` initializes from `PRESETS.medium` (`pr: 1.5, view: 6, shadow: 1024`) and `lowAuto()` only expands `PRESETS.low` / `PRESETS.vlow` — not `PRESETS.high`. Therefore, unmodified `bench.mjs` with `PRESET=high` actually rendered at **`pr=1.5`, `1200×540`, `shadow=1024`** (while disabling `FRAME4.md` mixer throttling).  
   - **Action taken:** Both the unmodified `tools/h/bench.mjs` run (`high [bench.mjs]`) AND a supplemental run with full `PRESETS.high` fields (`pr=2.0`, `1600×720`, `view=9`, `shadow=2048`, `veg=1`, `wq=3`, `fx=1`, `pop=1`) are reported below.
2. **`PRF.calls` / `PRF.tris` read `1` on `medium` and `high` (and `bench.mjs` omits `1% low`, `stddev`, and `renderer.info.memory`):**  
   - On `medium` and `high`, `V40.render` ends with a 1-triangle post-processing pass, resetting `renderer.info.render.calls`/`triangles` to `1` before `PRF.end()` reads them. Real scene draw calls/triangles are captured by `HUD4` (`?hud=1`) and `bench.mjs`'s frustum `breakdown` (`estCalls`/`estTrisK`).
   - Unmodified `tools/h/bench.mjs` reports `fps`, `p50`, `p95`, `worst`, `med`, `mean`, `heap`, and `hudText` (`tex`), but does **not** compute `1% low FPS`, `frame-time stddev (ms)`, or `renderer.info.memory.geometries`. All missing metrics were captured in our companion full-`PRF.fr` runs (`prof60_vlow_*` and `ext_*`) using the exact same A14 + SwiftShader configuration.

---

## 3. Part A — All Quality Presets (`vlow` → `high`, Galaxy A14 SwiftShader `THR=4`)

### 3A. Unmodified `tools/h/bench.mjs` (15 s dwell per area, URL `/?prof=1&hud=1`)

| Preset | Ready (s) | Canvas (px) / PR / Shadow | Area | Frames | Avg FPS | p50 (ms) | p95 (ms) | Worst (ms) | Draw Calls *(PRF / HUD)* | Tris *(PRF / HUD)* | Textures *(HUD)* | JS Heap (MB) | `PRF.total` mean (ms) | CPU Logic mean (ms) | `PRF.render` mean (ms) |
|---|---:|---|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|
| **`vlow`** | 87.0 | `440×198` / `0.55` / none | City | 274 | **18.2** | 51.4 | 106.8 | 280.5 | 124 / 156 | 399k / 459k | 715 | 302 | 27.60 | 10.96 | 15.95 |
| **`vlow`** | 87.0 | `440×198` / `0.55` / none | Market | 335 | **22.2** | 41.8 | 85.0 | 284.0 | 87 / 103 | 373k / 430k | 721 | 298 | 23.89 | 9.94 | 13.36 |
| **`vlow`** | 87.0 | `440×198` / `0.55` / none | Village | 267 | **17.8** | 44.4 | 107.7 | 227.0 | 73 / 70 | 215k / 220k | 748 | 306 | 20.47 | 10.98 | 8.82 |
| **`vlow`** | 87.0 | `440×198` / `0.55` / none | Forest | 389 | **25.8** | 36.0 | 63.9 | 339.9 | 97 / 84 | 261k / 250k | 738 | 318 | 15.61 | 5.20 | 9.86 |
| **`low`** | 127.8 | `600×270` / `0.75` / none | City | 83 | **5.5** | 172.7 | 334.6 | 673.4 | 348 / 220 | 1,105k / 512k | 816 | 365 | 81.23 | 32.70 | 48.39 |
| **`low`** | 127.8 | `600×270` / `0.75` / none | Market | 93 | **6.2** | 156.9 | 311.9 | 426.5 | 408 / 361 | 1,178k / 1,195k | 821 | 364 | 76.57 | 27.25 | 49.20 |
| **`low`** | 127.8 | `600×270` / `0.75` / none | Village | 85 | **5.6** | 184.2 | 309.1 | 390.0 | 118 / 111 | 734k / 470k | 848 | 375 | 49.00 | 25.91 | 23.04 |
| **`low`** | 127.8 | `600×270` / `0.75` / none | Forest | 111 | **7.4** | 128.3 | 207.9 | 281.2 | 279 / 271 | 842k / 795k | 849 | 370 | 54.54 | 16.75 | 37.68 |
| **`medium`** | 213.4 | `1200×540` / `1.50` / 1024 | City | 30 | **2.0** | 442.0 | 1110.6 | 1154.9 | 1* / 272 | 1* / 553k | 856 | 386 | 169.53 | 54.84 | 114.57 |
| **`medium`** | 213.4 | `1200×540` / `1.50` / 1024 | Market | 32 | **2.1** | 431.0 | 698.1 | 1004.4 | 1* / 270 | 1* / 878k | 860 | 378 | 121.49 | 40.29 | 81.08 |
| **`medium`** | 213.4 | `1200×540` / `1.50` / 1024 | Village | 25 | **1.7** | 593.9 | 1166.5 | 1225.8 | 1* / 128 | 1* / 633k | 891 | 399 | 195.88 | 34.90 | 160.96 |
| **`medium`** | 213.4 | `1200×540` / `1.50` / 1024 | Forest | 34 | **2.3** | 428.7 | 788.8 | 953.3 | 1* / 483 | 1* / 1,361k | 893 | 428 | 135.45 | 38.07 | 97.26 |
| **`high` *(bench.mjs)*** | 219.3 | `1200×540` / `1.50` / 1024† | City | 32 | **2.1** | 439.5 | 993.1 | 1425.4 | 1* / 282 | 1* / 557k | 843 | 432 | 142.22 | 52.03 | 90.10 |
| **`high` *(bench.mjs)*** | 219.3 | `1200×540` / `1.50` / 1024† | Market | 32 | **2.1** | 440.1 | 625.7 | 630.0 | 1* / 335 | 1* / 1,075k | 847 | 436 | 121.43 | 44.53 | 76.81 |
| **`high` *(bench.mjs)*** | 219.3 | `1200×540` / `1.50` / 1024† | Village | 25 | **1.6** | 563.9 | 1061.5 | 1503.4 | 1* / 133 | 1* / 799k | 879 | 387 | 193.37 | 35.77 | 157.50 |
| **`high` *(bench.mjs)*** | 219.3 | `1200×540` / `1.50` / 1024† | Forest | 34 | **2.3** | 419.6 | 728.0 | 745.5 | 1* / 486 | 1* / 1,363k | 880 | 417 | 143.27 | 28.55 | 114.58 |

*\*On `medium`/`high`, `PRF.calls`/`PRF.tris` = `1` because `V40.render` ends with a 1-triangle post-processing pass; HUD column shows actual scene draw calls & triangles.*  
*†Unmodified `bench.mjs` ran `high` at `pr=1.50` / `shadow=1024` (see §2). True `PRESETS.high` (`pr=2.00` / `shadow=2048` / `view=9`) is in Table 3B.*

---

### 3B. Complete Preset Metrics (with `1% Low FPS`, `stddev`, `renderer.info.memory`, and True `high`)

*Note: `vlow` rows come from the 60-second Part B `PRF.fr` dumps (`prof60_vlow_*`, 970–1,232 frames each); `low`, `medium`, and `high (true pr=2.0)` come from 15-second full-`PRF.fr` runs (`ext_*`) with full `PRESETS[p]` fields populated. Two standard `1% low FPS` definitions are shown: `1000 / mean(worst 1% intervals)` and `1000 / p99(intervals)`.*

| Preset (Canvas / PR / Shadow) | Area (Dwell) | Frames | Avg FPS | 1% Low FPS *(mean / p99)* | p50 (ms) | p95 (ms) | stddev (ms) | Scene Calls / Tris *(PRF or HUD)* | `renderer.info.memory` *(Tex / Geo)* | JS Heap (MB) | `PRF.total` / Logic / Render (ms mean) | Outside-JS Gap (ms mean) |
|---|---|---:|---:|---|---:|---:|---:|---|---|---:|---|---:|
| **`vlow`** (`440×198`, `0.55`, no shadow) | City (60s) | 1,174 | **19.55** | **5.21** / 6.68 | 47.6 | 105.4 | **25.44** | 129 / 365k | **719** / **778** | 297 | 26.82 / 10.50 / 15.63 | 24.28 |
| **`vlow`** (`440×198`, `0.55`, no shadow) | Market (60s) | 1,232 | **20.51** | **6.25** / 7.30 | 44.4 | 97.6 | **22.15** | 96 / 392k | **726** / **784** | 296 | 24.24 / 10.03 / 13.54 | 24.52 |
| **`vlow`** (`440×198`, `0.55`, no shadow) | Village (60s) | 970 | **16.16** | **3.11** / 4.91 | 53.4 | 127.2 | **40.57** | 114 / 311k | **804** / **821** | 312 | 23.36 / 9.30 / 13.37 | 38.39 |
| **`low`** (`600×270`, `0.75`, no shadow) | City (15s) | 76 | **5.03** | **1.18** / 1.18 | 170.3 | 431.7 | **127.06** | 399 (HUD 223) / 574k | **818** / **820** | 362 | 85.54 / 32.13 / 53.32 | 114.86 |
| **`low`** (`600×270`, `0.75`, no shadow) | Market (15s) | 89 | **5.92** | **2.57** / 2.57 | 164.2 | 319.9 | **68.80** | 401 (HUD 363) / 1,187k | **822** / **820** | 364 | 75.81 / 24.80 / 50.93 | 93.63 |
| **`low`** (`600×270`, `0.75`, no shadow) | Village (15s) | 88 | **5.86** | **2.53** / 2.53 | 175.5 | 297.0 | **63.13** | 120 (HUD 109) / 447k | **848** / **835** | 368 | 44.97 / 23.95 / 20.88 | 126.90 |
| **`low`** (`600×270`, `0.75`, no shadow) | Forest (15s) | 108 | **7.15** | **2.80** / 2.82 | 129.8 | 253.9 | **52.81** | 276 (HUD 272) / 798k | **850** / **804** | 391 | 54.67 / 16.24 / 38.34 | 85.84 |
| **`medium`** (`1200×540`, `1.50`, 1024) | City (15s) | 28 | **1.84** | **0.42** / 0.42 | 459.9 | 1253.9 | **427.08** | HUD 254 / 721k | **851** / **832** | 381 | 237.71 / 57.31 / 180.20 | 321.68 |
| **`medium`** (`1200×540`, `1.50`, 1024) | Market (15s) | 32 | **2.11** | **1.09** / 1.09 | 435.8 | 846.5 | **132.28** | HUD 272 / 863k | **855** / **851** | 385 | 113.36 / 45.90 / 67.37 | 370.39 |
| **`medium`** (`1200×540`, `1.50`, 1024) | Village (15s) | 24 | **1.57** | **0.53** / 0.53 | 547.0 | 1241.7 | **388.64** | HUD 134 / 799k | **885** / **863** | 390 | 259.96 / 43.22 / 216.68 | 396.56 |
| **`medium`** (`1200×540`, `1.50`, 1024) | Forest (15s) | 36 | **2.40** | **1.10** / 1.10 | 420.1 | 758.7 | **169.34** | HUD 487 / 1,344k | **886** / **818** | 422 | 116.88 / 36.72 / 80.08 | 296.10 |
| **`high` *(true)*** (`1600×720`, `2.00`, 2048) | City (15s) | 18 | **1.15** | **0.31** / 0.31 | 676.3 | 3274.5 | **737.90** | HUD 332 / 989k | **876** / **873** | 406 | 424.25 / 81.89 / 342.28 | 486.69 |
| **`high` *(true)*** (`1600×720`, `2.00`, 2048) | Market (15s) | 21 | **1.39** | **0.77** / 0.77 | 694.3 | 1303.0 | **249.54** | HUD 351 / 916k | **880** / **867** | 416 | 181.88 / 67.00 / 114.73 | 537.96 |
| **`high` *(true)*** (`1600×720`, `2.00`, 2048) | Village (15s) | 17 | **1.13** | **0.61** / 0.61 | 789.6 | 1641.0 | **398.94** | HUD 132 / 688k | **914** / **880** | 438 | 271.09 / 34.88 / 236.15 | 545.14 |
| **`high` *(true)*** (`1600×720`, `2.00`, 2048) | Forest (15s) | 23 | **1.52** | **0.76** / 0.76 | 598.9 | 1104.0 | **243.55** | HUD 539 / 1,490k | **911** / **868** | 401 | 146.65 / 33.48 / 113.02 | 533.83 |

---

### 3C. Per-System PRF Timings Across Presets (Mean ms/frame in City & Village)

*Sequential laps sum to `PRF.total`. Overlapping wrappers (`mix`, `skel`, `mw`) measure Three.js internal calls already nested inside logic (`mix`) or `render` (`skel`, `mw`) and are NOT additive on top of `PRF.total`.*

| System (ms mean) | `vlow` City (60s) | `vlow` Village (60s) | `low` City (15s) | `low` Village (15s) | `medium` City (15s) | `medium` Village (15s) | `high` *(true)* City (15s) | `high` *(true)* Village (15s) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **`player`** | 0.69 | 0.73 | 1.18 | 1.09 | 1.31 | 1.24 | 1.16 | 1.22 |
| **`creatures`** | 0.61 | 0.65 | 1.46 | 0.99 | 1.39 | 1.85 | 2.14 | 1.58 |
| **`villages`** *(incl. `v_npcs`)* | **3.76** | **2.33** | **13.95** | **4.27** | **33.49** | **13.47** | **46.81** | **9.46** |
| **`vwork`** | 0.01 | **1.56** | 0.03 | **4.97** | 0.01 | **8.67** | 0.01 | **5.13** |
| **`npck`** | 0.02 | 0.02 | 0.04 | 0.05 | 0.02 | 0.06 | 0.00 | 0.16 |
| **`mmp`** *(minimap)* | 0.80 | 0.91 | **5.83** | **5.95** | **5.94** | **4.33** | **5.44** | **4.48** |
| **`c_cull23`** *(CULL23)* | **1.85** | **2.00** | **4.13** | **4.27** | **6.61** | **4.48** | **7.82** | **3.49** |
| **`f_shop37`** | 0.96 | 0.12 | 1.51 | 0.20 | 1.76 | 0.22 | 1.09 | 0.20 |
| **`f_t33trees`** | 0.16 | 0.19 | 0.65 | 0.60 | 2.64 | 2.62 | **11.36** | **6.44** |
| **`f_fauna`** | 0.30 | 0.20 | 0.62 | 0.48 | 0.92 | 3.25 | 0.99 | 0.52 |
| **Total CPU Logic *(all non-render laps)*** | **10.50** | **9.30** | **32.13** | **23.95** | **57.31** | **43.22** | **81.89** | **34.88** |
| **`render` (`PRF.render`)** | **15.63** | **13.37** | **53.32** | **20.88** | **180.20** | **216.68** | **342.28** | **236.15** |
| **`post`** | 0.68 | 0.67 | 0.09 | 0.14 | 0.20 | 0.06 | 0.08 | 0.06 |
| **`PRF.total` (JS frame)** | **26.82** | **23.36** | **85.54** | **44.97** | **237.71** | **259.96** | **424.25** | **271.09** |
| *Overlap: `mix` (AnimationMixer)* | *1.13* | *0.86* | *2.08* | *1.97* | *3.50* | *4.74* | *3.56* | *3.73* |
| *Overlap: `skel` (Skeleton, inside render)* | ***3.34*** | ***2.46*** | ***5.23*** | *1.36* | ***5.55*** | *3.02* | ***6.31*** | *3.00* |
| *Overlap: `mw` (updateMatrixWorld, inside render)* | ***2.00*** | *1.15* | ***10.53*** | ***6.04*** | ***11.60*** | ***11.14*** | ***16.83*** | ***22.41*** |

---

## 4. Part B — 60-Second `?prof=1` Deep Dive on `vlow` (City, Market, Village)

Full `PRF.fr` frame-by-frame JSON dumps saved under `/home/user/tab/files/v50g4-baseline/`:
- `prof60_vlow_city.json` (1,174 frames, 60,047 ms, 819 KB)
- `prof60_vlow_market.json` (1,232 frames, 60,056 ms, 856 KB)
- `prof60_vlow_village.json` (970 frames, 60,029 ms, 652 KB)

### Frame-Time Distribution & Spikes (`vlow`, 60 s each)

| Metric | City (المدينة) | Market (السوق) | Village (القرية — تل الأمل) | Phase 1 / 5 Target |
|---|---:|---:|---:|---|
| Frames captured | 1,174 | 1,232 | 970 | — |
| Avg FPS | **19.55** | **20.51** | **16.16** | **30.0 (±1)** |
| 1% Low FPS (`1000 / mean worst 1%`) | **5.21** | **6.25** | **3.11** | **> 25** (Phase 5) |
| 1% Low FPS (`1000 / p99`) | 6.68 | 7.30 | 4.91 | — |
| Frame interval mean (ms) | 51.11 | 48.76 | 61.75 | 33.3 ± 1 |
| Frame interval p50 (ms) | 47.60 | 44.40 | 53.40 | ~33.3 |
| Frame interval p95 (ms) | 105.40 | 97.60 | 127.20 | — |
| Frame interval p99 (ms) | 149.60 | 136.90 | 203.60 | — |
| Frame interval worst (ms) | 338.00 | 190.10 | 556.60 | < 50 |
| **Frame interval stddev (ms)** | **25.44** | **22.15** | **40.57** | **< 2.0** (Phase 1) |
| Intervals > 50 ms | 513 (43.7%) | 400 (32.5%) | 542 (55.9%) | 0 (Phase 5) |
| Intervals > 100 ms | 73 (6.2%) | 53 (4.3%) | 98 (10.1%) | 0 |
| Intervals > 200 ms | 3 (0.3%) | 0 (0.0%) | 12 (1.2%) | 0 |
| Draw calls (p50 / mean / max) | 129 / 122.5 / 171 | 96 / 94.6 / 122 | 114 / 112.5 / 163 | — |
| Triangles (p50 / mean / max) | 365k / 341k / 527k | 392k / 380k / 475k | 311k / 313k / 549k | — |
| `renderer.info.memory` (tex / geo) | 719 / 778 | 726 / 784 | 804 / 821 | −25% GPU mem (Phase 4) |
| JS Heap start → end (MB) | 311 → 297 | 302 → 296 | 302 → 312 | — |

### Detailed Per-System `PRF.fr` Breakdown on `vlow` (60 s — mean / p50 / p95 / max in ms)

| System | City (mean / p50 / p95 / max) | Market (mean / p50 / p95 / max) | Village (mean / p50 / p95 / max) | Notes |
|---|---|---|---|---|
| **Wall interval (`Δt`)** | **51.11** / 47.6 / 105.4 / 338.0 | **48.76** / 44.4 / 97.6 / 190.1 | **61.75** / 53.4 / 127.2 / 556.6 | Total frame-to-frame wall time |
| **Outside JS (`Δt − PRF.total`)** | **24.28** / 20.2 / 74.5 / 314.2 | **24.52** / 21.0 / 74.8 / 169.5 | **38.39** / 32.1 / 99.7 / 532.1 | SwiftShader GPU flush/raster + rAF/cap5 wait + GC |
| **`PRF.total` (all JS)** | **26.82** / 25.9 / 40.4 / 87.6 | **24.24** / 22.6 / 37.4 / 133.7 | **23.36** / 21.1 / 38.2 / 161.3 | Synchronous JS `frame()` duration |
| **`render` (`PRF.render`)** | **15.63** / 15.9 / 22.7 / 78.0 | **13.54** / 12.8 / 19.1 / 115.8 | **13.37** / 12.9 / 19.7 / 155.5 | Three.js render + `skel` + `mw` + WebGL submit |
| **CPU Logic sum *(non-render)*** | **10.50** / 8.8 / 20.5 / 52.6 | **10.03** / 8.4 / 19.8 / 49.2 | **9.30** / 7.3 / 21.5 / 41.8 | Already `< 22 ms` mean, but p95 hits ~20–21.5 ms |
| ↳ `villages` *(incl. `v_npcs`)* | 3.76 / 3.3 / 6.6 / 23.5 | 3.70 / 3.0 / 7.6 / 25.5 | 2.33 / 2.0 / 4.9 / 25.7 | `v_npcs` is 93–95% of `villages` (`3.56 / 3.52 / 2.18` ms) |
| ↳ `c_cull23` *(CULL23)* | 1.85 / 0.9 / **10.4** / **35.3** | 1.72 / 0.8 / **10.6** / **29.0** | 2.00 / 0.8 / **12.6** / **30.8** | Major periodic JS spike (`c23_scan` max `13–22 ms`) |
| ↳ `vwork` | 0.01 / 0.0 / 0.0 / 0.8 | 0.01 / 0.0 / 0.0 / 1.1 | **1.56** / 1.4 / 3.1 / 11.0 | Active in Village (`2.62 ms` in 15s `bench.mjs`) |
| ↳ `f_shop37` | 0.96 / 0.9 / 1.7 / 10.5 | 0.90 / 0.9 / 1.5 / 7.2 | 0.12 / 0.0 / 0.7 / 1.6 | City/Market shops tick |
| ↳ `mmp` *(minimap)* | 0.80 / 0.0 / **5.4** / **32.1** | 0.77 / 0.0 / **5.7** / 9.0 | 0.91 / 0.0 / **6.0** / **19.6** | Periodic spike on 3×/s redraw ticks |
| ↳ `env` | 0.73 / 0.7 / 1.2 / 13.9 | 0.71 / 0.7 / 1.2 / 12.0 | 0.11 / 0.0 / 0.7 / 1.0 | — |
| ↳ `player` | 0.69 / 0.7 / 1.3 / 4.4 | 0.68 / 0.7 / 1.2 / 6.8 | 0.73 / 0.7 / 1.4 / 5.7 | Very light |
| ↳ `creatures` | 0.61 / 0.6 / 1.2 / 9.5 | 0.49 / 0.5 / 1.0 / 6.0 | 0.65 / 0.7 / 1.2 / 4.4 | Very light |
| ↳ `physics` | 0.33 / 0.1 / 0.9 / 2.5 | 0.33 / 0.1 / 0.9 / 6.5 | 0.18 / 0.1 / 0.7 / 5.3 | — |
| ↳ `f_fauna` | 0.30 / 0.1 / 0.9 / 11.5 | 0.28 / 0.1 / 0.9 / 16.1 | 0.20 / 0.1 / 0.8 / 5.4 | — |
| ↳ `f_t33trees` | 0.16 / 0.0 / 1.4 / 5.1 | 0.13 / 0.0 / 1.1 / 3.8 | 0.19 / 0.0 / 2.1 / 3.1 | — |
| ↳ `npck` | 0.02 / 0.0 / 0.1 / 0.9 | 0.02 / 0.0 / 0.1 / 1.3 | 0.02 / 0.0 / 0.1 / 6.0 | Negligible |
| **`post`** | 0.68 / 0.7 / 1.2 / 2.8 | 0.66 / 0.7 / 1.2 / 3.6 | 0.67 / 0.7 / 1.2 / 1.7 | — |
| *Overlap: `skel` (inside `render`)* | ***3.34*** / 3.6 / 5.6 / 13.9 | ***2.62*** / 2.6 / 4.6 / 15.4 | ***2.46*** / 2.6 / 4.8 / 15.0 | Pure CPU bone-matrix work inside `renderer.render()` |
| *Overlap: `mw` (inside `render`)* | ***2.00*** / 2.0 / 2.9 / 4.3 | ***1.91*** / 1.9 / 2.8 / 5.5 | ***1.15*** / 1.1 / 1.8 / 10.2 | Pure CPU `Scene.updateMatrixWorld` inside `render` |
| *Overlap: `mix` (inside logic)* | *1.13* / 1.0 / 2.3 / 6.7 | *0.83* / 0.8 / 1.8 / 6.8 | *0.86* / 0.8 / 1.9 / 5.9 | `AnimationMixer.update` (already throttled on `vlow`) |

---

## 5. Bottleneck Analysis (CPU Logic vs WebGL Render) & Plan Priority Implications

### Verdict in This Environment (Galaxy A14 Emulation, SwiftShader, `THR=4`)
1. **Primary bottleneck here is Render + Outside-JS GPU/Compositor work (`~75–85%` of total frame time on `vlow`):**
   - In City (`51.11 ms` mean), `PRF.render` (`15.63 ms`) + `outside_JS` (`24.28 ms`) = **`39.91 ms` (78.1%)**, while pure non-render CPU logic is **`10.50 ms` (20.5%)**.
   - In Village (`61.75 ms` mean — the worst `vlow` area at **16.16 fps**), `PRF.render` (`13.37 ms`) + `outside_JS` (`38.39 ms`) = **`51.76 ms` (83.8%)**, while non-render CPU logic is **`9.30 ms` (15.1%)**. Notably, Village runs with much looser fog (`[164, 365]` vs City's `[32, 80]`), still renders `est50far` (`61k` tris) from `1,050 m` away, and allocates `+85` more textures (`804` vs `719`).
   - Inside `PRF.render` (`13.4–15.6 ms` on `vlow`), **`3.6–5.3 ms` is CPU-side Three.js work** (`skel` `2.5–3.3 ms` + `mw` `1.2–2.0 ms`), leaving `~9.8–10.3 ms` for Three.js draw-call/WebGL submission (`96–129` calls, `311k–392k` tris).
   - On `low` / `medium` / `high`, both draw calls (`223–539`), triangles (`447k–1,490k`), pixel count (`600×270 → 1600×720`), and CPU `villages` (`14 → 47 ms`) + `mw` (`6 → 22 ms`) blow up simultaneously, collapsing SwiftShader FPS to `5.0–7.2` (`low`), `1.6–2.4` (`medium`), and `1.1–1.5` (`high`).
2. **Worst frame spikes (`1% low = 3.11–6.25 fps`, `stddev = 22.15–40.57 ms`) have two distinct sources:**
   - **Outside-JS stalls (`170–532 ms`):** In the top-5 worst frames of all 3 areas, `PRF.total` was normal (`12.6–38.9 ms`) while `gap_outside_js` spiked to `132–532 ms` (SwiftShader rasterizer/compositor backpressure, texture/program flushes, GC, or rAF/cap5 misses).
   - **Periodic JS spikes (`20–53 ms`):** Driven primarily by `c_cull23` (p95 `10.4–12.6 ms`, max `35.3 ms` on its 45-frame scan), `mmp` (p95 `5.4–6.0 ms`, max `32.1 ms` on 3×/s redraws), and `villages`/`v_npcs` (max `23.5–25.7 ms`).
3. **Important finding for Phase 3 (`?abud=0`):**
   - On `vlow`, `player + creatures + npck` sum to only **`1.32–1.40 ms` mean** (`player ~0.7`, `creatures ~0.6`, `npck ~0.02`). An 8 ms budget gated on `player+creatures+npck` will almost never fire on `vlow`.
   - The real CPU targets on `vlow` are **`v_npcs` (`2.2–3.6 ms`)**, **`skel` (`2.5–3.3 ms`)**, **`mw` (`1.2–2.0 ms`)**, **amortizing `c_cull23` (`10–13 ms` p95)** and **`mmp` (`5–6 ms` p95)** spikes, and **`vwork` in Village (`1.6–2.6 ms`)**.
4. **High GPU resource footprint even on `vlow`:**
   - `719–804` loaded textures, `778–821` geometries, `311k–392k` triangles/frame, `~300 MB` JS heap. This strongly supports **Phase 4 (KTX2/Basis)** for GPU VRAM/bandwidth and **Phase 2 (DRS)** for fillrate relief.

---

### Explicit SwiftShader Caveat — What IS Proved vs What Requires Real Galaxy A14 Testing

| Proved by This Baseline (Transfers to Real A14) | NOT Proved by SwiftShader (Requires Real Galaxy A14) |
|---|---|
| Exact CPU JS system breakdown & relative hotspots (`v_npcs`, `skel`, `mw`, `c_cull23`, `mmp`, `vwork` vs tiny `player`/`creatures`/`npck`) | Absolute FPS on real Galaxy A14 (`16–20 fps` on SwiftShader does **not** mean `16–20 fps` on Mali-G52/G57) |
| Periodic CPU spike sources (`c_cull23` every 45 frames, `mmp` 3×/s) and `cap5=25 ms` rAF pacing mismatch | Real GPU rasterization/fillrate time (`PRF.render` + `outside_JS` on SwiftShader runs on host CPU threads, not Mali GPU) |
| Exact scene load: draw calls (`96–129` on `vlow`), triangles (`311k–392k`), textures (`719–804`), geometries (`778–821`), shader programs (`236–241`), JS heap (`~300 MB`) | Exact real-device CPU-vs-GPU balance on `vlow` at `440×198` (real A14 GPU will be far faster than SwiftShader, so real A14 may be relatively more CPU/draw-call/memory-bandwidth bound) |
| Village (`تل الأمل`) regression vs City (`fog=[164,365]`, `est50far` 61k tris still shown, +85 textures, `vwork` active) | Real thermal throttling, Android WebView/Chrome compositor latency, and low-RAM OOM/GC behavior on 4 GB physical RAM |
| Relative before/after deltas for every future `v50g4` phase using identical A14 emulation | Final validation of the 30.0±1 fps & visual smoothness target on physical Galaxy A14 hardware |

---

## 6. Saved Raw Artifacts (`/home/user/tab/files/v50g4-baseline/`)

- **Unmodified `tools/h/bench.mjs` outputs:** `bench_vlow.json`, `bench_low.json`, `bench_medium.json`, `bench_high.json` + screenshots `bench_*_last.jpg`.
- **Part B 60-second full `PRF.fr` dumps (`vlow`):** `prof60_vlow_city.json`, `prof60_vlow_market.json`, `prof60_vlow_village.json`, `prof60_vlow_summary.json`.
- **Supplemental full-preset `PRF.fr` + `1% low` / `stddev` / `renderer.info.memory` dumps (`low`, `medium`, true `high`):** `ext_low_*.json`, `ext_medium_*.json`, `ext_high_*.json`.
