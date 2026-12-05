# Source terrain stream preview

`Main.enable_source_chunk_stream_v84` opts in; it defaults off so the first Android APK and the city baseline are unchanged. The test runs using Godot 4.7 Compatibility:

```sh
godot --headless --path godot --script res://tests/source_chunk_stream_smoke.gd
```

This adapts the recovered V84 128 m scheduler (radius 3, 32/16/8 cell resolutions, distance-prioritized queue, two builds per 250 ms update with eviction hysteresis). Terrain outside the sampled city comes from `source_world_adapter_v71.gd` and `source_world_height_v63.gd` with the original regions and seed 20260927. Sampling translates the city-local frame into source coordinates; a 32 m transition keeps the local city height function unchanged inside its sample rectangle. A common linear edge profile aligns adjacent LODs. Terrain mesh and static collider use the same triangles. The opt-in mesh resamples the city so it is not triangle-identical to the original 2 m mesh.

This integrates the source **base** height field, not the V84 mountain envelope, original road overlays, rock/cliff/forest decoration streams, all biome materials, water, or Floating Origin. Not an Android or FPS test. The first Android APK was built from the prior commit and contains none of this preview.
