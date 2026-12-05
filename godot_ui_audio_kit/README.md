# godot_ui_audio_kit — وحدة الواجهة العربية RTL وتحكم اللمس والخريطة المصغرة والصوت (Godot 4)

وحدة جاهزة ومستقلة تماماً لـ **Godot 4.x (`gl_compatibility`)** مصممة للعبة **«العالم المفتوح»** (متوافقة مع `Galaxy A14` و`MatePad SE 11`) بدون أي تعديل على `scripts/main.gd` أو `project.godot` أو `scenes/main.tscn`.

## المحتويات
- `fonts/` — 4 خطوط عربية+لاتينية موحّدة بصيغة `.ttf` (مرخّصة بـ **SIL OFL 1.1**، محوّلة ومُدمجة من `vendor/fonts/*.woff2` مع تغطية كاملة للعربية والأرقام واللاتينية):
  - `Cairo-Regular.ttf` (72 KB)
  - `Cairo-Bold.ttf` (72 KB)
  - `ArefRuqaa-Bold.ttf` (118 KB)
  - `NotoNaskhArabic-SemiBold.ttf` (177 KB)
- `ui/arabic_theme.tres` — ثيم Godot 4 كامل بألوان ذهبية/مخطوطية دافئة متناسقة مع أسلوب اللعبة.
- `ui/game_hud.tscn` + `ui/game_hud.gd` — طبقة `CanvasLayer` بـ `LAYOUT_DIRECTION_RTL` تشمل: شريط الصحة والطاقة، الذهب، المنطقة واليوم والوقت، إشعارات التفاعل، عصا تحكم لمسية متعددة الأصابع (`VirtualJoystick`)، أزرار اللمس (`هجوم`، `قفز`، `ركض`، `تفاعل`، `حصان`، `حقيبة`، `متجر`، `حديث`، `خريطة`)، و**وضع عرض مستقل (`demo_mode`)**.
- `ui/minimap_hud.gd` — خريطة مصغرة دائرية بإحداثيات `v50g3` الدقيقة (`المدينة`, `البداية`, `السوق`, `القصر`, `تل الأمل`, `الغابة`) + سهم اتجاه اللاعب + تبديل التقريب باللمس.
- `audio/audio_manager.gd` + `audio/sfx_catalog.json` + `audio/sfx/*.mp3` — مدير صوت جاهز كـ Autoload مع Pool لقنوات 2D و3D، وجميع ملفات الصوت الـ22 (عشب، حجر، رمل، سيف، إصابة، حوافر، نخرة) ومنطق توقيت الخطوات المطابق لـ `SFX42`.
- `tests/test_ui_audio_kit.gd` — اختبار تحقق مستقل بسطر أوامر Godot Headless.

## الدمج السريع في 5 أسطر (لـ wabi)

1. انسخ مجلد `godot_ui_audio_kit/` إلى جذر مشروع Godot (`res://godot_ui_audio_kit/`).
2. (اختياري) أضف `res://godot_ui_audio_kit/audio/audio_manager.gd` كـ Autoload باسم `AudioSFX` في `Project Settings -> Autoload`.
3. في مشهدك الرئيسي (أو داخل `main.gd`):

```gdscript
const GameHUDScene := preload("res://godot_ui_audio_kit/ui/game_hud.tscn")
var hud: GameHUD = GameHUDScene.instantiate()
add_child(hud)
hud.move_vector_changed.connect(func(v: Vector2): player_touch_move = v)
hud.attack_pressed.connect(_on_player_attack)
```

4. داخل `_physics_process(delta)`:

```gdscript
hud.update_minimap(player.global_position, player.rotation.y)
AudioSFX.tick_movement_audio(delta, player.global_position, is_mounted, not player.is_on_floor(), surface_name)
```

## الاختبار المستقل فوراً
- **داخل محرر Godot:** افتح `res://godot_ui_audio_kit/ui/game_hud.tscn` واضغط **F6 (Run Current Scene)** — يعمل `demo_mode` تلقائياً ببيانات وهمية وصوت وتفاعل كامل!
- **اختبار Headless:**
```bash
godot --headless --script res://godot_ui_audio_kit/tests/test_ui_audio_kit.gd
```
