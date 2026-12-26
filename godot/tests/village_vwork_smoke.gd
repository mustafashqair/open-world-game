extends SceneTree
## Village VWORK smoke (batches 5-6): dedicated proof for the Godot VWORK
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
## Batch 6 adds the v51 talk UI flow below the registry checks.
## NOTE: headless only, NOT a Galaxy A14 device test. Proves builders,
## registration, clips, tools, walker math and talk flow logic;
## visual quality, audio and device performance stay unproven (غير مختبر).

# Stub only: flips mounted instantly, with no mount/dism_t timers and no
# hp<=0 branch. The batch-7 tests below prove consumption wiring in
# _talk_near_v51 against this stub, NOT real HorseRide integration.
# Batch 11 adds the real-toggle coverage (stage2_smoke dismount, and the
# real hp<=0 talk-path block at the end of this file).
class MountToggleStub:
    extends RefCounted
    var mounted := ""
    var result := true
    var toggle_calls := 0
    func toggle() -> bool:
        toggle_calls += 1
        if result:
            mounted = "" if mounted != "" else "hbay"
        return result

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

    # v51 talk UI flow (batch 6): talkNear/help/talkStart/talkEnd/talkTick/
    # auto-close. Source origin/tab/v50g3 part-001.txt: closeDlg :3873,
    # talkNear :3874-3884 (radius :3876, refusal :3879), help :3886-3888,
    # WHO :4148, SAY :4149-4156, np/near/line :4157-4159, talkStart
    # :4161-4167, talkEnd :4168-4170, talkTick :4172-4176, auto-close :4340.
    # Godot main.gd:4808-4812, :4865-4875, :4877-4904, :4906-4929,
    # :4941-4959, :4961-4983, :4985-5030, :5032-5046, :5048-5074.
    var talk_rec: Dictionary = {}
    for r51 in talk_actors:
        if typeof(r51) == TYPE_DICTIONARY and String(r51.get("clip", "")) == "W_Chop":
            talk_rec = r51
            break
    var chop_body := _body_of(talk_rec)
    var chop_np: Dictionary = talk_rec.get("np", {})
    var chop_tool := talk_rec.get("tool", null) as Node3D
    var chop_pos := chop_body.global_position if chop_body != null else Vector3.ZERO
    var yaw0_51 := float(chop_body.rotation.y) if chop_body != null else 0.0
    expect(not talk_rec.is_empty() and String(chop_np.get("name", "")) == "أبو سليم" and String(chop_np.get("job", "")) == "فلّاح", "v51 flow W_Chop WHO (part-001.txt:4148)")
    expect(chop_body != null and _ang_close(yaw0_51, PI * 0.5, 0.01), "v51 flow W_Chop yaw0 PI/2")
    expect(game.player != null, "v51 flow player exists")
    game.player.position = chop_pos + Vector3(0.0, 0.0, 1.0)
    game._talk_near_v51()
    var talk_now: Dictionary = game.village_talk_v51
    expect(bool(talk_now.get("dialog_open", false)) and String(talk_now.get("current_clip", "")) == "W_Chop", "v51 talkNear opens nearest W_Chop (part-001.txt:3874-3884)")
    expect(game.dialog_panel != null and game.dialog_panel.visible, "v51 talkNear shows panel")
    expect(game.dialog_name_label != null and game.dialog_name_label.text == "أبو سليم", "v51 talkNear name label")
    expect(game.dialog_job_label != null and game.dialog_job_label.text == "فلّاح", "v51 talkNear job label")
    expect(game.dialog_text_label != null and game.dialog_text_label.text == "السلام عليكم يا مسافر. عم نقلب الأرض قبل المطر، هالموسم بدنا نزرعها قمح.", "v51 talkNear first SAY line")
    expect(bool(chop_np.get("met", false)) and bool(chop_np.get("talking", false)) and int(chop_np.get("li", -1)) == 1, "v51 talkNear met/talking/li=1")
    expect(talk_rec.get("talk", null) == null, "v51 talkStart lazy before tick")
    expect(game._v51_actor_is_talking(chop_body), "v51 actor-is-talking true")
    expect(game._v51_talk_tick(talk_rec, 0.1) == true, "v51 talkTick true while talking")
    var talk_state: Dictionary = talk_rec.get("talk", {})
    expect(typeof(talk_rec.get("talk", null)) == TYPE_DICTIONARY, "v51 talkStart stores talk state")
    expect(String(talk_state.get("clip", "")) == "W_Chop", "v51 talk state clip W_Chop")
    expect(is_equal_approx(float(talk_state.get("yaw0", 999.0)), yaw0_51), "v51 talk state yaw0")
    expect(chop_tool != null and not chop_tool.visible, "v51 talkStart hides held tool")
    var ground51 := talk_rec.get("ground_tool", null) as Node3D
    expect(ground51 != null and String(ground51.name) == "GroundTool_W_Chop_V51", "v51 ground tool created")
    expect(ground51 != null and ground51.get_parent() == game, "v51 ground tool under game")
    var gx51 := chop_pos.x + sin(yaw0_51) * 0.35 + cos(yaw0_51) * 0.55
    var gz51 := chop_pos.z + cos(yaw0_51) * 0.35 - sin(yaw0_51) * 0.55
    var gy51 := float(game._terrain_height(gx51, gz51)) + 0.004
    var gd51 := ground51.position.distance_to(Vector3(gx51, gy51, gz51)) if ground51 != null else 999.0
    expect(ground51 != null and not gd51 > 0.001, "v51 ground tool at loc terrain plus 0.004")
    expect(ground51 != null and _ang_close(ground51.rotation.x, PI * 0.5, 0.001), "v51 ground tool rotation x PI/2")
    expect(ground51 != null and _ang_close(ground51.rotation.y, yaw0_51 + 0.6, 0.001), "v51 ground tool rotation y yaw0 plus 0.6")
    var chop_ap := _anim_of(talk_rec)
    expect(chop_ap != null and (chop_ap.current_animation == "K_Talk" or chop_ap.current_animation == "K_Idle"), "v51 talkStart plays talk clip")
    expect(chop_ap != null and String(talk_rec.get("talk_clip", "")) == chop_ap.current_animation, "v51 talk_clip recorded")
    expect(chop_body != null and _ang_close(chop_body.rotation.y, PI * 0.3, 0.001), "v51 talkTick turns toward player")
    var gold_before51 := int(game.gold)
    game._help_village_dialog_v51()
    expect(int(game.gold) == gold_before51 + 5, "v51 help grants 5 gold")
    expect(int(talk_now.get("rep", -999)) == 8, "v51 help rep plus 8")
    expect(int(chop_np.get("helped", -1)) == 1, "v51 help helped equals 1")
    expect(is_equal_approx(float(chop_np.get("helpT", -1.0)), 30.0), "v51 help helpT equals 30")
    expect(game.dialog_text_label != null and game.dialog_text_label.text == "شكراً لك! ما أطيب قلبك، خذ هذه القطع الذهبية، ولن أنسى معروفك.", "v51 help thanks line")
    game._help_village_dialog_v51()
    expect(int(game.gold) == gold_before51 + 5 and int(chop_np.get("helped", -1)) == 1, "v51 help cooldown grants nothing")
    expect(is_equal_approx(float(chop_np.get("helpT", -1.0)), 30.0), "v51 help cooldown helpT stays 30")
    expect(game.dialog_text_label != null and game.dialog_text_label.text == "شكراً لك، لقد ساعدتني قبل قليل.", "v51 help cooldown line")
    expect(game._v51_talk_tick(talk_rec, 2.0) == true, "v51 tick true during helpT countdown")
    expect(is_equal_approx(float(chop_np.get("helpT", -1.0)), 28.0), "v51 helpT counts down by dt")
    game.player.position = Vector3(chop_pos.x + 10.0, chop_pos.y, chop_pos.z)
    game._update_village_talk_v51(0.016)
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "v51 auto-close beyond 6m closes dialog")
    expect(String(game.village_talk_v51.get("current_clip", "x")) == "", "v51 auto-close clears current clip")
    expect(game.dialog_panel != null and not game.dialog_panel.visible, "v51 auto-close hides panel")
    expect(not bool(chop_np.get("talking", true)), "v51 auto-close clears talking")
    expect(talk_rec.get("talk", null) == null, "v51 talkEnd clears talk")
    expect(talk_rec.get("ground_tool", null) == null, "v51 talkEnd clears ground tool record")
    expect(chop_tool != null and chop_tool.visible, "v51 talkEnd shows tool again")
    expect(is_equal_approx(float(talk_rec.get("back_yaw", -9999.0)), yaw0_51), "v51 talkEnd back_yaw equals yaw0")
    expect(chop_ap != null and chop_ap.current_animation == "W_Chop", "v51 talkEnd resumes work clip")
    await physics_frame
    await physics_frame
    expect(game.get_node_or_null(NodePath("GroundTool_W_Chop_V51")) == null, "v51 ground tool freed after talkEnd")
    expect(game._v51_talk_tick(talk_rec, 0.25) == false, "v51 tick false when not talking")
    expect(chop_body != null and _ang_close(chop_body.rotation.y, yaw0_51, 0.001), "v51 tick snaps back to yaw0")
    expect(is_equal_approx(float(talk_rec.get("back_yaw", 0.0)), -9999.0), "v51 back_yaw cleared")
    game.player.position = Vector3(100.0, chop_pos.y, 100.0)
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "v51 talkNear nobody near stays closed")
    expect(not bool(chop_np.get("talking", true)), "v51 talkNear nobody near talking false")
    game.player.position = chop_pos + Vector3(0.0, 0.0, 1.0)
    chop_np["harmed"] = 1
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "v51 refusal when harmed")
    chop_np["harmed"] = 0
    var talk_d: Dictionary = game.village_talk_v51
    talk_d["rep"] = -41
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "v51 refusal when rep low")
    talk_d["rep"] = 8
    chop_np["saw"] = true
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "v51 refusal when saw")
    chop_np["saw"] = false
    game._talk_near_v51()
    expect(bool(game.village_talk_v51.get("dialog_open", false)), "v51 talkNear reopens after flags cleared")
    expect(String(game.village_talk_v51.get("current_clip", "")) == "W_Chop", "v51 reopen clip W_Chop")
    expect(game.dialog_text_label != null and game.dialog_text_label.text == "المعول تقيل بس الأرض هون طيبة. إذا مرقت بالحصاد تعال كُل من خبزنا.", "v51 second SAY line on reopen")
    expect(int(chop_np.get("li", -1)) == 2, "v51 li equals 2 after second line")
    game._close_village_dialog_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "v51 close clears dialog open")
    expect(String(game.village_talk_v51.get("current_clip", "x")) == "", "v51 close clears clip")
    expect(not bool(chop_np.get("talking", true)), "v51 close clears talking")
    expect(game._v51_talk_tick(talk_rec, 0.1) == false, "v51 tick after close false")
    expect(talk_rec.get("talk", null) == null, "v51 tick after close talk null")
    expect(chop_tool != null and chop_tool.visible, "v51 tool visible after close tick")
    # Batch 63 (#7 D5 pure scope): source hitNPC (part-001.txt:3693-3707),
    # livestock kill (part-001.txt:569-575), gossip (part-001.txt:3757-3759)
    # and rep decay (part-001.txt:4341). Pure record/registry helpers only;
    # no production combat caller exists, so D5 stays not production-fixed.
    var d5_wit: Dictionary = game._v51_make_np("W_PickTree")
    var d5_far: Dictionary = game._v51_make_np("M_Walk")
    var d5_rep0 := int(game.village_talk_v51.get("rep", 0))
    var d5_bad: Dictionary = game._v51_hit_np(chop_np, "W_Chop", false, [d5_wit], [])
    expect(d5_bad.is_empty() and int(chop_np.get("harmed", -1)) == 0 and int(game.village_talk_v51.get("rep", 999)) == d5_rep0, "D5 hit mismatched witnesses noop empty before mutation")
    var d5_r1: Dictionary = game._v51_hit_np(chop_np, "W_Chop", false, [d5_wit, d5_far, chop_np], [27.9, 28.0, 1.0])
    expect(int(chop_np.get("harmed", -1)) == 1, "D5 nonlethal hit harmed plus 1")
    expect(int(d5_r1.get("rep_delta", 0)) == -25 and int(game.village_talk_v51.get("rep", 999)) == d5_rep0 - 25, "D5 nonlethal hit rep minus 25")
    expect(bool(d5_wit.get("saw", false)), "D5 witness 27.9 saw true strict under 28")
    expect(not bool(d5_far.get("saw", true)), "D5 witness 28.0 saw false strict boundary")
    expect(not bool(chop_np.get("talking", true)) and not bool(chop_np.get("saw", true)) and int(d5_r1.get("witnesses_saw", -1)) == 1, "D5 hit clears talking, target is not a witness, saw count 1")
    game.player.position = chop_pos + Vector3(0.0, 0.0, 1.0)
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "D5 rejection via helper harmed refuses talk")
    chop_np["harmed"] = 0
    chop_np["talking"] = true
    game.village_talk_v51["dialog_open"] = true
    game.village_talk_v51["current_clip"] = "W_Chop"
    d5_wit["saw"] = false
    var d5_rep1 := int(game.village_talk_v51.get("rep", 0))
    var d5_r2: Dictionary = game._v51_hit_np(chop_np, "W_Chop", true, [d5_wit], [10.0])
    expect(int(chop_np.get("harmed", -1)) == 1 and int(d5_r2.get("rep_delta", 0)) == -50 and int(game.village_talk_v51.get("rep", 999)) == d5_rep1 - 50, "D5 lethal hit harmed plus 1 rep minus 50")
    expect(not bool(chop_np.get("talking", true)) and not bool(game.village_talk_v51.get("dialog_open", true)) and String(game.village_talk_v51.get("current_clip", "x")) == "" and bool(d5_r2.get("dialog_closed", false)), "D5 lethal hit clears talking and dialog flag via current_clip")
    expect(bool(d5_wit.get("saw", false)), "D5 lethal witness saw true")
    chop_np["harmed"] = 0
    d5_wit["saw"] = false
    d5_far["saw"] = false
    var d5_rep2 := int(game.village_talk_v51.get("rep", 0))
    var d5_r3: Dictionary = game._v51_livestock_kill_rep([d5_wit, d5_far], [34.9, 35.0])
    expect(int(d5_r3.get("rep_delta", 0)) == -12 and int(game.village_talk_v51.get("rep", 999)) == d5_rep2 - 12, "D5 livestock kill rep minus 12")
    expect(bool(d5_wit.get("saw", false)) and not bool(d5_far.get("saw", true)), "D5 livestock witness strict under 35 saw, 35.0 no-see")
    var d5_a: Dictionary = game._v51_make_np("W_Chop")
    var d5_b: Dictionary = game._v51_make_np("W_Carry")
    d5_a["saw"] = true
    d5_b["helped"] = 2
    var d5_r4: Dictionary = game._v51_gossip_np(d5_a, d5_b)
    expect(bool(d5_a.get("saw", false)) and bool(d5_b.get("saw", false)) and int(d5_a.get("helped", -1)) == 2 and int(d5_b.get("helped", -1)) == 2, "D5 gossip saw bidirectional and helped spreads raised to max")
    game.village_talk_v51["rep"] = -40
    var d5_r5: Dictionary = game._v51_rep_decay(20.0)
    expect(is_equal_approx(float(game.village_talk_v51.get("rep", 0)), -39.0) and is_equal_approx(float(d5_r5.get("delta", 0.0)), 1.0), "D5 decay minus40 dt20 to minus39")
    game.village_talk_v51["rep"] = -1
    game._v51_rep_decay(1000.0)
    expect(is_equal_approx(float(game.village_talk_v51.get("rep", 99)), 0.0), "D5 decay caps at 0")
    game.village_talk_v51["rep"] = -40
    var d5_r6: Dictionary = game._v51_rep_decay(-1.0)
    expect(d5_r6.is_empty() and is_equal_approx(float(game.village_talk_v51.get("rep", 0)), -40.0), "D5 decay negative dt noop empty")
    game.village_talk_v51["rep"] = 8
    game._close_village_dialog_v51()

    # v51 talkNear entry guards (batch 7): mountToggle consumption + dead/
    # sleeping skip. Source part-001.txt:3874-3876 (mountToggle first, then
    # dead/sleeping skip in the regular loop), part-002.txt:374 mountToggle
    # delegate and :673-688 V19 toggle returning true on mount/dismount and
    # false when no owned horse is nearby. Godot: main.gd helper
    # _mount_toggle_for_talk_v51 + _talk_near_v51 entry, stage2 toggle()->bool.
    # Unified regular-NPC talkNear, visibility/live guards and the source
    # sale-horse toast branch (part-002.txt:677) remain later slices.
    var npd7: Dictionary = game._v51_make_np("W_Chop")
    expect(npd7.has("dead") and not bool(npd7.get("dead", true)) and npd7.has("sleeping") and not bool(npd7.get("sleeping", true)), "v51 np factory dead/sleeping default false (part-001.txt:4158)")
    var horse_before7 = game.horse_ride
    var mount_stub7 := MountToggleStub.new()
    game.player.position = chop_pos + Vector3(0.0, 0.0, 1.0)
    mount_stub7.mounted = "hbay"
    mount_stub7.result = true
    game.horse_ride = mount_stub7
    game._talk_near_v51()
    expect(mount_stub7.toggle_calls == 1 and mount_stub7.mounted == "" and not bool(game.village_talk_v51.get("dialog_open", true)) and not bool(chop_np.get("talking", true)), "v51 mounted player: talkNear mountToggle dismounts and does not talk (part-001.txt:3875, part-002.txt:673-675)")
    mount_stub7.mounted = ""
    mount_stub7.result = true
    game._talk_near_v51()
    expect(mount_stub7.toggle_calls == 2 and mount_stub7.mounted == "hbay" and not bool(game.village_talk_v51.get("dialog_open", true)), "v51 nearby horse: talkNear mountToggle mounts and does not talk (part-002.txt:676-688)")
    mount_stub7.mounted = ""
    mount_stub7.result = false
    game._talk_near_v51()
    expect(mount_stub7.toggle_calls == 3 and bool(game.village_talk_v51.get("dialog_open", false)) and String(game.village_talk_v51.get("current_clip", "")) == "W_Chop", "v51 no horse nearby: mountToggle false falls through to talk (part-002.txt:676-677)")
    game._close_village_dialog_v51()
    game.horse_ride = horse_before7
    expect(game.horse_ride == horse_before7, "v51 horse_ride restored after mount stub tests")
    for r51b in talk_actors:
        var np51b: Dictionary = r51b.get("np", {}) if typeof(r51b) == TYPE_DICTIONARY else {}
        np51b["dead"] = true
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)) and not bool(chop_np.get("talking", true)), "v51 dead actors skipped by talkNear (part-001.txt:3876)")
    for r51b in talk_actors:
        var np51c: Dictionary = r51b.get("np", {}) if typeof(r51b) == TYPE_DICTIONARY else {}
        np51c["dead"] = false
        np51c["sleeping"] = true
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)) and not bool(chop_np.get("talking", true)), "v51 sleeping actors skipped by talkNear (part-001.txt:3876)")
    for r51b in talk_actors:
        var np51d: Dictionary = r51b.get("np", {}) if typeof(r51b) == TYPE_DICTIONARY else {}
        np51d["sleeping"] = false
    expect(not bool(chop_np.get("dead", true)) and not bool(chop_np.get("sleeping", true)) and not bool(game.village_talk_v51.get("dialog_open", true)), "v51 dead/sleeping flags restored after guard tests")

    # Batch 11 (PR #66 review follow-up): hp<=0 mount block through the
    # REAL HorseRide.toggle (not the stub). A real converted owned mount
    # stands 1m from the player next to W_Chop; with player_hp=0 the real
    # toggle toasts, returns consumed, and _talk_near_v51 must not talk.
    # Source part-002.txt:677 dead/swim block (Godot ports dead only;
    # swimming is not ported anywhere and is not claimed here).
    var horse_before11 = game.horse_ride
    var hp_before11: float = float(game.player_hp)
    game.owned_mounts["hbay"] = true
    game._spawn_owned_mount("hbay")
    var ride11 = HorseRide.new(game)
    game.horse_ride = ride11
    ride11.enable()
    expect(bool(ride11.mounts.has("hbay")), "real HorseRide converts spawned owned mount for hp-block test")
    var body11: Node3D = ride11.mounts["hbay"]["body"]
    game.player.position = chop_pos + Vector3(0.0, 0.0, 1.0)
    body11.global_position = game.player.global_position + Vector3(1.0, 0.0, 0.0)
    game.player_hp = 0.0
    game._talk_near_v51()
    expect(ride11.mounted == "" and not bool(game.village_talk_v51.get("dialog_open", true)) and not bool(chop_np.get("talking", true)), "real toggle hp<=0 block consumes talk press without mounting or talking (part-002.txt:677)")
    game.player_hp = hp_before11
    game.horse_ride = horse_before11
    ride11.unregister("hbay")
    var actor11: Node = game.mount_actors.get("hbay")
    if actor11 != null:
        actor11.queue_free()
        game.mount_actors.erase("hbay")
    game.owned_mounts.erase("hbay")

    # Batch 18 (#7 slice 1): unified talkNear selection + VWORK.near
    # guards. Source part-001.txt:3862-3863 lineFor vw priority,
    # :3874-3877 talkNear (regular scan shrinks bd, VWORK.near override),
    # :4083 ?v50e=0 (NOE), :4157-4158 np vw flag + near() guards.
    # Godot: _talk_line_for_v51 (regular branch is an explicit blocked
    # "" marker, no name/job/mem/shop counterpart), _v51_near extracted
    # from _talk_near_v51, _talk_near_unified pure selection over the real
    # civilian/guard arrays. Regular dialog-open stays blocked (below).
    var npd18: Dictionary = game._v51_make_np("W_Carry")
    expect(bool(npd18.get("vw", false)), "batch18 np factory marks vw true (part-001.txt:4157)")
    var line18: String = game._talk_line_for_v51(npd18, "W_Carry")
    expect(line18 == "يعطيك العافية! هالفاس لقطع الحطب، الشتوية قربت.", "batch18 lineFor vw returns first W_Carry SAY line (part-001.txt:3862-3863)")
    expect(int(npd18.get("li", -1)) == 1, "batch18 lineFor vw advances li to 1")
    npd18["vw"] = false
    expect(game._talk_line_for_v51(npd18, "W_Carry") == "" and int(npd18.get("li", -1)) == 1, "batch18 lineFor non-vw returns blocked empty marker without advancing li (part-001.txt:3864-3872 no Godot equivalent)")
    var ppos18 := Vector2(chop_pos.x, chop_pos.z + 1.0)
    game.player.position = chop_pos + Vector3(0.0, 0.0, 1.0)
    var near18: Dictionary = game._v51_near(ppos18.x, ppos18.y, 3.8)
    expect(String(near18.get("clip", "")) == "W_Chop", "batch18 _v51_near within 3.8 returns W_Chop")
    expect(game._v51_near(ppos18.x, ppos18.y, 0.5).is_empty(), "batch18 _v51_near within 0.5 returns empty")
    expect(bool(game.enable_village_talk_v51_near), "batch18 near switch defaults true (source NOE absent)")
    game.enable_village_talk_v51_near = false
    expect(game._v51_near(ppos18.x, ppos18.y, 3.8).is_empty(), "batch18 near switch false returns empty (part-001.txt:4083 NOE)")
    game._talk_near_v51()
    expect(not bool(game.village_talk_v51.get("dialog_open", true)), "batch18 near switch false keeps production talkNear closed")
    game.enable_village_talk_v51_near = true
    var chop_vis18: Node3D = talk_rec.get("visual") as Node3D
    if chop_vis18 != null:
        chop_vis18.visible = false
    expect(String(game._v51_near(ppos18.x, ppos18.y, 3.8).get("clip", "")) != "W_Chop", "batch18 invisible W_Chop visual skipped by _v51_near (part-001.txt:4158)")
    game._talk_near_v51()
    expect(bool(game.village_talk_v51.get("dialog_open", false)) and String(game.village_talk_v51.get("current_clip", "")) == "K_Idle", "batch18 production talkNear opens next visible K_Idle when W_Chop visual invisible")
    game._close_village_dialog_v51()
    if chop_vis18 != null:
        chop_vis18.visible = true
    chop_np["dead"] = true
    expect(String(game._v51_near(ppos18.x, ppos18.y, 3.8).get("clip", "")) != "W_Chop", "batch18 dead W_Chop skipped by _v51_near")
    chop_np["dead"] = false
    chop_body.visible = false
    expect(String(game._v51_near(ppos18.x, ppos18.y, 3.8).get("clip", "")) != "W_Chop", "batch18 invisible W_Chop body skipped by _v51_near (part-001.txt:4158)")
    chop_body.visible = true
    var chop_parent18: Node = chop_body.get_parent()
    if chop_parent18 != null:
        chop_parent18.remove_child(chop_body)
    expect(String(game._v51_near(ppos18.x, ppos18.y, 3.8).get("clip", "")) != "W_Chop", "batch18 out-of-tree W_Chop body skipped by _v51_near")
    if chop_parent18 != null:
        chop_parent18.add_child(chop_body)
    expect(chop_body != null and chop_body.is_inside_tree(), "batch18 W_Chop body re-added inside tree after out-of-tree guard test")
    var civs18: Array = game.civilians
    var grd18: Array = game.guards
    var civ0_18: Dictionary = civs18[0] if civs18.size() > 0 else {}
    var grd0_18: Dictionary = grd18[0] if grd18.size() > 0 else {}
    var civ_b18: Node3D = _body_of(civ0_18)
    var grd_b18: Node3D = _body_of(grd0_18)
    expect(civs18.size() > 0 and grd18.size() > 0, "batch18 real civilian and guard registries are non-empty")
    var civ_pos18: Vector3 = civ_b18.position if civ_b18 != null else Vector3.ZERO
    var grd_pos18: Vector3 = grd_b18.position if grd_b18 != null else Vector3.ZERO
    var civ_sleep18: bool = bool(civ0_18.get("sleeping", false))
    var grd_dead18: bool = bool(grd0_18.get("dead", false))
    var civ_vis18: Node3D = civ0_18.get("visual") as Node3D
    var civ_vis_visible18: bool = civ_vis18.visible if civ_vis18 != null else true
    if civ_b18 != null:
        civ_b18.position = Vector3(ppos18.x + 2.0, civ_pos18.y, ppos18.y)
    var u18: Dictionary = game._talk_near_unified(ppos18, civs18, "civilian")
    expect(String(u18.get("kind", "")) == "v51", "batch18 unified: civilian at 2m loses to nearer VWORK (part-001.txt:3877)")
    expect(String((u18.get("record", {}) as Dictionary).get("clip", "")) == "W_Chop" and is_equal_approx(float(u18.get("distance", -1.0)), 1.0), "batch18 unified: civilian at 2m returns W_Chop at 1m")
    if civ_b18 != null:
        civ_b18.position = Vector3(ppos18.x + 0.5, civ_pos18.y, ppos18.y)
    u18 = game._talk_near_unified(ppos18, civs18, "civilian")
    expect(String(u18.get("kind", "")) == "regular", "batch18 unified: civilian at 0.5m beats VWORK at 1m")
    expect(String(u18.get("source", "")) == "civilian" and is_equal_approx(float(u18.get("distance", -1.0)), 0.5) and u18.get("record") == civ0_18, "batch18 unified: civilian winner source/record/distance")
    if civ_b18 != null:
        civ_b18.position = civ_pos18
    if grd_b18 != null:
        grd_b18.position = Vector3(ppos18.x + 0.5, grd_pos18.y, ppos18.y)
    u18 = game._talk_near_unified(ppos18, grd18, "guard")
    expect(String(u18.get("kind", "")) == "regular", "batch18 unified: guard at 0.5m beats VWORK at 1m")
    expect(String(u18.get("source", "")) == "guard" and is_equal_approx(float(u18.get("distance", -1.0)), 0.5) and u18.get("record") == grd0_18, "batch18 unified: guard winner source/record/distance")
    grd0_18["dead"] = true
    u18 = game._talk_near_unified(ppos18, grd18, "guard")
    expect(String(u18.get("kind", "")) == "v51" and String((u18.get("record", {}) as Dictionary).get("clip", "")) == "W_Chop", "batch18 unified: dead guard skipped, VWORK wins")
    grd0_18["dead"] = grd_dead18
    if grd_b18 != null:
        grd_b18.position = grd_pos18
    if civ_b18 != null:
        civ_b18.position = Vector3(ppos18.x + 0.5, civ_pos18.y, ppos18.y)
    civ0_18["sleeping"] = true
    u18 = game._talk_near_unified(ppos18, civs18, "civilian")
    expect(String(u18.get("kind", "")) == "v51", "batch18 unified: sleeping civilian skipped, VWORK wins (part-001.txt:3876)")
    civ0_18["sleeping"] = civ_sleep18
    if civ_vis18 != null:
        civ_vis18.visible = false
    u18 = game._talk_near_unified(ppos18, civs18, "civilian")
    expect(String(u18.get("kind", "")) == "v51", "batch18 unified: invisible civilian visual skipped, VWORK wins")
    if civ_vis18 != null:
        civ_vis18.visible = civ_vis_visible18
    if civ_b18 != null:
        civ_b18.position = Vector3(ppos18.x + 2.0, civ_pos18.y, ppos18.y)
    game.enable_village_talk_v51_near = false
    u18 = game._talk_near_unified(ppos18, civs18, "civilian")
    expect(String(u18.get("kind", "")) == "regular", "batch18 unified: near switch false makes VWORK override unavailable, civilian at 2m wins")
    game.enable_village_talk_v51_near = true
    expect(game._talk_near_unified(Vector2(1000.0, 1000.0), civs18, "civilian").is_empty(), "batch18 unified: far position returns empty")
    u18 = game._talk_near_unified(ppos18, [], "civilian")
    expect(String(u18.get("kind", "")) == "v51", "batch18 unified: empty regular array returns VWORK winner")
    if civ_b18 != null:
        civ_b18.position = civ_pos18
    if grd_b18 != null:
        grd_b18.position = grd_pos18
    expect(bool(game.enable_village_talk_v51_near) and civ_b18 != null and civ_b18.position == civ_pos18 and grd_b18 != null and grd_b18.position == grd_pos18, "batch18 unified test state restored (switch on, civilian/guard positions restored)")

    print("VILLAGE_VWORK_SMOKE failures=", failures)
    quit(0 if failures == 0 else 1)
