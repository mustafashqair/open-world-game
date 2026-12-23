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

## Batch 5 (same branch/PR #66, fifth commit): dedicated VWORK test + shared AnimationLibrary loop fix

Scope chosen: checklist #7 had Godot VWORK builders in code with no dedicated test. This batch adds that test only, fixes the one defect it exposed, and changes no other behaviour. It does NOT claim the full Three.js VWORK system (lazy loading, kiosk-wait, talk UI flow) is ported.

Source behaviour (tab/v50g3):
- `v50g3/code/part-001.txt:4022-4026` — VWORK header for Tel Al-Amal villagers; `?vwork=0` disables it entirely.
- `part-001.txt:4030` — ATT tool-attachment matrices (girl and man: W_Chop/W_Hammer/W_Carry); `:4031` FIX corrections; `:4033-4034` CH models + PROPS; `:4036` isTarget = non-city Tel Al-Amal village.
- `part-001.txt:1425` — VWORK.build called on village build; `:3863` VWORK.line call site; `:3877` VWORK.near call site; `:4148` WHO, `:4149-4156` SAY, `:4158-4159` near()/line(); `:4262-4264` VWORK.test inspection API.
- Godot spot/walker numbers (SPOTS, WK rings) are cited in main.gd comments to `v43_vwork_source_excerpt.txt`, which is not in this repository; this batch proves the Godot builders as coded, not that excerpt.

Godot implementation under test (built in earlier batches) + batch-5 fix:
- Builders: `main.gd:3922` v44 girl W_PickGround at (6.4, 3.4) yaw -PI/2 with ki-basket; `:3966` v52 girl W_PickTree at kiosk-4 spot (28.95, -3.085) yaw PI; `:4070` v46 three man spots (W_Chop/K_Idle/W_Hammer) with ATT tools; `:4197` v50 strike effects; `:4291,4350` v47 man r=34 loop walker (W_Carry, 2.056); `:4445,4522` v48 girl r=15 arc walker (M_Walk/M_Idle, 0.752, endpoint pause 2.5s at hx=0); `:4844` v51 talk registry (7 actors) with `_v51_make_np`/`_v51_line` mirroring WHO/SAY (`:4819-4829`); `:2679-2680` physics wiring ticks both walkers.
- Fix (minimal, isolated to the two merge functions): `_merge_v44_work_anims` (`:3832`, fix at `:3842-3849`) and `_merge_v46_man_anims` (`:4017`, fix at `:4027-4033`) now duplicate the destination AnimationLibrary per visual before adding work clips.

Explicit failure (batch 5, first run of the new test): 119 PASS, 1 FAIL — `v44 W_PickGround loops`, exit 1. Evidence probe (temporary script, removed after use; raw log vwork_probe5b.log on the batch computer): every girl GLB instance shares ONE AnimationLibrary instance id and the same Animation resource ids, and likewise for the man; final loop modes were girl W_PickGround=0 / W_PickTree=0 / M_Walk=1 / M_Idle=1 and man W_Chop=0 / K_Idle=0 / W_Hammer=0 / W_Carry=1 — i.e. each later merge overwrote earlier actors' clips and reset loop_mode to the source GLB default, so v44/v52/v46 workers would freeze after one clip cycle instead of looping. Builders set loop_mode AFTER merging, but the next actor built from the same GLB replaced the shared clip. Fix above gives each visual its own library copy; the failed first run is not counted as a pass anywhere below.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| village_vwork_smoke (new) | v44/v52 spots/yaws/clips/baskets/capsules and no-ATT-tool for W_PickGround; ATT tables + tool transform math vs part-001.txt:4030; v46 three spots/clips/tools and loop per clip; v47 built-not-skipped, r=34, arc ga+0.25..+TAU, 160-sample clear, step = speed*dt/radius along ring; v48 built-not-skipped, r=15 arc 27, step math, endpoint clamp to b1 -> M_Idle -> pause 2.5 -> resume reversed; v50 chop/hammer effect records and nodes; v51 registry of 7 actors with np/walk flags and WHO/SAY line sequence for W_Carry | 0 | `VILLAGE_VWORK_SMOKE failures=0` (126 PASS, 0 SCRIPT ERROR, 0 ERROR lines) |
| settings_persistence_smoke (regression) | batches 1-4 settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (99 PASS) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (16 / 23 PASS) |
| stage2_smoke (regression) | Stage 2 systems + old-save default | 0 | `STAGE2_SMOKE failures=0` (26 PASS) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS) |
| test_ui_audio_kit (regression) | audio manager behaviour | 0 | `=== ALL CHECKS PASSED ===` |

Not proven by this batch (still غير مختبر): talk UI flow (_talk_near_v51/talk start/end, dialog open/close, ground tool) beyond registry+np/line; lazy VWORK loading and kiosk-wait semantics from the Three.js original; ga cross-check against the full Drive archive (Godot uses migrated gate ga=0; see #12); visual animation quality and any Galaxy A14 behaviour.

## Batch 6 (same branch/PR #66, sixth commit): VWORK talk UI flow test (test only, no production change)

Scope chosen: checklist #7 remainder was the VWORK talk UI flow. The Godot talk code already existed in main.gd (built in an earlier batch, unproven until now); this batch extends village_vwork_smoke.gd with a dedicated headless test of that flow and changes no production behaviour. The first run of the extended test passed (188 PASS, exit 0), so no main.gd fix was needed. It does NOT claim the full Three.js VWORK system (lazy loading, kiosk-wait) is ported.

Source behaviour (origin/tab/v50g3, v50g3/code/part-001.txt):
- `:3873` closeDlg clears talking, hides dialog. `:3874-3884` talkNear: nearest NPC starting bd 3.8 (`:3876`), VWORK.near override (`:3877`), none gives toast لا أحد قريب للحديث (`:3878`), refusal if harmed above 0 or saw or REP below -40 (`:3879`), else talking=true, met=true, name/job/text via lineFor (`:3880-3882`).
- `:3886-3888` help: if helpT above 0 show already-helped line and return; else helpT=30, helped++, REP=min(100,REP+8), gold+=5, thanks line.
- `:4148` WHO, `:4149-4156` SAY, `:4157-4159` np defaults (li=0, helpT=0, talking=false, faction village), near(bd), line cycles li mod count. `:4161-4167` talkStart: stores clip/yaw0/t0, hides tool, places ground tool clone at loc(0.55,0.35) with bbox-corner terrain height plus 0.004, rotation (PI/2, yaw+0.6), plays K_Talk else K_Idle at blend 0.45. `:4168-4170` talkEnd: clears talk, back yaw=yaw0, removes ground tool, shows tool, resumes walk/idle or original clip. `:4172-4176` talkTick: helpT-=dt, lazy talkStart/talkEnd, turn toward player by min(1,dt*4), turn back and snap within 0.01. `:4340` main tick auto-closes dialog when the NPC is beyond 6m or dead.

Godot implementation under test (built earlier, proven by this batch):
- Constants `main.gd:4808-4812` (near 3.8, auto-close 6.0, turn rate 4.0, blend 0.45, ground local (0.55,0.35)); dialog panel/labels built in `_build_ui` at `:1380-1387`; `_v51_ground_position` `:4865-4875` (terrain height plus 0.004, the documented Godot approximation of the source bbox-corner max); `_v51_talk_start` `:4877-4904`; `_v51_talk_end` `:4906-4929`; `_v51_actor_is_talking` `:4931`; `_update_village_talk_v51` `:4941-4959` (auto-close past 6m); `_v51_talk_tick` `:4961-4983`; `_talk_near_v51` `:4985-5030`; `_close_village_dialog_v51` `:5032-5046`; `_help_village_dialog_v51` `:5048-5074`.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| village_vwork_smoke (extended, batch 6) | player placed 1.0m from W_Chop (yaw0 PI/2) is nearest (K_Idle 1.84m, W_Hammer 2.39m); talkNear opens dialog with أبو سليم / فلّاح labels and first W_Chop SAY line, sets met/talking/li=1, talkStart stays lazy before first tick; tick starts talk (tool hidden, GroundTool_W_Chop_V51 under game at loc(0.55,0.35) terrain+0.004 rotation (PI/2,yaw0+0.6), K_Talk-or-K_Idle recorded, yaw turns toward player by 0.4); help grants +5 gold, rep 0 to 8, helped=1, helpT=30 with thanks line, second help in cooldown grants nothing and shows already-helped line; tick dt=2 counts helpT to 28; moving player 10m away auto-closes via update (panel hidden, talking cleared, talkEnd shows tool, frees ground tool node, back_yaw=yaw0, resumes W_Chop) and tick snaps back clearing back_yaw; nobody-near stays closed; refusals for harmed=1, rep=-41, saw=true each stay closed; clearing flags reopens with second SAY line li=2; closeDialog clears state | 0 | `VILLAGE_VWORK_SMOKE failures=0` (188 PASS = 126 prior + 62 new, 0 SCRIPT ERROR, 0 ERROR lines) |
| settings_persistence_smoke (regression) | batches 1-4 settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (99 PASS) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (16 / 23 PASS) |
| stage2_smoke (regression) | Stage 2 systems + old-save default | 0 | `STAGE2_SMOKE failures=0` (26 PASS) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS) |
| test_ui_audio_kit (regression) | audio manager behaviour | 0 | `=== ALL CHECKS PASSED ===` |

Explicit failure (batch 6, regression invocation only): the first reg6 --tab-kit invocation dropped the user argument and repeated the default run (16 PASS); it was rerun with the correct separator and gave 23 PASS. The dropped-arg run is not counted as the tab-kit result. The talk test itself passed on its first run; no production defect was exposed.

Not proven by this batch (still غير مختبر): VWORK lazy loading and kiosk-wait semantics; source talkNear guards with no Godot registry equivalent tested here (dead/sleeping skip, mountToggle) and the key/button trigger wiring (test calls the talk functions directly); ga cross-check against the full Drive archive (Godot uses migrated gate ga=0; see #12); visual animation/dialog quality and any Galaxy A14 behaviour.

## Batch 7 (same branch/PR #66, seventh commit): VWORK talkNear entry guards (mountToggle + dead/sleeping)

Scope chosen: smallest next slice of the #7 remainder from the VWORK talk audit - the two talk-entry guards at the head of source talkNear that had no Godot equivalent: mountToggle() consumption (part-001.txt:3875) and the dead/sleeping skip (part-001.txt:3876). This is an equivalence fix to the existing talk entry, not a new feature: with horse riding OFF (default), horse_ride is null and _talk_near_v51 behaviour is unchanged. It does NOT port the unified regular-NPC talkNear search, lazy loading/?vwork=0, kiosk-following, or the visibility/live/NOE guards - those remain sequential slices below.

Source behaviour (origin/tab/v50g3):
- `v50g3/code/part-001.txt:3874-3876` - talkNear() first line `if (mountToggle()) return;`, then nearest-NPC loop with bd starting 3.8 skipping `n.dead || n.sleeping`. `:4158` VWORK np factory defaults include `dead: false, sleeping: false`.
- `v50g3/code/part-002.txt:374` - mountToggle() delegates to V19.toggle when present. `:673-688` V19.toggle: returns true when already mounted (dismount), true when a sale horse is within 3.2m (toast), false when no owned horse is within 3.6m, true with a cannot-ride toast when dead/swimming, true on successful mount.

Godot implementation (this batch):
- `godot/scripts/main.gd:4832` - _v51_make_np adds `dead: false, sleeping: false` (flattened Godot np shape, as in batches 5-6).
- `godot/scripts/main.gd:4985-4995` - new _mount_toggle_for_talk_v51() returns false when horse_ride is null (enable_horse_ride OFF, mounted at main.gd:1329-1331 pre-patch numbering), else bool(horse_ride.toggle()); _talk_near_v51 calls it first and returns on true, before the pending/search logic. Existing triggers reach the same function unchanged: KEY_F `main.gd:2712`, TALK button `main.gd:1379`, Tab panel talk action `main.gd:1254`.
- `godot/scripts/main.gd:5011-5012` - inside the nearest-actor loop, records whose np is dead or sleeping are skipped before distance comparison.
- `godot/scripts/stage2/horse_ride.gd:117` - toggle() now returns bool with source consumption semantics: true when mounted (dismount requested), true while a mount/dismount animation runs, true when the player cannot ride (hp<=0 toast branch), true on successful mount, false when no owned mount is within 3.6m. CORRECTION (batch 11, PR #66 review): that "false" wording was incomplete against the source - at part-002.txt:676, when no owned horse is within 3.6m the source next checks a sale horse within 3.2m, shows a toast and returns true (consuming the press). Godot spawns no sale-horse actors yet (only owned mounts), so in Godot that sale case also returns false today and the press falls through to the talk search; the branch stays deferred to the unified talkNear/sale-horse slice. All pre-existing callers ignore the return except the new talk helper.

Tests (Godot 4.7 headless, raw logs inspected, ~/mig_logs/*7.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| village_vwork_smoke (extended, batch 7) | np factory dead/sleeping default false; stub horse_ride mounted=hbay: talkNear consumes press, dismounts via toggle, dialog stays closed, W_Chop not talking; stub nearby-horse toggle=true: mounts hbay, dialog stays closed; stub toggle=false: falls through and opens W_Chop dialog; horse_ride restored; all actors dead=true: talkNear stays closed; all sleeping=true: stays closed; flags restored false afterwards | 0 | `VILLAGE_VWORK_SMOKE failures=0` (196 PASS = 188 prior + 8 new, 0 SCRIPT ERROR, 0 ERROR/WARNING lines, vwork_smoke7.log) |
| stage2_smoke (extended, batch 7) | Real HorseRideS2.toggle(): returns true on mount from 1.0m and begins mounting; returns false with no mount within 3.6m (player +100m) and mounted stays empty; returns true mounting a nearby mount; returns true while mount animation is running with mounted unchanged | 0 | `STAGE2_SMOKE failures=0` (29 PASS = 26 prior + 3 new consumption checks, 0 SCRIPT ERROR, stage2_smoke7.log) |
| settings_persistence_smoke (regression) | batches 1-4 settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (99 PASS, reg7_settings.log) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged; tab-kit run used the correct `-- --tab-kit` separator on first invocation this batch | 0 | `ANDROID_BASE_SMOKE failures=0` (16 / 23 PASS, reg7_android_default.log, reg7_tabkit.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg7_tab_stage1.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg7_ui_audio.log) |

Explicit failures (batch 7): none. Both extended tests passed on their first run after the patch; no production fix-up iteration was needed and no failed run is counted anywhere.

Not proven by this batch (still غير مختبر): unified regular-NPC talkNear (source regular-NPC loop plus VWORK.near bd override at part-001.txt:3876-3877; Godot _talk_near_v51 still searches only village_talk_v51 actors) and its sale-horse toast branch; VWORK.near visibility/live/NOE guards; lazy/distance build plus ?vwork=0 equivalent (Godot preloads eagerly); kiosk-following W_PickTree behaviour; harmed/saw mutation sources (fields remain dormant, never mutated by Godot systems); KEY_F/TALK/Tab-panel talk wiring and any mount/talk interaction on a real device (headless calls the functions directly); ga cross-check (#12); visual/dialog quality and any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز).

## Batch 8 (same branch/PR #66, eighth commit): GLB #12 — clean import of the 4 source-referenced basenames missing from godot/assets

Scope chosen: smallest #12 slice from the GLB inventory audit — copy/import only the 4 basenames referenced by v50g3 code but missing from `godot/assets` at HEAD `50006f6be937b3a1fef3a6aa981e9843d53ca45c`. No Drive download retry. No Godot code wiring in this slice: existing `.scn` preloads are unchanged, so runtime behaviour is unchanged; the assets and the checklist are the whole change.

Re-verified at HEAD `50006f6` before copying: `git ls-files '*.glb'` total 373 (218 at the Godot-branch root + 155 in `godot/assets`); tab/v50g3 tree 218 `.glb` paths / 174 distinct basenames; `godot/assets` 155 paths / 155 distinct basenames at HEAD, 159 after this batch. The audit OID comparison stands (all 218 tab GLBs byte-identical by OID at the root, 0 differing), so the blocker was copy/import/layout, not Drive bytes; this batch re-checked the 4 root source paths in `git ls-files`. Source references: `part-000.txt:22` VLOW4 lite set (`palace3d/palace-garden-v15-lite.glb`, `village/v4/gate-v5-lite.glb`), re-written to `vlow4/`/`vlow4b/` only under the vlow preset at `part-000.txt:51`; `part-000.txt:976` NPC_GLB (`npcs/npc-male-rigged-lite.glb`, `npcs/npc-female-rigged-lite.glb`); palace lite-vs-full branch at `part-001.txt:4276`.

Files imported (clean converted copies in `godot/assets`):
| Basename | Destination | Root source copied | Clean size | Clean SHA-256 |
|---|---|---|---|---|
| gate-v5-lite.glb | `godot/assets/village/gate-v5-lite.glb` | `village/v4/gate-v5-lite.glb` (primary non-vlow; the 308400-byte `vlow4/` alternate was not copied, its 12 embedded textures are identical) | 732736 | `192942cdcb77559b607d326f342ccef1e398f45d74e4e0feffd8a49f23d0d60a` |
| palace-garden-v15-lite.glb | `godot/assets/palace/palace-garden-v15-lite.glb` | `vlow4/palace3d/palace-garden-v15-lite.glb` (only complete `.glb` with this basename at the root) | 2850732 | `031eb6573245dcfdd74eb2e42bd9ca8e71c43e6fbe048ec187bc8d232bbfd9b1` |
| npc-female-rigged-lite.glb | `godot/assets/npcs/npc-female-rigged-lite.glb` | `npcs/npc-female-rigged-lite.glb` | 2142208 | `41376d734060df4d1c8a8c4fa3595712b497762a6ed1a018cae04fa62333206d` |
| npc-male-rigged-lite.glb | `godot/assets/npcs/npc-male-rigged-lite.glb` | `npcs/npc-male-rigged-lite.glb` | 2154824 | `51886996dbd32663cb00203f7ce3d92226ab0cf8e09043ea0992fd7440b0ae45` |

Explicit failure first (disclosed, not counted as success): the raw root copies were imported headless and failed — overall exit 0, but the raw log (`glb8_import.log`) has 28 ERROR lines, e.g. `ERROR: glTF: Can't import file 'npc-female-rigged-lite', required extension 'EXT_meshopt_compression' is not supported`, plus `KHR_mesh_quantization is not supported` and `Error importing ...` for each file, with no imported `.scn` produced. The existing 155 `godot/assets` GLBs contain no meshopt/quantization (clean-archive premise, 0/155), so the raw lite files cannot be committed as-is.

Conversion (materially different route, in scratch outside the repo): glTF-Transform 4.2.1 `copy` (decodes `EXT_meshopt_compression` on load) followed by `dequantize`. Clean headers are glTF v2 with no meshopt/quantization in `extensionsUsed`/`extensionsRequired` (gate: `EXT_texture_webp`, `KHR_texture_transform`; palace: `EXT_mesh_gpu_instancing`, `EXT_texture_webp`, `KHR_materials_emissive_strength`; npcs: `EXT_texture_webp`, `KHR_materials_specular`). Equivalence against the meshopt-decoded copies: mesh/node/skin/animation/image/material/texture counts preserved exactly (gate 1/2/0/0/12/7/12; palace 67/330/0/0/32/34/32; each npc 1/26/1/5/3/1/3), npc animation channels identical (5 animations × 66 channels, sampler counts unchanged), embedded images copy-vs-clean equal where tested (gate 12/12, palace 32/32, npc-female 3/3), and world bounds identical to 5 decimals for all four (gate min [-4.68353,-0.59998,-1.26398] max [4.66471,6.45677,3.36606]; palace min [-59.30679,-1.0,-3.4] max [59.30679,22.04616,125.3]).

Second import (the counted result): Godot 4.7 headless `--import` on the clean copies, exit 0, raw log `glb8_import_clean.log` has 0 SCRIPT ERROR / 0 ERROR / 0 WARNING lines, an imported `.scn` exists for each of the 4, and each `.glb.import` sidecar's `source_file` matches its destination above. The import extracted loose textures for the two rigged npcs (3 webp each + `.import` sidecars), committed with the GLBs following the existing precedent (506 tracked loose `.webp` under `godot/assets`); the already-tracked gate/palace loose textures were unchanged (`sha256sum -c` of the 44 pre-import hashes: no non-OK lines).

LFS verification (existing non-lite palace file, not one of this batch's copies): `godot/assets/palace/palace-garden-v15.glb` at HEAD is a 134-byte Git LFS pointer (`oid sha256:3afaa3a26fb9fe35a1f214f799d3daa7cb5a5030683ed7b8c17216461d000646`, `size 113241420`), and the working-tree file is expanded locally to the real 113241420-byte glTF binary (glTF v2, meshes 120, nodes 300, images 47); `git lfs ls-files` matches. The only claim made is: pointer in git, expanded locally.

The other 30 tab-only basenames are unreferenced by v50g3 code and were documented, not imported, in this slice: bull, chicken, cow, deer, goose, peacock, ram, raven, sheep, woolsheep (non-lite; their `-lite` variants are present), village-props-v4 (non-lite), and 19 older village-kiosk-1..4 variants (`village-kiosk-{1,2,3,4}`, `-v2-lite`, `-v3-lite`, `-v4-lite` and the plain `-lite` forms except `village-kiosk-5-lite`, which is present/referenced).

Tests (Godot 4.7 headless, raw logs inspected, ~/mig_logs/reg8_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| headless `--import` (clean copies) | all 4 GLBs import with no load/import errors; `.scn` + sidecars generated | 0 | `glb8_import_clean.log`: 0 SCRIPT ERROR, 0 ERROR, 0 WARNING |
| settings_persistence_smoke (regression) | batches 1-4 settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (99 PASS, reg8_settings.log) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged; tab-kit run used the correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (16 / 23 PASS, reg8_android_default.log, reg8_tabkit.log) |
| stage2_smoke (regression) | Stage-2 systems unchanged | 0 | `STAGE2_SMOKE failures=0` (29 PASS, reg8_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg8_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK builders/talk unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (196 PASS, reg8_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg8_ui_audio.log) |

Explicit failures (batch 8): the first raw-copy import above (meshopt/quantization unsupported, 28 ERROR lines) — retained as evidence and remediated by the conversion route, not counted as success. No test in the regression set failed.

Not proven by this batch (still غير مختبر): loading or any visual check of these 4 GLBs in the running game (assets only, no code wiring changed); npc-male embedded-image byte equality as a separate check (its counts, animation channels, bounds and clean import are proven above; the explicit copy-vs-clean image comparison was run for gate, palace and npc-female); the other 30 unreferenced basenames (documented, not imported); ga cross-check against the Drive archive; no APK built; and any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز).

## Batch 9 (same branch/PR #66, ninth commit): renderer preset application slice 1 (pr/view/shadow, default OFF)

Scope chosen: checklist #11 remainder, smallest slice — apply the CURRENT preset_pr/preset_view/preset_shadow values to the stored Godot render nodes behind a default-off kill switch. Audit lines were re-verified at HEAD 66d4ec4 before editing: source `part-000.txt:171` CFG.CH=128, `:173-178` PRESETS, `part-001.txt:4388-4398` applySettings; Godot `main.gd:227-232` QUALITY_PRESET_VALUES (identical values), `:241-247` preset vars, `:630-636` stored env/sun nodes (shadow_enabled never set anywhere in main.gd), `:683` camera (far never assigned), and `grep preset_` outside `main.gd:220-1620` = 0 hits. No production caller: the new function is never auto-called on load.

Source behaviour (origin/tab/v50g3):
- `v50g3/code/part-001.txt:4389` `renderer.setPixelRatio(Math.min(S.pr, devicePixelRatio || 1))`; `:4390` fog near/far = view*CFG.CH (CH=128, `part-000.txt:171`) *0.45/*0.95; `:4391` `sun.castShadow = S.shadow > 0`; `:4392` shadow-map resolution (deliberately excluded here: Godot's atlas is project-level and project.godot sets none).
- `v50g3/code/part-001.txt:4528` is an unrelated second renderer (doll preview) with `min(2, DPR)` — explicitly NOT inherited as the pr cap.

Godot implementation:
- `godot/scripts/main.gd:237` `RENDERER_PRESET_CHUNK_M := 128.0`; `:253-256` `renderer_preset_apply_enabled := false` (kill switch, not persisted, never set on load).
- `godot/scripts/main.gd:1527-1556` `_apply_preset_to_render_nodes()` (distinct from data-only `_apply_preset_values` at `:1522`): returns immediately when the switch is off; otherwise sets viewport `scaling_3d_scale = preset_pr`, env fog enabled with begin/end = view*128*0.45/*0.95 on `world_env_node.environment`, and `sun_light_node.shadow_enabled = preset_shadow > 0`. Touches only pr/view/shadow on stored nodes; veg/wq/fx/pop, shadow resolution, camera.far, chunk radius, device signals and lowAuto auto-call are NOT in this slice.
- pr-cap decision (documented in code at `:1535-1545`): the source cap is the browser `devicePixelRatio`, which has no verified Godot/Android equivalent in this slice, so `preset_pr` is applied directly (PRESETS bound it to 0.55..2.5). Godot's Viewport `scaling_3d_scale` itself clamps readback at 2.0 (headless probe in this batch: inputs 2.5 and 3.0 read back 2.0), so ultra's effective Godot scaling is 2.0 by engine clamp — observed, not a code cap inherited from either source renderer.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/settings_smoke9*.log and reg9_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (extended, batch 9) | switch defaults OFF and a gated call changes nothing (scaling/fog/shadow captured before/after identical); with the switch ON, all 5 PRESETS rows apply pr as 3D scaling (Godot-clamped at 2.0), fog near/far from view*128, and sun shadow_enabled follows shadow>0; custom pr1.25/view5/shadow512 applies then shadow0 disables | 0 | `SETTINGS_SMOKE failures=0` (118 PASS = 99 prior + 19 new, settings_smoke9b.log, 0 SCRIPT ERROR / 0 ERROR / 0 WARNING) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged; tab-kit run used the correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (16 / 23 PASS, reg9_android_default.log, reg9_tabkit.log) |
| stage2_smoke (regression) | Stage-2 systems unchanged | 0 | `STAGE2_SMOKE failures=0` (29 PASS, reg9_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg9_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK builders/talk unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (196 PASS, reg9_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg9_ui_audio.log) |

Explicit failure (batch 9, retained, not counted): the first extended settings run (settings_smoke9.log) exited 1 with 117 PASS / 1 FAIL — `renderer apply ultra: 3D scaling = pr` — because Godot clamps `scaling_3d_scale` readback at 2.0 (probe: input 2.5 -> 2.0, 3.0 -> 2.0; 0.55/0.75/1.5/2.0 read back exact). Minimal fix: documented the engine clamp in code and made the test expect `minf(pr, 2.0)` readback; the rerun (settings_smoke9b.log) passed 118/118. No production behaviour changed by the fix beyond the comment.

Not proven by this batch (still غير مختبر): any visual/FPS/RAM effect of the applied values (headless proves node-property state only); shadow-map resolution mapping; veg/wq/fx/pop application (no Godot counterparts yet); camera.far and chunk-stream radius following view; __QUALITY/antialias producer; device-signal wiring and any on-load auto-enable; no APK built; and any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز).

## Batch 10 (same branch/PR #66, tenth commit): bandit camps #2 slice 1 - data model only

Scope chosen: checklist #2, smallest slice - constants, registries and pure record factories. No placement, props, spawn, alert/update, steal, corpse/respawn, guard-DPS, relocation, save or animation in this slice; the factories are never called from production. Source and Godot anchors re-verified at HEAD 38fe186 (batch 9 head) before editing; the prep audit lines pinned at 50006f6 were not copied.

Source behaviour (origin/tab/v50g3, v50g3/code/part-001.txt):
- `:4935-4936` BAN constants: GROUPS 2, MIN 1, MAX 2, HP 70, DMG 7, ATK_R 2.1, ATK_CD 1.4, SIGHT_DAY 18, SIGHT_NIGHT 10, CAMP_R 26, VIL_KEEP 240, CAMP_VIL 380, MOVE_MIN 700, CAMP_GAP 500, STEAL 0.2, FLEE_T 12, GUARD_DPS 16, GUARD_R 20, LOST_T 6, treeDone false (mutable; raised at `:5149`). `:4937` CAMPS/BANDITS registries.
- `:5043` camp record {x, z, amb, members:[], alert:false, robbed:false, lostT:0, pendingMove:false, g:null}; `:5045` member count MIN + int(random*(MAX-MIN+1)).
- `:5029-5037` banMake(c, idx): member {camp:c, kind, hp/maxHp=BAN.HP, dead:false, deadT:0, deadA:0, x/z at camp, y:0, face:0, mv:false, cd/atkT/hitT/flash:0, ph:idx, fleeT:0, homeX/homeZ and hideX/hideZ at camp}, then pushes to camp.members/BANDITS and init/skin (node wiring deferred here).

Godot implementation:
- `godot/scripts/main.gd:89-108` BANDIT_CAMP_* constants mirroring BAN (BANDIT_CAMP_VIL_DIST = CAMP_VIL). Existing BANDIT_MAX_HP/DAMAGE/ATTACK_RANGE/ATTACK_COOLDOWN at `:85-88` are the same BAN values and were not duplicated or renamed (guard code reuses them).
- `godot/scripts/main.gd:232-240` `@export var enable_bandit_camps := false` between bandit_anim and player_sword; empty `bandit_camps`/`bandit_camp_members` registries; `bandit_camp_tree_done` as a var (mirrors mutable BAN.treeDone).
- `godot/scripts/main.gd:2504-2521` pure factories before `_build_combat_encounter` (`:2523`): `_make_bandit_camp_record(x, z, amb)` with `group:null` instead of source `g`; `_make_bandit_member_record(camp, idx, kind)` with the banMake keys (node parts g/piv/sk and pushes/init/skin omitted, deferred); `_bandit_camp_member_count(random_value)` clamped to 0..0.999999. Member<->camp dictionary cycle mirrors the source objects.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/android10.log and reg10_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| android_base_smoke (extended, batch 10) | kill switch off by default; both registries start empty; all CAMP_* constants mirror BAN (existing BANDIT_* kept); member-count edges 0.0/0.4999 -> 1 and 0.5/0.9999 -> 2; camp factory fields mirror :5043 with group null; member factory hp/dead/kind and position/home/hide/ph mirror banMake; member<->camp shared references both ways (hp mutation visible via camp, robbed via member.camp) then registries clear cleanly. Raw log inspected for cycle fallout: 0 SCRIPT ERROR / 0 ERROR / 0 WARNING / 0 leak lines | 0 | `ANDROID_BASE_SMOKE failures=0` (30 PASS default = 16 prior + 14 new, android10.log) |
| android_base_smoke --tab-kit (regression) | same extended test under tab-kit, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (37 PASS = 23 prior + 14 new, reg10_tabkit.log) |
| settings_persistence_smoke (regression) | batches 1-4 + batch 9 settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (118 PASS, reg10_settings.log) |
| stage2_smoke (regression) | Stage-2 systems unchanged | 0 | `STAGE2_SMOKE failures=0` (29 PASS, reg10_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg10_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK builders/talk unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (196 PASS, reg10_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg10_ui_audio.log) |

Explicit failures (batch 10): none; every test passed on its first run and no failed run is counted.

Citation corrections in this commit: checklist #1/#2 cited `main.gd:2253` for the single encounter (stale since earlier batches); recomputed at this HEAD as `_build_combat_encounter` at `main.gd:2523`. The #11 row marker citation was likewise recomputed (vars `main.gd:292-293`, load `:1510-1513`, save `:1536-1537`).

Not proven by this batch (still غير مختبر): camp placement/layout/props, spawning, alert/modes, hit-alert, steal/flee, corpse/respawn, missing animation states, guard-vs-bandit DPS, daily relocation, save/load of camps (source also has none), and any Galaxy A14 behaviour (غير مختبر على الجهاز). The dictionary cycle is proven only for creation/mutation/clear in this headless test; later slices must not print or equality-compare whole records.

## Batch 11 (same branch/PR #66, eleventh commit): PR #66 review follow-ups - sale-horse deferral wording + real-toggle tests

Scope chosen: follow-ups (a) and (b) from the read-only PR #66 review of batches 1-7 (at 50006f6; every line re-verified at HEAD 9a60a3d before editing). The review confirmed no critical errors in the declared scope of batches 1-7 and one low-severity documented deviation, addressed here by the review's permitted documentation option plus real-toggle test coverage. Production behaviour is unchanged except a clarifying comment.

Source behaviour (origin/tab/v50g3):
- `v50g3/code/part-002.txt:673-688` V19.toggle(): mounted -> dismount, true (`:674`); no owned horse within 3.6m -> sale horse within 3.2m shows a toast and returns true, else false (`:676`); dead/swimming -> cannot-ride toast, true (`:677`, cited as :676-677 in earlier batches); successful mount -> true (`:679-689`).
- Godot has no sale-horse actors: `main.gd` builds only owned mounts (`_build_owned_mounts`), so the sale branch cannot be ported equivalently yet without inventing a sale-horse registry/placement. Decision (batch 11): keep it explicitly deferred to the unified talkNear/sale-horse slice, with corrected wording (batch 7 section above amended in this commit) and a comment at the exact branch.

Godot implementation / tests:
- `godot/scripts/stage2/horse_ride.gd:117-138` toggle(): comment at `:125-130` records the sale-horse gap at the `kind == ""` return. No behaviour change.
- `godot/tests/stage2_smoke.gd:131-142` (batch 11): with the REAL HorseRide, after mounting completes, toggle() requests dismount (returns true, dism_t running, mounted still set) and ticks complete it (mounted cleared). Source `:674`.
- `godot/tests/village_vwork_smoke.gd:26-29` stub limitation now stated at the stub (instant flip, no timers, no hp branch: batch-7 tests prove wiring only); `:429-458` area (batch 11): a real converted owned mount 1m from the player next to W_Chop with player_hp=0 - real toggle() toasts/blocks/consumes, `_talk_near_v51` does not mount and does not talk. Source `:677` dead branch (swimming not ported anywhere; not claimed).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/stage2_smoke11.log, vwork_smoke11.log, reg11_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| stage2_smoke (extended, batch 11) | real toggle() successful dismount: mounting completes, toggle returns consumed with dism_t running, ticks clear mounted | 0 | `STAGE2_SMOKE failures=0` (32 PASS = 29 prior + 3 new, 0 SCRIPT ERROR) |
| village_vwork_smoke (extended, batch 11) | real HorseRide converted mount at 1m + player_hp=0: talk press consumed by the real hp<=0 block, no mount, no dialog/talking | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS = 196 prior + 2 new, 0 SCRIPT ERROR) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (118 PASS, reg11_settings.log) |
| android_base_smoke default + --tab-kit (regression) | main scene/load/save unchanged, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (30 / 37 PASS, reg11_android_default.log, reg11_tabkit.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg11_tab_stage1.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg11_ui_audio.log) |

Explicit failures (batch 11): none in Godot runs. One patch attempt anchored horse_ride.gd with wrong indentation and applied nothing (count=0 check); corrected and reapplied - no file was half-patched.

Review item (c) verification: checklist #1/#2 stale `main.gd:2253` citations were already recomputed in batch 10 (`:2523`); the #12 row wording was already updated by batch 8 (audit correction: 218 tab GLBs byte-identical at the Godot-branch root, 159 assets now) - re-verified at this HEAD, no further change needed in this commit. The baseline line "155, all with valid glTF magic/JSON" is a batch-1-era statement (155 at that time); the reviewer neither confirmed nor denied it binarily - left as historical context, not re-asserted here.

Not proven by this batch (still غير مختبر): the sale-horse toast branch itself (deferred, above); swimming mount block (source :677, no Godot swim state); unified regular-NPC talkNear; any Galaxy A14 behaviour (غير مختبر على الجهاز).

## Batch 12 (same branch/PR #66, twelfth commit): PR #66 review follow-up (d) - q_prev presence semantics decided

Scope: the last PR #66 review follow-up - decide the empty-`ow_q_prev` and `ow_q_applied`-default semantics before any production tier wiring. Source re-verified at HEAD b2b1a43 (`origin/tab/v50g3@584c75e` `v50g3/code/part-000.txt:204-212`): `Q = __QUALITY || 'mobile'`; `last = null` when `ow_q_applied` is absent (`:204`); entering `high` snapshots the full `S` object to `ow_q_prev` (`:207`); leaving `high` does `Object.assign(S, prev || medium)` (`:209-211`) - so a present-but-empty `{}` is JS-truthy and leaves `S` unchanged, while absent/`null` falls back to `PRESETS.medium`. The `__qSet`/`__QUALITY` producer is still outside parts 000/001/002 (reads/calls only, `:216-218`).

Godot decision implemented (helper still never called productively - settings smoke only - so current impact is zero; this removes the ambiguity before wiring):
- `godot/scripts/main.gd:285-299`: `quality_tier_applied` default is now `""`, the Godot spelling of source `last === null`, instead of `"mobile"`. A first explicit tier call then records the tier exactly like `qTierDefaults`: no settings change for `mobile`, snapshot + high values for `high`.
- `quality_prev_has_snapshot` (default false) distinguishes a present `ow_q_prev` from an absent one. Persisted bool-validated: load `main.gd:1521-1522` (key absent in legacy saves -> derived from the loaded dict, non-empty = present, which is exact for saves written by prior Godot code because its snapshot writer always stores the full 10-key `_settings_snapshot()`, `main.gd:1565`), save `main.gd:1550`.
- `_apply_quality_tier` (`main.gd:1626`): taking a snapshot sets the flag (`:1632`); leaving `high` restores iff present and a Dictionary (`:1636`), otherwise `PRESETS.medium` - so present-but-empty restores as a no-op, matching `Object.assign(S,{})`. The source writer alone cannot produce `{}` (`:207` stores full `S`), so this edge is unreachable in normal play either way.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/settings_smoke12.log, reg12_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (extended, batch 12) | null-sentinel default; first explicit mobile records tier without changing settings; snapshot flag round-trips and is bool-validated; absent q_prev -> medium; present-but-empty q_prev -> values kept | 0 | `SETTINGS_SMOKE failures=0` (126 PASS = 118 prior + 8 new expects; one default expectation changed mobile->"" per the decision, 0 SCRIPT ERROR) |
| android_base_smoke default + --tab-kit (regression) | save/load/save defaults unchanged in main flow | 0 | `ANDROID_BASE_SMOKE failures=0` (30 / 37 PASS, reg12_android_default.log, reg12_tabkit.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg12_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg12_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK/talk behaviour unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS, reg12_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg12_ui_audio.log) |

Explicit failures (batch 12): none in Godot runs; the extended settings smoke passed on its first counted run and the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING in every raw log).

Review follow-ups now all dispositioned: (a) sale-horse documented deferral + (b) real-toggle tests in batch 11; (c) checklist citations verified already fixed in batches 8/10 (noted in batch 11); (d) this batch. The review's low-severity suspicions (stricter settings-input validation, shallow `duplicate()` remnants, dead data surface without settings UI) remain documented no-fix decisions, unchanged by this batch; its help-save check was already clean.

Not proven by this batch (still غير مختبر): any production tier wiring (none exists), the `__QUALITY`/`__qSet` producer location, and any Galaxy A14 behaviour (غير مختبر على الجهاز).

## Batch 13 (same branch/PR #66, thirteenth commit): bandit camps #2 slice 2 - placement/layout/prop descriptors

Scope: pure placement/layout/prop-descriptor helpers under the default-off `enable_bandit_camps` switch (`main.gd:237`). No spawnBandits production flow, no alert/movement/steal/save/animation, and no new production call - verified by grep at this HEAD: the new helpers are called only from `android_base_smoke.gd` and from each other. All helpers work in source-world coordinates (the frame of fields v84, the v68 roads/villages data and minimap points); height/region/coast/tree samples are injected because `main.gd` retains no world village/road/tree lists by default.

Source (`tab/v50g3@584c75e`, `v50g3/code/part-001.txt`): `banNearVillage :4938-4942` (city `< CITY_ZONE_R + r`, `CITY_ZONE_R=600` part-000.txt:426, `CITY` from `WORLD.city` part-000.txt:852; non-city villages strict `< r`); `banAmbushNear :4944-4952` (flat road arrays stepped by 8 elements, distance 70..170, `VIL_KEEP=240`, `LIB.height >= 0.5`, random pick); `banFindCamp :4954-4966` (600 tries over ±(CFG.HW-500)=4500, `CFG.HW=HH=5000` part-000.txt:171, minFrom gate, `CAMP_GAP=500` vs existing camps, `LIB.regionW[1] >= 0.9`, height 3..40, `coastDist >= 200`, `CAMP_VIL=380`, an ambush candidate must exist); `banTreeNear :4968-4975` (14m-grid `treeCandidate`, nearest strictly within R); `banLayout :4978-4989` (home circle radius 4.5, hide = amb - u*7 + perp*(i-(n-1)/2)*3.4, tree snap only if `BAN.treeDone || TREESET.ready`); `propInst :4990-4994` (scale `h / ((bb height) || 1)`) and `banBuildCamp :4995-5001` (tent 2.3 @(-3.6,0,-2.4) rotY 0.5, tent 2.1 @(3.8,0,-1.6) rotY -0.7, campfire 0.7 @(0,0,0.2), fire 1.0 @(0,0.15,0.2)).

Godot equivalents found at HEAD (verified before coding): city = fields `CITY Vector2(28,-607)` (`godot/scripts/source_world_fields_v84.gd:37`); `CITY_ZONE_R` has no Godot const, so it is passed by the caller. Villages/roads data = `godot/data/source_world_roads_v68.raw.json` (`generation.non_city_villages`: 19 entries `{x,z,city:false,...}`; `roads`: 19 flat polylines; `source_commit` matches tab head), loaded for mountains/clips only by `godot/scripts/source_chunk_detail_v84.gd:23-30`. `main.gd` `road_strips` are city-local roads and were NOT substituted. Height/forest/coast = `source_world_fields_v84.gd:639/496/502` (`region_w[1]` is the normalized q[1] weight; `surf` wn = q[1]/land at `:514`).

BLOCKED (documented in the code comment `main.gd:2542-2564`; no silent substitutes): (1) production sample wiring - the fields instance `_source_chunk_detail_v84` exists only when chunk detail is enabled (`main.gd:784-786,809-810`) and main.gd retains no villages/roads arrays by default, so helpers take callables/arrays; world-to-local actor conversion is deferred with the spawn slice. (2) Trees - `treeCandidate`/`TREESET.ready` (part-000.txt:2085-2106,2017) have no Godot equivalent; `trees_v25` (append `main.gd:3175`) is a city-tile local list only. Injected `tree_positions` + `tree_ready` stand in for the source grid/ready flag: the nearest-strictly-within-R search is ported, grid generation is not. (3) Prop meshes - `tent`/`campfire`/`fire` are EMB42-embedded baked props (MDEF part-000.txt:981; EMB42 part-000.txt:1041, tent 16264B / campfire 48572B / fire 18560B; `bakeProp` :1001-1008). At `12afe18` no standalone tent/campfire/fire `.glb` exists anywhere in the repo (`git ls-files` and `find` empty) and `godot/assets` holds only unrelated textures (`assets/library/shops/food-v5-lite_fire5.webp`, `assets/village/village-kiosk-2-v5-lite_fire.png`). Only descriptors and the scale formula are ported; mesh instancing waits for an EMB42-extraction/assets slice.

Implementation (`godot/scripts/main.gd`, after the batch-10 factories and before `_build_combat_encounter`, now `:2697`): `_bandit_record_xz :2566` (Vector2/dict/array xz extraction, also used for camp records); `_bandit_near_village :2579`; `_bandit_ambush_candidates :2593` + `_bandit_pick_ambush :2606`; `_bandit_find_camp_site :2612` (600 tries; injected finite random queue, exhaustion returns null - the documented deterministic-test adaptation; `min_from <= 0` spells the source spawn call's `fromX === undefined`; `except_camp` exclusion by record equality for source reference identity; `amb` stays Vector2 per batch 10); `_bandit_tree_near :2649`; `_bandit_layout_camp :2662` (mutates member `homeX/homeZ/hideX/hideZ` exactly like the source; snap gated on `bandit_camp_tree_done || tree_ready`); `_bandit_prop_scale :2687`; `_bandit_camp_prop_layout :2690`. The constants comment (`:92-93`) was updated same-line-count. Citations below the insertion point shifted +155 and were recomputed in the table rows.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/android13c.log, reg13_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| android_base_smoke (extended, batch 13) | near-village city/village boundaries strict; ambush road-step8 + 70..170 + height>=0.5 + VIL_KEEP filters and pick edges; find-camp accept plus forest/height/coast/gap/minFrom/village rejections then next-try accept, exhausted queue null; layout home 4.5 / hide back-7 / off 3.4 with and without tree snap (tree_ready and tree_done); tree-near strict radius + nearest; tent/campfire/fire descriptors and prop scale incl. zero-bounds fallback | 0 | `ANDROID_BASE_SMOKE failures=0` (52 PASS = 30 prior + 22 new, 0 SCRIPT ERROR/ERROR/WARNING/leaked) |
| android_base_smoke --tab-kit (regression) | same extended checks under Tab kit | 0 | `ANDROID_BASE_SMOKE failures=0` (59 PASS, reg13_tabkit.log) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (126 PASS, reg13_settings.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg13_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg13_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK/talk behaviour unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS, reg13_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg13_ui_audio.log) |

Explicit failures (batch 13, both disclosed and NOT counted): first run `android13.log` EXIT=1, 0 PASS - parse error `Cannot infer the type of "d" variable` in `_bandit_tree_near` (`tp` is Variant); fixed with a typed `float`. Second run `android13b.log` EXIT=1, 51 PASS/1 FAIL - test-expectation arithmetic: `(28,374)` is 981m from city `(28,-607)`, not inside the 980 radius; corrected the expect to `(28,372)`=979 inside and `(28,373)`=980 strict boundary, production code unchanged. The counted run is `android13c.log` above; the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING in every raw log).

Not proven by this batch (still غير مختبر): production sample wiring and world-to-local conversion; `treeCandidate` grid generation and any `TREESET.ready` equivalent; tent/campfire/fire meshes and `propInst`/`banBuildCamp` node building (EMB42 extraction pending); spawnBandits production flow; alert/movement modes, hit-alert/steal/flee, corpse/respawn+anims, guard DPS and daily relocation; and any Galaxy A14 behaviour (غير مختبر على الجهاز). Checklist #2 remains مفقود ككل.

## Batch 14 (same branch/PR #66, fourteenth commit): bandit camps #2 slice 3 - alert + movement modes

Scope: pure alert/movement-mode logic on the batch-10/13 records under the default-off `enable_bandit_camps` switch (`main.gd:237`). No spawn, no nodes, no new production call - the new helpers are called only from `android_base_smoke.gd` and from each other (`_bandit_update_all` -> `_bandit_update_camp_alert`/`_bandit_update_one`/`_bandit_layout_camp`). Player position, player-dead flag, day flag and height/village samples are injected; everything stays in source-world coordinates.

Source (`tab/v50g3@584c75e`, `v50g3/code/part-001.txt`): `updateBandits :5148-5165` (treeDone raise + `banLayout` rerun when trees ready; `day = ENV.T >= 6 && ENV.T < 19`; camp seen when player within `CAMP_R=26` of the camp or within sight 18 day / 10 night of a living member, setting `alert=true, lostT=0`; while alert, `lostT` accumulates only when the player is dead or the camp distance `dc > 70`, otherwise it resets to 0, and `lostT > 6` calms the camp, clearing `alert` and `robbed`); `banUpdateOne :5104-5147` mode/target/speed parts only (flee `fleeT>0` -> home with `fleeT -= dt`; else alert+alive -> chase the player at 4.8; else day -> hide spot at 2.6; else camp home at 2.2; stop radius `ATK_R*0.9` chase / 0.8 otherwise; a step is taken only when the destination is not near a village within `VIL_KEEP*0.7` and its height is `> 0.5`; facing via `aLerp(face, atan2(-lx,-lz), min(1, dt*6))`, looking at the ambush point when a hiding member has arrived). `aLerp` is defined at `part-001.txt:620`.

Implementation (`godot/scripts/main.gd:2697-2817`, inserted after the batch-13 helpers, before `_build_combat_encounter`, now `:2819`): `_bandit_is_day :2716` (`>=6 && <19`); `_bandit_angle_lerp :2719` (shortest-arc `aLerp` equivalent); `_bandit_update_camp_alert :2722` (seen/lostT/calm exactly as above, dead members do not spot); `_bandit_update_one :2748` (mode/target/speed/stop/move-gate/facing; returns `{mode, mv, sp}` for tests, standing in for the source locals; dead members are skipped without moving); `_bandit_update_all :2805` (raises `bandit_camp_tree_done` once when `tree_ready` and relayouts every camp, then per-camp alert updates, then per-member updates). The gate reuses batch-13 `_bandit_near_village` with radius `BANDIT_CAMP_VIL_KEEP * 0.7`.

EXCLUDED from this slice (documented in the code comment `main.gd:2697-2715` and here): death/corpse/respawn branch `:5106-5112` and the `hp<=0` transition `:5120` (slice 5; dead members are only skipped so they cannot move); guard DPS `:5116-5119` (slice 6); the `cd/atkT/hitT/flash` timer decay `:5114` (slice 4, except `fleeT` which the mode logic needs); chase hit + steal `:5141-5144` with `banHit`/`banRob`/`banditMelee` (slice 4, next); tree pushout `:5137` (`gatherTreeSolids`/`pushOut` - BLOCKED, no Godot equivalent, like the batch-13 tree grid); camp/member node position and visibility `:5113,:5154-5155` (no nodes yet); daily relocation `:5153` (slice 6); the `y` write `:5145` (height is injected only for the move gate); `banAnimate :5146` (animation slice 5).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/android14b.log, reg14_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| android_base_smoke (extended, batch 14) | day flag boundaries 6..<19; aLerp shortest arc incl. wrap; alert by CAMP_R 26 / member sight 18 day / 10 night / strict boundaries / dead member never spots; lostT reset at dc=70, accumulation past 70m and while player dead, calm clearing alert+robbed only past 6; chase 4.8 / hide 2.6 / camp 2.2 / flee-home priority with fleeT tick / no chase of a dead player; village-keep*0.7 and height>0.5 (strict) move gates; chase stop ATK_R*0.9; facing atan2(-lx,-lz) incl. arrived-hide looking at ambush; dead member skipped; update_all treeDone raise-once relayout + alert wiring | 0 | `ANDROID_BASE_SMOKE failures=0` (83 PASS = 52 prior + 31 new, 0 SCRIPT ERROR/ERROR/WARNING) |
| android_base_smoke --tab-kit (regression) | same extended checks under Tab kit | 0 | `ANDROID_BASE_SMOKE failures=0` (90 PASS, reg14_tabkit.log) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (126 PASS, reg14_settings.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg14_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg14_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK/talk behaviour unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS, reg14_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg14_ui_audio.log) |

Explicit failures (batch 14, disclosed and NOT counted): first run `android14.log` EXIT=1, 82 PASS / 1 FAIL - the hide-moving facing expect assumed `atan2(-0.0, -17.4) = +PI`, but the signed zero makes it `-PI` (the JS source behaves the same way); the expect now compares absolute value, production code unchanged. The counted run is `android14b.log` above; the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING in every raw log).

Not proven by this batch (still غير مختبر): any production wiring (spawn, nodes, live ENV.T/ST.dead driving); timers, chase hit/steal/flee consequences (slice 4); corpse/respawn/animation (slice 5); guard DPS and daily relocation (slice 6); tree pushout (blocked); and any Galaxy A14 behaviour (غير مختبر على الجهاز). Checklist #2 remains مفقود ككل.

## Batch 15 (same branch/PR #66, fifteenth commit): bandit camps #2 slice 4 - hit-alert / chase hit+steal / flee

Scope: pure hit/steal/flee logic on the batch-10/13/14 records under the default-off `enable_bandit_camps` switch (`main.gd:237`). No spawn, no nodes, no new production call - the new helpers are called only from `android_base_smoke.gd`, from `_bandit_melee` (`_bandit_apply_hit`), and from `_bandit_update_one` (`_bandit_rob`); verified by grep at this HEAD. Player damage/gold/bag values (`ST.dmg`, `ST.gold`, `BAG`) are injected parameters with defaults, so all batch-14 call sites remain valid unchanged; everything stays in source-world coordinates. Source "loot" is steal-from-player; there is no corpse loot on either side.

Source (`tab/v50g3@584c75e`): `banRob part-001.txt:5060-5067` (steal `min(gold, max(5, floor(gold*0.2)))` and decrement one random owned bag item, the owned list coming from `ITEM_ORDER.filter(id => BAG[id] > 0)` at `:4468`); `banHit :5068-5073` (dead returns; `hp -= dmg`, `flash=1`, `hitT=0.4`, knockback added, camp `alert=true, lostT=0`, `hp<=0` sets `dead/deadT`); `banditMelee :5074-5081` (forward `-sin(PL.face), -cos(PL.face)`, alive only, hit when `d<2.7` and `dot/d>0.25`, knockback `dx/d*1.2`); timer decay `:5114`; chase attack `:5141-5144` (in `ATK_R` with `cd<=0`: `cd=ATK_CD, atkT=0.5, hurt(ST.dmg)`, and once per camp alert (`robbed` flag) `fleeT=FLEE_T` + `banRob`). The arrow wrapper at `part-002.txt:1190-1201` is a blood-FX hook that only reports an hp drop to `onHit` after `banHit`; it adds no damage logic, so there is nothing extra to port (FX deferred below).

Implementation (`godot/scripts/main.gd`): `_bandit_update_one :2748` gains the trailing injected `player_gold/bag/ordered_ids/rob_random` params, the `:5114` timer decay (`cd/atkT/hitT -= dt`, `flash` drains at `dt*4`, while `fleeT` still decays only in the flee branch as in the source), and the `:5141-5144` chase attack (`:2807-2822`, using the pre-move distance `dd` exactly as the source), returning `{mode, mv, sp, hit_player, stolen_gold, gold_after, stolen_item}` for the future live caller. `_bandit_update_all :2824` passes the same injected values through. New pure helpers after the batch-14 block: `_bandit_rob :2853` (gold floor/min rule + one owned item decremented from the passed bag dict; gold is returned as `gold_after`, never mutated in place), `_bandit_apply_hit :2869` (banHit minus FX/death toast, including its own `hp<=0` death transition), `_bandit_melee :2886`. `_build_combat_encounter` is now `:2904` (+85 from the batch-15 insertion).

EXCLUDED from this slice (documented in the code comment `main.gd:2838-2852` and here): live `hurt()` player-HP application (the chase code returns the `hit_player` intent and `gold_after` for a future wired caller instead of touching any player record); FX42 sparks `:5069`, kill toast `:5072`, rob toast/renderBar `:5065-5066`, and the part-002 blood-FX wrapper (no pure-record equivalent; deferred with FX/UI wiring); `banditsCalm :5082` (slice 6); corpse visibility/timers/respawn and animation (slice 5, `:5106-5112`); guard DPS and daily relocation (slice 6); tree pushout `:5137` (still blocked, no tree-grid equivalent).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/android15.log, reg15_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| android_base_smoke (extended, batch 15) | apply_hit damage/flash/hitT/knockback + camp alert/lostT reset, lethal transition, dead refusal; melee reach 2.7 + cone >0.25 + face vectors at two facings, misses back/side/far/dead; rob 20% gold, min-5 rule, owned-item pick, zero-gold item steal, empty-bag gold-only; chase in-range hit once with rob-once + fleeT=12 + cd/atkT reset, next tick flee-home with no hit; cooldown wait and refire after decay; timer decay incl. fourfold flash drain; update_all gold/bag pass-through | 0 | `ANDROID_BASE_SMOKE failures=0` (102 PASS = 83 prior + 19 new, 0 SCRIPT ERROR/ERROR/WARNING) |
| android_base_smoke --tab-kit (regression) | same extended checks under Tab kit | 0 | `ANDROID_BASE_SMOKE failures=0` (109 PASS, reg15_tabkit.log) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (126 PASS, reg15_settings.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg15_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg15_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK/talk behaviour unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS, reg15_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg15_ui_audio.log) |

Explicit failures (batch 15): none. The extended android smoke passed on its first run (`android15.log`), so there is no failed run to disclose and nothing was counted from a failure; the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING in every raw log).

Not proven by this batch (still غير مختبر): live `hurt()` player-HP application and gold/bag mutation on any real player record (intent values are returned, wiring deferred); FX/toasts/renderBar and the blood-FX wrapper; corpse/respawn/anims beyond banHit's death transition (slice 5); guard DPS, daily relocation and `banditsCalm` (slice 6); any production wiring (spawn, nodes, live ST driving); tree pushout (blocked) and prop meshes/tree grid; and any Galaxy A14 behaviour (غير مختبر على الجهاز). Checklist #2 remains مفقود ككل.

## Batch 16 (same branch/PR #66, sixteenth commit): bandit camps #2 slice 5 - corpse / respawn / anim-state selection

Scope: pure corpse/respawn timers and pure animation-state SELECTION on the batch-10/13/14/15 records under the default-off `enable_bandit_camps` switch (`main.gd:237`). No spawn, no nodes, no pivots/skins; no actual animation playback is claimed. `_bandit_respawn` is called only from the dead branch of `_bandit_update_one` and `_bandit_anim_state` only from its two returns (plus tests); verified by grep at this HEAD.

Source (`tab/v50g3@584c75e`): shared timers `NPC_CORPSE_T=5` / `NPC_RESPAWN_T=150` (part-001.txt:4871-4872); death branch of `banUpdateOne :5106-5112` (`deadT += dt`, `mv=false`, `g.visible = dP<200 && deadT<=NPC_CORPSE_T`, `y=LIB.height`, `deadT>NPC_RESPAWN_T` calls `banRespawn`); `banRespawn :5099-5103` (waits while the player is within 4m of home, otherwise `dead=false, deadT=0, deadA=0, hp=maxHp, x/z=home, fleeT=0`, plus piv reset and `sk.cur=null`); BAN36 state choice `banAnim36 :5020-5026` with clip names at `:5002` (Death if dead/dead-mode; Hit if `hitT>0.05` and current is not Death; Attack1/2/3 random if `atkT>0` and current is not already an Attack; Run/Sneak/Walk by moving mode chase/hide/other; CombatIdle if camp alert else Idle). Member birth fields are `banMake :5035-5036` (`dead/deadT/deadA` included); the death transition from `banHit :5072` was already ported in batch 15.

Implementation (`godot/scripts/main.gd`): shared timers as `BANDIT_CAMP_CORPSE_TIME/BANDIT_CAMP_RESPAWN_TIME :111-112`; `_bandit_update_one :2752` dead branch (`:2753-2764`) now counts `deadT`, returns `corpse_visible` (`dP<200 && deadT<=5`, mirroring the source visibility predicate as data, no node touched), samples `y` through the injected `height_at` like `:5109`, calls `_bandit_respawn :2929` past 150s, and returns `anim` from `_bandit_anim_state :2941`; the alive return (`:2834`) also carries the selected `anim`. `_bandit_respawn` waits within 4m of home and otherwise restores exactly the source fields above (no other fields reset, as in the source). `_build_combat_encounter` is now `:2960` (+56 from the batch-16 insertion).

EXCLUDED from this slice (documented in the code comment `main.gd:2917-2928` and here): piv rotation/position resets, `sk.cur` clearing, clip playback/mixer updates and node visibility/position writes (member records have no `g/piv/sk` fields, `banMake :5031,:5035-5036`; deferred with spawn/node wiring, no playback claimed); guard DPS `:5116-5119` and its `hp<=0` death transition `:5120`, `banditsCalm :5082` and daily relocation `:5053-5059,:5153` (slice 6); tree pushout `:5137` (still blocked, no tree-grid equivalent).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/android16.log, reg16_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| android_base_smoke (extended, batch 16) | corpse visible at exactly deadT=5 near player and invisible at 5.1; respawn waits while player within 4m of home past 150 then restores dead/deadT/deadA/hp/x/z/fleeT at home once away; anim Death/Idle/CombatIdle/Run/Sneak/Walk, Hit precedence and strict >0.05 boundary, Attack persistence + injected-random variant, current-Death Hit suppression; update_one chase-attack tick selects Attack | 0 | `ANDROID_BASE_SMOKE failures=0` (115 PASS = 102 prior + 13 new, 0 SCRIPT ERROR/ERROR/WARNING) |
| android_base_smoke --tab-kit (regression) | same extended checks under Tab kit | 0 | `ANDROID_BASE_SMOKE failures=0` (122 PASS, reg16_tabkit.log) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (126 PASS, reg16_settings.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg16_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg16_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK/talk behaviour unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS, reg16_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg16_ui_audio.log) |

Explicit failures (batch 16): none. The extended android smoke passed on its first run (`android16.log`), so there is no failed run to disclose and nothing was counted from a failure; the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING in every raw log).

Not proven by this batch (still غير مختبر): actual animation playback, piv/sk state and node visibility or positions (selection only; g/piv/sk deferred with spawn wiring); guard DPS and its death transition, `banditsCalm`, daily relocation (slice 6); any production wiring (spawn, nodes, live ST driving); tree pushout (blocked) and prop meshes/tree grid; and any Galaxy A14 behaviour (غير مختبر على الجهاز). Checklist #2 remains مفقود ككل.

## Batch 17 (same branch/PR #66, seventeenth commit): bandit camps #2 slice 6 - guards / calm / daily relocation

Scope: pure guard DPS + `banditsCalm` + `onNewDay` pendingMove + `banRelocate` on the batch-10/13/14/15/16 records under the default-off `enable_bandit_camps` switch (`main.gd:241`). No spawn, no nodes, no live guard records, no ENV wiring. `_bandit_guard_damage` is called only from `_bandit_update_one` plus tests, `_bandit_relocate` only from the `_bandit_update_all` gate plus tests, and `_bandit_calm`/`_bandit_on_new_day` only from tests; grep-verified at this HEAD. The injected `live_villages` records mirror only the source fields used (village x/z plus `live.npcs[]` guard/dead/x/z in source-world coordinates); relocation reuses the batch-13 finite random queue and injected height/region/coast callables (a fresh queue per call is the caller's job; the source draws `Math.random` per try).

Source (`tab/v50g3@584c75e`): guard loop in `banUpdateOne` part-001.txt:5115-5120 (live villages only, village centre over 200m skipped, each alive guard strictly within `GUARD_R=20` does `hp -= GUARD_DPS*dt, flash=1`, stacking per guard; then `hp<=0` sets hp 0/dead/deadT 0/`y=LIB.height`/animate-dead/return); `banditsCalm :5082` (camp alert/robbed/lostT cleared, member fleeT cleared; its caller `resetGuardsAfterDeath :4897-4898` also resets the guards' own Stage-2 state, which is not bandit-camp scope); `onNewDay :5053` (`ENV.day` increment plus `pendingMove=true` on every camp; wrap caller `updateEnv` part-000.txt:1938, `ENV.T` advances `dt*24/900 % 24` and a wrap calls `onNewDay`; `ENV.day` has no reader in parts 000-002 beyond the `:5053` write, grep-verified this batch); `banRelocate :5054-5059` (`banFindCamp(c, c.x, c.z, MOVE_MIN=700)`, null keeps `pendingMove`; otherwise camp x/z/amb set, pendingMove/alert/robbed/lostT cleared, `banLayout`, members back home with fleeT 0); `updateBandits` gate `:5153` (relocate only when `pendingMove` and the player is over 170m from the camp centre).

Implementation (`godot/scripts/main.gd`): `_bandit_update_one :2752` gains the trailing injected `live_villages=[]`; after the timer decay (`:2765-2768`) the guard block `:2769-2775` calls `_bandit_guard_damage :2989` and on `hp<=0` mirrors the `:5120` transition (hp 0, dead, deadT 0, `y` via the injected `height_at`, `corpse_visible` as the `dP<200` predicate in data, anim Death; the member `mv` field is intentionally left untouched like the batch-15 apply_hit precedent while the return carries `mv=false`). The dead-at-entry and alive returns gain a `guard_dmg` key (0.0 on the dead-at-entry path). `_bandit_update_all :2843` gains trailing `live_villages/relocate_random/relocate_roads/region_w_at/coast_at` (Callable defaults, the batch-13 adaptation) and the relocation gate `:2852-2854` runs before the alert update exactly as `:5153`, only when the random queue is non-empty and both callables are valid (documented adaptation: with no sampler/queue there is no relocation attempt and `pendingMove` is kept). New helpers after `_bandit_anim_state`: `_bandit_guard_damage :2989-3009` (village over-200m skip, strict guard range, stacking, flash 1, returns the total), `_bandit_calm :3011-3019`, `_bandit_on_new_day :3021-3027` (pendingMove only, returns the camp count), `_bandit_relocate :3029-3047` (batch-13 site search with min 700 excluding the camp itself; null returns false keeping pendingMove; otherwise camp fields cleared, `_bandit_layout_camp` rerun, members home with fleeT 0). `_build_combat_encounter` is now `:3049` (+89 from the batch-17 insertion).

EXCLUDED from this slice (documented in the code comment `main.gd:2970-2988` and here): the `ENV.day` counter and `ENV.T` wrap detection (deferred with env wiring); camp/member node position and visibility `:5154-5155` (no nodes exist yet); the guard-side resets inside `resetGuardsAfterDeath` (Stage-2 scope); live guard records, the production sampler/world-list retention and world-to-local conversion (batch-13 blockers, deferred with spawn); animation playback and node writes (batch-16 selection only); tree pushout `:5137` (still blocked, no tree-grid equivalent); prop meshes (descriptors only, batch 13).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/android17.log, reg17_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| android_base_smoke (extended, batch 17) | one alive guard 16 DPS with dead/civilian skipped; stacking 32 from two guards; village gate includes exactly 200m and guard range excludes exactly 20m; village over 200m skips all damage; lethal guard damage transitions to dead (hp 0/deadT 0/y/Death/corpse_visible); alive record at hp 0 transitions with no guards; dead-at-entry member takes no guard damage; banditsCalm clears alert/robbed/lostT/fleeT; onNewDay marks pendingMove without relocating; relocation through update_all to (2000,2000) with ambush (2100,2000) at least 700m away, fields cleared, relayout and members home fleeT 0; relocation waits within 170m; relocation with no site returns false keeping pendingMove | 0 | `ANDROID_BASE_SMOKE failures=0` (127 PASS = 115 prior + 12 new, 0 SCRIPT ERROR/ERROR/WARNING) |
| android_base_smoke --tab-kit (regression) | same extended checks under Tab kit, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (134 PASS, reg17_android_tabkit.log) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (126 PASS, reg17_settings.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg17_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg17_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK/talk behaviour unchanged | 0 | `VILLAGE_VWORK_SMOKE failures=0` (198 PASS, reg17_village.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg17_ui_audio.log) |

Explicit failures (batch 17): none. The extended android smoke passed on its first run (`android17.log`, exit 0, 127 PASS), so there is no failed run to disclose and nothing was counted from a failure; the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING / leaked lines in every raw log).

Not proven by this batch (still غير مختبر): live guard records and any production wiring (spawn, nodes, live ENV.T/ENV.day wrap, live ST driving); camp/member node position and visibility; the guard-side `resetGuardsAfterDeath` resets; actual animation playback (selection only, batch 16); tree pushout (blocked) and prop meshes/tree grid; and any Galaxy A14 behaviour (غير مختبر على الجهاز). Checklist #2 remains مفقود ككل: slices 1-6 are migrated headless pure logic, but production wiring/spawn is still missing.

## Batch 18 (same branch/PR #66, eighteenth commit): VWORK #7 slice 1 - unified talkNear selection + VWORK.near guards

Scope: smallest tested sub-slice of the #7 remainder documented by the vwork talk audit - extract the v51 near search into a guarded helper mirroring source `near()`, add the `lineFor` vw-priority dispatcher in the production dialog-text path, and add a pure unified selection helper over the real Godot civilian/guard arrays. This is an equivalence fix plus pure selection: `_talk_near_v51` keeps its mountToggle-first entry (batch 7), pending-player checks, refusal checks (harmed/saw/rep), shared dialog open and KEY_F/TALK/Tab entry points unchanged, and `_talk_near_unified` is never called productively (grep-verified: only tests). Opening a regular-NPC dialog is NOT wired in this slice and is documented blocked below; no silent substitute was invented.

Source (`tab/v50g3@584c75e`): `lineFor :3862-3872` (vw priority `:3863`, regular branches `:3864-3872`), `closeDlg :3873`, unified `talkNear :3874-3884` (mountToggle `:3875`, regular NPCS scan bd=3.8 skipping dead/sleeping `:3876`, `VWORK.near` override `:3877`, refusal harmed/saw/REP<-40 `:3879`, DLG `:3880`, avatar icon `:3881`, lineFor text `:3882`, shop open when `b.shop` `:3883`); `?v50e=0` NOE gate `:4083`; np factory with `vw` backref `:4157`; `near() :4158` (NOE null; skip `!R.inst.visible` or `R.v.live !== R.L`); `line() :4159`; makeNPC dead/sleeping false defaults `:3544`; tick live-removal `R.v.live !== R.L` `:4242` and VISD distance visibility `:4243`. Sale-horse branch `part-002.txt:677` stays deferred from batch 11 (no sale-horse actors are spawned in Godot).

Godot counterparts verified before editing (file:line at HEAD `92efe87`, re-verified after the patch): no unified NPCS registry exists. `civilians` (`main.gd:3366`) records at `:5371` carry body/visual/anim/home/sleeping/night/route only (no name/job/mem/faction/shop/dead); `guards` (`main.gd:121`) records at `:3436` carry body/visual/anim/model/role/post/hp/dead only (no name/job/mem/faction/shop); `_update_civilians` sets `c.sleeping` and `c.visual.visible = not sleeping` at `:5395`. The v51 registry (`main.gd:5470` after this batch) holds the 7 talk actors with np records; dialog UI (`main.gd:386-388`, built `:1436-1438`) has name/job/text labels only, no avatar icon node. Shops are node-based (`_open_near_shop main.gd:1752`: stable fronts and MARKET nodes), with no per-NPC shop object. REP exists only as `village_talk_v51["rep"]`. tab_stage1 integration calls `_talk_near_v51` with visible in-tree actors, so the extracted scan preserves that behaviour exactly.

Implementation (`godot/scripts/main.gd`): `_v51_make_np :5446-5448` gains `"vw": true` (Godot bool marker instead of the source record backref). New `_talk_line_for_v51 :5458-5468` implements the lineFor priority: vw records route to `_v51_line`; the regular branch returns `""` as an explicit blocked marker (documented in the code comment), because regular records carry no name/job/village/weather/shop data. `_talk_near_v51` dialog text now calls it at `:5733` (behaviour identical today: every registry np is vw). New `@export var enable_village_talk_v51_near := true` at `:5627` is the Godot equivalent of the `?v50e=0`/NOE near gate only (default true preserves current behaviour; the other v50e parts, hem shader and tool rescale, are not ported). New `_v51_near :5629-5658` is the extracted scan: switch off or empty/pending registry returns `{}`, null/invalid/not-in-tree/not-visible bodies are skipped, a present-but-invisible visual is skipped, dead/sleeping np records are skipped (batch 7, check now at `:5652`), and the nearest actor strictly inside the shrinking bd wins. Documented adaptations: it returns the talk record (source returns the np; np stays at `record["np"]`), and `body.is_inside_tree()` is the closest proven check for the source live-chunk predicate, which has no Godot equivalent because v51 actors are built eagerly with no live village identity. New pure `_talk_near_unified :5661-5696` mirrors the source selection order over caller-passed actual arrays: regular scan first (bd starts at `VILLAGE_TALK_V51_NEAR_RADIUS` 3.8, `main.gd:5422`, shrinking strictly; only real fields are read - body position/visibility, guard `dead`, civilian `sleeping`, missing fields default false per makeNPC `:3544`), then `_v51_near` may override only when strictly nearer; returns `{kind, record, distance, source}` or `{}`. `_talk_near_v51 :5698` keeps its previous flow and now delegates its scan to `_v51_near` at `:5707`. Citations recomputed at this HEAD: builders before the talk section are unchanged (`main.gd:4536,4580,4684,4811,4905,5059`; merges `:4446,4631`; library fixes `:4456-4463,4641-4647`); the talk builder shifted `5458 -> 5470` by the +12 dispatcher insertion; `_mount_toggle_for_talk_v51` is now `:5611`; `_build_combat_encounter` remains `:3049` (all batch-18 insertions are after it).

EXCLUDED / blocked from this slice (documented in code comments and here, no silent substitutes): regular dialog-open production wiring (no unified registry; civilians/guards carry no name/job/mem/shop and the dialog has no avatar element, so a regular winner is returned as data only); avatar icon (source `dAv :3881`; Godot dialog labels only, `main.gd:386-388`); shop-open-on-talk (source `openShopDlg :3883`; Godot `_open_near_shop :1752` is node-based); the regular `lineFor` branch (`part-001.txt:3864-3872`, blocked `""` marker above); the live-chunk guard beyond the in-tree check and the VISD distance-hide driver (`part-001.txt:4158,4242-4243`; Godot v51 bodies are never distance-hidden today); sale-horse branch (`part-002.txt:677`, batch 11); harmed/saw mutation sources (fields exist on v51 np records and the refusal checks are proven since batch 6, but no Godot system mutates them); lazy/distance build, kiosk-wait and kiosk-following `W_PickTree`, `?vwork=0` equivalent, and dispose/streaming lifecycle tied to #12. Documented deviations unchanged: help toast plus `_save_progress` (`main.gd:5773-5778`), centre terrain sample, a new ground-tool instance per talkStart, and KEY_F/TALK entry instead of the source KeyE.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/vwork_smoke18.log, reg18_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| village_vwork_smoke (extended, batch 18) | np factory vw flag; lineFor vw priority returns first W_Carry SAY line and advances li, non-vw returns blocked empty marker without advancing li; _v51_near radius 3.8/0.5, near switch default-on and switch-off (direct and production talkNear stays closed), invisible visual/body and dead and out-of-tree guards; production talkNear opens next visible K_Idle when W_Chop visual is invisible; unified selection over the real civilian/guard arrays (civilian at 2m loses to VWORK at 1m, civilian/guard at 0.5m win with source/record/distance, dead guard and sleeping civilian and invisible civilian visual skipped to VWORK, near-switch-off makes the civilian win, far position empty, empty regular array returns VWORK, all test mutations restored) | 0 | `VILLAGE_VWORK_SMOKE failures=0` (227 PASS = 198 prior + 29 new, 0 SCRIPT ERROR/ERROR/WARNING) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (126 PASS, reg18_settings.log) |
| android_base_smoke default (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (127 PASS, reg18_android_default.log) |
| android_base_smoke --tab-kit (regression) | same checks under Tab kit, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (134 PASS, reg18_android_tabkit.log) |
| stage2_smoke (regression) | Stage-2 behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (32 PASS, reg18_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere and the production talkNear path unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg18_tab_stage1.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg18_ui_audio.log) |

Explicit failures (batch 18): none in counted runs. The extended village smoke passed on its first run after the patch (`vwork_smoke18.log`, exit 0, 227 PASS), and the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING / leaked lines in every raw log). A truncated one-shot patch script drafted in the workspace root before the stepwise patches was discarded and deleted; it never touched the repo and is not a test failure.

Not proven by this batch (still غير مختبر): regular-NPC dialog opening, avatar icon, shop-open-on-talk and the regular lineFor branch (blocked above, selection only); live-chunk guard and VISD distance hiding; lazy build, kiosk-wait/following, `?vwork=0`, dispose/streaming (#12); sale-horse actors; harmed/saw mutation sources; any visual/dialog quality or KEY_F/TALK/mount interaction on a real device; and any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز). Checklist #7 remains جزئي.

## Batch 19 (same branch/PR #66, nineteenth commit): VWORK #7 remainder re-verified blocked + renderer #11 slice 2 (fx rain density, default OFF)

Scope: re-checked every remaining #7 item from the batch-18 checklist section and the vwork talk audit against the actual Godot code at HEAD `efc5e91` (citations below recomputed after this batch's patch). No remaining #7 item has a proven Godot equivalent with the evidence available on this branch, so none was implemented and no silent substitute was invented; the documented blocked list stands unchanged. In the same batch the next sequential item was taken: #11 slice 2, the preset `fx` rain-density application behind the existing batch-9 default-OFF switch (`renderer_preset_apply_enabled`, never auto-called on load).

#7 item-by-item recheck at `efc5e91` (all still blocked, evidence updated): regular dialog-open production wiring (no unified registry; `civilians` decl `main.gd:3369`, records `:5374` carry body/visual/anim/home/sleeping/night/route only; `guards` decl `:121`, records `:3439` carry body/visual/anim/model/role/post/hp/dead only; neither carries name/job/mem/shop; dialog labels `main.gd:386-388` built `:1436-1438` have no avatar node; `_talk_near_unified :5664-5699` remains grep-verified test-only with no production caller); avatar icon (source `part-001.txt:3881`; labels only above); shop-open-on-talk (source `:3883`; Godot `_open_near_shop main.gd:1755` is node-based over stable fronts/MARKET nodes); regular `lineFor` branch (source `:3864-3872`; blocked `""` marker in `_talk_line_for_v51 main.gd:5461-5471`); live-chunk/VISD guard beyond `body.is_inside_tree()` in `_v51_near main.gd:5632-5661` (source `:4158,4242-4243`; v51 actors are built eagerly, no live village identity); harmed/saw mutation sources (fields set only by the factory `main.gd:5451` and read by the refusal at `:5718`; no Godot system mutates them); lazy/distance build, kiosk-wait, `?vwork=0` equivalent and dispose/streaming tied to #12 (the only talk gate is `enable_village_talk_v51_near main.gd:5630`, the NOE near gate from batch 18; the W_PickTree actor at `main.gd:5478` is an eager v52 build, not kiosk-following); sale-horse branch (`part-002.txt:677`, deferred in batch 11, Godot spawns no sale-horse actors, `stage2/horse_ride.gd:125-130`). Documented deviations unchanged: help toast plus `_save_progress` (`main.gd:5775-5781`), centre terrain sample, a new ground-tool instance per talkStart.

#11 slice 2 source (`tab/v50g3@584c75e`): `applySettings part-001.txt:4393` sets `U.uWaves.value=S.wq` and `rainGeo.setDrawRange(0, Math.floor(RN*Math.min(1,S.fx))*2)`; `RN=2400` at `part-000.txt:1926` (rain LineSegments, 2 vertices per drop, which is the `*2`). Godot counterpart: `WeatherTab` rain MultiMesh with `RAIN_COUNT=1200` instances (`weather_tab.gd:15`), one instance per drop, so the source `*2` has no counterpart factor and the preserved quantity is the ratio `min(1,S.fx)`: visible count = `floor(1200 * clamp(fx,0,1))`. The different absolute total (1200 vs 2400 drops) is the existing Godot rain system size, not changed by this slice.

Implementation: `weather_tab.gd:33-34` stores `_fx_scale/_fx_set`; new `set_fx_scale(fx) :57-61` clamps to 0..1 and sets `multimesh.visible_instance_count` when built; `_build_rain :111` applies a stored value at `:121` so a call before `_ready()` takes effect; untouched until first called (engine default -1 = all instances, probed headless before the patch: default -1, 360/0/1200 all read back exactly). `main.gd:1609` calls `weather_tab.set_fx_scale(preset_fx)` inside `_apply_preset_to_render_nodes :1598-1609` only when `weather_tab != null`, behind the unchanged default-OFF `renderer_preset_apply_enabled :288`; comments at `main.gd:257-260` and `:1582-1586` updated so fx is no longer listed as unapplied (veg/wq/pop still are). No production caller enables the switch or calls the apply function on load (batch-9 property preserved).

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/stage2_19.log, settings19.log, reg19_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| stage2_smoke (extended, batch 19) | fx mapping on the real WeatherTab: default visible count -1 (all) before any call; 0.3 -> 360; 1.0 -> 1200; 1.5 clamps to 1200; 0.0 -> 0; restored to 1.0 | 0 | `STAGE2_SMOKE failures=0` (37 PASS = 32 prior + 5 new, 0 SCRIPT ERROR/ERROR/WARNING/leaked) |
| settings_persistence_smoke (extended, batch 19) | gated wiring: a real WeatherTab assigned as `game.weather_tab` with count preset to all 1200 is untouched by `_apply_preset_to_render_nodes` while the switch is OFF at preset fx 0.3, and becomes 360 when ON; switch/preset_fx/weather_tab restored after | 0 | `SETTINGS_SMOKE failures=0` (128 PASS = 126 prior + 2 new, 0 errors) |
| android_base_smoke default (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (127 PASS, reg19_android_default.log) |
| android_base_smoke --tab-kit (regression) | same checks under Tab kit, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (134 PASS, reg19_android_tabkit.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg19_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK #7 behaviour unchanged by this batch | 0 | `VILLAGE_VWORK_SMOKE failures=0` (227 PASS, reg19_vwork.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg19_ui_audio.log) |

Explicit failures (batch 19): none in counted runs; both extended smokes passed on their first run after the patch and the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING / leaked lines in every raw log). A pre-patch headless probe of MultiMesh `visible_instance_count` defaults (outside the repo, ~/mig_logs/probe_mm.log) read back -1/360/0/1200 as documented and is not counted as a test.

Not proven by this batch (still غير مختبر): every blocked #7 item above; #11 remainder (shadow-resolution mapping, veg application, wq water waves with no Godot counterpart found, pop with no single counterpart, camera.far/chunk-radius following view — note the source camera far is the constant 4000 at `part-000.txt:966`, so no view-following far port is justified by the source; chunk radius instead follows `S.view` at `part-001.txt:195,273-274`), device signals and any automatic on-load enable, production tier wiring; visual rain density on any real screen; any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز). Checklist #7 remains جزئي and #11 remains جزئي.

## Batch 20 (same branch/PR #66, twentieth commit): renderer #11 slice 3 (sun shadow-resolution mapping, default OFF)

Scope: next sequential #11 slice after HEAD `92c1f19` - the preset shadow-resolution application behind the existing batch-9 default-OFF switch (`renderer_preset_apply_enabled`, never auto-called on load). HEAD and current lines were re-verified before editing; no other checklist item was touched in code.

Source (`tab/v50g3@584c75e`): `applySettings part-001.txt:4391-4392` sets `sun.castShadow = S.shadow>0` and, under the same `S.shadow > 0` guard, `sun.shadow.mapSize.set(S.shadow, S.shadow); sun.shadow.map?.dispose(); sun.shadow.map = null;`. Preset values are `part-000.txt:173-178` (vlow/low 0, medium 1024, high 2048, ultra 4096). Godot counterpart investigation (headless probes outside the repo, ~/mig_logs/probe_shadow20.log and probe_shadow20b.log, not counted tests): `DirectionalLight3D` has NO per-light shadow-size property (only shadow_enabled/bias/normal_bias/reverse_cull/transmittance/opacity/blur/caster_mask, directional_shadow_mode, splits, blend_splits, fade_start, max_distance, pancake_size); `project.godot` sets no directional shadow size (grep: no hits); engine defaults read back size 4096, size.mobile 2048, 16_bits true. `RenderingServer.directional_shadow_atlas_set_size(size, is_16bits)` (both args required, no defaults) is accepted headless but does NOT update ProjectSettings, so both the RenderingServer call and the two ProjectSettings keys must be written.

Implementation: `main.gd:1619-1622` inside `_apply_preset_to_render_nodes :1608-1623`, behind the unchanged default-OFF `renderer_preset_apply_enabled :289`: if `preset_shadow > 0`, call `RenderingServer.directional_shadow_atlas_set_size(preset_shadow, true)` and set both `rendering/lights_and_shadows/directional_shadow/size` and `.../size.mobile` to `preset_shadow`. `true` preserves the engine-default 16-bit atlas format - only the size changes; a single source value is used for desktop and mobile (the `.mobile` key matters on Android). `preset_shadow == 0` leaves atlas/settings untouched, exactly as the source leaves `mapSize` unchanged under its guard. Documented adaptation (also in the code comment): the Godot atlas is global and shared across directional lights / PSSM splits, so the numeric size is the same quantity but effective per-split resolution is NOT identical to the source per-light `mapSize` + dispose; no visual or device claim is made. The batch-19 chunk-radius fallback was not needed because this proven counterpart exists.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/settings20.log, reg20_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| settings_persistence_smoke (extended, batch 20) | gated shadow mapping: with the switch OFF at preset shadow 1024 both directional-shadow size settings stay at their captured baselines; ON applies 1024 to both keys; preset shadow 0 leaves both at 1024; ON at 2048 applies 2048 to both; baselines, switch and preset_shadow restored after | 0 | `SETTINGS_SMOKE failures=0` (132 PASS = 128 prior + 4 new, 0 SCRIPT ERROR/ERROR/WARNING/leaked) |
| android_base_smoke default (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (127 PASS, reg20_android_default.log) |
| android_base_smoke --tab-kit (regression) | same checks under Tab kit, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (134 PASS, reg20_android_tabkit.log) |
| stage2_smoke (regression) | Stage 2/weather behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (37 PASS, reg20_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg20_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK #7 behaviour unchanged by this batch | 0 | `VILLAGE_VWORK_SMOKE failures=0` (227 PASS, reg20_village.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg20_ui_audio.log) |

Explicit failures (batch 20): none in counted runs; the extended settings smoke passed on its first run after the patch and the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING / leaked lines in every raw log). A pre-implementation headless probe first failed to parse (exit 1: `directional_shadow_atlas_set_size()` called with 1 of 2 required arguments, probe_shadow20.log v1) and was corrected to the two-argument form in probes v2/v3; those probes are design evidence outside the repo, not counted tests.

Not proven by this batch (still غير مختبر): #11 remainder (veg application tied to production chunk streaming, wq/pop with no proven counterparts, chunk-radius following view - source radius follows `S.view` at `part-001.txt:273-274` while Godot `source_chunk_stream_v84.gd:4` keeps a fixed `RADIUS := 3`, and the source camera far is the constant 4000 at `part-000.txt:966` so no view-following far port is justified by the source; device signals and any automatic on-load enable; production tier wiring, `_apply_quality_tier` still has no production caller after the batch-12 q_prev decision); every blocked #7 item from batch 19 (unchanged, citations recomputed below); visual shadow resolution on any real screen; any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز). Checklist #7 remains جزئي and #11 remains جزئي.

## Batch 21 (same branch/PR #66, twenty-first commit): renderer #11 slice 4 (chunk-stream radius following view, default OFF)

Scope: next sequential #11 slice after HEAD `e2c66cb` - the preset `view` value mapped onto the V84 chunk-stream tile radius behind the existing batch-9 default-OFF switch (`renderer_preset_apply_enabled`, never auto-called on load). HEAD and current lines were re-verified before editing; no other checklist item was touched in code.

Source (`tab/v50g3@584c75e`): `updateChunks part-001.txt:273-288` - `:274` `const R = S.view`, then the same circular candidate test the Godot streamer already uses (`d2 > R*R + R` skip, `:276`), world bounds -39..39 (`:278`), and the far-chunk unload guard `> R + 1` (`:286-287`); an earlier addChunk guard uses `> S.view + 1` at `:195`. Preset view values are `part-000.txt:173-178` (vlow 3, low 4, medium 6, high 9, ultra 13). The source camera far is the constant 4000 (`part-000.txt:966`), so this slice deliberately does NOT port any view-following camera far.

Godot before this batch: `source_chunk_stream_v84.gd:4` kept `const RADIUS := 3`, used for the prune guard, the dz/dx loops and the circle test inside `reschedule`; its only production caller creates it when the opt-in `enable_source_chunk_stream_v84` export is on (`main.gd:629,810-820`) and ticks it in `_physics_process` (`main.gd:3288`), so the default behaviour is radius 3 exactly.

Implementation: `source_chunk_stream_v84.gd:4` keeps `RADIUS := 3` as the documented default; new `radius_tiles := RADIUS` at `:17` and `set_radius_tiles(tiles) :21-23` (clamps to >= 0, returns the applied value); `reschedule` now uses `radius_tiles` at `:48` (prune > radius+1), `:51-52` (range loops) and `:54` (circle test `d2 > radius_tiles*radius_tiles + radius_tiles`) - identical formulas, variable instead of constant, so a streamer that is never called keeps radius-3 behaviour byte-for-byte. `main.gd:1634` inside `_apply_preset_to_render_nodes :1618-1634`, after the batch-19 fx line and behind the unchanged default-OFF `renderer_preset_apply_enabled :290`: when the stream node exists and has the method, `call("set_radius_tiles", preset_view)`. The new radius takes effect at the next `reschedule` (next centre-cell change), matching the source rebuilding its queue on each `updateChunks` call; when the streamer feature is off the node is null and the call is a no-op. Existing Godot LOD ring tiers in `reschedule` are unchanged by this slice, as is every camera property. Header/comment notes updated at `main.gd:259-262` and `:1596-1606`.

Tests (Godot 4.7.stable.official.5b4e0cb0f, headless, raw logs inspected, ~/mig_logs/chunk21.log, reg21_*.log):
| Test | Proves | Exit | Key log line |
|---|---|---|---|
| source_chunk_stream_smoke (extended, batch 21) | default `radius_tiles` stays 3; with the switch OFF at preset view 4 the radius stays 3; ON at view 4 sets radius 4; a reschedule at radius 4 queues the centre+4 edge cell and pump builds it live; ON at view 3 restores radius 3; switch restored OFF after | 0 | `SOURCE_CHUNK_STREAM_SMOKE failures=0` (15 PASS = 9 prior + 6 new, 0 SCRIPT ERROR/ERROR/WARNING/leaked) |
| settings_persistence_smoke (regression) | settings behaviour unchanged | 0 | `SETTINGS_SMOKE failures=0` (132 PASS, reg21_settings.log) |
| android_base_smoke default (regression) | main scene/load/save unchanged | 0 | `ANDROID_BASE_SMOKE failures=0` (127 PASS, reg21_android_default.log) |
| android_base_smoke --tab-kit (regression) | same checks under Tab kit, correct `-- --tab-kit` separator | 0 | `ANDROID_BASE_SMOKE failures=0` (134 PASS, reg21_android_tabkit.log) |
| stage2_smoke (regression) | Stage 2/weather behaviour unchanged | 0 | `STAGE2_SMOKE failures=0` (37 PASS, reg21_stage2.log) |
| tab_stage1_integration_smoke (regression) | Tab kit/atmosphere unchanged | 0 | `TAB_STAGE1_SMOKE failures=0` (53 PASS, reg21_tab_stage1.log) |
| village_vwork_smoke (regression) | VWORK #7 behaviour unchanged by this batch | 0 | `VILLAGE_VWORK_SMOKE failures=0` (227 PASS, reg21_village.log) |
| test_ui_audio_kit (regression) | audio manager behaviour unchanged | 0 | `=== ALL CHECKS PASSED ===` (reg21_ui_audio.log) |

Explicit failures (batch 21): none in counted runs; the extended chunk smoke passed on its first run after the patch and the full regression set was clean (0 SCRIPT ERROR / ERROR / WARNING / leaked lines in every raw log). A pre-patch baseline run of the unmodified chunk smoke (`chunk21_baseline.log`, 9 PASS, exit 0) was used only to confirm the starting point and is not counted as a batch test. One tooling-only note: the first patch-script attempt failed its exact-match assert on the smoke file's indentation before touching it; corrected to the file's single-space indent and reapplied - no test was run against that intermediate state.

Not proven by this batch (still غير مختبر): #11 remainder (veg application tied to production chunk streaming, wq/pop with no proven counterparts, device signals and any automatic on-load enable, production tier wiring - `_apply_quality_tier` still has no production caller after the batch-12 q_prev decision; radius changes only take effect at the next reschedule and were not observed on any real screen or travelling player); every blocked #7 item from batch 19 (unchanged, citations recomputed below); any Galaxy A14 behaviour (FPS/RAM/touch/heat غير مختبر على الجهاز). Checklist #7 remains جزئي and #11 remains جزئي.

## Checklist (remaining)

| # | Item | Status | Evidence |
|---|---|---|---|
| 1 | Player base + single bandit encounter | منقول ومختبر فعلاً (headless) | android_base_smoke failures=0 (127 PASS incl. batch 10 data-model + batch 13 placement/layout + batch 14 alert/modes + batch 15 hit/steal + batch 16 corpse/respawn/anim + batch 17 guard/calm/relocation checks); `godot/scripts/main.gd:3077` single test opponent (citation recomputed in batch 21, +11 insertion shift from batch 20; was :3066 in batch 20, :3052 in batch 19, :3049 in batch 17, :2960 in batch 16, :2904 in batch 15, :2819 in batch 14, :2697 in batch 13, :2542 in batch 12, stale :2253 before batch 10) |
| 2 | Bandit camps, multi-bandit groups, loot/steal | مفقود ككل؛ شريحة نموذج البيانات (batch 10) وشريحة الموضع/التخطيط/وصف الدعائم بدوال نقية خلف مفتاح مطفأ وبلا ربط إنتاجي (batch 13) وشريحة التنبيه/أنواع الحركة (batch 14) وشريحة الإصابة/السرقة/الهروب (batch 15) وشريحة الجثث/إعادة الظهور/حالات الأنيميشن (batch 16) وشريحة الحراس/التهدئة/الترحال اليومي (batch 17) منقولة ومختبرة فعلاً (headless) | tab `part-001.txt:4935-4937` BAN/CAMPS/BANDITS, `:5029-5046` banMake/camp record/member count, `:5039` spawnBandits, `:5062` steal; Godot `main.gd:89-112,241-244,2536-2544` data model + `main.gd:2570-2700` placement/layout/prop-descriptor helpers (batch 13) + `main.gd:2720-3047` alert/movement + hit/steal/flee + corpse/respawn/anim + guard/calm/relocation helpers (batches 14-17; never called productively; tree grid, EMB42 prop meshes and tree pushout documented-blocked), plus the single encounter at `main.gd:3077` (citation recomputed in batch 21). Still missing: production wiring/spawn (live guard records, ENV day-wrap, camp/member node position and visibility), with slices 1-6 ported as headless pure logic only |
| 3 | Stage 2: keepout, guard AI v2 (sight/alarm), wolf AI, horse ride, weather, civilian schedule | منقول ومختبر فعلاً (headless, OFF by default) | stage2_smoke failures=0 (37 PASS incl. toggle()->bool consumption checks batch 7, real-toggle checks batch 11, weather fx mapping batch 19); `godot/scripts/stage2/guard_ai_v2.gd:53-56,326` |
| 4 | Day/night + EXR sky (kill switches, default OFF) | منقول ومختبر فعلاً (headless) | tab_stage1 failures=0 |
| 5 | Arabic RTL Bag/Shop/Blacksmith/Stables/Dialog + HUD/minimap + audio kit | منقول ومختبر فعلاً (headless) | tab_stage1 + ui_audio kit pass |
| 6 | V84 chunk streaming / world detail (opt-in OFF) | منقول ومختبر فعلاً (headless) | source_chunk_stream_smoke failures=0 (15 PASS incl. batch 21 radius checks), world_detail/base_detail failures=0; A14 RAM غير مختبر |
| 7 | Full VWORK villager work system (Tel Al-Amal workers/walkers/talk) | جزئي: بناة v44/v52/v46/v47/v48/v50 وتسجيل v51 وnp/line منقولة ومختبرة فعلاً (headless، batch 5)؛ تدفق حوار الواجهة منقول ومختبر فعلاً (headless، batch 6)؛ حراس دخول talkNear (mountToggle قبل البحث + تخطي الميت/النائم) منقولة ومختبرة فعلاً (headless، batch 7)؛ شريحة batch 18: حراس near() المرئية/الحية ومفتاح NOE المكافئ + اختيار talkNear الموحد النقي على مصفوفات المدنيين/الحراس الحقيقية (بلا فتح حوار عادي) منقولة ومختبرة فعلاً (headless)؛ فتح حوار NPC العاديين والأفاتار وفتح المتجر عند الحديث والتحميل الكسول/انتظار الكشك ما زالت محجوبة/غير مختبرة | tab `part-001.txt:3862-3884,4022-4036,4083,4148-4159,4242-4243,4264`; Godot builders `main.gd:4564,4608,4712,4839,4933,5087,5498`, merges `:4474,4659` مع إصلاح نسخة المكتبة `:4484-4491,4669-4675` (citations grep-verified at batch 21 HEAD، +11 shift من تعليقات/سطر batch 21؛ بقية #7 أعيد التحقق منها بنداً بنداً في batch 19 وما زالت محجوبة بأدلة محدثة); `village_vwork_smoke failures=0` (227 PASS, batches 5-18). batch 7/18: `main.gd:5639` _mount_toggle_for_talk_v51 + مدخل _talk_near_v51 عند `:5726`، تخطي dead/sleeping داخل `_v51_near :5657-5686` عند `:5680`، مفتاح `enable_village_talk_v51_near :5655`، مرسِل lineFor `_talk_line_for_v51 :5486-5496` (الفرع العادي علامة محجوبة)، الاختيار الموحد النقي `_talk_near_unified :5689-5724` (اختبار فقط، بلا مستدعٍ إنتاجي)، و`stage2/horse_ride.gd:117` toggle()->bool. ga=0 من بوابة القرية المهاجرة والتحقق الكامل مقابل أرشيف Drive معلق (#12) |
| 8 | Save: gold/bag/equipment/mounts, city_time, Stage-2 sections | منقول ومختبر فعلاً (headless) | `main.gd` _load/_save_progress; tab equivalents `part-001.txt:5284-5286` (ow_gear_v32), `part-002.txt:1744` (ow_gold_v20), `:461-469` (ow_horse_v19) |
| 9 | Save: settings preset name / show_fps / steps_enabled | منقول ومختبر فعلاً (headless) — this batch | `main.gd:223-226,1415-1431`; settings_persistence_smoke failures=0 |
| 10 | Save: remaining ow_settings2 fields (auto, pr/view/shadow/veg/wq/fx/pop), ow_q_applied/ow_q_prev, ow_v41_clouds | منقول ومختبر فعلاً (headless, data-only) — batch 2 | `main.gd:227-233,240-250,1445-1466,1478-1488,1498-1540`; settings_persistence_smoke failures=0 (66 PASS). Tier helper is manual-only (never auto-called on load) and changes no rendering; v41_clouds is a stored pref only, no Godot clouds engine applied. ow_fx/ow_phys/ow_nav/ow_sfx/ow_combat still gate engines that are not ported |
| 11 | Renderer quality preset application + weak-device auto-detect | جزئي: قرار lowAuto وحفظ علامتيه منقولان ومختبران فعلاً (headless، batches 3-4)؛ الشريحة الأولى من تطبيق الرندر (pr/view/shadow خلف مفتاح مطفأ افتراضياً) منقولة ومختبرة فعلاً (headless، batch 9)؛ الشريحة الثانية (fx كثافة مطر على MultiMesh الطقس خلف نفس المفتاح) منقولة ومختبرة فعلاً (headless، batch 19)؛ الشريحة الثالثة (تعيين دقة ظلال الشمس على أطلس الظلال الاتجاهي العام خلف نفس المفتاح) منقولة ومختبرة فعلاً (headless، batch 20)؛ الشريحة الرابعة (نصف قطر تدفق الـchunks تابعاً للعرض خلف نفس المفتاح) منقولة ومختبرة فعلاً (headless، batch 21)؛ الربط التلقائي بالجهاز عند التحميل مفقود | tab `part-000.txt:171-199` PRESETS/lowAuto (regex `:190,197`), markers `ow_vlow_v50d3` (`:187`) and `ow_lowauto_v50d2` (`:192-193`), applySettings `part-001.txt:4388-4398` (`:4389` min(pr,DPR), `:4390` fog view*CH, `:4391` castShadow); Godot `main.gd:1690-1735` ports the weak-signal + decision logic (never auto-called on load, no device-signal wiring), markers persisted at `main.gd:311-312,1531-1534,1558-1559` (batch 4, citations recomputed in batch 21), batch 9 gated node application at `main.gd:1618-1634` (default OFF, never auto-called; pr applied directly, Godot engine clamps scaling readback at 2.0), batch 19 fx application at `main.gd:1633` calling `weather_tab.gd:57-61 set_fx_scale` (visible count floor(1200*clamp(fx,0,1)) on the RAIN_COUNT=1200 MultiMesh, stored value applied in `_build_rain` at `:121`; source ratio `min(1,S.fx)` at `part-001.txt:4393` with RN=2400 at `part-000.txt:1926`), batch 20 shadow-resolution application at `main.gd:1629-1632` (`preset_shadow>0` calls `RenderingServer.directional_shadow_atlas_set_size(preset_shadow, true)` and writes both directional-shadow size settings keys; source guard/mapSize at `part-001.txt:4392`; Godot has no per-light shadow size, so this is a documented global-atlas adaptation - numeric size matches, effective per-split resolution is not identical), and batch 21 chunk-radius application at `main.gd:1634` calling `source_chunk_stream_v84.gd:21-23 set_radius_tiles(preset_view)` (radius_tiles var at `:17` defaults to the unchanged `RADIUS := 3` at `:4`; reschedule prune/loops/circle use it at `:48,51-54`; source `R=S.view` at `part-001.txt:273-274` with the >R+1 unload guard at `:286-287` and `:195`; takes effect at the next reschedule; no camera-far change, source far constant 4000 at `part-000.txt:966`). Batch 2 persisted the preset values and ported the ow_q_* data logic. Still missing: veg/wq/pop application, device-signal wiring and any automatic on-load enable |
| 12 | Clean GLB archive (meshopt/quantization-free, 880 MB Drive zip) | جزئي: الملفات الأربعة المرجعية المفقودة نُسخت من شجرة جذر فرع Godot وحُوّلت نظيفة واستُوردت ومختبرة فعلاً (headless، batch 8)؛ تحقق أرشيف Drive (ga) ما زال مفقوداً | batch 8 section above; `godot/assets` now 159 GLBs. Audit correction stands: all 218 tab GLBs are byte-identical by OID at the Godot-branch root, so the blocker was copy/import/layout, not Drive bytes. The other 30 tab-only basenames are unreferenced by v50g3 code and were documented, not imported |
| 13 | Android APK on Galaxy A14 (install, FPS, RAM, touch, heat) | غير مختبر على الجهاز | No new APK built this batch; no A14 measurement exists. Headless != device |

## Delivery hygiene

- Generated `.uid` files from import plus `godot/assets/source_road_v84.webp.import` remain untracked and are excluded from every commit on this branch (verified in git status this batch: 1 webp.import + generated .uid files untracked, only intended files modified).
- PRs stay draft; no merge into any branch by the agent. Merge decision is Mustafa's.
- Next independent items (integrate sequentially one tested slice at a time, sole writer on this branch): VWORK #7 remainder was fully re-verified in batch 19 and every remaining item is documented-blocked with updated evidence (regular dialog-open production wiring, avatar icon, shop-on-talk, regular lineFor branch, live-chunk guard/VISD, harmed/saw mutation sources, lazy/distance build + ?vwork=0 equivalent, kiosk-wait/following W_PickTree, dispose/streaming tied to #12, sale-horse branch deferred in batch 11) — proceed only if a proven Godot counterpart appears; #11 remainder next (veg application tied to production chunk streaming, wq and pop with no proven counterparts, device signals + on-load auto-enable, production tier wiring now that q_prev presence semantics are decided in batch 12; fx rain density closed in batch 19 and shadow-resolution mapping closed in batch 20 as a gated global-atlas adaptation, chunk-stream radius following view closed in batch 21 behind the same switch with the default radius 3 preserved). Bandit camps #2 slices 1-6 are now ported as headless pure logic (batch 17 closed slice 6); what remains for #2 is production wiring/spawn (live guard records, ENV day-wrap, camp/member node position and visibility, production sampler/world-to-local conversion, EMB42 prop-mesh extraction) with tree pushout still blocked pending a tree-grid equivalent.
