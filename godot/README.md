# Open World — Godot

This is the consolidated working project for the migration from Three.js `tab/v50g3` (`584c75e66a69210ffee878d0824b0cfee90d726a`). Open `godot/project.godot` in Godot `4.7.stable.official.5b4e0cb0f` with the Compatibility renderer. The city, player and combat base come from V71. This is a partial migration, not gameplay parity or a device performance result.

The Git LFS payload must be downloaded (`git lfs pull`) before importing. This project does not use the local cache as source. On a clean checkout, from the repository root:

```sh
git lfs pull
godot --headless --path godot --import
godot --headless --path godot --script res://tests/android_base_smoke.gd
```

The smoke test exercises Godot collision and combat plus simulated touch input; it does not install on or measure an Android phone. `migration_inputs/` contains the retained V84 128 m chunk inputs only, ignored by Godot. The `source_world_*` query is still disabled by default; integration of the chunk streamer and actual terrain is deferred until after the first Android build. This directory does not contain a web export.
