# Tab Stage 1 — Godot 4.7 Integration Report (`tab/godot-integration-v1`)

- **Target PR:** Draft PR `tab/godot-integration-v1` → `wabi/godot-main` (no direct edits or merges to `main`, `tab/v50g3`, or `wabi/godot-main`)
- **Base commit verified:** `wabi/godot-main` @ `f187be4fc8919853dfb00a296b256862f0842485`
- **Three.js source reference:** `tab/v50g3` @ `584c75e66a69210ffee878d0824b0cfee90d726a`
- **Godot engine:** `4.7.stable.official.5b4e0cb0f` (Linux headless, `gl_compatibility`, zero Web/Chromium exports)

## 1. Files Added & Modified

### Added
- `godot/godot_ui_audio_kit/ui/arabic_panels.gd` (`ArabicPanelsTab`) — Full Arabic RTL styling and dynamic rendering for Bag, General/Pharmacy/Food Shops, Blacksmith (37 items), Horse Stables (3 mounts), and Village Dialog panels wired to real `main.gd` state.
- `godot/scripts/world_atmosphere_tab.gd` (`WorldAtmosphereTab`) — Opt-in 15-minute `v50g3` day/night cycle (`24/900` hrs/sec), `v50g3` sky/sun/fog palette + `REGTINT` biome tinting + Bruneton `transmittance.exr`/`irradiance.exr` LUT sampling + real Arabic zone/clock resolution, with lossless `restore_defaults()`.
- `godot/assets/sky/{transmittance,irradiance}.exr` (+ `.exr.import`) — The 2 active 2D Bruneton atmosphere EXR LUTs (`30.2 KB` total) extracted from MD5-verified `godot-audio-fonts-exr-pack.zip`. (All 5 EXRs were verified in Godot 4.7 with 0 errors; the 3 large 256×4096 volumetric scattering EXRs = 9.18 MiB disk / ~24 MiB RGBA16F VRAM are intentionally kept out of Git/APK for Galaxy A14.)
- `godot/tests/tab_stage1_integration_smoke.gd` — Comprehensive Godot 4.7 headless integration test covering EXR loading, RTL Bag/Shop/Blacksmith/Stables/Dialog, toasts, surface footstep selection, dawn/noon/dusk/midnight LUT response, and lossless toggle-off restore (with automatic `SAVE_PATH` backup/restore).
- `godot/evidence/tab-stage1-assets-audit.md` — Asset & Google Drive transfer audit.
- `godot/evidence/tab-stage1-report.md` — This report.

### Modified
- `godot/scripts/main.gd` — Guarded opt-in hooks:
  - Stores `world_env_node` & `sun_light_node` references in `_build_world()` (default scene untouched).
  - Adds `@export var enable_tab_day_cycle := false` and `@export var enable_tab_sky_exr := false` + `set_tab_atmosphere_enabled(day_cycle_on, sky_exr_on)`.
  - Wires `ArabicPanelsTab` into `_mount_tab_kit()`, `_render_bag()`, `_render_shop()`, and `dialog_panel` ONLY when `enable_tab_kit == true` (legacy English UI stays 100% untouched when `enable_tab_kit == false`).
  - Adds Arabic toast forwarding (`_notify_tab_toast`) for shop proximity, buy/sell/use/equip/mount trades, village dialog/help, and gate guard notices when `tab_hud` is mounted.
  - Expands audio hooks with verified existing MP3s: `horse_snort` on horse purchase (`_trade_mount`), `sword_hit` on guard melee hit (`_resolve_player_melee`), and `sand` footsteps (`sand-1..4.mp3`) when `enable_source_world_query_v71` detects desert biome (`region_weights[2] >= 0.45`). (`horse_hoof` remains preloaded in `OpenWorldAudioManager` and unwired until riding is ported — no fabricated riding events.)
- `godot/export_presets.cfg` — Added `*.bin` to `include_filter` so `godot/assets/nature_rocks.bin` is packed in Android exports whenever V84 world detail is opted in. Default `Android Tab Preview` flags stay conservative (`custom_features="tab_kit"`, day cycle/EXR/chunk stream all OFF by default).

## 2. Subsystem Status Matrix

| Subsystem | Status | Grounding & Details |
|---|---|---|
| Clean GLBs (`godot-clean-glbs-no-meshopt.zip`) | **Audited (Drive 880 MB transfer blocked; existing 155 GLBs verified clean)** | All 155 existing GLBs in `wabi/godot-main` have `0` Meshopt/quantization & `0` missing refs. Drive proxy rejected the 880 MB ZIP (`invalid workspace response`); documented in `tab-stage1-assets-audit.md`. |
| Arabic RTL HUD + Touch Joystick + Minimap | **Integrated & Headless-Tested** | Preserved Wabi's integration (`enable_tab_kit`) with zero regressions; minimap translates local coords to `v50g3` source space. |
| Arabic RTL Bag / Shop / Blacksmith / Stables / Dialog | **Implemented & Headless-Tested (Stage 1)** | Uses exact `v50g3` Arabic item/shop names, real `bag`/`EQUIPMENT`/`MOUNTS`/`village_talk_v51` data, responsive Android anchors, and Arabic toasts. Legacy mode intact when `enable_tab_kit=false`. |
| Audio (`OpenWorldAudioManager`, 7 events / 22 MP3s) | **Expanded & Headless-Tested (Stage 1)** | Stone/grass/sand footsteps, sword swing, melee hit (bandit + guard), horse snort on horse purchase. Hoofbeats await Stage 2 riding system. |
| 5 Bruneton EXRs + 15-min Day/Night Cycle | **Implemented & Headless-Tested behind kill switches (Stage 1)** | Both `enable_tab_day_cycle` and `enable_tab_sky_exr` default `false`. Uses `transmittance.exr` + `irradiance.exr` (~40 KB) + `ProceduralSkyMaterial` (`gl_compatibility`-safe). 3× `256×4096` volumetric LUTs verified in Godot 4.7 probe (0 errors) and intentionally excluded from Git/APK (~9.18 MiB APK & ~24 MiB VRAM saved on Galaxy A14). |
| Chunk Streaming & V84 World Detail | **Existing opt-in (OFF by default)** | `android_base_smoke.gd -- --tab-kit --world-detail` passes headless; still needs Galaxy A14 RAM/FPS measurement. |

## 3. Verbatim Headless Verification Results (`4.7.stable.official.5b4e0cb0f`)

All commands ran inside `godot/` on Linux headless (`gl_compatibility`):

1. **Project import:**
   `godot --headless --path godot --import`
   - Exit code: `0` · Errors: `0` · Warnings: `0`
2. **UI/Audio kit standalone test:**
   `godot --headless --path godot --script res://godot_ui_audio_kit/tests/test_ui_audio_kit.gd`
   - Exit code: `0` · `=== ALL CHECKS PASSED ===` · Errors: `0`
3. **Stage 1 integration smoke test:**
   `godot --headless --path godot --script res://tests/tab_stage1_integration_smoke.gd`
   - Exit code: `0` · `TAB_STAGE1_SMOKE failures=0` · Errors: `0`
   - Sampled EXR output:
     - `ATMO_DAWN  hour=5.75  clock=05:45 فجراً energy=0.28 trans=(0.1784, 0.0247, 0.0004, 1.0)`
     - `ATMO_NOON  hour=12.00 clock=12:00 ظهراً energy=1.48 trans=(0.9121, 0.8088, 0.667, 1.0) irr=(0.0448, 0.1112, 0.2425, 1.0)`
     - `ATMO_DUSK  hour=17.75 clock=17:45 مساءً energy=0.37 trans=(0.283, 0.0616, 0.003, 1.0)`
     - `ATMO_NIGHT hour=0.00  clock=00:00 ليلاً energy=0.28 irr=(0.0, 0.0, 0.0, 1.0)`
4. **Baseline Android smoke (legacy mode):**
   `godot --headless --path godot --script res://tests/android_base_smoke.gd`
   - Exit code: `0` · `ANDROID_BASE_SMOKE failures=0` · Errors: `0`
5. **Baseline Android smoke (`--tab-kit`):**
   `godot --headless --path godot --script res://tests/android_base_smoke.gd -- --tab-kit`
   - Exit code: `0` · `ANDROID_BASE_SMOKE failures=0` (note: one non-verbose run printed a 2-ObjectDB exit teardown notice from `AudioStreamPlayback` on immediate `quit(0)`; clean on `--verbose`)
6. **Baseline Android smoke (`--tab-kit --world-detail`):**
   `godot --headless --path godot --script res://tests/android_base_smoke.gd -- --tab-kit --world-detail`
   - Exit code: `0` · `ANDROID_BASE_SMOKE failures=0` · Errors: `0`

## 4. What Is NOT Tested Yet (Requires Real Galaxy A14 Android APK)

Headless Linux tests do **NOT** prove:
- Real Android APK export, signing, installation, or cold-start time on Samsung Galaxy A14.
- Real Mali-G52 GPU FPS, frame pacing, or RAM/VRAM ceiling on Galaxy A14 (4 GB RAM — especially with `ProceduralSkyMaterial`, `WorldEnvironment` fog, and V84 detail).
- Real OS multi-touch ergonomics (virtual joystick + camera drag + RTL panel scroll/tap targets).
- Real Arabic glyph shaping/bi-di rendering on Android `TextServer` and real audio audibility/latency.

## 5. Prioritized Stage 2 Roadmap (Next Incremental PRs)

1. **Galaxy A14 APK Build & RAM Budget Measurement (Top Priority):** Build & install `Android Tab Preview` APK on Galaxy A14 to establish real RSS/VRAM/FPS baseline before enabling heavier systems.
2. **Horse Mounting, Riding & Whistle (`v50g3` `MOUNTS` + A* call):** Mount/dismount owned horses, riding speeds/stamina, and wire preloaded `horse_hoof` (`hoof-1..4.mp3`) + `btn_horse`.
3. **Full Villager Work System (`VWORK`) & Village Tel Al-Amal:** Port full villager work schedules/routes beyond the 2 prototype city civilians & 7 dialogue actors.
4. **Palace Stealth, Guard Detection & Alarm (`NPCK`):** Port `SPOT_T=1.4s` sight cone, stealth state, royal guard alert/pursuit, and palace interior keep-out rules.
5. **Wildlife Hunting & Bandit Camps (`WolfHunt`):** Port wolf pack hunting AI, multi-bandit camps, and loot drops.
6. **Dynamic Weather System (`WTYPES`):** Port the 5 `v50g3` weather states (`clear`, `cloudy`, `fog`, `rain`, `storm`), rain streaks/flash, and feed real `rain` intensity into `WorldAtmosphereTab` and `gate_guard_rain_v2`.
7. **Full Save Persistence:** Expand `ConfigFile` schema to cover all 19 `v50g3` `localStorage`-equivalent keys (player position, `city_time`/`tab_day_number`, village reputation, NPC help timers, weather/settings).
