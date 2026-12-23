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
| 11 | Renderer quality preset application + weak-device auto-detect | مفقود | tab `part-000.txt:171-199` PRESETS/lowAuto; Godot `main.gd:72` records no preset mapping. Batch 2 persisted the preset values and ported the ow_q_* data logic, but nothing applies them to Godot rendering and no device auto-detect exists |
| 12 | Clean GLB archive (meshopt/quantization-free, 880 MB Drive zip) | محجوب بدليل | `godot/evidence/tab-stage1-assets-audit.md`: Drive transfer failed, archive not transferred/merged; existing 155 GLBs verified clean and import clean this batch. tab/v50g3 tree holds 218 `.glb` files vs 155 under `godot/assets` |
| 13 | Android APK on Galaxy A14 (install, FPS, RAM, touch, heat) | غير مختبر على الجهاز | No new APK built this batch; no A14 measurement exists. Headless != device |

## Delivery hygiene

- Generated `.uid` files from import plus `godot/assets/source_road_v84.webp.import` remain untracked and are excluded from every commit on this branch (verified in git status this batch: 1 webp.import + generated .uid files untracked, only intended files modified).
- PRs stay draft; no merge into any branch by the agent. Merge decision is Mustafa's.
- Next independent items: bandit camps (#2), preset application to rendering + weak-device auto-detect (#11), dedicated VWORK test (#7).
