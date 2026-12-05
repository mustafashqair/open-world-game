# Tab Stage 1 — Asset & Drive Audit (`tab/godot-integration-v1`)

- **Base branch / SHA:** `wabi/godot-main` @ `f187be4fc8919853dfb00a296b256862f0842485`
- **Source Three.js reference:** `tab/v50g3` @ `584c75e66a69210ffee878d0824b0cfee90d726a`
- **Previous Tab kit:** `tab/godot-ui-and-assets-kit` @ `dc78b8fc676d27a8cfa94153825e4893906831c0`
- **Godot binary used for verification:** `4.7.stable.official.5b4e0cb0f` (Linux headless, project renderer `gl_compatibility`)

## 1. Google Drive Package Verification & Transfer Status

| Archive | Drive File ID | Verified Drive Metadata | Transfer Status | Notes / Exact Error |
|---|---|---|---|---|
| `godot-audio-fonts-exr-pack.zip` | `1z5Sy2RkNItCzdg-x85ew04pW1JTDISdz` | `10,261,928` B · MD5 `08ea860b319c230b4d0d5baf7f63f9cd` | **Downloaded & MD5-verified** | Verified all 5 Bruneton `.exr` atmosphere files in Godot 4.7 (0 errors). Committed the 2 active 2D LUTs (`transmittance.exr` 28 KB + `irradiance.exr` 2.2 KB) into `godot/assets/sky/`; intentionally omitted the 3 large 4D-packed volumetric scattering EXRs (9.6 MiB on disk / ~24 MiB RGBA16F VRAM) from Git & Android APK to protect Galaxy A14 RAM/APK budget (they remain in Drive `godot-audio-fonts-exr-pack.zip` and `tab/v50g3`). All 22 SFX MP3s + 4 Arabic TTFs were already byte-identical in `godot/godot_ui_audio_kit/`. |
| `godot-clean-glbs-no-meshopt.zip` | `1Sklih37ai79xUHgckmr-7xQXw3FRZhr3` | `880,353,089` B · MD5 `4fd970abdef97eda0d43a3e759f5e543` | **Blocked by Drive proxy limit (NOT downloaded / NOT merged)** | 1) `GOOGLESUPER_DOWNLOAD_FILE` failed with `{"ok":false,"error":"invalid workspace response"}` on the 880 MB archive. 2) `workspace.request` (`GET ...?alt=media`, `Range: bytes=0-63`) returned HTTP `206` with empty JSON `body: {}` because the workspace HTTP proxy does not pass raw binary bodies. Therefore this archive is explicitly recorded as **not transferred and not merged**. |

## 2. Full glTF2 Binary Audit of Existing `godot/assets/` on `wabi/godot-main`

Every `.glb` currently tracked on `wabi/godot-main` (`f187be4fc8919853dfb00a296b256862f0842485`) was parsed directly (GLB header + JSON chunk + Git LFS pull check):

- **Total `.glb` files on `wabi/godot-main`:** `155` files (`608,773,636` bytes / `580.57 MiB`)
- **Git LFS pointers unpulled:** `0` (`godot/assets/palace/palace-garden-v15.glb` pulled cleanly via `git-lfs/3.3.0`)
- **Invalid GLB headers:** `0`
- **Files with `EXT_meshopt_compression`:** **`0 / 155`**
- **Files with `KHR_mesh_quantization`:** **`0 / 155`**
- **Files with `KHR_draco_mesh_compression`:** **`0 / 155`**
- **Unique `res://...glb` references across all `.gd`/`.tscn`/`.tres`/`.cfg` files:** `155` (**`0` missing references**)
- **Cross-check against `tab/godot-ui-and-assets-kit` manifest (`373` source GLBs):**
  - `153 / 155` match by basename (`54` byte-identical SHA-256 to Tab's decompressed outputs; `99` clean prior decompressions by Wabi with **`0` skin count mismatches and `0` animation clip count mismatches**).
  - `2 / 155` are Wabi's named NPC copies (`assets/original-npc-female-lite.glb`, `assets/original-npc-male-lite.glb`), both clean and valid.
  - `168` GLBs from `tab/v50g3` are not currently imported in `wabi/godot-main` (`51` `emb-unpacked`, `42` `village`, `14` `animals36`, `14` `shops`, `12` `trees33`, `10` `animals`, `8` `npcs`, `4` `horses37`, `4` `houses`, `3` `vlow4`, `2` `palace3d`, `2` `wagon`, `1` `bandit`, `1` `royal-guard`). None of those 168 are referenced by existing Godot scripts; importing unreferenced assets blindly would bloat Git and Android APK/RAM footprint on Galaxy A14.
- **Conclusion:** Zero existing GLBs on `wabi/godot-main` were overwritten or deleted. No unverified replacement was performed.

## 3. Integrated Bruneton Atmosphere `.exr` Assets (`godot/assets/sky/`)

Extracted from MD5-verified `godot-audio-fonts-exr-pack.zip` and imported with Godot `4.7.stable.official.5b4e0cb0f` (`0` errors, `0` warnings; `CompressedTexture2D`, `FORMAT_RGBAH`, uncompressed):

| File | Dimensions | Bytes | SHA-256 | Runtime Role (`gl_compatibility` / Galaxy A14) |
|---|---|---|---|---|
| `res://assets/sky/higher_order_scattering.exr` | `256×4096` | `3,583,044` | `ba8a7e76db3f3f2f…` | Verified in Godot 4.7 probe (`0` errors); **intentionally omitted from repo/APK** on mobile (`~8 MiB` RGBA16F VRAM). |
| `res://assets/sky/irradiance.exr` | `64×16` | `2,253` | `ca1cbc65648055b4…` | **Active at runtime** (~8 KB) when `enable_tab_sky_exr=true`; drives physical daytime/twilight sky irradiance. |
| `res://assets/sky/scattering.exr` | `256×4096` | `4,094,331` | `6e6331c196f3d6c5…` | Verified in Godot 4.7 probe (`0` errors); **intentionally omitted from repo/APK** on mobile (`~8 MiB` RGBA16F VRAM + 4D volume shader cost). |
| `res://assets/sky/single_mie_scattering.exr` | `256×4096` | `1,949,394` | `ece93d6c6aca2ed6…` | Verified in Godot 4.7 probe (`0` errors); **intentionally omitted from repo/APK** on mobile (`~8 MiB` RGBA16F VRAM). |
| `res://assets/sky/transmittance.exr` | `256×64` | `27,977` | `aef6aba1a70ac159…` | **Active at runtime** (~32 KB) when `enable_tab_sky_exr=true`; drives physical sun color & atmospheric attenuation. |

**Total `.exr` size on disk:** `9,656,999` bytes (`9.21 MiB`).
**Active runtime LUT memory when `enable_tab_sky_exr=true`:** `~40 KiB` (`transmittance.exr` + `irradiance.exr` only).

## 4. Godot 4.7 Import Log Summary

- **Baseline `wabi/godot-main` `--import`:** exit code `0`, `0` errors, `14` benign glTF2 warnings (`The load-time scene is not defined in the glTF2 file. Picking the first scene.`).
- **Stage 1 re-import (`tab/godot-integration-v1` with 5 EXRs + new scripts):** exit code `0`, **`0` errors, `0` warnings**.
