# V84 mountain, road, and rocky decor streaming

This opt-in detail layer requires both `enable_source_chunk_stream_v84` and `enable_source_world_detail_v84` on the main scene. Both default to false. When detail setup fails it leaves the basic stream in place. The sampled city height and its 32 m blend outside the sampled footprint remain the integration boundary; the existing city roads are not replaced.

`source_world_fields_v84.gd` is the recovered V84 deterministic source-field implementation (`SEED=20260927`). `data/source_world_roads_v68.raw.json` carries the v50g3 source commit `584c75e66a69210ffee878d0824b0cfee90d726a` and its extraction provenance. The V84 road shader and recovered V84 texture pair are included; the texture differs byte-for-byte from `city/road.webp` in Three.js. The original rocky cliff geometry payload is checked against the SHA-256 in `data/nature_rocks.json`. Rock scatter and cliff transforms use V84's source-derived placement; road vertices follow the actual LOD ground triangles. The generated rocky props are visual only in this slice. Chunk unload releases its ground and decor together.

Run with Godot `4.7.stable.official.5b4e0cb0f`:

```sh
godot --headless --path godot -s res://tests/source_world_detail_smoke.gd
godot --headless --path godot -s res://tests/android_base_smoke.gd
godot --headless --path godot -s res://tests/android_base_smoke.gd -- --world-detail
```

The isolated detail smoke test saw 19 input polylines, 16 mountain ranges, streamed ground collision at the mountain sample, 93 road vertices supported within 2.5 cm of the 12 cm road offset, 397 rock instances and 9 cliff meshes around the test road tile, and successful unloading. It is a headless geometry/physics test, not a rendered image or mobile benchmark. No new APK produced; future APK export must include `data/*.json` and `assets/nature_rocks.bin` if enabling this detail. Full source vegetation, decor physics, visual parity and Galaxy A14 performance remain untested or outside this slice.

The post-change full main-scene smoke test could not complete in this run. Fresh asset import, then the full scene probe using prior APK assets (ZIP and unpacked in separate attempts), exited 137 (`Killed`). The kernel confirmed `Memory cgroup out of memory: Killed process ... Godot_v4.7-stab` for the unpacked attempt. This is a runner limit, not a measured Android failure. The full-scene tests above are repro commands, not claimed passes.
