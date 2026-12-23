extends SceneTree
## Village VWORK smoke (batch 5): dedicated proof for the Godot VWORK
## builders that checklist #7 previously left without a dedicated test.
## Run:
##   godot --headless --path godot --script res://tests/village_vwork_smoke.gd
## Source behaviour (tab/v50g3, Three.js reference only):
##   v50g3/code/part-001.txt:4022-4026 VWORK header + ?vwork=0 gate,
##   :4030 ATT tool matrices, :4031 FIX corrections, :4033-4034 CH/PROPS,
##   :4036 isTarget (Tel Al-Amal, not city), :1425 VWORK.build call,
##   :3863 VWORK.line, :3877 VWORK.near, :4148 WHO, :4149-4156 SAY,
##   :4158-4159 near()/line(), :4262-4264 VWORK.test inspection API.
## Godot builders under test (built earlier, unproven until this batch):
##   main.gd:3922 v44 build, :3966 v52 build, :4070 v46 build,
##   :4197 v50 effects, :4291 v47 build + :4350 update,
##   :4445 v48 build + :4522 update, :4844 v51 registry,
##   :2679-2680 physics_process walker wiring. Work-clip merges at
##   :3832 (girl) and :4017 (man); batch 5 loop-isolation fix at
##   :3842-3849 and :4027-4033 (per-visual AnimationLibrary copy).
## NOTE: headless only, NOT a Galaxy A14 device test. Proves builders,
## registration, clips, tools and walker math; visual quality, audio,
## talk UI flow and device performance stay unproven (غير مختبر).

var failures := 0

func expect(ok: bool, msg: String) -> void:
    if ok:
        print("PASS ", msg)
    else:
        failures += 1
        push_error("FAIL " + msg)

func _initialize() -> void:
    call_deferred("_run")

func _body_of(d: Dictionary) -> Node3D:
    var b = d.get("body", null)
    if b != null and is_instance_valid(b):
        return b as Node3D
    return null

func _xz_of(b: Node3D) -> Vector2:
    if b == null:
        return Vector2.INF
    return Vector2(b.global_position.x, b.global_position.z)

func _anim_of(d: Dictionary) -> AnimationPlayer:
    var ap = d.get("anim", null)
    if ap != null and is_instance_valid(ap):
        return ap as AnimationPlayer
    return null

func _tool_name(d: Dictionary) -> String:
    var t = d.get("tool", null)
    if t != null and is_instance_valid(t):
        return String(t.name)
    return ""

func _has_capsule(body: Node3D) -> bool:
    if body == null:
        return false
    for child in body.get_children():
        var cs := child as CollisionShape3D
        if cs != null and cs.shape is CapsuleShape3D:
            return true
    return false

func _ang_close(a: float, b: float, tol: float) -> bool:
    return absf(wrapf(a - b, -PI, PI)) < tol

func _run() -> void:
    print("=== VILLAGE VWORK SMOKE ===")
    var packed := ResourceLoader.load("res://scenes/main.tscn", "PackedScene") as PackedScene
    expect(packed != null, "main scene loads")
    if packed == null:
        quit(1)
        return
    var game = packed.instantiate()
    game.enable_tab_kit = true
    root.add_child(game)
    for i in range(6):
        await physics_frame
    game.set_physics_process(false)
    for i in range(2):
        await physics_frame

    # v44 girl worker: W_PickGround at village spot (6.4, 3.4), yaw -PI/2.
    var w44: Dictionary = game.village_work_v44
    var b44 := _body_of(w44)
    var a44 := _anim_of(w44)
    expect(not w44.is_empty() and String(w44.get("kind", "")) == "village_worker", "v44 registered as village_worker")
    expect(String(w44.get("model", "")) == "village-girl-new-v9-lite" and String(w44.get("work_anims", "")) == "village-girl-v9-work-anims", "v44 girl model + work anims (part-001.txt:4033)")
    expect(String(w44.get("clip", "")) == "W_PickGround", "v44 clip is W_PickGround")
    expect(w44.get("basket_grounded", false) == true, "v44 basket grounded on terrain")
    expect(b44 != null and b44.is_inside_tree() and String(b44.name) == "Village_Work_Girl_V44", "v44 body in tree named Village_Work_Girl_V44")
    expect(_xz_of(b44).distance_to(Vector2(6.4, 3.4)) < 0.01, "v44 body at source spot (6.4, 3.4)")
    expect(b44 != null and _ang_close(b44.rotation.y, -PI * 0.5, 0.01), "v44 yaw is -PI/2")
    expect(a44 != null and a44.has_animation("W_PickGround") and a44.current_animation == "W_PickGround" and a44.is_playing(), "v44 merged anims play W_PickGround")
    expect(a44 != null and a44.get_animation("W_PickGround").loop_mode == Animation.LOOP_LINEAR, "v44 W_PickGround loops")
    expect(b44 != null and b44.get_node_or_null("Work_Basket_V44") != null, "v44 ki-basket child present")
    expect(_has_capsule(b44), "v44 body has capsule collider")
    expect(String(game.village_tools_v45.get("clip", "")) == "W_PickGround" and game.village_tools_v45.get("tool", null) == null, "v44 W_PickGround has no ATT tool (part-001.txt:4030 has no entry)")

    # v52 girl worker: W_PickTree at corrected kiosk-4 spot, yaw PI.
    var w52: Dictionary = game.village_picktree_v52
    var b52 := _body_of(w52)
    var a52 := _anim_of(w52)
    expect(String(w52.get("kind", "")) == "village_worker" and String(w52.get("clip", "")) == "W_PickTree", "v52 registered W_PickTree worker")
    expect(w52.get("basket_grounded", false) == true, "v52 basket grounded on terrain")
    expect(b52 != null and b52.is_inside_tree() and String(b52.name) == "Village_Work_Girl_W_PickTree_V52", "v52 body in tree")
    expect(_xz_of(b52).distance_to(Vector2(28.95, -3.085)) < 0.01, "v52 body at kiosk-4 spot (28.95, -3.085)")
    expect(b52 != null and _ang_close(b52.rotation.y, PI, 0.01), "v52 yaw is PI")
    expect(a52 != null and a52.has_animation("W_PickTree") and a52.current_animation == "W_PickTree" and a52.is_playing(), "v52 merged anims play W_PickTree")
    expect(a52 != null and a52.get_animation("W_PickTree").loop_mode == Animation.LOOP_LINEAR, "v52 W_PickTree loops (not reset by later girl merges)")
    expect(int(w52.get("source_kiosk_id", -1)) == 4, "v52 source kiosk id is 4")
    expect((w52.get("source_spot", Vector2.INF) as Vector2).distance_to(Vector2(28.95, -3.085)) < 0.001, "v52 recorded source spot matches body spot")
    expect(b52 != null and b52.get_node_or_null("Work_Basket_V52") != null, "v52 ki-basket child present")

    # ATT maps (part-001.txt:4030): girl and man tool tables + transform math.
    var girl_tools: Dictionary = game.VILLAGE_TOOLS_V45
    var man_tools: Dictionary = game.VILLAGE_TOOLS_MAN_V46
    expect(girl_tools.size() == 3 and man_tools.size() == 3, "ATT tables have W_Chop/W_Hammer/W_Carry for girl and man")
    var gc: Dictionary = girl_tools.get("W_Chop", {})
    var gm: Array = gc.get("m", [])
    expect(String(gc.get("prop", "")) == "ki-pickaxe" and is_equal_approx(float(gc.get("scale", 0.0)), 0.8), "girl ATT W_Chop -> ki-pickaxe scale 0.8")
    expect(gm.size() == 16 and is_equal_approx(float(gm[0]), -0.053787) and is_equal_approx(float(gm[12]), -0.009716), "girl ATT W_Chop matrix matches part-001.txt:4030")
    var gh: Dictionary = girl_tools.get("W_Hammer", {})
    expect(String(gh.get("prop", "")) == "ki-hammer" and is_equal_approx(float(gh.get("scale", 0.0)), 1.0), "girl ATT W_Hammer -> ki-hammer scale 1.0")
    var ga: Dictionary = girl_tools.get("W_Carry", {})
    expect(String(ga.get("prop", "")) == "ki-axe" and is_equal_approx(float(ga.get("scale", 0.0)), 1.0), "girl ATT W_Carry -> ki-axe scale 1.0")
    var mc: Dictionary = man_tools.get("W_Chop", {})
    var mm: Array = mc.get("m", [])
    expect(String(mc.get("prop", "")) == "ki-pickaxe" and mm.size() == 16 and is_equal_approx(float(mm[0]), -0.531675), "man ATT W_Chop -> ki-pickaxe, matrix matches part-001.txt:4030")
    var tf: Transform3D = game._v45_tool_transform(gm, 0.8)
    var exp_origin := Vector3(float(gm[12]), float(gm[13]), float(gm[14]))
    var raw_len := Vector3(float(gm[0]), float(gm[1]), float(gm[2])).length()
    expect(tf.origin.distance_to(exp_origin) < 0.0001, "tool transform origin is matrix translation column")
    expect(is_equal_approx(tf.basis.x.length(), raw_len * 0.8), "tool transform scales basis by ATT scale 0.8")

    # v46 man spots: three static workers with tools per ATT.
    var m46: Dictionary = game.village_man_v46
    var actors46: Array = m46.get("actors", [])
    expect(String(m46.get("kind", "")) == "village_worker" and String(m46.get("model", "")) == "city-man-new-v3f-lite", "v46 registered man workers")
    expect(actors46.size() == 3, "v46 built exactly 3 man actors")
    var clips46 := ["W_Chop", "K_Idle", "W_Hammer"]
    var spots46 := [Vector2(3.62, 5.01), Vector2(4.82, 7.41), Vector2(1.4, 6.9)]
    var yaws46 := [PI * 0.5, PI, PI * 0.5]
    var tools46 := ["WorkTool_ki-pickaxe", "", "WorkTool_ki-hammer"]
    for i in range(mini(actors46.size(), 3)):
        var act: Dictionary = actors46[i]
        var ab := _body_of(act)
        var aa := _anim_of(act)
        var sp: Vector2 = spots46[i]
        expect(String(act.get("clip", "")) == clips46[i] and String(act.get("played", "")) == clips46[i], "v46 actor %d clip/played is %s" % [i, clips46[i]])
        expect(ab != null and ab.is_inside_tree() and String(ab.name) == "Village_Man_" + clips46[i] + "_V46", "v46 actor %d body in tree" % i)
        expect(_xz_of(ab).distance_to(sp) < 0.01, "v46 actor %d at its spot" % i)
        expect(ab != null and _ang_close(ab.rotation.y, float(yaws46[i]), 0.01), "v46 actor %d yaw matches spot" % i)
        expect(aa != null and aa.current_animation == clips46[i] and aa.is_playing(), "v46 actor %d plays its clip" % i)
        expect(aa != null and aa.get_animation(String(clips46[i])).loop_mode == Animation.LOOP_LINEAR, "v46 actor %d clip loops (not reset by later man merges)" % i)
        expect(_tool_name(act) == tools46[i], "v46 actor %d tool is %s" % [i, tools46[i] if tools46[i] != "" else "none"])

    # v47 man ring walker: r=34 loop, W_Carry, speed 2.056, built not skipped.
    var m47: Dictionary = game.village_man_v47
    var b47 := _body_of(m47)
    var a47 := _anim_of(m47)
    expect(m47.get("pending", true) == false and not m47.has("skipped"), "v47 walker built (not skipped, ring clear)")
    expect(String(m47.get("kind", "")) == "village_walker" and String(m47.get("clip", "")) == "W_Carry" and String(m47.get("played", "")) == "W_Carry", "v47 walker clip W_Carry")
    expect(is_equal_approx(float(m47.get("radius", 0.0)), 34.0) and is_equal_approx(float(m47.get("speed", 0.0)), 2.056), "v47 radius 34 speed 2.056")
    expect(is_equal_approx(float(m47.get("ga", -9.0)), 0.0) and is_equal_approx(float(m47.get("b0", -9.0)), 0.25) and is_equal_approx(float(m47.get("b1", -9.0)), 0.25 + TAU), "v47 arc is ga+0.25 .. +TAU")
    expect(int(m47.get("samples", -1)) == 160 and int(m47.get("nbad", -1)) == 0 and m47.get("loop", false) == true, "v47 clear scan 160 samples, 0 bad, loop")
    expect(b47 != null and b47.is_inside_tree() and String(b47.name) == "Village_Man_W_Carry_V47", "v47 body in tree")
    expect(absf(_xz_of(b47).length() - 34.0) < 0.05, "v47 body sits on r=34 ring")
    expect(a47 != null and a47.current_animation == "W_Carry" and a47.is_playing(), "v47 plays W_Carry")
    expect(a47 != null and a47.get_animation("W_Carry").loop_mode == Animation.LOOP_LINEAR, "v47 W_Carry loops")
    expect(_tool_name(m47) == "WorkTool_ki-axe", "v47 carries ki-axe per man ATT W_Carry")
    expect(_has_capsule(b47), "v47 body has capsule collider")
    var a47_before := float(m47.get("angle", 0.0))
    var p47_before := _xz_of(b47)
    game._update_village_man_v47(0.5)
    var m47_after: Dictionary = game.village_man_v47
    expect(absf(float(m47_after.get("angle", 0.0)) - (a47_before + 2.056 * 0.5 / 34.0)) < 0.001, "v47 step advances angle by speed*dt/radius")
    expect(absf(_xz_of(b47).distance_to(p47_before) - 2.056 * 0.5) < 0.05 and absf(_xz_of(b47).length() - 34.0) < 0.05, "v47 step moves body along ring by speed*dt")

    # v48 girl arc walker: r=15, M_Walk/M_Idle, speed 0.752, endpoint pause.
    var g48: Dictionary = game.village_girl_v48
    var b48 := _body_of(g48)
    var a48 := _anim_of(g48)
    expect(g48.get("pending", true) == false and not g48.has("skipped"), "v48 walker built (not skipped, arc clear)")
    expect(String(g48.get("kind", "")) == "village_walker" and String(g48.get("clip", "")) == "M_Walk" and String(g48.get("idle", "")) == "M_Idle" and String(g48.get("played", "")) == "M_Walk", "v48 walker M_Walk/M_Idle")
    expect(is_equal_approx(float(g48.get("radius", 0.0)), 15.0) and is_equal_approx(float(g48.get("speed", 0.0)), 0.752), "v48 radius 15 speed 0.752")
    expect(is_equal_approx(float(g48.get("a0", -9.0)), 0.55) and is_equal_approx(float(g48.get("a1", -9.0)), 2.35), "v48 arc bounds ga+0.55 .. ga+2.35")
    expect(is_equal_approx(float(g48.get("b0", -9.0)), 0.55) and is_equal_approx(float(g48.get("b1", -9.0)), 2.35) and int(g48.get("nbad", -1)) == 0 and int(g48.get("samples", -1)) == 40, "v48 clear arc is whole span, 0 bad of 40 samples")
    expect(is_equal_approx(float(g48.get("arc", 0.0)), 27.0) and g48.get("loop", true) == false, "v48 arc length 27 non-loop")
    expect(b48 != null and b48.is_inside_tree() and String(b48.name) == "Village_Girl_M_Walk_V48", "v48 body in tree")
    expect(absf(_xz_of(b48).length() - 15.0) < 0.05, "v48 body sits on r=15 ring")
    expect(a48 != null and a48.current_animation == "M_Walk" and a48.is_playing(), "v48 plays M_Walk")
    expect(a48 != null and a48.has_animation("M_Idle"), "v48 anims include M_Idle endpoint clip")
    expect(a48 != null and a48.get_animation("M_Walk").loop_mode == Animation.LOOP_LINEAR and a48.get_animation("M_Idle").loop_mode == Animation.LOOP_LINEAR, "v48 M_Walk and M_Idle loop")
    expect(_has_capsule(b48), "v48 body has capsule collider")
    var ang48_before := float(g48.get("angle", 0.0))
    game._update_village_girl_v48(0.5)
    expect(absf(float(g48.get("angle", 0.0)) - (ang48_before + 0.752 * 0.5 / 15.0)) < 0.001 and String(g48.get("clip", "")) == "M_Walk", "v48 step advances angle by speed*dt/radius, still walking")
    g48["angle"] = float(g48.get("b1", 0.0)) - 0.001
    g48["dir"] = 1.0
    g48["pause"] = 0.0
    game._update_village_girl_v48(0.5)
    expect(is_equal_approx(float(g48.get("angle", 0.0)), float(g48.get("b1", 0.0))) and String(g48.get("clip", "")) == "M_Idle", "v48 endpoint clamps angle to b1 and switches to M_Idle")
    expect(absf(float(g48.get("pause", -1.0)) - 2.5) < 0.001, "v48 endpoint pause is 2.5s at hx=0")
    g48["pause"] = 0.4
    game._update_village_girl_v48(0.5)
    expect(String(g48.get("clip", "")) == "M_Walk" and is_equal_approx(float(g48.get("dir", 0.0)), -1.0) and is_equal_approx(float(g48.get("pause", -1.0)), 0.0), "v48 after pause resumes walking in reversed dir")

    # v50 strike effects: dirt for W_Chop, stake+dirt for W_Hammer.
    var eff: Dictionary = game.village_effects_v50
    var eff_actors: Array = eff.get("actors", [])
    var eff_records: Array = eff.get("effects", [])
    expect(eff.get("pending", true) == false and String(eff.get("kind", "")) == "village_strike_effects", "v50 effects built")
    expect(eff_actors.size() == 2 and String(eff_actors[0]) == "W_Chop" and String(eff_actors[1]) == "W_Hammer", "v50 effects cover W_Chop and W_Hammer only")
    expect(eff_records.size() == 2, "v50 has exactly two effect records")
    var rec_chop: Dictionary = {}
    var rec_hammer: Dictionary = {}
    for rec_v in eff_records:
        if typeof(rec_v) == TYPE_DICTIONARY:
            var rec: Dictionary = rec_v
            if String(rec.get("clip", "")) == "W_Chop":
                rec_chop = rec
            elif String(rec.get("clip", "")) == "W_Hammer":
                rec_hammer = rec
    expect(is_equal_approx(float(rec_chop.get("dirt_scale", -1.0)), 0.2) and rec_chop.has("dirt_position"), "v50 chop dirt mound scale 0.2 placed")
    expect(is_equal_approx(float(rec_hammer.get("dirt_scale", -1.0)), 0.12) and rec_hammer.has("stake_position"), "v50 hammer stake plus dirt 0.12 placed")
    expect(float(rec_hammer.get("stake_top", -1.0)) > 0.04, "v50 hammer stake_top above terrain")
    expect(game.get_node_or_null(NodePath("Village_Effects_V50/VillageEffect_W_Chop_V50/PickDirt")) != null, "v50 chop dirt node in tree")
    expect(game.get_node_or_null(NodePath("Village_Effects_V50/VillageEffect_W_Hammer_V50/Stake")) != null, "v50 hammer stake node in tree")
    expect(game.get_node_or_null(NodePath("Village_Effects_V50/VillageEffect_W_Hammer_V50/StakeDirt")) != null, "v50 hammer dirt node in tree")

    # v51 talk registry: all seven live actors, np records, WHO/SAY lines.
    var talk: Dictionary = game.village_talk_v51
    var talk_actors: Array = talk.get("actors", [])
    expect(talk.get("pending", true) == false and String(talk.get("kind", "")) == "village_talk", "v51 talk registry built")
    expect(talk.get("dialog_open", true) == false and String(talk.get("current_clip", "x")) == "", "v51 starts with no dialog open")
    expect(talk_actors.size() == 7, "v51 registry holds all 7 live VWORK actors")
    var clips51 := ["W_PickGround", "W_PickTree", "W_Chop", "K_Idle", "W_Hammer", "W_Carry", "M_Walk"]
    var walks51 := [false, false, false, false, false, true, true]
    for i in range(mini(talk_actors.size(), 7)):
        var rec51: Dictionary = talk_actors[i]
        var tb := _body_of(rec51)
        expect(String(rec51.get("clip", "")) == clips51[i], "v51 actor %d clip is %s" % [i, clips51[i]])
        expect(tb != null and tb.is_inside_tree(), "v51 actor %d body in tree" % i)
        expect(typeof(rec51.get("np", null)) == TYPE_DICTIONARY, "v51 actor %d has np record" % i)
        expect(bool(rec51.get("walk", false)) == walks51[i], "v51 actor %d walk flag matches builder (walkers last two)" % i)
    var npd: Dictionary = game._v51_make_np("W_Carry")
    expect(String(npd.get("name", "")) == "خالد" and String(npd.get("job", "")) == "حطّاب" and int(npd.get("li", -1)) == 0, "v51 np for W_Carry matches WHO (part-001.txt:4148)")
    var l1: String = game._v51_line(npd, "W_Carry")
    expect(l1 == "يعطيك العافية! هالفاس لقطع الحطب، الشتوية قربت." and int(npd.get("li", -1)) == 1, "v51 first W_Carry line matches SAY and advances li")
    var l2: String = game._v51_line(npd, "W_Carry")
    expect(l2 == "إذا شفت شجر يابس عطريق الوادي خبّرني." and int(npd.get("li", -1)) == 2, "v51 second W_Carry line matches SAY (part-001.txt:4149-4159)")

    print("VILLAGE_VWORK_SMOKE failures=", failures)
    quit(0 if failures == 0 else 1)
