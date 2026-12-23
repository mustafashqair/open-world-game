# Godot Migration Checklist — 2026-12-23 batch

Base: `tab/v50g3` @ `584c75e66a69210ffee878d0824b0cfee90d726a` (Three.js source, behaviour reference only)
Target: `wabi/godot-main` @ `5fec7c7f2d84cacba362a45b899100adca1feb4b` (Godot 4.7)
This batch branch: `wabi/godot-settings-save` (from `wabi/godot-main`; `main` and `tab/v50g3` untouched)
Statuses: منقول ومختبر فعلاً / كود مكتوب وغير مختبر / مفقود / محجوب بدليل
Headless results never prove Galaxy A14 FPS/RAM/touch/temperature. Anything not run below is غير مختبر.

## Baseline re-verified this batch (before any edit)

Headless import: exit 0, 0 error lines, exactly 14 known warnings
("load-time scene is not defined in the glTF2 file. Picking the first scene"),
2640 imported files. GLBs in `godot/assets`: 155, all with valid glTF magic/JSON.

| Test | Result this batch |
|---|---|
| android_base_smoke (default) | exit 0, `ANDROID_BASE_SMOKE failures=0` |
| android_base_smoke -- --tab-kit | exit 0, `failures=0` |
| android_base_smoke -- --tab-kit --world-detail | exit 0, `failures=0` |
| source_chunk_stream_smoke | exit 0, `SOURCE_CHUNK_STREAM_SMOKE failures=0` |
| source_world_detail_smoke | exit 0, `SOURCE_WORLD_DETAIL_SMOKE failures=0` |
| stage2_smoke | exit 0, `STAGE2_SMOKE failures=0` |
| tab_stage1_integration_smoke | exit 0, `TAB_STAGE1_SMOKE failures=0` |
| test_ui_audio_kit | exit 0, `=== ALL CHECKS PASSED ===` |

## This batch's slice: settings persistence (ow_settings2 subset + ow_v40_steps)

Source behaviour (tab/v50g3):
- `v50g3/code/part-000.txt:181` — `const S = { preset: 'medium', auto: true, fps: true, ...PRESETS.medium }`, loaded from `ow_settings2` at `:182`, saved by `saveSettings()` at `:201`.
- `v50g3/code/part-002.txt:3920` — footsteps on unless `ow_v40_steps === 'off'`; `:3921` `window.__g50steps` persists on/off.

Godot implementation (this branch):
- `godot/scripts/main.gd:223-226` — `QUALITY_PRESETS`, `quality_preset="medium"`, `show_fps=true`, `steps_enabled=true`.
- `godot/scripts/main.gd:1415-1420` — load with preset whitelist + bool type checks; unknown/wrong-typed values keep current values.
- `godot/scripts/main.gd:1429-1431` — save into ConfigFile `settings` section.
- `godot/scripts/main.gd:1290` — `_tick_tab_kit` propagates `steps_enabled` to the audio manager every tick.
- `godot/godot_ui_audio_kit/audio/audio_manager.gd:35` — `footsteps_enabled`; `:193` gates footstep playback only (mounted hoofbeats still play).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (new) | defaults, save/load round-trip, invalid-value rejection, steps wiring into audio manager | 0 | `SETTINGS_SMOKE failures=0` (18 PASS, 0 SCRIPT ERROR) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` |
| stage2_smoke (regression) | Stage 2 systems + old-save default | 0 | `STAGE2_SMOKE failures=0` |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere | 0 | `TAB_STAGE1_SMOKE failures=0` |
| test_ui_audio_kit (regression) | audio manager behaviour | 0 | `=== ALL CHECKS PASSED ===` |

Explicitly NOT in the first slice: renderer preset values (pr/view/shadow/veg/wq/fx/pop) were neither persisted nor applied; `main.gd:72` still records that no Godot preset mapping exists. Persisting the preset name does not change rendering. (Persistence of those values was completed in batch 2 below; application to rendering remains checklist #11.)

## Batch 2 (same branch/PR #66, second commit): remaining ow_settings2 fields + ow_q_* + ow_v41_clouds

Source behaviour (tab/v50g3):
- `v50g3/code/part-000.txt:173-178` — PRESETS table (vlow/low/medium/high/ultra with pr/view/shadow/veg/wq/fx/pop).
- `v50g3/code/part-000.txt:181-182` — S defaults `auto=true` plus PRESETS.medium, loaded from `ow_settings2`; `:201` saveSettings.
- `v50g3/code/part-000.txt:204-212` — qTierDefaults: `ow_q_applied`/`ow_q_prev` snapshot logic (high tier snapshots previous S, leaving high restores it or medium).
- `v50g3/code/part-002.txt:4013-4015` — `ow_v41_clouds` pref; clouds on only when stored value is "on" (and no ?clouds= override).

Godot implementation (data level only, no rendering change):
- `godot/scripts/main.gd:227-233` — QUALITY_PRESET_VALUES mirroring PRESETS exactly.
- `main.gd:240-250` — settings_auto=true, preset_pr/view/shadow/veg/wq/fx/pop defaulting to medium (1.5/6/1024/0.6/2/0.6/0.7), quality_tier_applied="mobile", quality_prev={}, v41_clouds_enabled=false.
- `main.gd:1445-1466` — load with bool/numeric type checks (negatives and wrong types keep current values); q_applied whitelisted to mobile/high; q_prev must be a Dictionary; v41_clouds must be bool.
- `main.gd:1478-1488` — save all remaining fields (auto/pr/view/shadow/veg/wq/fx/pop/q_applied/q_prev/v41_clouds).
- `main.gd:1498-1540` — _settings_snapshot/_apply_preset_values/_restore_settings_snapshot/_apply_quality_tier mirroring qTierDefaults snapshot/restore/fallback-to-medium. NEVER called automatically on load; no weak-device auto-detect exists yet (#11). Applying tier values changes no rendering.
- v41_clouds_enabled is a stored preference only; Godot has no volumetric-clouds engine ported, so nothing is enabled by it.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (extended) | medium defaults for new fields, save/load round-trip incl. custom numeric values independent of preset name, invalid-value rejection for every new field, tier high snapshot/apply/restore/empty-prev fallback/unknown-tier rejection | 0 | `SETTINGS_SMOKE failures=0` (66 PASS, 0 SCRIPT ERROR, 0 ERROR lines) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` |
| stage2_smoke (regression) | Stage 2 systems + old-save default | 0 | `STAGE2_SMOKE failures=0` |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere | 0 | `TAB_STAGE1_SMOKE failures=0` |
| test_ui_audio_kit (regression) | audio manager behaviour | 0 | `=== ALL CHECKS PASSED ===` |

Note: one ui_audio attempt used a wrong script path (operator typo, exit 1, no test ran); rerun at the correct path `res://godot_ui_audio_kit/tests/test_ui_audio_kit.gd` exited 0 as recorded above.

## Batch 3 (same branch/PR #66, third commit): lowAuto weak-device decision logic (decision only, no rendering)

Source behaviour (tab/v50g3):
- `v50g3/code/part-000.txt:185-186` — preset `low`/`vlow` values are refreshed from PRESETS on load.
- `part-000.txt:187-192` — v50d3 pass: if `ow_vlow_v50d3` marker not yet seen and `?lowauto` is not `0`, set that marker; weak = `navigator.deviceMemory <= 4` or GPU regex at `:190`; if weak and preset is `medium`/`low` (or `custom` with no saved `ow_settings2`), set preset `vlow`, save, and also set `ow_lowauto_v50d2`.
- `part-000.txt:193-199` — older pass: if `ow_lowauto_v50d2` already seen, return; otherwise set it, honour `?lowauto=0`, recompute weak with the same GPU regex at `:197`, and if weak and preset is `medium` (or `custom` with no saved settings), set preset `low` and save.
- GPU regex (both passes): `/Mali-G(5\d|31|7[0-2])|Adreno[^0-9]*[56]\d\d|PowerVR/i` (`:190`, `:197`).

Godot implementation (decision level only):
- `godot/scripts/main.gd:1559-1587` — `_is_weak_device_signal(device_memory_gb, gpu_renderer)`: weak if `0 < memory <= 4.0` (unknown memory never counts) or the GPU string matches the source regex, implemented by manual case-insensitive scanning (see failure note below).
- `main.gd:1589-1604` — `_lowauto_decision(...)` returns `{apply_preset, refresh_preset, set_vlow_marker, set_low_marker, weak}` mirroring the two passes above, including: low/vlow refresh reporting, vlow-marker gating and opt-out, low-marker set even on opt-out, stop when the low marker was already seen, and custom-with-saved-settings left alone while markers still set.
- NEVER called automatically on load. Godot/Android device signals are not wired to it, marker persistence is not added to the save (callers pass seen-flags in) — persistence itself was added in batch 4 below, and applying its decision changes no rendering by itself. Renderer preset application remains missing (#11 remainder).

Explicit failure (batch 3, first run): the first implementation used GDScript `RegExp`; Godot 4.7 headless failed to parse `main.gd:1560` with `SCRIPT ERROR: Parse Error: Identifier "RegExp" not declared in the current scope`, the main-scene script failed to load, and the smoke run hung and was cancelled (raw log `settings_smoke3_fail1.log` on the batch computer). A minimal probe script using `RegExp.new()` failed to parse the same way, confirming the identifier is unavailable in this Godot 4.7 build/scope. Fix applied: manual scanning equivalent to the source regex above (same 19 expectations now pass). The failed run is not counted as a pass anywhere below.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (extended with lowAuto) | weak-signal cases (memory 4/8/unknown, Mali-G52/G31 matched, Mali-G610 not matched, Adreno 610/530 matched, Adreno 430/730 not weak, PowerVR case-insensitive) and 10 decision cases (weak medium/low/custom-no-save to vlow, custom-with-save untouched, non-weak stays, both-markers-seen stops, opt-out behaviour, weak high untouched, vlow refresh, GPU-only weak) | 0 | `SETTINGS_SMOKE failures=0` (85 PASS, 0 SCRIPT ERROR, 0 ERROR lines) |
| android_base_smoke default (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (16 PASS) |
| android_base_smoke -- --tab-kit (regression) | Tab kit scene path unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (23 PASS) |
| stage2_smoke (regression) | Stage 2 systems + old-save default | 0 | `STAGE2_SMOKE failures=0` (26 PASS) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS) |
| test_ui_audio_kit (regression) | audio manager behaviour | 0 | `=== ALL CHECKS PASSED ===` |

## Batch 4 (same branch/PR #66, fourth commit): lowAuto marker persistence (data only, no rendering)

Source behaviour (tab/v50g3):
- `v50g3/code/part-000.txt:187` — `ow_vlow_v50d3` one-shot marker: set to '1' the first time the v50d3 pass runs (unless `?lowauto=0`); a later run that finds it skips the vlow pass.
- `part-000.txt:192` — the vlow apply branch also sets `ow_lowauto_v50d2` to '1' when it saves settings.
- `part-000.txt:193` — older pass: if `ow_lowauto_v50d2` is present, return; otherwise set it to '1' (before the `?lowauto=0` check at `:194`).
- The markers are separate localStorage keys, not fields inside `ow_settings2`/`S` (`:181-182`, saved at `:201`), so they are deliberately NOT added to `_settings_snapshot`/`_restore_settings_snapshot` (those mirror the ow_q_prev contents).

Godot implementation (data level only, no rendering change):
- `godot/scripts/main.gd:251-256` — `lowauto_vlow_seen`/`lowauto_seen` bool vars default false, with the source cites above.
- `main.gd:1473-1476` — `_load_progress` reads settings keys `lowauto_vlow_seen`/`lowauto_seen` with bool type checks; wrong-typed stored values keep current values.
- `main.gd:1499-1500` — `_save_progress` writes both keys into the existing ConfigFile `settings` section.
- `_lowauto_decision` is unchanged and still NEVER called automatically on load; Godot/Android device signals remain unwired and renderer preset application remains missing (#11 remainder). This batch only completes the marker-persistence piece left open in batch 3.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (extended with marker persistence) | both marker defaults false; first decision with both flags false requests vlow plus both markers; decision flags save/load round-trip (true/true); persisted flags fed back in stop a second decision; mixed false/true round-trips independently; non-bool stored markers (string/int) rejected keeping current values | 0 | `SETTINGS_SMOKE failures=0` (99 PASS, 0 SCRIPT ERROR, 0 ERROR lines) |
| android_base_smoke default (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (16 PASS) |
| android_base_smoke -- --tab-kit (regression) | Tab kit scene path unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (23 PASS) |
| stage2_smoke (regression) | Stage 2 systems + old-save default | 0 | `STAGE2_SMOKE failures=0` (26 PASS) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS) |
| test_ui_audio_kit (regression) | audio manager behaviour | 0 | `=== ALL CHECKS PASSED ===` |

## Checklist (remaining)

| # | Item | Status | Evidence |
|---|---|---|---|
| 1 | Player base + single bandit encounter | منقول ومختبر فعلاً (headless) | android_base_smoke failures=0; `godot/scripts/main.gd:2253` single test opponent |
| 2 | Bandit camps, multi-bandit groups, loot/steal | مفقود | tab `part-001.txt:4937` CAMPS/BANDITS, `:5039` spawnBandits, `:5062` steal; Godot has only the single encounter (`main.gd:2253`) |
| 3 | Stage 2: keepout, guard AI v2 (sight/alarm), wolf AI, horse ride, weather, civilian schedule | منقول ومختبر فعلاً (headless, OFF by default) | stage2_smoke failures=0; `godot/scripts/stage2/guard_ai_v2.gd:53-56,326` |
| 4 | Day/night + EXR sky (kill switches, default OFF) | منقول ومختبر فعلاً (headless) | tab_stage1 failures=0 |
| 5 | Arabic RTL Bag/Shop/Blacksmith/Stables/Dialog + HUD/minimap + audio kit | منقول ومختبر فعلاً (headless) | tab_stage1 + ui_audio kit pass |
| 6 | V84 chunk streaming / world detail (opt-in OFF) | منقول ومختبر فعلاً (headless) | chunk/world_detail/base_detail failures=0; A14 RAM غير مختبر |
| 7 | Full VWORK villager work system (Tel Al-Amal schedules/routes) | كود مكتوب وغير مختبر (partial) | tab `part-001.txt:4022-4025,4264` VWORK; Godot has village builders + vwork actors in `main.gd` (e.g. `:3668` ATT cite) and Stage-2 civilian schedule, but full VWORK behaviour is not proven by a dedicated test |
| 8 | Save: gold/bag/equipment/mounts, city_time, Stage-2 sections | منقول ومختبر فعلاً (headless) | `main.gd` _load/_save_progress; tab equivalents `part-001.txt:5284-5286` (ow_gear_v32), `part-002.txt:1744` (ow_gold_v20), `:461-469` (ow_horse_v19) |
| 9 | Save: settings preset name / show_fps / steps_enabled | منقول ومختبر فعلاً (headless) — this batch | `main.gd:223-226,1415-1431`; settings_persistence_smoke failures=0 |
| 10 | Save: remaining ow_settings2 fields (auto, pr/view/shadow/veg/wq/fx/pop), ow_q_applied/ow_q_prev, ow_v41_clouds | منقول ومختبر فعلاً (headless, data-only) — batch 2 | `main.gd:227-233,240-250,1445-1466,1478-1488,1498-1540`; settings_persistence_smoke failures=0 (66 PASS). Tier helper is manual-only (never auto-called on load) and changes no rendering; v41_clouds is a stored pref only, no Godot clouds engine applied. ow_fx/ow_phys/ow_nav/ow_sfx/ow_combat still gate engines that are not ported |
| 11 | Renderer quality preset application + weak-device auto-detect | جزئي: قرار lowAuto وحفظ علامتيه منقولان ومختبران فعلاً (headless، batches 3-4)؛ تطبيق الرندر والربط التلقائي بالجهاز مفقود | tab `part-000.txt:171-199` PRESETS/lowAuto (regex `:190,197`), markers `ow_vlow_v50d3` (`:187`) and `ow_lowauto_v50d2` (`:192-193`); Godot `main.gd:1571-1616` ports the weak-signal + decision logic (never auto-called on load, no device-signal wiring) and `main.gd:251-256,1473-1476,1499-1500` persist both markers (batch 4). Batch 2 persisted the preset values and ported the ow_q_* data logic. Still missing: applying preset values to Godot rendering and any automatic on-load device detection |
| 12 | Clean GLB archive (meshopt/quantization-free, 880 MB Drive zip) | محجوب بدليل | `godot/evidence/tab-stage1-assets-audit.md`: Drive transfer failed, archive not transferred/merged; existing 155 GLBs verified clean and import clean this batch. tab/v50g3 tree holds 218 `.glb` files vs 155 under `godot/assets` |
| 13 | Android APK on Galaxy A14 (install, FPS, RAM, touch, heat) | غير مختبر على الجهاز | No new APK built this batch; no A14 measurement exists. Headless != device |

## Delivery hygiene

- Generated `.uid` files from import plus `godot/assets/source_road_v84.webp.import` remain untracked and are excluded from every commit on this branch (verified in git status this batch: 1 webp.import + generated .uid files untracked, only intended files modified).
- PRs stay draft; no merge into any branch by the agent. Merge decision is Mustafa's.
- Next independent items: bandit camps (#2), preset application to rendering + device-signal wiring for the ported lowAuto decision (#11 remainder), dedicated VWORK test (#7).
