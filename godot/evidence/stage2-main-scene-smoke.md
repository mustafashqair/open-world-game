# Stage 2 — main-scene integration smoke

Base: `wabi/godot-main` @ `5fec7c7f2d84cacba362a45b899100adca1feb4b`. Branch: `wabi/stage2-main-scene-smoke`.
Engine: Godot `4.7.stable.official.5b4e0cb0f`, Compatibility renderer, Linux headless. Test-only change: no production code modified, and every `enable_*` switch remains off by default (asserted by the test).

## Why

`tests/stage2_smoke.gd` (26 PASS) calls the Stage 2 systems directly. The `main.gd` entry points that only run inside the live scene were unproven. The new `tests/stage2_main_scene_smoke.gd` (27 PASS) covers them through the real paths:

- Defaults off and nothing mounted on a default instance after live `_physics_process` frames; all five systems mount when enabled (`_mount_stage2`, `main.gd:1284`).
- `KEY_R` / `KEY_G` via `main._input` (`main.gd:2508`): mount completion, dismount restoring player collision layer and zeroing rider tilt (`horse_ride.gd` tick + `_restore_player`).
- Tab HUD `btn_interact` / `btn_horse` signal wiring installed by `_mount_stage2` (`main.gd:1294`).
- `_trade_mount` buy/sell links: `horse_ride.convert_kind` (`main.gd:1575`) registers the bought horse with a `CollisionShape3D`; `unregister` (`main.gd:1585`) drops the sold horse.
- `_resolve_player_melee` wolf branch (`main.gd:2362`) and guard branch calling `guard_ai_v2.on_guard_hit` (`main.gd:2375`).
- `_update_guards` routing into `tick_guard` search state (`main.gd:4470`).
- `_update_civilians` schedule branch (`main.gd:4549`): night sleep at home and wake restoring `day_target` to `day`.
- `_tick_stage2` (`main.gd:2486`) driving weather convergence and `_physics_process` `apply_frame` (`main.gd:2490`) dimming the sun under storm cloud.

Development note: the first run failed 2 checks because the test toggled dismount during the 2.3 s mount climb, which `horse_ride._dismount` intentionally ignores while `mount_t >= 0.0` (`horse_ride.gd:140`). The test sequence was corrected to wait for mount completion; no production behaviour was changed for this.

## Results (serial, this branch)

| Command | Result | Log SHA-256 | Bytes |
|---|---|---|---|
| `godot --headless --path godot --script res://tests/stage2_main_scene_smoke.gd` | 27 PASS, `failures=0`, exit 0 (identical on repeat run) | `0adfb4c1f1ad83701e4349b841d56269dc792b549e4b08fddfcf440bd54dae11` | 35414 |
| `godot --headless --path godot --script res://tests/stage2_smoke.gd` | 26 PASS, `failures=0`, exit 0 | `8d0fd049d39af04f2d8fad2612185b48e731f3e0765b3118e9ce97a73b67ce17` (matches the Stage 2 merge log) | 34770 |
| `godot --headless --path godot --script res://tests/tab_stage1_integration_smoke.gd` | 53 PASS, `failures=0`, exit 0 | `4e302396bb6c6e6af23694f793a587cc322a622de44957099a6d9b0059fb2817` (matches the Stage 2 merge log) | 19949 |
| `godot --headless --path godot --script res://tests/android_base_smoke.gd` | 16 PASS, `failures=0`, exit 0 | `84f56471d21933161498a22354fd02d6251171ff7f00bf78279f5195da00796c` | — |
| `godot --headless --path godot --script res://tests/android_base_smoke.gd -- --tab-kit` | 23 PASS, `failures=0`, exit 0 | `8b758ac64683d1e1479cf969b3cb919bca45d7d4361e003eeb2e86d72a05ee35` | — |
| `godot --headless --path godot --script res://tests/android_base_smoke.gd -- --world-detail` | 18 PASS, `failures=0`, exit 0 | `481c32f9dad49def33192ee43d7a7d554062bed040df665da8471ef31a987dc7` | 17731 |
| `godot --headless --path godot --script res://tests/source_chunk_stream_smoke.gd` | 9 PASS, `failures=0`, exit 0 | `3472b9e8d84892dd130b64d3165819a2be582efa2fe89c5e5919d5a164143418` | 17256 |
| `godot --headless --path godot --script res://tests/source_world_detail_smoke.gd` | `failures=0`, exit 0 | `65e7c856d2d86a8e424c6db4886a7c1d50bf2751792311acabc6690e70f987c5` | 908 |

No `ERROR` lines in any of these logs. Raw logs are retained with the task workspace, not committed.

## Still untested

Galaxy A14 FPS/RAM/touch, APK export from this head, rendered visual parity, audible audio, OS-level multitouch, and chunk/detail streaming on a device. This change proves headless main-scene wiring only.
