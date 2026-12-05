# Tab kit — Godot 4.7 integration

Input: `tab/godot-ui-and-assets-kit` at `dc78b8fc676d27a8cfa94153825e4893906831c0`. All tests below are Linux Godot headless (`4.7.stable.official.5b4e0cb0f`, project configured for `gl_compatibility`), not Android or a visual/audio playtest. Existing Godot layout is unchanged outside the opt-in integration.

## Boundaries

- `scripts/main.gd` wires the supplied HUD to player health, gold, joystick movement, sprint, jump, attack, inventory, shops, dialogue and minimap zoom. The minimap translates the local player by `terrain_sample.json`'s source-space city offset. Camera drag uses a separate touch index. No fake stamina/day data or unmapped generic interaction and whistle buttons are displayed. The older inventory/shop/dialogue panels are still used; this is not a complete RTL conversion.
- The supplied manager loads 22 MP3s. Bindings call it for walking, melee swings and hits on the bandit. The stone/grass selector is a simple city boundary, not source biome parity. There is no integration here for mounted movement, sounds of other actors or weather. The headless smoke checks resource loading, not audibility.
- `export_presets.cfg`: `Android Tab Preview` enables the kit via the `tab_kit` feature. Ordinary Godot launches still default to the legacy UI unless opt-in is selected. The stream and world detail remain off by default; no Three.js or web build was involved. The preview package ID is distinct so it does not replace the initial APK or transfer its saves.
- ZIP `godot-audio-fonts-exr-pack.zip`: local MD5 `08ea860b319c230b4d0d5baf7f63f9cd`, ZIP integrity check passed. All 22 MP3s used by the kit and 4 TTFs matched the Git versions byte-for-byte. Five EXRs loaded as textures in a separate import probe, but no atmosphere renderer uses them yet; EXRs and the extra original `steps.mp3` are not part of this applied integration. The larger GLB ZIP was preserved in Drive; its 880,353,089-byte browser download could not be transferred to the workspace (browser transfer limit 20 MiB, Drive limit 10 MiB), so its contents/hashes were not inspected and no GLB was replaced. No Meshopt conversion was performed.

## Godot 4.7 compatibility and checks

- `godot_ui_audio_kit/tests/test_ui_audio_kit.gd:23` initially failed with `Cannot infer the type of "fpath" variable because the value doesn't have a set type.` Explicit string typing and deferring the test until the root is ready fixed the harness.
- `godot_ui_audio_kit/ui/virtual_joystick.gd:1` initially failed with `Class "VirtualJoystick" hides a native class.` The kit-local class and HUD type annotation now use `TabVirtualJoystick`; no joystick algorithm was changed. The standalone smoke passes.
- Full-scene tests use `tests/android_base_smoke.gd` with no flags, `-- --tab-kit`, and `-- --tab-kit --world-detail`. The kit test drives synthesized input callbacks and signals, and checks health, basic inventory and mapping. It is not OS-driven multitouch, RTL glyph rendering, real audio, installation, memory use on phone, or FPS. Linux full-scene tests used temporary swap; that does not reduce the game’s RAM needs.

All three full-scene modes returned `ANDROID_BASE_SMOKE failures=0` with no error or warning lines.
