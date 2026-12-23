extends SceneTree
var game
var failures := 0
func expect(ok: bool, name: String) -> void:
 if ok: print("PASS ", name)
 else: failures += 1; push_error(name)
func find_button(node:Node, label:String)->Button:
 if node is Button and node.text==label: return node
 for c in node.get_children():
  var b=find_button(c,label)
  if b: return b
 return null
func _initialize(): call_deferred("run")
func run():
 print("ANDROID_SMOKE_PHASE load_scene")
 var scene := ResourceLoader.load("res://scenes/main.tscn", "PackedScene") as PackedScene
 if scene == null:
  push_error("main scene unavailable; import the project before running smoke tests"); quit(1); return
 print("ANDROID_SMOKE_PHASE instantiate_scene")
 game=scene.instantiate()
 var script := (game.get_script() as Script) if game != null else null
 if script == null or not script.can_instantiate():
  push_error("main scene script unavailable; check import and parse errors above"); quit(1); return
 var detail_mode := "--world-detail" in OS.get_cmdline_user_args()
 var tab_mode := "--tab-kit" in OS.get_cmdline_user_args()
 game.enable_tab_kit=tab_mode
 if detail_mode:
  game.enable_source_chunk_stream_v84=true
  game.enable_source_world_detail_v84=true
 else:
  expect(not game.enable_source_chunk_stream_v84 and not game.enable_source_world_detail_v84, "world detail is off by default")
 print("ANDROID_SMOKE_PHASE enter_tree detail=", detail_mode)
 root.add_child(game)
 print("ANDROID_SMOKE_PHASE scene_ready")
 if detail_mode:
  var stream: Node = game.get_node_or_null("SourceChunkStreamV84")
  expect(stream != null and stream.details != null, "main scene initializes opted-in V84 detail")
  expect(is_equal_approx(game._terrain_height(10.0,-20.0), game._sampled_city_height(10.0,-20.0)), "sampled city placement height unchanged")
 else:
  expect(game.has_node("SampledTerrain") and not game.has_node("SourceChunkStreamV84"), "default still uses sampled city")
 await physics_frame
 await physics_frame
 game.set_physics_process(false)
 if game.player == null or game.bandit == null:
  push_error("main scene did not initialize player and bandit"); quit(1); return
 if detail_mode:
  var stream: Node = game.get_node_or_null("SourceChunkStreamV84")
  if stream != null and stream.details != null:
   var spawn := Vector3(0.0, game._sampled_city_height(0.0,110.0),110.0)
   var ray := PhysicsRayQueryParameters3D.create(spawn+Vector3.UP*10.0,spawn-Vector3.UP*10.0,1,[game.player.get_rid()])
   var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
   var body := hit.get("collider") as Node
   expect(body != null and body.get_parent()==stream, "player spawn ray hits detail stream terrain")
   if body != null:
    expect(absf(hit.position.y-spawn.y)<0.25, "streamed spawn remains within 25 cm of sampled city height")
 var house := game.get_node_or_null("House_A_nhA_2") as Node3D
 var collider: StaticBody3D = house.get_node_or_null("HouseCollision") as StaticBody3D if house else null
 expect(collider != null, "city house collider exists")
 if collider:
  var box_node: CollisionShape3D
  for child in collider.get_children():
   if child is CollisionShape3D and child.shape is BoxShape3D and not child.disabled:
    box_node = child
    break
  expect(box_node != null, "city house has an active collision box")
  if box_node:
   var box := box_node.shape as BoxShape3D
   var center := box_node.global_position
   var origin := box_node.to_global(Vector3(box.size.x * 0.5 + 0.15, 0.0, 0.0))
   var query := PhysicsRayQueryParameters3D.create(origin, center, 2)
   query.exclude = [game.player.get_rid()]
   var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
   expect(hit.get("collider") == collider, "physics ray hits exact city house collider")
 print("TEST_START player=",game.player.global_position," bandit=",game.bandit.global_position)
 if tab_mode:
  var hud: GameHUD = game.tab_hud
  expect(hud != null and not hud.demo_mode and hud.root_control.layout_direction==Control.LAYOUT_DIRECTION_RTL,"Tab HUD mounts in gameplay with RTL and no demo")
  var stats: Dictionary = game.tab_audio.get_stats()
  expect(stats.catalog_events==7 and stats.loaded_clips==22,"Tab audio loads 7 events and all 22 clips")
  expect(hud.minimap.player_xz.is_equal_approx(Vector2(game.player.position.x,game.player.position.z)+Vector2(float(game.terrain_data.city[0]),float(game.terrain_data.city[1]))),"minimap uses translated source coordinates")
  var move_touch := InputEventScreenTouch.new()
  move_touch.index=1; move_touch.position=hud.joystick.size*0.5+Vector2(40,0); move_touch.pressed=true
  hud.joystick._gui_input(move_touch)
  expect(hud.get_move_vector().x>0.5,"Tab joystick sets positive x")
  var move_drag := InputEventScreenDrag.new()
  move_drag.index=1; move_drag.relative=Vector2(22,4)
  game._unhandled_input(move_drag)
  expect(is_zero_approx(game.yaw),"joystick finger does not move camera")
  var camera_touch := InputEventScreenTouch.new()
  camera_touch.index=2; camera_touch.pressed=true
  game._unhandled_input(camera_touch)
  var camera_drag := InputEventScreenDrag.new()
  camera_drag.index=2; camera_drag.relative=Vector2(50,20)
  game._unhandled_input(camera_drag)
  expect(not is_zero_approx(game.yaw) and hud.get_move_vector().x>0.5,"second touch moves camera while joystick remains active")
  move_touch.pressed=false;hud.joystick._gui_input(move_touch)
  camera_touch.pressed=false;game._input(camera_touch)
  expect(hud.get_move_vector()==Vector2.ZERO and game.tab_camera_finger==-1,"joystick and camera release independently")
  hud.btn_jump.pressed.emit()
  expect(game.jump_requested,"Tab jump maps to game")
  game.jump_requested=false
  hud.btn_attack.pressed.emit()
  expect(game.attack_requested,"Tab attack maps to game")
  game.attack_requested=false
  var initial_zoom := hud.minimap.view_radius_meters
  hud.btn_map.pressed.emit()
  expect(hud.minimap.view_radius_meters!=initial_zoom,"Tab map button changes minimap zoom")
  hud.btn_bag.pressed.emit()
  expect(game.shop_panel.visible,"Tab bag opens existing inventory")
  game.shop_panel.hide()
  game.player_hp=73.0
  game._tick_tab_kit(0.0)
  expect(hud.hp_value_label.text=="73 / 100","Tab HUD reads real health")
 else:
  var forward=find_button(game,"F")
  var attack=find_button(game,"ATTACK")
  var jump=find_button(game,"JUMP")
  if not forward or not attack or not jump:
   push_error("missing required controls");quit(1);return
  forward.emit_signal("button_down")
  expect(game.held.forward, "move button down")
  forward.emit_signal("button_up")
  expect(not game.held.forward, "move button up")
  jump.emit_signal("button_down")
  expect(game.jump_requested, "jump button")
  game.jump_requested=false
  attack.emit_signal("button_down")
  expect(game.attack_requested, "attack button")
  game.attack_requested=false
  var t=InputEventScreenTouch.new();t.pressed=true;t.position=Vector2(400,300);game._input(t)
  var d=InputEventScreenDrag.new();d.position=Vector2(450,320);game._input(d)
  expect(not is_zero_approx(game.yaw), "synthetic touch drag moves camera")
 game.bandit.global_position=game.player.global_position+Vector3(0,0,-1)
 game.bandit_attack_cd=0;game.player_hp=100
 game._update_combat(0.01)
 expect(is_equal_approx(game.player_hp, 93.0), "bandit actual attack deducts seven HP")
 game._update_combat(0.05)
 expect(is_equal_approx(game.player_hp, 93.0), "bandit cooldown prevents duplicate damage")
 var lethal: Dictionary = game._bandit_hurt_player(999.0, {})
 expect(lethal.player.hp == 0.0 and lethal.player.dead, "lethal damage clamps player HP and reports death")
 var dead_hit: Dictionary = game._bandit_hurt_player(7.0, {})
 expect(dead_hit.applied_damage == 0.0, "dead player takes no further damage")
 game.player_hp = 100.0
 game.bandit_attack_cd=100;game.bandit_hp=70;game.yaw=0
 game._begin_player_attack()
 game._update_combat(0.3)
 expect(is_equal_approx(game.bandit_hp, 70.0), "melee windup not applied early")
 game._update_combat(0.0001)
 expect(is_equal_approx(game.bandit_hp, 58.0), "player melee applies twelve HP after windup")
 # Batch 10 (#2 slice 1): bandit-camp data model only - pure factories,
 # never called from production; member<->camp dictionary cycle as source.
 var camp_b10: Dictionary = game._make_bandit_camp_record(123.0, -456.0, Vector2(7.0, 8.0))
 var mem_b10: Dictionary = game._make_bandit_member_record(camp_b10, 1, "viking")
 expect(game.enable_bandit_camps == false, "bandit camps kill switch off by default")
 expect(game.bandit_camps.is_empty(), "bandit_camps starts empty")
 expect(game.bandit_camp_members.is_empty(), "bandit_camp_members starts empty")
 expect(game.BANDIT_CAMP_GROUPS == 2 and game.BANDIT_CAMP_MEMBERS_MIN == 1 and game.BANDIT_CAMP_MEMBERS_MAX == 2 and is_equal_approx(game.BANDIT_CAMP_SIGHT_DAY, 18.0) and is_equal_approx(game.BANDIT_CAMP_SIGHT_NIGHT, 10.0) and is_equal_approx(game.BANDIT_CAMP_R, 26.0) and is_equal_approx(game.BANDIT_CAMP_VIL_KEEP, 240.0) and is_equal_approx(game.BANDIT_CAMP_VIL_DIST, 380.0) and is_equal_approx(game.BANDIT_CAMP_MOVE_MIN, 700.0) and is_equal_approx(game.BANDIT_CAMP_GAP, 500.0) and is_equal_approx(game.BANDIT_CAMP_STEAL, 0.2) and is_equal_approx(game.BANDIT_CAMP_FLEE_TIME, 12.0) and is_equal_approx(game.BANDIT_CAMP_GUARD_DPS, 16.0) and is_equal_approx(game.BANDIT_CAMP_GUARD_R, 20.0) and is_equal_approx(game.BANDIT_CAMP_LOST_TIME, 6.0) and is_equal_approx(game.BANDIT_MAX_HP, 70.0), "bandit camp constants mirror BAN (existing BANDIT_* kept)")
 expect(game._bandit_camp_member_count(0.0) == 1, "bandit camp member count edge 0.0 -> MIN")
 expect(game._bandit_camp_member_count(0.4999) == 1, "bandit camp member count edge 0.4999 -> MIN")
 expect(game._bandit_camp_member_count(0.5) == 2, "bandit camp member count edge 0.5 -> MAX")
 expect(game._bandit_camp_member_count(0.9999) == 2, "bandit camp member count edge 0.9999 -> MAX")
 expect(is_equal_approx(float(camp_b10["x"]), 123.0) and is_equal_approx(float(camp_b10["z"]), -456.0) and camp_b10["amb"] == Vector2(7.0, 8.0) and is_equal_approx(float(camp_b10["lostT"]), 0.0) and camp_b10["pendingMove"] == false and camp_b10["alert"] == false and camp_b10["robbed"] == false, "bandit camp record scalar fields mirror source :5043")
 expect(camp_b10["group"] == null and (camp_b10["members"] as Array).is_empty(), "bandit camp record group null and members empty")
 expect(is_equal_approx(float(mem_b10["hp"]), 70.0) and is_equal_approx(float(mem_b10["maxHp"]), 70.0) and mem_b10["dead"] == false and is_equal_approx(float(mem_b10["deadT"]), 0.0) and is_equal_approx(float(mem_b10["deadA"]), 0.0) and mem_b10["kind"] == "viking", "bandit member record hp/dead/kind mirror banMake")
 expect(is_equal_approx(float(mem_b10["x"]), 123.0) and is_equal_approx(float(mem_b10["z"]), -456.0) and is_equal_approx(float(mem_b10["homeX"]), 123.0) and is_equal_approx(float(mem_b10["homeZ"]), -456.0) and is_equal_approx(float(mem_b10["hideX"]), 123.0) and is_equal_approx(float(mem_b10["hideZ"]), -456.0) and int(mem_b10["ph"]) == 1 and is_equal_approx(float(mem_b10["y"]), 0.0) and mem_b10["mv"] == false and is_equal_approx(float(mem_b10["fleeT"]), 0.0), "bandit member record position/home/hide/ph mirror banMake")
 camp_b10["members"].append(mem_b10)
 game.bandit_camps.append(camp_b10)
 game.bandit_camp_members.append(mem_b10)
 mem_b10["hp"] = 42.0
 camp_b10["robbed"] = true
 expect(is_equal_approx(float((camp_b10["members"] as Array)[0]["hp"]), 42.0) and mem_b10["camp"]["robbed"] == true, "bandit member/camp share references both ways")
 game.bandit_camps.clear()
 game.bandit_camp_members.clear()
 camp_b10["members"].clear()
 expect(game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty() and (camp_b10["members"] as Array).is_empty(), "bandit camp registries clear cleanly")
 # Batch 13 (#2 slice 2): placement/layout/prop descriptors, pure and
 # never called from production; source-world frame, samples injected.
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit camps still default-off with empty registries")
 var city_b13 := Vector2(28.0, -607.0)
 var zone_b13 := 600.0
 var good_h_b13 := func(_x: float, _z: float) -> float: return 10.0
 var low_h_b13 := func(x: float, _z: float) -> float: return 0.4 if x < 1.0 else 10.0
 var good_r_b13 := func(_x: float, _z: float) -> Array: return [0.0, 0.95, 0.05, 0.0, 0.0, 0.0]
 var neg_forest_b13 := func(x: float, _z: float) -> Array: return [0.0, 0.5, 0.5, 0.0, 0.0, 0.0] if x < 0.0 else [0.0, 0.95, 0.05, 0.0, 0.0, 0.0]
 var neg_h_b13 := func(x: float, _z: float) -> float: return 50.0 if x < 0.0 else 10.0
 var good_c_b13 := func(_x: float, _z: float) -> float: return 300.0
 var neg_c_b13 := func(x: float, _z: float) -> float: return 100.0 if x < 0.0 else 300.0
 expect(game._bandit_near_village(Vector2(28.0, 372.0), 380.0, city_b13, zone_b13, []) and not game._bandit_near_village(Vector2(28.0, 373.0), 380.0, city_b13, zone_b13, []), "bandit near city zone boundary CITY_ZONE_R+r strict")
 expect(game._bandit_near_village(Vector2(1000.0, 1379.0), 380.0, city_b13, zone_b13, [{"x": 1000.0, "z": 1000.0, "city": false}]) and not game._bandit_near_village(Vector2(1000.0, 1380.0), 380.0, city_b13, zone_b13, [{"x": 1000.0, "z": 1000.0, "city": false}]) and not game._bandit_near_village(Vector2(2000.0, 2000.0), 380.0, city_b13, zone_b13, [{"x": 2000.0, "z": 2000.0, "city": true}]), "bandit near village strict radius and city-flagged entries skipped")
 var roads_b13 := [[0.0, 100.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 70.0, 0.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 171.0, 0.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 0.0, 69.0]]
 var roads_fc_b13 := [[-2100.0, -2000.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 2100.0, 2000.0]]
 var far_city_b13 := Vector2(5000.0, 5000.0)
 var amb_cands_b13: Array = game._bandit_ambush_candidates(Vector2.ZERO, roads_b13, far_city_b13, zone_b13, [], good_h_b13)
 expect(amb_cands_b13.size() == 2 and amb_cands_b13[0] == Vector2(0, 100) and amb_cands_b13[1] == Vector2(70, 0), "bandit ambush candidates road step8 distance 70..170")
 var low_cands_b13: Array = game._bandit_ambush_candidates(Vector2.ZERO, roads_b13, far_city_b13, zone_b13, [], low_h_b13)
 expect(low_cands_b13.size() == 1 and low_cands_b13[0] == Vector2(70, 0), "bandit ambush candidates reject height below 0.5")
 var vil_cands_b13: Array = game._bandit_ambush_candidates(Vector2.ZERO, roads_b13, far_city_b13, zone_b13, [{"x": 0.0, "z": 300.0, "city": false}], good_h_b13)
 expect(vil_cands_b13.size() == 1 and vil_cands_b13[0] == Vector2(70, 0), "bandit ambush candidates reject near village VIL_KEEP")
 expect(game._bandit_pick_ambush(amb_cands_b13, 0.0) == Vector2(0, 100) and game._bandit_pick_ambush(amb_cands_b13, 0.9999) == Vector2(70, 0) and game._bandit_pick_ambush([], 0.5) == null, "bandit ambush pick edges and empty null")
 var r2000_b13 := (2000.0 / 4500.0 + 1.0) * 0.5
 var rm2000_b13 := (-2000.0 / 4500.0 + 1.0) * 0.5
 var site_b13: Variant = game._bandit_find_camp_site([r2000_b13, r2000_b13, 0.0], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, good_r_b13, good_c_b13)
 expect(site_b13 != null and is_equal_approx(float(site_b13["x"]), 2000.0) and is_equal_approx(float(site_b13["z"]), 2000.0) and site_b13["amb"] == Vector2(2100.0, 2000.0), "bandit find camp accepts forest/height/coast/village-gap gates and picks road ambush")
 var site2_b13: Variant = game._bandit_find_camp_site([0.0, 0.0, r2000_b13, r2000_b13, 0.0], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, neg_forest_b13, good_c_b13)
 expect(site2_b13 != null and is_equal_approx(float(site2_b13["x"]), 2000.0), "bandit find camp rejects forest weight below 0.9 then accepts next try")
 site2_b13 = game._bandit_find_camp_site([0.0, 0.0, r2000_b13, r2000_b13, 0.0], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, neg_h_b13, good_r_b13, good_c_b13)
 expect(site2_b13 != null and is_equal_approx(float(site2_b13["x"]), 2000.0), "bandit find camp rejects height above 40 then accepts next try")
 site2_b13 = game._bandit_find_camp_site([0.0, 0.0, r2000_b13, r2000_b13, 0.0], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, good_r_b13, neg_c_b13)
 expect(site2_b13 != null and is_equal_approx(float(site2_b13["x"]), 2000.0), "bandit find camp rejects coast below 200 then accepts next try")
 site2_b13 = game._bandit_find_camp_site([r2000_b13, r2000_b13, rm2000_b13, rm2000_b13, 0.0], [{"x": 2000.0, "z": 2000.0}], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, good_r_b13, good_c_b13)
 expect(site2_b13 != null and is_equal_approx(float(site2_b13["x"]), -2000.0) and site2_b13["amb"] == Vector2(-2100.0, -2000.0), "bandit find camp rejects existing camp gap below 500 then accepts next try")
 site2_b13 = game._bandit_find_camp_site([r2000_b13, r2000_b13, rm2000_b13, rm2000_b13, 0.0], [], null, Vector2(2000.0, 2000.0), 700.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, good_r_b13, good_c_b13)
 expect(site2_b13 != null and is_equal_approx(float(site2_b13["x"]), -2000.0), "bandit find camp rejects within min_from then accepts next try")
 site2_b13 = game._bandit_find_camp_site([r2000_b13, r2000_b13, rm2000_b13, rm2000_b13, 0.0], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [{"x": 2000.0, "z": 2000.0, "city": false}], roads_fc_b13, good_h_b13, good_r_b13, good_c_b13)
 expect(site2_b13 != null and is_equal_approx(float(site2_b13["x"]), -2000.0), "bandit find camp rejects near village CAMP_VIL then accepts next try")
 expect(game._bandit_find_camp_site([0.5], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, good_r_b13, good_c_b13) == null and game._bandit_find_camp_site([], [], null, Vector2.ZERO, 0.0, city_b13, zone_b13, [], roads_fc_b13, good_h_b13, good_r_b13, good_c_b13) == null, "bandit find camp exhausted random queue returns null")
 var camp_b13: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 camp_b13["members"].append(game._make_bandit_member_record(camp_b13, 0, "viking"))
 camp_b13["members"].append(game._make_bandit_member_record(camp_b13, 1, "berserk"))
 game._bandit_layout_camp(camp_b13, [], false)
 var mem0_b13: Dictionary = (camp_b13["members"] as Array)[0]
 var mem1_b13: Dictionary = (camp_b13["members"] as Array)[1]
 expect(absf(float(mem0_b13["homeX"]) - 4.5) < 0.01 and absf(float(mem0_b13["homeZ"])) < 0.01 and absf(float(mem0_b13["hideX"]) - 93.0) < 0.001 and absf(float(mem0_b13["hideZ"]) + 1.7) < 0.001 and absf(float(mem1_b13["homeX"]) + 4.5) < 0.01 and absf(float(mem1_b13["hideX"]) - 93.0) < 0.001 and absf(float(mem1_b13["hideZ"]) - 1.7) < 0.001, "bandit layout homes radius 4.5 and hides back7/off3.4 without tree snap")
 game._bandit_layout_camp(camp_b13, [Vector2(93.0, 0.0)], true)
 expect(is_equal_approx(float(mem0_b13["hideX"]), 93.0) and is_equal_approx(float(mem0_b13["hideZ"]), 0.0) and is_equal_approx(float(mem1_b13["hideZ"]), 0.0), "bandit layout snaps hides to nearest tree within 7 when tree_ready passed")
 game.bandit_camp_tree_done = true
 game._bandit_layout_camp(camp_b13, [Vector2(93.0, 0.0)], false)
 expect(is_equal_approx(float(mem0_b13["hideZ"]), 0.0), "bandit layout snaps hides when bandit_camp_tree_done")
 game.bandit_camp_tree_done = false
 expect(game._bandit_tree_near(Vector2(0, 0), 7.0, [Vector2(7, 0), Vector2(3, 0)]) == Vector2(3, 0) and game._bandit_tree_near(Vector2(0, 0), 7.0, [Vector2(7, 0)]) == null, "bandit tree near strict radius and nearest")
 var props_b13: Array = game._bandit_camp_prop_layout()
 expect(props_b13.size() == 4 and props_b13[0]["key"] == "tent" and is_equal_approx(float(props_b13[0]["height"]), 2.3) and props_b13[0]["pos"] == Vector3(-3.6, 0.0, -2.4) and is_equal_approx(float(props_b13[0]["rotY"]), 0.5) and props_b13[1]["key"] == "tent" and is_equal_approx(float(props_b13[1]["height"]), 2.1) and props_b13[1]["pos"] == Vector3(3.8, 0.0, -1.6) and is_equal_approx(float(props_b13[1]["rotY"]), -0.7), "bandit camp tent descriptors mirror banBuildCamp")
 expect(props_b13[2]["key"] == "campfire" and is_equal_approx(float(props_b13[2]["height"]), 0.7) and props_b13[2]["pos"] == Vector3(0.0, 0.0, 0.2) and props_b13[3]["key"] == "fire" and is_equal_approx(float(props_b13[3]["height"]), 1.0) and props_b13[3]["pos"] == Vector3(0.0, 0.15, 0.2), "bandit camp campfire/fire descriptors mirror banBuildCamp")
 expect(is_equal_approx(game._bandit_prop_scale(2.3, 1.15), 2.0) and is_equal_approx(game._bandit_prop_scale(0.7, 0.0), 0.7) and is_equal_approx(game._bandit_prop_scale(1.0, 4.0), 0.25), "bandit prop scale h/bounds with zero fallback to 1")
 print("ANDROID_BASE_SMOKE failures=", failures)
 quit(1 if failures else 0)
