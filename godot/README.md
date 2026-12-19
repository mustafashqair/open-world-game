# Open World — Godot

This is the consolidated working project for the migration from Three.js `tab/v50g3` (`584c75e66a69210ffee878d0824b0cfee90d726a`). Open `godot/project.godot` in Godot `4.7.stable.official.5b4e0cb0f` with the Compatibility renderer. The city, player and combat base come from V71. This is a partial migration, not gameplay parity or a device performance result.

The Git LFS payload must be downloaded (`git lfs pull`) before importing. This project does not use the local cache as source. On a clean checkout, from the repository root:

```sh
git lfs pull
godot --headless --path godot --import
godot --headless --path godot --script res://tests/android_base_smoke.gd
```

The smoke test exercises Godot collision and combat plus simulated touch input; it does not install on or measure an Android phone. Run the import to completion before launching a test against the same checkout: missing `.godot/imported` resources can cause GDScript preload errors before the scene starts.

The default scene uses the sampled city terrain. The optional V84 path streams 128 m ground tiles; adding the detail flag also enables source-derived mountains, road nets and rocky decor. Both flags are off by default. To validate both options separately after importing:

```sh
godot --headless --path godot --script res://tests/source_chunk_stream_smoke.gd
godot --headless --path godot --script res://tests/android_base_smoke.gd -- --world-detail
godot --headless --path godot --script res://tests/source_world_detail_smoke.gd
```

Stage 2 systems are validated by `tests/stage2_smoke.gd` (direct system checks) and `tests/stage2_main_scene_smoke.gd` (the same systems through the live `main.gd` entry points: horse keys/HUD buttons/trades, wolf and guard melee, guard routing, civilian schedule, weather). All Stage 2 switches remain off by default. See [Stage 2 main-scene smoke](evidence/stage2-main-scene-smoke.md).

The first two commands exercise the main scene. The last isolates terrain, road and decor streaming from the game assets. Require the expected `failures=0` marker as well as a zero exit code, and check the log for engine errors. See [V84 detail scope](evidence/source-world-detail-v84.md) for differences from the original game. `migration_inputs/` retains source input material outside the running project. This directory does not contain a web export.
