# v50g4 — Phases 1 + 2 Verification Notes (`tab/v50g4-p12`)

**Date:** 2026-11-25 (UTC)  
**Base Commit:** `tab/v50g3` @ `584c75e66a69210ffee878d0824b0cfee90d726a`  
**Isolated Branch:** `tab/v50g4-p12` in `/tmp/ow_v50g4_p12` (`/tmp/ow_check` verified untouched; zero commits pushed, zero merges, zero publishing)  
**Patch:** `/home/user/tab/files/v50g4-p12/v50g4-p12.patch` (`3 files changed, 54 insertions(+), 3 deletions(-)`)

---

## 1. Modified Files & Syntax Verification

Full concatenated ES module (`part-000.txt + part-001.txt + part-002.txt`) passed `node --check` with exit code `0` (zero syntax or strict-mode errors).

| File | Baseline Bytes / MD5 (`584c75e`) | New Bytes / MD5 (`tab/v50g4-p12`) | Role |
|---|---:|---:|---|
| `v50g3/code/part-000.txt` | `698,738` / `70935aaa04648ae52c0156463e0501bc` | `699,045` / `97ba8fafdbdd3ccdcfefadf1d25d026e` | URL kill-switches `G4ON` (`?v50g4=0`), `PACE4_ON` (`?pace=0`), `DRS4_ON` (`?drs=0`) |
| `v50g3/code/part-001.txt` | `844,858` / `ede5873905d8439647e07c66e0f4b485` | `844,900` / `027545a3d50df80c30182e7f6cb35525` | Sync `window.__DRS4.reset()` on `applySettings()` preset change |
| `v50g3/code/part-002.txt` | `552,015` / `88acf35786cc04f1955e66b50fb6ebeb` | `555,342` / `aad5499166ba6e1069979b3681c57e5c` | `PACE4` rAF-count pacer + 28ms emergency guard, `DRS4` 1Hz dynamic scaler (`vlow` only), `PRF` telemetry (`c.pr`/`c.drs`/`c.pace`) |

---

## 2. Implementation Summary

### Kill Switches (All Verified)
- `?v50g4=0`: Disables **both** Phase 1 and Phase 2 (exact `v50g3` `cap5` + fixed `pr=0.55` behavior). Also cascades off if `?v50g3=0` or `?v50g2=0`.
- `?pace=0`: Disables Phase 1 only (falls back to `v50g3` `cap5`); Phase 2 stays active on `vlow`.
- `?drs=0`: Disables Phase 2 only (`pr` fixed at `0.55` on `vlow`); Phase 1 stays active.
- `?fcap=0`: Existing frame-cap kill switch respected (`PACE4` disabled alongside `cap5`).

### Phase 1 — Strict Frame Pacing (`PACE4`, `window.__PACE4`)
- Active on `vlow`, `low`, and `medium` (when user FPS cap is Auto or 30; `high` and explicit 60fps setting untouched).
- Measures true display refresh interval `rafMs` via EMA only on genuine short vsync deltas (`3 <= dRaf <= 22 ms`, preventing slow rendered frames from corrupting Hz detection) and sets `stride = clamp(round(rafHz / 30), 1, 8)` (60Hz -> 2, 90Hz -> 3, 120Hz -> 4).
- **Emergency elapsed-time guard (`>= 28 ms`):** If `rafTime - lastRender >= 28 ms` when `skip < stride`, renders immediately instead of skipping — preventing 60Hz collapse to 20fps when a frame takes 17–32ms, and eliminating wasted skips when hardware runs below 30fps (while staying safely above 3×120Hz = 25.0ms and 2×90Hz = 22.2ms).
- Skipped rAFs return before `clock.getDelta()`, so `rawDt` and v10 fixed-step physics (`physicsAdvance(dt)`) run at exact 1:1 speed (`window.__phys.runTests()` -> `ok: true`, `jump.spreadV10: 0` across 30/60/144fps).

### Phase 2 — Dynamic Resolution Scaling (`DRS4`, `window.__DRS4`)
- Active on `vlow` (`very-low`) **ONLY** — `low`, `medium`, `high` completely untouched (`DRS4.active === false`, `changes === 0`).
- **Load-gate bug caught & fixed during verification:** Initial testing caught that `G50.st.idle` is `false` during the asset-loading screen before `G50.st.ready`, which caused DRS to drop `0.55 -> 0.40` while loading GLBs at 1–6 fps before the player clicked `#sgPlay`. Added `G50.st.on ? !!G50.st.played : !!(MODELS && MODELS.ready)` gating so DRS stays at `0.55` (`evals: 0`, `changes: 0`) until Play is clicked.
- Range `0.40`–`0.62` (clamped by `devicePixelRatio || 1`), starting at `0.55`. Does **not** mutate `S.pr` (so `localStorage` saved presets remain clean).
- Evaluates at most once per `1.0 s` using `fpsReal` (when `fpsReal > 0`):
  - `fpsReal < 27` -> decrease by `0.05` (floor `0.40`)
  - `fpsReal >= 32` -> increase by `0.02` (ceiling `0.62`)
- Calls `renderer.setPixelRatio(targetPr)` only when scale actually changes (Three.js r170 `setPixelRatio` internally calls `setSize(_width, _height, false)` with zero CSS layout thrash; `HUD4` displays live `pr`).

---

## 3. Before vs After Benchmarks (Galaxy A14 Emulation, SwiftShader, `THR=4`, 0 Errors, 0 HTTP 404s)

### Part A — Unmodified `tools/h/bench.mjs` (`vlow`, 15s dwell per area)

| Area | Baseline FPS (`584c75e`, `pr=0.55`) | Phase 1+2 ON FPS (`pr=0.40`) | FPS Delta | p50 ms (Before -> After) | p95 ms (Before -> After) | Worst ms (Before -> After) |
|---|---:|---:|---:|---:|---:|---:|
| **City** | 18.2 | **20.4** | **+12.1%** | 51.4 -> **44.4** (-13.6%) | 106.8 -> **86.3** (-19.2%) | 280.5 -> **240.9** (-14.1%) |
| **Market** | 22.2 | **25.1** | **+13.1%** | 41.8 -> **37.7** (-9.8%) | 85.0 -> **64.2** (-24.5%) | 284.0 -> **91.5** (-67.8%) |
| **Village** | 17.8 | **21.0** | **+18.0%** | 44.4 -> **41.9** (-5.6%) | 107.7 -> **87.2** (-19.0%) | 227.0 -> **205.9** (-9.3%) |
| **Forest** | 25.8 | **27.8** | **+7.8%** | 36.0 -> **33.8** (-6.1%) | 63.9 -> **51.5** (-19.4%) | 339.9 -> **87.0** (-74.4%) |

- Canvas drawing buffer scaled cleanly from `440×198` (`87,120 px`) to `320×144` (`46,080 px`, **-47.1% pixels**).
- `errs: []`, `count404: 0`, `PACE4.stride = 2` (`rafHz = 60`).

### Part B — Focused 30s `?prof=1` Isolation (`vlow`, City & Village)

| Run / Mode | Area | Frames | Avg FPS | 1% Low FPS | p50 (ms) | p95 (ms) | stddev (ms) | >100ms Spikes | Render (ms) | Outside-JS Gap (ms) | Effective `pr` |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Phase 0 Baseline (`prof60`, 60s) | City | 1,174 | 19.55 | 5.21 | 47.6 | 105.4 | 25.44 | 73 (36.5/30s) | 15.63 | 24.28 | 0.55 |
| Kill-switch `?v50g4=0` (30s) | City | 529 | 17.61 | 4.82 | 51.6 | 106.5 | 26.80 | 43 | 18.51 | 25.11 | 0.55 |
| **Phase 1 ONLY `?drs=0` (30s)** | City | 539 | 17.95 (+1.9% vs off) | 3.69* | 50.9 | **100.8** (-5.4%) | 34.73* | **27** (-37%) | 18.48 | 24.64 | 0.55 |
| **Phase 1 + 2 ON (30s)** | City | 613 | **20.38 (+15.7% vs off)** | 3.78* | **43.9** (-14.9%) | **87.3** (-18.0%) | 35.13* | **14** (-67%) | 18.11 | **18.68** (-25.6%) | **0.40** |
| Phase 0 Baseline (`prof60`, 60s) | Village | 970 | 16.16 | 3.11 | 53.4 | 127.2 | 40.57 | 98 (49/30s) | 13.37 | 38.39 | 0.55 |
| **Phase 1 + 2 ON (30s)** | Village | 584 | **19.43 (+20.2%)** | **4.21 (+35.4%)** | **42.7** (-20.0%) | **99.3** (-21.9%) | **32.16** (-20.7%) | **28** (-43%/30s) | **11.64** (-12.9%) | **28.40** (-26.0%) | **0.40** |

*\*Note on City 1% low / stddev in the 30s isolation runs: both `p12` and `paceonly` had a single isolated ~670ms outside-JS GC/SwiftShader compositor pause during the 30s window, which lifts single-run 30s stddev/1% low even though >100ms spikes dropped 67% (`43 -> 14`) and p95 dropped `106.5 -> 87.3 ms`.*

### Observed DRS Trajectory (Post-Play, `vlow`, SwiftShader)
- Before `#sgPlay`: `pr = 0.55`, `canvas = [440, 198]`, `evals = 0`, `changes = 0`
- After `#sgPlay`:
  1. `t=84,593 ms`: `fpsReal=16 (< 27)` -> **`0.50`**
  2. `t=85,709 ms` (+1.12s): `fpsReal=5 (< 27)` -> **`0.45`**
  3. `t=86,697 ms` (+0.99s): `fpsReal=24 (< 27)` -> **`0.40`** (hits floor, `changes = 3`)
  4. `t=87,707 ms` (+1.01s): `fpsReal=19` -> holds `0.40` (zero redundant `setPixelRatio` calls)
  5. `t=88,736 ms` (+1.03s): `fpsReal=28` (deadband) -> holds `0.40`

---

## 4. Kill-Switch, Preset & Physics Verification Matrix (0 Console/Page Errors Across All Runs)

| Case | `PACE4.active` | `DRS4.active` | `pr` (`canvas`) | `DRS4.changes` | Verified Result |
|---|---|---|---|---:|---|
| `vlow` default (P1+P2 ON) | `true` (60Hz, stride 2) | `true` | `0.55 -> 0.40` (`320×144`) | 3 | Both active; `S.pr` untouched (`0.55`) |
| `vlow` `?v50g4=0` | `false` | `false` | `0.55` (`440×198`) | 0 | Exact `v50g3` fallback |
| `vlow` `?drs=0` | `true` (stride 2) | `false` | `0.55` (`440×198`) | 0 | Phase 1 only |
| `vlow` `?pace=0` | `false` | `true` | `0.55 -> 0.40` (`320×144`) | 3 | Phase 2 only |
| `vlow` `?fcap=0` | `false` | `true` | `0.55 -> 0.40` (`320×144`) | 3 | Respects existing `?fcap=0` |
| `low` default (P1+P2 ON) | `true` (stride 2) | `false` | `0.75` (`600×270`) | 0 | Pacing ON, DRS untouched |
| `medium` (runtime `setPreset`) | `true` (stride 2) | `false` | `1.50` | 0 | Pacing ON, DRS untouched |
| `high` (runtime `setPreset`) | `false` | `false` | `2.00` | 0 | Completely untouched |
| `vlow` (runtime `setPreset` back) | `true` (stride 2) | `true` | `0.55` (reset) | 0 | Clean reset on preset switch |
| Physics (`window.__phys.runTests()`) | `true` | `true` | `0.40` | 3 | `ok: true`, `jump.spreadV10: 0`, all 8 checks pass |

---

## 5. Visual Guard (`tools/h/px.mjs` + Visual Inspection)

| Comparison Pair | MAE (/255) | RMSE | PSNR (dB) | Pixels >10/255 | Verdict |
|---|---:|---:|---:|---:|---|
| `vlow` City: Baseline vs P1+P2 `?drs=0` (equal `pr=0.55`) | **0.61** | 4.94 | **34.25 dB** | 0.84% | PASS — pixel-identical scene/lighting/UI (only walking NPC positions) |
| `vlow` Village: Baseline vs P1+P2 `?drs=0` (equal `pr=0.55`) | **1.76** | 10.93 | **27.36 dB** | 2.41% | PASS — identical scene/lighting/UI (wandering villagers/animals) |
| `low` City: Baseline vs P1+P2 ON (`pr=0.75`) | **0.98** | 7.37 | **30.78 dB** | 1.15% | PASS — zero visual impact on `low`+ |

**Visual inspection of `vlow` at DRS floor (`pr = 0.40`, `320×144`):**
- Inspected `shot_prof30_vlow_p12_city.jpg` and `shot_prof30_vlow_p12_village.jpg` directly.
- All DOM UI, Arabic labels (`قرية تل الأمل`, `هجوم`, `قفز`, `ركض`, `تفاعل`), HP bar, minimap, hotbar, and FPS/HUD4 badges render at full native DPR (`2.0`) and stay 100% crisp and legible.
- The 3D viewport is visibly softer/more blocky at `0.40` (expected for 47% fewer pixels), while avatar, road, city gate, houses, trees, and NPCs remain clearly readable and playable.

---

## 6. SwiftShader Caveats & What Still Needs Real Galaxy A14 Testing

1. **SwiftShader is software rasterization on host CPU**, not Mali-G52/G57 GPU:
   - On SwiftShader, `vlow` runs below 30fps (`18–28 fps`), so Phase 1's emergency guard (`>= 28ms`) fires on most frames (proving it avoids the 20fps collapse trap!) while steady-state 30.0fps lock (`stride = 2` on 60Hz, `stride = 3` on 90Hz) cannot be fully exercised until tested on a real A14 where frames finish in `< 33ms`.
   - Likewise, the `+12% to +20%` FPS gain and `-19% to -25%` p95 reduction from DRS `0.55 -> 0.40` reflect SwiftShader pixel-fill relief; real Mali GPU gains will depend on how fillrate-bound vs draw-call/vertex-bound A14 is.
2. **Important design note for real A14 testing (DRS upscale threshold vs 30fps cap):**
   - Per the plan spec, Phase 2 upscales only when `fpsReal >= 32`. On a real 60Hz Galaxy A14 where Phase 1 strictly paces `vlow` to `30.0 fps`, `fpsReal` will normally read `30` (never `>= 32`). That means if a heavy spot drops DRS from `0.55 -> 0.40` and the player then walks into an easy area where frames render in `12ms`, DRS will hold `0.40` rather than climbing back up to `0.55` unless Phase 2's upscale check is later refined (e.g. checking frame work-time headroom `< 22ms` at `fpsReal >= 29` for 3 consecutive seconds). Left faithful to the exact `fpsReal >= 32` spec here and flagged for Mustafa's review after A14 testing!
3. **Next high-impact step (from Phase 0 + Phase 1+2 data):**
   - Even at `pr = 0.40`, Village still lags City on p95 (`99.3 vs 87.3 ms`) and `>100ms` spikes (`28 vs 14`) due to `fog=[164,365]`, `est50far` 61k tris, and periodic `c_cull23`/`mmp` JS spikes — ready to tackle next once Mustafa approves Phases 1+2.
