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

## Serial retry on Linux

The retry used the unchanged runtime and assets from `8020d4240ddd00114c16fd077aa102ce331bcc7b`, with the fail-fast smoke-test assertions in this follow-up. An early retry before imports were complete failed with missing `.godot/imported` resources and `Could not preload resource file`; the late variant uses the actual scene, without stubs or skipped assets. Serial import completed with exit 0. All 155 tracked GLB files had matching scene output paths, with no import error lines and 14 glTF warnings about using the first scene when a default was not declared. This checks the import products, not visual or animation parity.

The two smoke runs were serial, after import, with fresh per-run user-data directories on a Linux runner with a 1,945,149,440-byte memory cgroup limit and approximately 4 GiB of host swap (including a temporary 2 GiB swap file). Both ran the same `main.tscn` and completed with `ANDROID_BASE_SMOKE failures=0`, exit 0, and no new cgroup OOM kills. With both flags enabled the test hit a stream collider at the spawn and found the ground within 25 cm of the sampled city height. Both cases also exercised the house collider, combat, and synthetic touch controls.

| Mode | Peak sampled process RSS high-water (KiB) | Peak sampled process swap (KiB) | Peak sampled RSS + swap in one sample (KiB) | Elapsed (s) |
| --- | ---: | ---: | ---: | ---: |
| Default, stream and detail off | 1,856,760 | 1,510,304 | 3,281,328 | 28.53 |
| Stream and detail on | 1,852,036 | 1,542,888 | 3,265,108 | 41.16 |

Samples were taken from `/proc/<pid>/status` about every 80 ms. The two runs are not a performance benchmark and do not prove that enabling detailed streaming lowers memory. Extra runner swap is a test workaround, not an Android memory reduction. No new APK or Galaxy A14 install, physical touch, FPS, or graphics results were produced here.
