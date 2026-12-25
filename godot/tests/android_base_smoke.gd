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
 # Batch 14 (#2 slice 3): alert/movement logic on pure records only -
 # injected day/player/samples; death/guard/hit/steal parts excluded.
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty() and game.bandit_camp_tree_done == false, "bandit camps still default-off before slice 3 checks")
 expect(game._bandit_is_day(5.999) == false and game._bandit_is_day(6.0) and game._bandit_is_day(18.999) and game._bandit_is_day(19.0) == false and game._bandit_is_day(0.0) == false, "bandit day flag is ENV.T >=6 and <19")
 expect(is_equal_approx(game._bandit_angle_lerp(0.0, 1.0, 0.5), 0.5) and absf(game._bandit_angle_lerp(3.0, -3.0, 1.0) - 3.283185307179586) < 0.001, "bandit angle lerp takes shortest arc like aLerp")
 var good_h_b14 := func(_x: float, _z: float) -> float: return 10.0
 var low_h_b14 := func(_x: float, _z: float) -> float: return 0.4
 var edge_h_b14 := func(_x: float, _z: float) -> float: return 0.5
 var far_city_b14 := Vector2(5000.0, 5000.0)
 var zone_b14 := 600.0
 var campA_b14: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memA_b14: Dictionary = game._make_bandit_member_record(campA_b14, 0, "viking")
 memA_b14["x"] = 200.0
 campA_b14["members"].append(memA_b14)
 game._bandit_update_camp_alert(campA_b14, Vector2(25.0, 0.0), false, true, 0.1)
 expect(campA_b14["alert"] == true and is_equal_approx(float(campA_b14["lostT"]), 0.0), "bandit camp alert set inside CAMP_R 26")
 var campB_b14: Dictionary = game._make_bandit_camp_record(1050.0, 0.0, Vector2(1100.0, 0.0))
 var memB_b14: Dictionary = game._make_bandit_member_record(campB_b14, 0, "viking")
 memB_b14["x"] = 1000.0
 campB_b14["members"].append(memB_b14)
 game._bandit_update_camp_alert(campB_b14, Vector2(1017.0, 0.0), false, true, 0.1)
 expect(campB_b14["alert"] == true, "bandit alert set by member sight 17m by day")
 campB_b14["alert"] = false
 game._bandit_update_camp_alert(campB_b14, Vector2(1017.0, 0.0), false, false, 0.1)
 expect(campB_b14["alert"] == false, "bandit no alert at 17m by night (sight 10)")
 game._bandit_update_camp_alert(campB_b14, Vector2(1009.0, 0.0), false, false, 0.1)
 expect(campB_b14["alert"] == true, "bandit alert set by member sight 9m by night")
 campB_b14["alert"] = false
 campB_b14["lostT"] = 0.0
 game._bandit_update_camp_alert(campB_b14, Vector2(1018.0, 0.0), false, true, 0.1)
 expect(campB_b14["alert"] == false, "bandit no alert at exactly sight-day 18m (strict)")
 memB_b14["dead"] = true
 game._bandit_update_camp_alert(campB_b14, Vector2(1009.0, 0.0), false, false, 0.1)
 expect(campB_b14["alert"] == false, "bandit dead member does not raise alert")
 memB_b14["dead"] = false
 var campC_b14: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(50.0, 0.0))
 campC_b14["alert"] = true
 campC_b14["robbed"] = true
 campC_b14["lostT"] = 5.0
 game._bandit_update_camp_alert(campC_b14, Vector2(70.0, 0.0), false, true, 1.0)
 expect(is_equal_approx(float(campC_b14["lostT"]), 0.0) and campC_b14["alert"] == true, "bandit lostT resets at camp distance exactly 70")
 game._bandit_update_camp_alert(campC_b14, Vector2(71.0, 0.0), false, true, 6.0)
 expect(is_equal_approx(float(campC_b14["lostT"]), 6.0) and campC_b14["alert"] == true and campC_b14["robbed"] == true, "bandit lostT accumulates past 70m and holds at exactly 6")
 game._bandit_update_camp_alert(campC_b14, Vector2(71.0, 0.0), false, true, 0.1)
 expect(campC_b14["alert"] == false and campC_b14["robbed"] == false, "bandit calm clears alert+robbed when lostT passes 6")
 campC_b14["alert"] = true
 campC_b14["lostT"] = 2.0
 game._bandit_update_camp_alert(campC_b14, Vector2(0.0, 0.0), true, true, 1.5)
 expect(is_equal_approx(float(campC_b14["lostT"]), 3.5) and campC_b14["alert"] == true, "bandit lostT accumulates while player dead even at camp")
 game._bandit_update_camp_alert(campC_b14, Vector2(0.0, 0.0), false, true, 0.1)
 expect(is_equal_approx(float(campC_b14["lostT"]), 0.0), "bandit seen again resets lostT to zero")
 var campM_b14: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memM_b14: Dictionary = game._make_bandit_member_record(campM_b14, 0, "viking")
 campM_b14["members"].append(memM_b14)
 memM_b14["homeX"] = 10.0
 memM_b14["homeZ"] = 0.0
 memM_b14["hideX"] = 0.0
 memM_b14["hideZ"] = 20.0
 campM_b14["alert"] = true
 var res_b14: Dictionary = game._bandit_update_one(memM_b14, 1.0, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "chase" and is_equal_approx(float(res_b14["sp"]), 4.8) and absf(float(memM_b14["x"]) - 4.8) < 0.001 and memM_b14["mv"] == true, "bandit alert member chases at speed 4.8")
 expect(absf(float(memM_b14["face"]) + 1.57079632679) < 0.001, "bandit chase facing atan2(-lx,-lz) lands on -PI/2")
 memM_b14["x"] = 0.0
 memM_b14["z"] = 0.0
 memM_b14["face"] = 0.0
 memM_b14["fleeT"] = 0.0
 campM_b14["alert"] = false
 res_b14 = game._bandit_update_one(memM_b14, 1.0, true, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "hide" and is_equal_approx(float(res_b14["sp"]), 2.6) and absf(float(memM_b14["z"]) - 2.6) < 0.001 and memM_b14["mv"] == true, "bandit calm member hides by day at speed 2.6")
 expect(absf(absf(float(memM_b14["face"])) - 3.14159265359) < 0.001, "bandit hide moving facing target lands on PI (atan2(-0,-x) is -PI in source too)")
 memM_b14["x"] = 0.0
 memM_b14["z"] = 20.0
 memM_b14["face"] = 0.0
 res_b14 = game._bandit_update_one(memM_b14, 0.1, true, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "hide" and memM_b14["mv"] == false and is_equal_approx(float(memM_b14["z"]), 20.0), "bandit arrived hide spot stays put (stop 0.8)")
 expect(absf(float(memM_b14["face"]) + 0.8240404599) < 0.001, "bandit arrived hide spot faces ambush point")
 memM_b14["x"] = 0.0
 memM_b14["z"] = 0.0
 memM_b14["face"] = 0.0
 res_b14 = game._bandit_update_one(memM_b14, 1.0, false, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "camp" and is_equal_approx(float(res_b14["sp"]), 2.2) and absf(float(memM_b14["x"]) - 2.2) < 0.001, "bandit calm member returns to camp by night at speed 2.2")
 memM_b14["x"] = 0.0
 memM_b14["z"] = 0.0
 memM_b14["fleeT"] = 12.0
 campM_b14["alert"] = true
 res_b14 = game._bandit_update_one(memM_b14, 1.0, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "home" and is_equal_approx(float(memM_b14["fleeT"]), 11.0) and absf(float(memM_b14["x"]) - 2.2) < 0.001, "bandit fleeing member heads home over chase and fleeT ticks down")
 memM_b14["x"] = 0.0
 memM_b14["z"] = 0.0
 memM_b14["fleeT"] = 0.0
 res_b14 = game._bandit_update_one(memM_b14, 1.0, false, Vector2(10.0, 0.0), true, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "camp" and absf(float(memM_b14["x"]) - 2.2) < 0.001, "bandit alert does not chase a dead player")
 memM_b14["x"] = 0.0
 memM_b14["z"] = 0.0
 campM_b14["alert"] = false
 res_b14 = game._bandit_update_one(memM_b14, 1.0, false, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [{"x": 0.0, "z": 0.0, "city": false}], good_h_b14)
 expect(res_b14["mode"] == "camp" and memM_b14["mv"] == false and is_equal_approx(float(memM_b14["x"]), 0.0), "bandit move into village keep-out is blocked")
 res_b14 = game._bandit_update_one(memM_b14, 1.0, false, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [], low_h_b14)
 expect(memM_b14["mv"] == false and is_equal_approx(float(memM_b14["x"]), 0.0), "bandit move onto height 0.4 is blocked")
 res_b14 = game._bandit_update_one(memM_b14, 1.0, false, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [], edge_h_b14)
 expect(memM_b14["mv"] == false and is_equal_approx(float(memM_b14["x"]), 0.0), "bandit move onto height exactly 0.5 is blocked (strict)")
 memM_b14["dead"] = true
 memM_b14["x"] = 0.0
 res_b14 = game._bandit_update_one(memM_b14, 1.0, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "dead" and is_equal_approx(float(memM_b14["x"]), 0.0) and memM_b14["mv"] == false, "bandit dead member is skipped, not moved")
 memM_b14["dead"] = false
 memM_b14["x"] = 9.0
 memM_b14["z"] = 0.0
 campM_b14["alert"] = true
 res_b14 = game._bandit_update_one(memM_b14, 1.0, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b14["mode"] == "chase" and memM_b14["mv"] == false and is_equal_approx(float(memM_b14["x"]), 9.0), "bandit chase stops inside ATK_R*0.9")
 var campT_b14: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memT_b14: Dictionary = game._make_bandit_member_record(campT_b14, 0, "viking")
 campT_b14["members"].append(memT_b14)
 memT_b14["homeX"] = 999.0
 memT_b14["hideX"] = 999.0
 game.enable_bandit_camps = true
 game.bandit_camps.append(campT_b14)
 game.bandit_camp_members.append(memT_b14)
 game._bandit_update_all(0.1, 12.0, Vector2(1000.0, 1000.0), false, true, [], far_city_b14, zone_b14, [], good_h_b14)
 expect(game.bandit_camp_tree_done == true and absf(float(memT_b14["homeX"]) - 4.5) < 0.01 and absf(float(memT_b14["hideX"]) - 93.0) < 0.001, "bandit update_all raises treeDone once and relayouts camps")
 memT_b14["homeX"] = 999.0
 game._bandit_update_all(0.1, 12.0, Vector2(0.0, 0.0), false, false, [], far_city_b14, zone_b14, [], good_h_b14)
 expect(absf(float(memT_b14["homeX"]) - 999.0) < 0.001 and campT_b14["alert"] == true, "bandit update_all does not relayout after treeDone and sets alert at camp")
 game.bandit_camps.clear()
 game.bandit_camp_members.clear()
 game.bandit_camp_tree_done = false
 game.enable_bandit_camps = false
 expect(game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty() and game.bandit_camp_tree_done == false, "bandit registries cleaned after slice 3 checks")
 # Batch 15 (#2 slice 4): hit-alert / melee cone / chase hit+steal once / flee,
 # injected player gold/bag and member states; hurt()/FX/guard/corpse parts excluded.
 var campH_b15: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(10.0, 0.0))
 var memH_b15: Dictionary = game._make_bandit_member_record(campH_b15, 0, "viking")
 memH_b15["x"] = 5.0
 memH_b15["z"] = 5.0
 campH_b15["members"].append(memH_b15)
 campH_b15["lostT"] = 5.0
 expect(game._bandit_apply_hit(memH_b15, 12.0, 1.2, -0.5) == true and is_equal_approx(float(memH_b15["hp"]), 58.0) and is_equal_approx(float(memH_b15["flash"]), 1.0) and is_equal_approx(float(memH_b15["hitT"]), 0.4) and absf(float(memH_b15["x"]) - 6.2) < 0.001 and absf(float(memH_b15["z"]) - 4.5) < 0.001 and campH_b15["alert"] == true and is_equal_approx(float(campH_b15["lostT"]), 0.0), "bandit apply_hit damages, knocks back and alerts camp like banHit")
 expect(game._bandit_apply_hit(memH_b15, 58.0, 0.0, 0.0) == true and is_equal_approx(float(memH_b15["hp"]), 0.0) and memH_b15["dead"] == true and is_equal_approx(float(memH_b15["deadT"]), 0.0), "bandit apply_hit lethal hit marks dead at zero hp")
 expect(game._bandit_apply_hit(memH_b15, 10.0, 5.0, 5.0) == false and is_equal_approx(float(memH_b15["hp"]), 0.0) and absf(float(memH_b15["x"]) - 6.2) < 0.001, "bandit apply_hit refuses a dead member unchanged")
 var campK_b15: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(10.0, 0.0))
 var memFront_b15: Dictionary = game._make_bandit_member_record(campK_b15, 0, "viking")
 memFront_b15["x"] = 0.0
 memFront_b15["z"] = -2.0
 var memBack_b15: Dictionary = game._make_bandit_member_record(campK_b15, 1, "viking")
 memBack_b15["x"] = 0.0
 memBack_b15["z"] = 2.0
 var memSide_b15: Dictionary = game._make_bandit_member_record(campK_b15, 2, "viking")
 memSide_b15["x"] = 2.0
 memSide_b15["z"] = 0.0
 var memFar_b15: Dictionary = game._make_bandit_member_record(campK_b15, 3, "viking")
 memFar_b15["x"] = 0.0
 memFar_b15["z"] = -5.0
 var memDead_b15: Dictionary = game._make_bandit_member_record(campK_b15, 4, "viking")
 memDead_b15["x"] = 0.0
 memDead_b15["z"] = -1.0
 memDead_b15["dead"] = true
 var hits_b15: int = game._bandit_melee([memFront_b15, memBack_b15, memSide_b15, memFar_b15, memDead_b15], Vector2.ZERO, 0.0, 12.0)
 expect(hits_b15 == 1 and is_equal_approx(float(memFront_b15["hp"]), 58.0) and absf(float(memFront_b15["z"]) + 3.2) < 0.001 and campK_b15["alert"] == true, "bandit melee hits only the alive member in the forward cone with knockback")
 expect(is_equal_approx(float(memBack_b15["hp"]), 70.0) and is_equal_approx(float(memSide_b15["hp"]), 70.0) and is_equal_approx(float(memFar_b15["hp"]), 70.0) and memDead_b15["dead"] == true and is_equal_approx(float(memDead_b15["hp"]), 70.0), "bandit melee misses back, side, far and dead members")
 var campK2_b15: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(10.0, 0.0))
 var memWest_b15: Dictionary = game._make_bandit_member_record(campK2_b15, 0, "viking")
 memWest_b15["x"] = -2.0
 memWest_b15["z"] = 0.0
 var hits2_b15: int = game._bandit_melee([memWest_b15], Vector2.ZERO, PI / 2.0, 12.0)
 expect(hits2_b15 == 1 and is_equal_approx(float(memWest_b15["hp"]), 58.0) and absf(float(memWest_b15["x"]) + 3.2) < 0.001, "bandit melee forward follows player face -sin/-cos")
 var ordered_b15: Array = ["bread", "potion", "cake"]
 var bagR_b15: Dictionary = {"bread": 2, "potion": 1, "cake": 0}
 var rob_b15: Dictionary = game._bandit_rob(100, bagR_b15, ordered_b15, 0.0)
 expect(int(rob_b15["stolen_gold"]) == 20 and int(rob_b15["gold_after"]) == 80 and String(rob_b15["item_id"]) == "bread" and int(bagR_b15["bread"]) == 1, "bandit rob steals 20 percent gold and first owned bag item")
 rob_b15 = game._bandit_rob(10, bagR_b15, ordered_b15, 0.99)
 expect(int(rob_b15["stolen_gold"]) == 5 and int(rob_b15["gold_after"]) == 5 and String(rob_b15["item_id"]) == "potion" and int(bagR_b15["potion"]) == 0, "bandit rob minimum is 5 gold and random pick stays in owned items")
 rob_b15 = game._bandit_rob(0, bagR_b15, ordered_b15, 0.0)
 expect(int(rob_b15["stolen_gold"]) == 0 and int(rob_b15["gold_after"]) == 0 and String(rob_b15["item_id"]) == "bread" and int(bagR_b15["bread"]) == 0, "bandit rob with zero gold still takes one item like banRob")
 var bagEmpty_b15: Dictionary = {}
 rob_b15 = game._bandit_rob(50, bagEmpty_b15, ordered_b15, 0.5)
 expect(int(rob_b15["stolen_gold"]) == 10 and int(rob_b15["gold_after"]) == 40 and String(rob_b15["item_id"]) == "" and bagEmpty_b15.is_empty(), "bandit rob with empty bag steals gold only")
 var campA_b15: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memA_b15: Dictionary = game._make_bandit_member_record(campA_b15, 0, "viking")
 campA_b15["members"].append(memA_b15)
 memA_b15["homeX"] = 10.0
 memA_b15["homeZ"] = 0.0
 memA_b15["hideX"] = 0.0
 memA_b15["hideZ"] = 20.0
 memA_b15["x"] = 0.0
 memA_b15["z"] = 0.0
 campA_b15["alert"] = true
 campA_b15["robbed"] = false
 var bagA_b15: Dictionary = {"bread": 1}
 var res_b15: Dictionary = game._bandit_update_one(memA_b15, 0.1, true, Vector2(2.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 100, bagA_b15, ["bread"], 0.0)
 expect(res_b15["mode"] == "chase" and res_b15["hit_player"] == true and int(res_b15["stolen_gold"]) == 20 and int(res_b15["gold_after"]) == 80 and String(res_b15["stolen_item"]) == "bread" and campA_b15["robbed"] == true and is_equal_approx(float(memA_b15["fleeT"]), 12.0) and is_equal_approx(float(memA_b15["cd"]), 1.4) and is_equal_approx(float(memA_b15["atkT"]), 0.5), "bandit chase in range hits once, robs once and flees")
 expect(int(bagA_b15["bread"]) == 0, "bandit chase rob removes the stolen item from the injected bag")
 res_b15 = game._bandit_update_one(memA_b15, 0.1, true, Vector2(2.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 80, bagA_b15, ["bread"], 0.0)
 expect(res_b15["mode"] == "home" and res_b15["hit_player"] == false and absf(float(memA_b15["fleeT"]) - 11.9) < 0.001, "bandit fleeing member heads home next tick and does not hit again")
 memA_b15["x"] = 0.0
 memA_b15["z"] = 0.0
 memA_b15["fleeT"] = 0.0
 memA_b15["cd"] = 0.0
 campA_b15["alert"] = true
 campA_b15["robbed"] = true
 res_b15 = game._bandit_update_one(memA_b15, 0.0, true, Vector2(2.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 80, bagA_b15, ["bread"], 0.0)
 expect(res_b15["mode"] == "chase" and res_b15["hit_player"] == true and is_equal_approx(float(memA_b15["cd"]), 1.4), "bandit chase attack fires when cooldown is ready")
 res_b15 = game._bandit_update_one(memA_b15, 0.0, true, Vector2(2.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 80, bagA_b15, ["bread"], 0.0)
 expect(res_b15["hit_player"] == false and is_equal_approx(float(memA_b15["cd"]), 1.4), "bandit chase attack waits out cooldown")
 res_b15 = game._bandit_update_one(memA_b15, 1.4, true, Vector2(2.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 80, bagA_b15, ["bread"], 0.0)
 expect(res_b15["mode"] == "chase" and res_b15["hit_player"] == true and is_equal_approx(float(memA_b15["cd"]), 1.4), "bandit chase attack fires again after cooldown decays")
 var campD_b15: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memD_b15: Dictionary = game._make_bandit_member_record(campD_b15, 0, "viking")
 campD_b15["members"].append(memD_b15)
 memD_b15["flash"] = 1.0
 memD_b15["hitT"] = 0.4
 memD_b15["atkT"] = 0.0
 memD_b15["cd"] = 0.0
 res_b15 = game._bandit_update_one(memD_b15, 0.1, false, Vector2(50.0, 50.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(is_equal_approx(float(memD_b15["flash"]), 0.6) and is_equal_approx(float(memD_b15["hitT"]), 0.3) and is_equal_approx(float(memD_b15["atkT"]), -0.1) and is_equal_approx(float(memD_b15["cd"]), -0.1), "bandit timers decay cd/atkT/hitT and flash drains fourfold")
 var campT_b15: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memT_b15: Dictionary = game._make_bandit_member_record(campT_b15, 0, "viking")
 campT_b15["members"].append(memT_b15)
 memT_b15["homeX"] = 10.0
 memT_b15["homeZ"] = 0.0
 memT_b15["x"] = 0.0
 memT_b15["z"] = 0.0
 campT_b15["alert"] = true
 game.enable_bandit_camps = true
 game.bandit_camps.append(campT_b15)
 game.bandit_camp_members.append(memT_b15)
 var bagT_b15: Dictionary = {"bread": 1}
 game._bandit_update_all(0.0, 12.0, Vector2(2.0, 0.0), false, false, [], far_city_b14, zone_b14, [], good_h_b14, 30, bagT_b15, ["bread"], 0.0)
 expect(campT_b15["robbed"] == true and is_equal_approx(float(memT_b15["fleeT"]), 12.0) and int(bagT_b15["bread"]) == 0, "bandit update_all passes injected gold/bag through to the rob")
 game.bandit_camps.clear()
 game.bandit_camp_members.clear()
 game.bandit_camp_tree_done = false
 game.enable_bandit_camps = false
 expect(game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty() and game.bandit_camp_tree_done == false, "bandit registries cleaned after slice 4 checks")
 # Batch 16 (#2 slice 5): corpse/respawn timers + pure anim-state selection.
 var campC_b16: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memC_b16: Dictionary = game._make_bandit_member_record(campC_b16, 0, "viking")
 campC_b16["members"].append(memC_b16)
 memC_b16["homeX"] = 10.0
 memC_b16["homeZ"] = 20.0
 memC_b16["x"] = 12.0
 memC_b16["z"] = 20.0
 memC_b16["dead"] = true
 memC_b16["deadT"] = 0.0
 memC_b16["deadA"] = 0.7
 memC_b16["hp"] = 0.0
 memC_b16["fleeT"] = 12.0
 memC_b16["mv"] = true
 var res_b16: Dictionary = game._bandit_update_one(memC_b16, 5.0, true, Vector2(13.0, 20.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b16["mode"] == "dead" and is_equal_approx(float(memC_b16["deadT"]), 5.0) and res_b16["corpse_visible"] == true and res_b16["respawned"] == false and memC_b16["dead"] == true and memC_b16["mv"] == false and is_equal_approx(float(memC_b16["y"]), 10.0) and res_b16["anim"] == "Death", "bandit corpse visible at exactly CORPSE_T 5 near player and anim Death")
 res_b16 = game._bandit_update_one(memC_b16, 0.1, true, Vector2(13.0, 20.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(absf(float(memC_b16["deadT"]) - 5.1) < 0.001 and res_b16["corpse_visible"] == false and memC_b16["dead"] == true, "bandit corpse invisible past CORPSE_T 5 while deadT keeps counting")
 memC_b16["deadT"] = 150.0
 res_b16 = game._bandit_update_one(memC_b16, 1.0, true, Vector2(13.0, 20.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b16["respawned"] == false and memC_b16["dead"] == true and is_equal_approx(float(memC_b16["hp"]), 0.0) and is_equal_approx(float(memC_b16["x"]), 12.0) and is_equal_approx(float(memC_b16["deadA"]), 0.7), "bandit respawn waits while player stands within 4m of home past RESPAWN_T")
 res_b16 = game._bandit_update_one(memC_b16, 0.0, true, Vector2(100.0, 20.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b16["respawned"] == true and memC_b16["dead"] == false and is_equal_approx(float(memC_b16["deadT"]), 0.0) and is_equal_approx(float(memC_b16["deadA"]), 0.0) and is_equal_approx(float(memC_b16["hp"]), float(memC_b16["maxHp"])) and is_equal_approx(float(memC_b16["x"]), 10.0) and is_equal_approx(float(memC_b16["z"]), 20.0) and is_equal_approx(float(memC_b16["fleeT"]), 0.0), "bandit respawn restores source fields at home once player is away")
 memC_b16["mv"] = false
 memC_b16["hitT"] = 0.0
 memC_b16["atkT"] = 0.0
 campC_b16["alert"] = false
 expect(game._bandit_anim_state(memC_b16, "camp", "", 0.0) == "Idle", "bandit anim idle when still and camp calm")
 campC_b16["alert"] = true
 expect(game._bandit_anim_state(memC_b16, "camp", "", 0.0) == "CombatIdle", "bandit anim combat idle when still and camp alert")
 memC_b16["mv"] = true
 expect(game._bandit_anim_state(memC_b16, "chase", "", 0.0) == "Run" and game._bandit_anim_state(memC_b16, "hide", "", 0.0) == "Sneak" and game._bandit_anim_state(memC_b16, "home", "", 0.0) == "Walk" and game._bandit_anim_state(memC_b16, "camp", "", 0.0) == "Walk", "bandit anim run/sneak/walk by moving mode")
 memC_b16["mv"] = false
 memC_b16["hitT"] = 0.4
 memC_b16["atkT"] = 0.5
 expect(game._bandit_anim_state(memC_b16, "chase", "Idle", 0.0) == "Hit", "bandit anim hit takes precedence over attack while hitT over 0.05")
 memC_b16["hitT"] = 0.05
 expect(game._bandit_anim_state(memC_b16, "chase", "Idle", 0.0) == "Attack1", "bandit anim hit boundary is strict above 0.05 then attack")
 expect(game._bandit_anim_state(memC_b16, "chase", "Attack2", 0.0) == "Attack2" and game._bandit_anim_state(memC_b16, "chase", "Idle", 0.5) == "Attack2" and game._bandit_anim_state(memC_b16, "chase", "Idle", 0.999) == "Attack3", "bandit anim attack persists current variant and injected random picks variant")
 memC_b16["hitT"] = 0.4
 memC_b16["atkT"] = 0.0
 memC_b16["dead"] = true
 expect(game._bandit_anim_state(memC_b16, "chase", "Idle", 0.0) == "Death" and game._bandit_anim_state(memC_b16, "dead", "Hit", 0.0) == "Death", "bandit anim death for dead member and dead mode")
 memC_b16["dead"] = false
 expect(game._bandit_anim_state(memC_b16, "camp", "Death", 0.0) == "CombatIdle", "bandit anim current Death suppresses Hit like banAnim36")
 memC_b16["hitT"] = 0.0
 memC_b16["x"] = 0.0
 memC_b16["z"] = 0.0
 memC_b16["cd"] = 0.0
 campC_b16["robbed"] = true
 memC_b16["fleeT"] = 0.0
 res_b16 = game._bandit_update_one(memC_b16, 0.1, true, Vector2(1.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b16["mode"] == "chase" and res_b16["hit_player"] == true and res_b16["anim"] == "Attack1", "bandit update_one chase attack tick selects Attack anim state")
 # Batch 17 (#2 slice 6): guard DPS + calm + daily relocation (pure records).
 var campG_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG_b17: Dictionary = game._make_bandit_member_record(campG_b17, 0, "viking")
 campG_b17["members"].append(memG_b17)
 var liveG_b17: Array = [{"x": 0.0, "z": 0.0, "live": {"npcs": [{"guard": true, "dead": false, "x": 10.0, "z": 0.0}, {"guard": true, "dead": true, "x": 0.0, "z": 0.0}, {"guard": false, "dead": false, "x": 0.0, "z": 0.0}]}}]
 var res_b17: Dictionary = game._bandit_update_one(memG_b17, 1.0, false, Vector2(500.0, 500.0), false, far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, liveG_b17)
 expect(is_equal_approx(float(memG_b17["hp"]), 54.0) and is_equal_approx(float(memG_b17["flash"]), 1.0) and is_equal_approx(float(res_b17["guard_dmg"]), 16.0), "bandit guard dps 16/s from one alive guard in range, dead and civilian skipped")
 var campG2_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG2_b17: Dictionary = game._make_bandit_member_record(campG2_b17, 0, "viking")
 campG2_b17["members"].append(memG2_b17)
 var liveG2_b17: Array = [{"x": 0.0, "z": 0.0, "live": {"npcs": [{"guard": true, "dead": false, "x": 10.0, "z": 0.0}, {"guard": true, "dead": false, "x": 19.0, "z": 0.0}]}}]
 res_b17 = game._bandit_update_one(memG2_b17, 1.0, false, Vector2(500.0, 500.0), false, far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, liveG2_b17)
 expect(is_equal_approx(float(memG2_b17["hp"]), 38.0) and is_equal_approx(float(res_b17["guard_dmg"]), 32.0), "bandit guard dps stacks 16/s per guard in range")
 var campG3_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG3_b17: Dictionary = game._make_bandit_member_record(campG3_b17, 0, "viking")
 campG3_b17["members"].append(memG3_b17)
 var liveG3_b17: Array = [{"x": 200.0, "z": 0.0, "live": {"npcs": [{"guard": true, "dead": false, "x": 20.0, "z": 0.0}, {"guard": true, "dead": false, "x": 0.0, "z": 0.0}]}}]
 res_b17 = game._bandit_update_one(memG3_b17, 1.0, false, Vector2(500.0, 500.0), false, far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, liveG3_b17)
 expect(is_equal_approx(float(memG3_b17["hp"]), 54.0) and is_equal_approx(float(res_b17["guard_dmg"]), 16.0), "bandit guard village gate includes exactly 200m and guard range excludes exactly 20m")
 var campG4_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG4_b17: Dictionary = game._make_bandit_member_record(campG4_b17, 0, "viking")
 campG4_b17["members"].append(memG4_b17)
 var liveG4_b17: Array = [{"x": 500.0, "z": 0.0, "live": {"npcs": [{"guard": true, "dead": false, "x": 0.0, "z": 0.0}]}}]
 res_b17 = game._bandit_update_one(memG4_b17, 1.0, false, Vector2(500.0, 500.0), false, far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, liveG4_b17)
 expect(is_equal_approx(float(memG4_b17["hp"]), 70.0) and is_equal_approx(float(res_b17["guard_dmg"]), 0.0), "bandit guard dps skipped when village center is over 200m away")
 var campG5_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG5_b17: Dictionary = game._make_bandit_member_record(campG5_b17, 0, "viking")
 campG5_b17["members"].append(memG5_b17)
 memG5_b17["hp"] = 10.0
 res_b17 = game._bandit_update_one(memG5_b17, 1.0, false, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, liveG_b17)
 expect(res_b17["mode"] == "dead" and is_equal_approx(float(memG5_b17["hp"]), 0.0) and memG5_b17["dead"] == true and is_equal_approx(float(memG5_b17["deadT"]), 0.0) and is_equal_approx(float(memG5_b17["y"]), 10.0) and is_equal_approx(float(res_b17["guard_dmg"]), 16.0) and res_b17["corpse_visible"] == true and res_b17["anim"] == "Death", "bandit guard dps lethal hit transitions to dead like source hp<=0 branch")
 var campG6_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG6_b17: Dictionary = game._make_bandit_member_record(campG6_b17, 0, "viking")
 campG6_b17["members"].append(memG6_b17)
 memG6_b17["hp"] = 0.0
 res_b17 = game._bandit_update_one(memG6_b17, 0.1, false, Vector2(0.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14)
 expect(res_b17["mode"] == "dead" and memG6_b17["dead"] == true and is_equal_approx(float(res_b17["guard_dmg"]), 0.0) and res_b17["anim"] == "Death", "bandit alive record at zero hp transitions to dead even with no guards")
 var campG7_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG7_b17: Dictionary = game._make_bandit_member_record(campG7_b17, 0, "viking")
 campG7_b17["members"].append(memG7_b17)
 memG7_b17["dead"] = true
 memG7_b17["hp"] = 0.0
 res_b17 = game._bandit_update_one(memG7_b17, 1.0, false, Vector2(0.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, liveG_b17)
 expect(res_b17["mode"] == "dead" and is_equal_approx(float(memG7_b17["deadT"]), 1.0) and is_equal_approx(float(memG7_b17["hp"]), 0.0) and is_equal_approx(float(res_b17["guard_dmg"]), 0.0), "bandit dead member takes no guard dps in corpse branch")
 var campCalm_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memCalm_b17: Dictionary = game._make_bandit_member_record(campCalm_b17, 0, "viking")
 campCalm_b17["members"].append(memCalm_b17)
 campCalm_b17["alert"] = true
 campCalm_b17["robbed"] = true
 campCalm_b17["lostT"] = 3.0
 memCalm_b17["fleeT"] = 5.0
 game.bandit_camps.append(campCalm_b17)
 game.bandit_camp_members.append(memCalm_b17)
 game._bandit_calm(game.bandit_camps, game.bandit_camp_members)
 expect(campCalm_b17["alert"] == false and campCalm_b17["robbed"] == false and is_equal_approx(float(campCalm_b17["lostT"]), 0.0) and is_equal_approx(float(memCalm_b17["fleeT"]), 0.0), "bandit calm clears alert robbed lostT and flee timers like banditsCalm")
 game.bandit_camps.clear()
 game.bandit_camp_members.clear()
 var campR_b17: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memR_b17: Dictionary = game._make_bandit_member_record(campR_b17, 0, "viking")
 campR_b17["members"].append(memR_b17)
 campR_b17["alert"] = true
 campR_b17["robbed"] = true
 campR_b17["lostT"] = 2.0
 memR_b17["x"] = 999.0
 memR_b17["z"] = 999.0
 memR_b17["fleeT"] = 7.0
 expect(game._bandit_on_new_day([campR_b17]) == 1 and campR_b17["pendingMove"] == true and campR_b17["alert"] == true, "bandit onNewDay marks camp pendingMove without relocating yet")
 game.enable_bandit_camps = true
 game.bandit_camps.append(campR_b17)
 game.bandit_camp_members.append(memR_b17)
 var r2000_b17 := (2000.0 / 4500.0 + 1.0) * 0.5
 var roads_fc_b17: Array = [[-2100.0, -2000.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 2100.0, 2000.0]]
 var region_b17 := func(_x: float, _z: float) -> Array: return [0.0, 0.95, 0.05, 0.0, 0.0, 0.0]
 var coast_b17 := func(_x: float, _z: float) -> float: return 300.0
 game._bandit_update_all(0.0, 12.0, Vector2(1000.0, 0.0), false, false, [], far_city_b14, zone_b14, [], good_h_b14, 0, {}, [], 0.0, [], [r2000_b17, r2000_b17, 0.0], roads_fc_b17, region_b17, coast_b17)
 expect(is_equal_approx(float(campR_b17["x"]), 2000.0) and is_equal_approx(float(campR_b17["z"]), 2000.0) and campR_b17["amb"] == Vector2(2100, 2000) and campR_b17["pendingMove"] == false and campR_b17["alert"] == false and campR_b17["robbed"] == false and is_equal_approx(float(campR_b17["lostT"]), 0.0) and is_equal_approx(float(memR_b17["x"]), float(memR_b17["homeX"])) and is_equal_approx(float(memR_b17["fleeT"]), 0.0), "bandit relocation moves camp at least 700m relayouts and resets camp and member fields")
 campR_b17["pendingMove"] = true
 game._bandit_update_all(0.0, 12.0, Vector2(2000.0, 2000.0), false, false, [], far_city_b14, zone_b14, [], good_h_b14)
 expect(campR_b17["pendingMove"] == true and is_equal_approx(float(campR_b17["x"]), 2000.0), "bandit relocation waits while player is within 170m of camp center")
 expect(game._bandit_relocate(campR_b17, game.bandit_camps, [0.5], far_city_b14, zone_b14, [], roads_fc_b17, good_h_b14, region_b17, coast_b17, []) == false and campR_b17["pendingMove"] == true and is_equal_approx(float(campR_b17["x"]), 2000.0), "bandit relocation with no site returns false and keeps pendingMove")
 game.bandit_camps.clear()
 game.bandit_camp_members.clear()
 game.enable_bandit_camps = false
 # Batch 39 (#2 production-wiring prep): pure ENV day-wrap step
 # (updateEnv part-000.txt:1938 any-decrease test -> onNewDay
 # part-001.txt:5053 pendingMove). No caller/spawn/nodes/city_time.
 game.enable_bandit_camps = false
 var campEnv_b39: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 campEnv_b39["pendingMove"] = false
 var campEnv2_b39: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 campEnv2_b39["pendingMove"] = false
 var resEnv_b39: Dictionary = game._bandit_env_advance_day(23.9, 3.75, 0, [campEnv_b39])
 expect(resEnv_b39.is_empty() and campEnv_b39["pendingMove"] == false, "bandit env advance off returns empty and marks nothing")
 game.enable_bandit_camps = true
 var child_count_b39: int = game.get_child_count()
 resEnv_b39 = game._bandit_env_advance_day(23.9, 3.75, 0, [campEnv_b39, campEnv2_b39])
 expect(resEnv_b39.size() == 4 and is_equal_approx(float(resEnv_b39["t"]), 0.0) and int(resEnv_b39["day"]) == 1 and bool(resEnv_b39["wrapped"]) == true and int(resEnv_b39["marked"]) == 2 and campEnv_b39["pendingMove"] == true and campEnv2_b39["pendingMove"] == true, "bandit env advance wraps past midnight increments day and marks all camps pendingMove")
 campEnv_b39["pendingMove"] = false
 resEnv_b39 = game._bandit_env_advance_day(6.0, 37.5, 1, [campEnv_b39])
 expect(is_equal_approx(float(resEnv_b39["t"]), 7.0) and int(resEnv_b39["day"]) == 1 and bool(resEnv_b39["wrapped"]) == false and int(resEnv_b39["marked"]) == 0 and campEnv_b39["pendingMove"] == false, "bandit env advance non-wrap advances time without marking camps")
 resEnv_b39 = game._bandit_env_advance_day(23.99, 3.75, 5, [campEnv_b39])
 expect(is_equal_approx(float(resEnv_b39["t"]), 0.09) and int(resEnv_b39["day"]) == 6 and bool(resEnv_b39["wrapped"]) == true and int(resEnv_b39["marked"]) == 1 and campEnv_b39["pendingMove"] == true, "bandit env advance near midnight wraps once")
 campEnv_b39["pendingMove"] = false
 resEnv_b39 = game._bandit_env_advance_day(12.0, 0.0, 3, [campEnv_b39])
 expect(is_equal_approx(float(resEnv_b39["t"]), 12.0) and int(resEnv_b39["day"]) == 3 and bool(resEnv_b39["wrapped"]) == false and int(resEnv_b39["marked"]) == 0, "bandit env advance zero dt leaves time day and camps unchanged")
 resEnv_b39 = game._bandit_env_advance_day(0.0, 900.0, 2, [campEnv_b39])
 expect(is_equal_approx(float(resEnv_b39["t"]), 0.0) and int(resEnv_b39["day"]) == 2 and bool(resEnv_b39["wrapped"]) == false and int(resEnv_b39["marked"]) == 0 and campEnv_b39["pendingMove"] == false, "bandit env advance literal single-call full day lands at start without wrap like source decrease test")
 resEnv_b39 = game._bandit_env_advance_day(23.9, 3.75, 0, [])
 expect(is_equal_approx(float(resEnv_b39["t"]), 0.0) and int(resEnv_b39["day"]) == 1 and bool(resEnv_b39["wrapped"]) == true and int(resEnv_b39["marked"]) == 0, "bandit env advance wrap with no camps still increments day and marks zero")
 expect(game._bandit_env_advance_day(24.0, 3.75, 0, [campEnv_b39]).is_empty() and campEnv_b39["pendingMove"] == false, "bandit env advance rejects prev_t at 24 without marking")
 expect(game._bandit_env_advance_day(NAN, 3.75, 0, [campEnv_b39]).is_empty(), "bandit env advance rejects NaN prev_t")
 expect(game._bandit_env_advance_day(6.0, -1.0, 0, [campEnv_b39]).is_empty(), "bandit env advance rejects negative dt")
 expect(game._bandit_env_advance_day(23.9, 3.75, -1, [campEnv_b39]).is_empty() and campEnv_b39["pendingMove"] == false, "bandit env advance rejects negative day without marking")
 expect(game._bandit_env_advance_day(23.9, 3.75, 0, [campEnv_b39, "x"]).is_empty() and campEnv_b39["pendingMove"] == false, "bandit env advance prevalidates camps so a non-dictionary entry marks nothing")
 expect(game.get_child_count() == child_count_b39, "bandit env advance creates no nodes in main scene")
 game.enable_bandit_camps = false
 # Batch 26 (#2 production-wiring prep): live world-sampler adapter
 # delegating to the real retained fields instance. Configure follows
 # the production creation pattern (main.gd:846-847); source-world
 # coords. No spawn/node/tree/prop/anim/ENV.day/guard/hurt claim.
 var detail_b26 = load("res://scripts/source_chunk_detail_v84.gd").new()
 expect(detail_b26.configure(Vector2(28.0, -607.0)), "bandit sampler detail configure succeeds for batch26")
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_world_fields() == null and game._bandit_sampler_callables().is_empty(), "bandit sampler switch off gives no fields or callables despite retained instance")
 expect(is_equal_approx(game._bandit_height_at(28.0, -607.0), 0.0) and game._bandit_region_w_at(28.0, -607.0).is_empty() and is_equal_approx(game._bandit_coast_at(28.0, -607.0), -1000000000.0), "bandit sampler switch off returns documented unavailable sentinels")
 game.enable_bandit_camps = true
 expect(game._bandit_world_fields() == detail_b26.fields, "bandit sampler on delegates to retained real fields instance")
 var sampler_b26: Dictionary = game._bandit_sampler_callables()
 var hcall_b26: Callable = Callable(game, "_bandit_height_at")
 expect(sampler_b26.size() == 3 and (sampler_b26["height_at"] as Callable).is_valid() and (sampler_b26["region_w_at"] as Callable).is_valid() and (sampler_b26["coast_at"] as Callable).is_valid() and sampler_b26["height_at"] == hcall_b26, "bandit sampler on returns three valid injected callables")
 var pts_b26: Array = [Vector2(28.0, -607.0), Vector2(0.0, 0.0), Vector2(1000.0, 1000.0), Vector2(-2000.0, 500.0), Vector2(2370.0, -1520.0)]
 for pt_v in pts_b26:
  var pt: Vector2 = pt_v
  var rw_b26: Array = game._bandit_region_w_at(pt.x, pt.y)
  var rw_direct: Array = detail_b26.fields.region_w(pt.x, pt.y)
  var rw_ok_b26: bool = rw_b26.size() == rw_direct.size()
  for k_b26 in range(mini(rw_b26.size(), rw_direct.size())):
   if not is_equal_approx(float(rw_b26[k_b26]), float(rw_direct[k_b26])):
    rw_ok_b26 = false
  expect(is_equal_approx(game._bandit_height_at(pt.x, pt.y), float(detail_b26.fields.height(pt.x, pt.y))) and is_equal_approx(game._bandit_coast_at(pt.x, pt.y), float(detail_b26.fields.coast_dist(pt.x, pt.y))) and rw_ok_b26 and is_equal_approx(float(hcall_b26.call(pt.x, pt.y)), float(detail_b26.fields.height(pt.x, pt.y))), "bandit sampler values equal direct real fields at sample "+str(pt))
 game._source_chunk_detail_v84 = null
 expect(game._bandit_world_fields() == null and game._bandit_sampler_callables().is_empty(), "bandit sampler absent instance gives no fields or callables")
 var roads_b26 := [[0.0, 100.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 70.0, 0.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 171.0, 0.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 0.0, 69.0]]
 expect(game._bandit_ambush_candidates(Vector2.ZERO, roads_b26, Vector2(5000.0, 5000.0), 600.0, [], Callable(game, "_bandit_height_at")).is_empty(), "bandit sampler absent height yields no ambush candidates")
 var r2000_b26 := (2000.0 / 4500.0 + 1.0) * 0.5
 var roads_fc_b26 := [[-2100.0, -2000.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 2100.0, 2000.0]]
 expect(game._bandit_find_camp_site([r2000_b26, r2000_b26, 0.0], [], null, Vector2.ZERO, 0.0, Vector2(28.0, -607.0), 600.0, [], roads_fc_b26, Callable(game, "_bandit_height_at"), Callable(game, "_bandit_region_w_at"), Callable(game, "_bandit_coast_at")) == null, "bandit sampler absent invents no camp site")
 var raw_b26 = load("res://scripts/source_chunk_detail_v84.gd").new()
 game._source_chunk_detail_v84 = raw_b26
 expect(game._bandit_world_fields() == null and is_equal_approx(game._bandit_height_at(0.0, 0.0), 0.0) and game._bandit_region_w_at(0.0, 0.0).is_empty(), "bandit sampler not-ready fields unavailable without delegation")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit sampler restored default-off with empty registries")
 # Batch 27 (#2 production-wiring prep): source-world to
 # Godot-local XZ conversion against a live stream built exactly
 # as production builds it (main.gd:843 origin, :852 begin).
 # No spawn/node/tree/prop/anim/ENV.day/guard/hurt claim.
 game.enable_bandit_camps = false
 expect(game._bandit_source_origin() == null and game._bandit_world_to_local(Vector2(28.0, -607.0)) == null and game._bandit_local_to_world(Vector2.ZERO) == null, "bandit conversion switch off returns null despite loaded terrain city")
 game.enable_bandit_camps = true
 var city_b27 := Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var origin_b27: Variant = game._bandit_source_origin()
 expect(origin_b27 is Vector2 and (origin_b27 as Vector2) == city_b27 and 0.001 > (origin_b27 as Vector2).distance_to(Vector2(28.0, -607.0)), "bandit conversion on returns terrain city origin")
 expect(game._bandit_world_to_local(Vector2(INF, 0.0)) == null and game._bandit_world_to_local(Vector2(0.0, NAN)) == null and game._bandit_local_to_world(Vector2(-INF, 0.0)) == null, "bandit conversion rejects non-finite input")
 var saved_stream_b27: Variant = game._source_chunk_stream_v84
 var saved_origin_b27: Vector2 = game._source_origin_v84
 game._source_chunk_detail_v84 = detail_b26
 game._source_origin_v84 = city_b27
 var stream_b27 = load("res://scripts/source_chunk_stream_v84.gd").new()
 root.add_child(stream_b27)
 game._source_chunk_stream_v84 = stream_b27
 stream_b27.begin(Vector3(0, 0, 110), city_b27, Callable(game, "_terrain_height"), detail_b26)
 await physics_frame
 await physics_frame
 expect(game._bandit_source_origin() == stream_b27.source_origin, "bandit conversion origin equals live stream source_origin")
 var mesh_ok_b27 := true
 var round_ok_b27 := true
 var cell_ok_b27 := true
 var samples_b27 := 0
 var center_b27: Vector2i = stream_b27.center
 if stream_b27.live.has(center_b27):
  var body_b27: StaticBody3D = stream_b27.live[center_b27].body
  var visual_b27: MeshInstance3D = null
  for child_v in body_b27.get_children():
   if child_v is MeshInstance3D:
    visual_b27 = child_v
    break
  if visual_b27 == null or visual_b27.mesh == null:
   mesh_ok_b27 = false
  else:
   var arrays_b27: Array = visual_b27.mesh.surface_get_arrays(0)
   var verts_b27: PackedVector3Array = arrays_b27[Mesh.ARRAY_VERTEX]
   var lo_b27: Vector2 = (Vector2(center_b27) * 128.0).max(Vector2(-5000.0, -5000.0))
   for v_v in verts_b27:
    if samples_b27 >= 3:
     break
    var v: Vector3 = v_v
    if 0.1 >= v.x or v.x >= 127.9 or 0.1 >= v.z or v.z >= 127.9:
     continue
    samples_b27 += 1
    var global_v: Vector3 = body_b27.to_global(v)
    var world_v: Vector2 = lo_b27 + Vector2(v.x, v.z)
    var local_b27: Variant = game._bandit_world_to_local(world_v)
    if not (local_b27 is Vector2) or (local_b27 as Vector2).distance_to(Vector2(global_v.x, global_v.z)) > 0.01:
     mesh_ok_b27 = false
    var back_b27: Variant = null
    if local_b27 is Vector2:
     back_b27 = game._bandit_local_to_world(local_b27)
    if not (back_b27 is Vector2) or (back_b27 as Vector2).distance_to(world_v) > 0.001:
     round_ok_b27 = false
    var cell_w_b27 := Vector2i(floori(world_v.x / 128.0), floori(world_v.y / 128.0))
    if stream_b27.cell_at(Vector3(global_v.x, 0.0, global_v.z)) != cell_w_b27:
     cell_ok_b27 = false
 else:
  mesh_ok_b27 = false
 expect(mesh_ok_b27 and samples_b27 == 3, "bandit conversion matches live stream mesh vertex globals at interior samples")
 expect(round_ok_b27 and samples_b27 == 3, "bandit conversion round-trip world to local to world is stable at mesh samples")
 expect(cell_ok_b27 and samples_b27 == 3, "bandit conversion local cell matches stream cell_at at mesh samples")
 var p_local_b27 := Vector2(game.player.position.x, game.player.position.z)
 var p_world_b27: Variant = game._bandit_local_to_world(p_local_b27)
 expect(p_world_b27 is Vector2 and 0.001 > (p_world_b27 as Vector2).distance_to(p_local_b27 + city_b27), "bandit conversion player local to world equals terrain city formula")
 var outer_local_b27 := Vector2(512.0, 2048.0)
 var outer_world_b27: Vector2 = outer_local_b27 + city_b27
 var outer_back_b27: Variant = game._bandit_world_to_local(outer_world_b27)
 expect(outer_back_b27 is Vector2 and 0.001 > (outer_back_b27 as Vector2).distance_to(outer_local_b27) and is_equal_approx(float(stream_b27.sampled_height(outer_world_b27.x, outer_world_b27.y)), float(detail_b26.fields.height(outer_world_b27.x, outer_world_b27.y))), "bandit conversion far sample round-trips and stream sampled height equals direct fields height")
 var saved_terrain_b27: Variant = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_source_origin() == null and game._bandit_world_to_local(Vector2.ZERO) == null and game._bandit_local_to_world(Vector2.ZERO) == null, "bandit conversion missing terrain city returns null")
 game.terrain_data = saved_terrain_b27
 game._source_chunk_stream_v84 = saved_stream_b27
 game._source_origin_v84 = saved_origin_b27
 game._source_chunk_detail_v84 = null
 root.remove_child(stream_b27)
 stream_b27.free()
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit conversion restored default-off with empty registries")
 # Batch 28 (#2 production-wiring prep): pure local placement
 # builder over already-placed factory/layout records, using
 # the batch-26 sampler and batch-27 conversion only. No
 # spawn/node/tree/prop/anim/ENV.day/guard/hurt claim.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 var camp_b28: Dictionary = game._make_bandit_camp_record(1000.0, 1000.0, Vector2(1100.0, 1000.0))
 var m1_b28: Dictionary = game._make_bandit_member_record(camp_b28, 0, "viking")
 var m2_b28: Dictionary = game._make_bandit_member_record(camp_b28, 1, "viking")
 camp_b28["members"].append(m1_b28)
 camp_b28["members"].append(m2_b28)
 game._bandit_layout_camp(camp_b28, [], false)
 expect(game._bandit_local_placement(camp_b28).is_empty(), "bandit local placement switch off gives empty despite retained sampler")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = null
 expect(game._bandit_local_placement(camp_b28).is_empty(), "bandit local placement absent sampler gives empty")
 game._source_chunk_detail_v84 = detail_b26
 var place_b28: Dictionary = game._bandit_local_placement(camp_b28)
 var camp_local_b28: Variant = game._bandit_world_to_local(Vector2(1000.0, 1000.0))
 var amb_local_b28: Variant = game._bandit_world_to_local(Vector2(1100.0, 1000.0))
 expect(place_b28.size() == 4 and place_b28["camp_local"] == camp_local_b28 and place_b28["ambush_local"] == amb_local_b28 and is_equal_approx(float(place_b28["camp_height"]), float(detail_b26.fields.height(1000.0, 1000.0))), "bandit local placement camp and ambush locals equal direct conversion and height")
 expect(place_b28["members"].size() == 2, "bandit local placement member count preserved")
 var pm1_b28: Dictionary = place_b28["members"][0]
 expect(pm1_b28["local"] == game._bandit_world_to_local(Vector2(float(m1_b28["x"]), float(m1_b28["z"]))) and pm1_b28["home_local"] == game._bandit_world_to_local(Vector2(float(m1_b28["homeX"]), float(m1_b28["homeZ"]))) and pm1_b28["hide_local"] == game._bandit_world_to_local(Vector2(float(m1_b28["hideX"]), float(m1_b28["hideZ"]))) and is_equal_approx(float(pm1_b28["height"]), float(detail_b26.fields.height(float(m1_b28["x"]), float(m1_b28["z"])))), "bandit local placement first member locals and height equal direct conversion and sampler")
 var pm2_b28: Dictionary = place_b28["members"][1]
 expect(pm2_b28["local"] == game._bandit_world_to_local(Vector2(float(m2_b28["x"]), float(m2_b28["z"]))) and pm2_b28["home_local"] == game._bandit_world_to_local(Vector2(float(m2_b28["homeX"]), float(m2_b28["homeZ"]))) and pm2_b28["hide_local"] == game._bandit_world_to_local(Vector2(float(m2_b28["hideX"]), float(m2_b28["hideZ"]))) and is_equal_approx(float(pm2_b28["height"]), float(detail_b26.fields.height(float(m2_b28["x"]), float(m2_b28["z"])))), "bandit local placement second member locals and height equal direct conversion and sampler")
 expect(not camp_b28.has("local") and not m1_b28.has("local") and is_equal_approx(float(m1_b28["x"]), 1000.0) and pm1_b28 != m1_b28, "bandit local placement does not mutate records and returns fresh primitives")
 var badamb_b28: Dictionary = game._make_bandit_camp_record(1000.0, 1000.0, Vector2(1100.0, 1000.0))
 badamb_b28.erase("amb")
 expect(game._bandit_local_placement(badamb_b28).is_empty(), "bandit local placement missing amb gives empty")
 var badhome_b28: Dictionary = game._make_bandit_camp_record(1000.0, 1000.0, Vector2(1100.0, 1000.0))
 var mbad_b28: Dictionary = game._make_bandit_member_record(badhome_b28, 0, "viking")
 badhome_b28["members"].append(mbad_b28)
 mbad_b28.erase("homeX")
 expect(game._bandit_local_placement(badhome_b28).is_empty(), "bandit local placement member missing home gives empty")
 m1_b28["x"] = INF
 expect(game._bandit_local_placement(camp_b28).is_empty(), "bandit local placement non-finite member coordinate gives empty")
 m1_b28["x"] = 1000.0
 var campempty_b28: Dictionary = game._make_bandit_camp_record(1200.0, 900.0, Vector2(1300.0, 900.0))
 var placeempty_b28: Dictionary = game._bandit_local_placement(campempty_b28)
 expect(placeempty_b28.size() == 4 and placeempty_b28["members"].size() == 0 and placeempty_b28["camp_local"] == game._bandit_world_to_local(Vector2(1200.0, 900.0)), "bandit local placement empty members camp still converts camp and ambush")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit local placement restored default-off with empty registries")
 # Batch 29 (#2 production-wiring prep): gated read-only parser
 # for the existing v68 villages/roads JSON. Direct-parse equality
 # is against the same file/read shape used by chunk detail; the
 # fake samplers below isolate list-shape acceptance only. No
 # spawn/node/site-finding production claim.
 game.enable_bandit_camps = false
 expect(game._bandit_world_lists().is_empty(), "bandit world lists switch off gives empty")
 game.enable_bandit_camps = true
 var lists_b29: Dictionary = game._bandit_world_lists()
 var direct_raw_b29: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_world_roads_v68.raw.json"))
 var direct_roads_b29: Array = []
 var direct_villages_b29: Array = []
 if direct_raw_b29 is Dictionary:
  var direct_dict_b29: Dictionary = direct_raw_b29
  var direct_gen_b29: Variant = direct_dict_b29.get("generation", {})
  if direct_dict_b29.get("roads", []) is Array:
   direct_roads_b29 = direct_dict_b29.get("roads", [])
  if direct_gen_b29 is Dictionary and (direct_gen_b29 as Dictionary).get("non_city_villages", []) is Array:
   direct_villages_b29 = (direct_gen_b29 as Dictionary).get("non_city_villages", [])
 expect(direct_raw_b29 is Dictionary and lists_b29.size() == 2 and lists_b29["villages"] == direct_villages_b29 and lists_b29["roads"] == direct_roads_b29, "bandit world lists equal direct existing JSON villages and roads")
 expect(lists_b29["villages"].size() == 19 and lists_b29["roads"].size() == 19, "bandit world lists counts are 19 villages and 19 roads")
 var villages_b29: Array = lists_b29["villages"]
 var roads_b29: Array = lists_b29["roads"]
 var v0_b29: Dictionary = villages_b29[0]
 var v1_b29: Dictionary = villages_b29[1]
 var vlast_b29: Dictionary = villages_b29[villages_b29.size() - 1]
 expect(is_equal_approx(float(v0_b29["x"]), -1989.109004009515) and is_equal_approx(float(v0_b29["z"]), -289.5185793051496) and bool(v0_b29["city"]) == false and is_equal_approx(float(v1_b29["x"]), -898.4426152892411) and is_equal_approx(float(v1_b29["z"]), -1571.2757707806304) and is_equal_approx(float(vlast_b29["x"]), 4423.999038664624) and is_equal_approx(float(vlast_b29["z"]), -780.5731424596161), "bandit world lists village sample coordinates match source JSON literal")
 var road0_b29: Array = roads_b29[0]
 var roadlast_b29: Array = roads_b29[roads_b29.size() - 1]
 expect(road0_b29.size() == 202 and is_equal_approx(float(road0_b29[0]), 28.0) and is_equal_approx(float(road0_b29[1]), -852.0) and is_equal_approx(float(road0_b29[2]), 31.306554794311523) and is_equal_approx(float(road0_b29[3]), -864.9573364257812) and is_equal_approx(float(roadlast_b29[0]), 2797.31494140625) and is_equal_approx(float(roadlast_b29[1]), 406.03228759765625), "bandit world lists road sample coordinates match source JSON literal")
 expect(game._bandit_world_lists("res://data/__bandit29_missing__.json").is_empty(), "bandit world lists missing file gives empty")
 var bad_b29 := "user://bandit_world_lists_bad29.json"
 var bad_abs_b29 := ProjectSettings.globalize_path(bad_b29)
 var bad_file_b29 = FileAccess.open(bad_abs_b29, FileAccess.WRITE)
 if bad_file_b29 != null:
  bad_file_b29.store_string("{not json")
  bad_file_b29.close()
 expect(game._bandit_world_lists(bad_b29).is_empty(), "bandit world lists malformed JSON gives empty")
 var mismatch_b29 := "user://bandit_world_lists_mismatch29.json"
 var mismatch_abs_b29 := ProjectSettings.globalize_path(mismatch_b29)
 var mismatch_file_b29 = FileAccess.open(mismatch_abs_b29, FileAccess.WRITE)
 if mismatch_file_b29 != null:
  mismatch_file_b29.store_string(JSON.stringify({"source_commit": "wrong", "roads": [[0.0, 0.0]], "generation": {"non_city_villages": [{"x": 0.0, "z": 0.0}]}}))
  mismatch_file_b29.close()
 expect(game._bandit_world_lists(mismatch_b29).is_empty(), "bandit world lists source commit mismatch gives empty")
 var v0_pos_b29 := Vector2(float(v0_b29["x"]), float(v0_b29["z"]))
 expect(game._bandit_near_village(v0_pos_b29, 1.0, Vector2(28.0, -607.0), 600.0, villages_b29) and not game._bandit_near_village(Vector2(5000.0, 5000.0), 1.0, Vector2(28.0, -607.0), 600.0, villages_b29), "bandit world lists villages feed near-village helper")
 var good_h_b29 := func(_x: float, _z: float) -> float: return 10.0
 var good_r_b29 := func(_x: float, _z: float) -> Array: return [0.0, 0.95, 0.05, 0.0, 0.0, 0.0]
 var good_c_b29 := func(_x: float, _z: float) -> float: return 300.0
 var amb_center_b29 := Vector2(249.9876251220703, -1624.888671875)
 var amb_cands_b29: Array = game._bandit_ambush_candidates(amb_center_b29, roads_b29, Vector2(28.0, -607.0), 600.0, villages_b29, good_h_b29)
 expect(not amb_cands_b29.is_empty() and amb_cands_b29[0] is Vector2 and (amb_cands_b29[0] as Vector2).distance_to(amb_center_b29) >= 70.0 and (amb_cands_b29[0] as Vector2).distance_to(amb_center_b29) <= 170.0, "bandit world lists roads and villages feed ambush candidates at distance 70..170")
 var rx_b29 := (amb_center_b29.x / 4500.0 + 1.0) * 0.5
 var rz_b29 := (amb_center_b29.y / 4500.0 + 1.0) * 0.5
 var site_b29: Variant = game._bandit_find_camp_site([rx_b29, rz_b29, 0.0], [], null, Vector2.ZERO, 0.0, Vector2(28.0, -607.0), 600.0, villages_b29, roads_b29, good_h_b29, good_r_b29, good_c_b29)
 expect(site_b29 != null and is_equal_approx(float(site_b29["x"]), amb_center_b29.x) and is_equal_approx(float(site_b29["z"]), amb_center_b29.y) and site_b29["amb"] is Vector2 and amb_cands_b29.has(site_b29["amb"]), "bandit world lists feed find-camp-site shape without spawn claim")
 if FileAccess.file_exists(bad_abs_b29):
  DirAccess.remove_absolute(bad_abs_b29)
 if FileAccess.file_exists(mismatch_abs_b29):
  DirAccess.remove_absolute(mismatch_abs_b29)
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit world lists restored default-off with empty registries")
 # Batch 30 (#2 production-wiring prep): pure pre-spawn assembler
 # chaining real lists + real sampler + site-finding + layout +
 # local placement, test-only execution. Direct equivalence below
 # calls the original helpers separately in spawnBandits order.
 # No spawn/node/tree/prop/anim/ENV.day/guard/hurt claim.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 var center_b30 := Vector2(249.9876251220703, -1624.888671875)
 var rx_b30 := (center_b30.x / 4500.0 + 1.0) * 0.5
 var rz_b30 := (center_b30.y / 4500.0 + 1.0) * 0.5
 var rand_b30: Array = [rx_b30, rz_b30, 0.0]
 var city_b30 := Vector2(28.0, -607.0)
 expect(game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0).is_empty(), "bandit pre-spawn switch off gives empty despite retained sampler")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = null
 expect(game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0).is_empty(), "bandit pre-spawn absent sampler gives empty")
 game._source_chunk_detail_v84 = detail_b26
 var asm_b30: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 expect(asm_b30.size() == 8 and int(asm_b30.get("member_count", -1)) == 1 and asm_b30["members"].size() == 1 and asm_b30["amb"] is Vector2 and asm_b30["camp_local"] is Vector2 and is_equal_approx(float(asm_b30["x"]), center_b30.x) and is_equal_approx(float(asm_b30["z"]), center_b30.y), "bandit pre-spawn assembler returns site member count and placement primitives")
 var sampler_b30: Dictionary = game._bandit_sampler_callables()
 var lists_b30: Dictionary = game._bandit_world_lists()
 var site_b30: Variant = game._bandit_find_camp_site(rand_b30.duplicate(), [], null, Vector2.ZERO, 0.0, city_b30, 600.0, lists_b30["villages"], lists_b30["roads"], sampler_b30["height_at"] as Callable, sampler_b30["region_w_at"] as Callable, sampler_b30["coast_at"] as Callable)
 expect(site_b30 != null and is_equal_approx(float(asm_b30["x"]), float(site_b30["x"])) and is_equal_approx(float(asm_b30["z"]), float(site_b30["z"])) and asm_b30["amb"] == site_b30["amb"], "bandit pre-spawn site equals direct find-camp-site call with same injected randomness")
 var camp_b30: Dictionary = game._make_bandit_camp_record(float(site_b30["x"]), float(site_b30["z"]), site_b30["amb"])
 var mem_b30: Dictionary = game._make_bandit_member_record(camp_b30, 0, "viking")
 camp_b30["members"].append(mem_b30)
 game._bandit_layout_camp(camp_b30, [], false)
 mem_b30["x"] = float(mem_b30["homeX"])
 mem_b30["z"] = float(mem_b30["homeZ"])
 var place_b30: Dictionary = game._bandit_local_placement(camp_b30)
 expect(asm_b30["camp_local"] == place_b30["camp_local"] and asm_b30["ambush_local"] == place_b30["ambush_local"] and is_equal_approx(float(asm_b30["camp_height"]), float(place_b30["camp_height"])), "bandit pre-spawn camp locals equal direct local-placement after layout")
 var am_b30: Dictionary = asm_b30["members"][0]
 var pm_b30: Dictionary = place_b30["members"][0]
 expect(am_b30["local"] == pm_b30["local"] and am_b30["home_local"] == pm_b30["home_local"] and am_b30["hide_local"] == pm_b30["hide_local"] and is_equal_approx(float(am_b30["height"]), float(pm_b30["height"])), "bandit pre-spawn member locals equal direct local-placement after layout")
 var site_pos_b30 := Vector2(float(site_b30["x"]), float(site_b30["z"]))
 var rw_site_b30: Array = detail_b26.fields.region_w(site_pos_b30.x, site_pos_b30.y)
 var h_site_b30: float = float(detail_b26.fields.height(site_pos_b30.x, site_pos_b30.y))
 expect(h_site_b30 >= 3.0 and h_site_b30 <= 40.0 and rw_site_b30.size() >= 2 and float(rw_site_b30[1]) >= 0.9 and float(detail_b26.fields.coast_dist(site_pos_b30.x, site_pos_b30.y)) >= 200.0 and is_equal_approx(float(asm_b30["camp_height"]), h_site_b30), "bandit pre-spawn site passes real height region and coast gates")
 expect(not game._bandit_near_village(site_pos_b30, 380.0, city_b30, 600.0, lists_b30["villages"]) and site_pos_b30.distance_to(city_b30) >= 980.0, "bandit pre-spawn site passes city and village distance gates")
 var cands_b30: Array = game._bandit_ambush_candidates(site_pos_b30, lists_b30["roads"], city_b30, 600.0, lists_b30["villages"], sampler_b30["height_at"] as Callable)
 expect(not cands_b30.is_empty() and cands_b30.has(asm_b30["amb"]) and site_pos_b30.distance_to(asm_b30["amb"]) >= 70.0 and site_pos_b30.distance_to(asm_b30["amb"]) <= 170.0, "bandit pre-spawn ambush is a real candidate at distance 70 to 170")
 expect(int(asm_b30["member_count"]) == camp_b30["members"].size() and int(asm_b30["member_count"]) == place_b30["members"].size(), "bandit pre-spawn member count preserved through layout and placement")
 expect(game._bandit_pre_spawn_placement([0.5], 0.0, city_b30, 600.0).is_empty(), "bandit pre-spawn exhausted injected randomness gives empty and invents no site")
 expect(game._bandit_pre_spawn_placement(rand_b30, NAN, city_b30, 600.0).is_empty(), "bandit pre-spawn non-finite member randomness gives empty")
 expect(game._bandit_pre_spawn_placement(rand_b30, 0.0, Vector2(INF, 0.0), 600.0).is_empty(), "bandit pre-spawn non-finite city gives empty")
 expect(game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, -1.0).is_empty(), "bandit pre-spawn negative city zone gives empty")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit pre-spawn restored default-off with empty registries")
 # Batch 31 (#2 production-wiring prep): pure node-layout
 # mapping from a real batch-30 placement member + the member
 # record, primitives only. Direct equivalence below calls the
 # existing height/anim helpers separately. No node creation,
 # spawn, playback, tree/prop/ENV.day/guard/hurt claim.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_node_layout(mem_b30, asm_b30["members"][0], Vector2(float(mem_b30["x"]), float(mem_b30["z"])), "camp", "", 0.0).is_empty(), "bandit node layout switch off gives empty")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var asm_b31: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 var am_b31: Dictionary = asm_b31["members"][0]
 mem_b30["face"] = 1.25
 var child_count_b31: int = game.get_child_count()
 var face_b31: float = float(mem_b30["face"])
 var mx_b31: float = float(mem_b30["x"])
 var mz_b31: float = float(mem_b30["z"])
 var mhp_b31: float = float(mem_b30["hp"])
 var layout_b31: Dictionary = game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0)
 expect(layout_b31.size() == 4 and layout_b31["position"] is Vector3 and layout_b31["position"] == Vector3((am_b31["local"] as Vector2).x, float(am_b31["height"]), (am_b31["local"] as Vector2).y), "bandit node layout position equals placement local plus height with no invented offset")
 expect(is_equal_approx(float(layout_b31["position"].y), float(detail_b26.fields.height(mx_b31, mz_b31))), "bandit node layout height equals direct fields height at member source position")
 expect(is_equal_approx(float(layout_b31["yaw"]), face_b31), "bandit node layout yaw equals member face record field")
 expect(bool(layout_b31["visible"]) == true and String(layout_b31["clip"]) == "Idle", "bandit node layout alive near player visible and clip Idle via anim selection")
 expect(game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31 + 500.0, mz_b31), "camp", "", 0.0)["visible"] == false, "bandit node layout alive far player invisible at 200m formula")
 expect(is_equal_approx(float(mem_b30["face"]), face_b31) and is_equal_approx(float(mem_b30["x"]), mx_b31) and is_equal_approx(float(mem_b30["z"]), mz_b31) and is_equal_approx(float(mem_b30["hp"]), mhp_b31), "bandit node layout does not mutate member record scalars")
 mem_b30["mv"] = true
 expect(String(game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "chase", "", 0.0)["clip"]) == "Run" and String(game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "chase", "", 0.0)["clip"]) == game._bandit_anim_state(mem_b30, "chase", "", 0.0), "bandit node layout chase clip equals direct anim-state selection Run")
 mem_b30["mv"] = false
 mem_b30["dead"] = true
 mem_b30["deadT"] = 5.0
 var dead_layout_b31: Dictionary = game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "dead", "", 0.0)
 expect(bool(dead_layout_b31["visible"]) == true and String(dead_layout_b31["clip"]) == "Death", "bandit node layout dead at corpse time boundary visible with Death clip")
 mem_b30["deadT"] = 5.1
 expect(bool(game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "dead", "", 0.0)["visible"]) == false, "bandit node layout dead past corpse time invisible")
 mem_b30["dead"] = false
 mem_b30["deadT"] = 0.0
 expect(game._bandit_node_layout(mem_b30, {}, Vector2(mx_b31, mz_b31), "camp", "", 0.0).is_empty(), "bandit node layout empty placement gives empty")
 expect(game._bandit_node_layout({"x": mx_b31, "z": mz_b31}, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0).is_empty(), "bandit node layout member missing required fields gives empty")
 expect(game._bandit_node_layout(mem_b30, am_b31, Vector2(INF, mz_b31), "camp", "", 0.0).is_empty(), "bandit node layout non-finite player position gives empty")
 expect(game._bandit_node_layout(mem_b30, {"local": am_b31["local"], "height": NAN}, Vector2(mx_b31, mz_b31), "camp", "", 0.0).is_empty(), "bandit node layout non-finite placement height gives empty")
 expect(game.get_child_count() == child_count_b31, "bandit node layout creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit node layout restored default-off with empty registries")
 # Batch 32 (#2 production-wiring prep): pure aggregate
 # node-layouts for a whole batch-30 placement plus
 # camp-group visibility, primitives only. Direct
 # equivalence calls batch-31 _bandit_node_layout and the
 # real fields separately. No nodes/spawn/playback claim.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_node_layouts([mem_b30], asm_b31, Vector2(mx_b31, mz_b31), ["camp"], [""], [0.0]).is_empty(), "bandit node layouts switch off gives empty")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var camp_pos_b32 := Vector2(float(asm_b31["x"]), float(asm_b31["z"]))
 var agg_b32: Dictionary = game._bandit_node_layouts([mem_b30], asm_b31, camp_pos_b32, ["camp"], [""], [0.0])
 expect(agg_b32.size() == 3 and agg_b32.has("camp_group_position") and agg_b32.has("camp_group_visible") and agg_b32["members"] is Array and agg_b32["members"].size() == 1, "bandit node layouts single aggregate has camp group and one member")
 expect(agg_b32["camp_group_position"] == Vector3((asm_b31["camp_local"] as Vector2).x, float(asm_b31["camp_height"]), (asm_b31["camp_local"] as Vector2).y), "bandit camp group position equals placement camp local plus height with no invented offset")
 expect(is_equal_approx(float(agg_b32["camp_group_position"].y), float(detail_b26.fields.height(camp_pos_b32.x, camp_pos_b32.y))), "bandit camp group height equals direct fields height at camp source position")
 expect(bool(agg_b32["camp_group_visible"]) == true, "bandit camp group visible at camp source position within 320")
 expect(bool(game._bandit_node_layouts([mem_b30], asm_b31, Vector2(camp_pos_b32.x + 500.0, camp_pos_b32.y), ["camp"], [""], [0.0])["camp_group_visible"]) == false, "bandit camp group invisible beyond 320 formula")
 var synth_b32: Dictionary = {"x": 0.0, "z": 0.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "members": []}
 expect(bool(game._bandit_node_layouts([], synth_b32, Vector2(319.9, 0.0), [], [], [])["camp_group_visible"]) == true, "bandit camp group visible just inside strict 320 boundary")
 expect(bool(game._bandit_node_layouts([], synth_b32, Vector2(320.0, 0.0), [], [], [])["camp_group_visible"]) == false, "bandit camp group invisible at strict 320 boundary")
 var direct_b32: Dictionary = game._bandit_node_layout(mem_b30, asm_b31["members"][0], camp_pos_b32, "camp", "", 0.0)
 expect(agg_b32["members"][0] == direct_b32, "bandit node layouts single member equals direct batch31 layout")
 var camp_b32: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var mem0_b32: Dictionary = game._make_bandit_member_record(camp_b32, 0, "viking")
 var mem1_b32: Dictionary = game._make_bandit_member_record(camp_b32, 1, "viking")
 camp_b32["members"].append(mem0_b32)
 camp_b32["members"].append(mem1_b32)
 game._bandit_layout_camp(camp_b32, [], false)
 mem0_b32["x"] = float(mem0_b32["homeX"])
 mem0_b32["z"] = float(mem0_b32["homeZ"])
 mem1_b32["x"] = float(mem1_b32["homeX"])
 mem1_b32["z"] = float(mem1_b32["homeZ"])
 mem0_b32["face"] = 0.5
 mem1_b32["face"] = -1.0
 mem1_b32["mv"] = true
 var place_b32: Dictionary = game._bandit_local_placement(camp_b32)
 place_b32["x"] = center_b30.x
 place_b32["z"] = center_b30.y
 var child_count_b32: int = game.get_child_count()
 var face0_b32: float = float(mem0_b32["face"])
 var x0_b32: float = float(mem0_b32["x"])
 var hp0_b32: float = float(mem0_b32["hp"])
 var agg2_b32: Dictionary = game._bandit_node_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0])
 expect(agg2_b32["members"].size() == 2 and is_equal_approx(float(agg2_b32["members"][0]["yaw"]), 0.5) and is_equal_approx(float(agg2_b32["members"][1]["yaw"]), -1.0), "bandit node layouts two members preserve aligned order and yaws")
 expect(agg2_b32["members"][0]["position"] == Vector3((place_b32["members"][0]["local"] as Vector2).x, float(place_b32["members"][0]["height"]), (place_b32["members"][0]["local"] as Vector2).y) and agg2_b32["members"][1]["position"] == Vector3((place_b32["members"][1]["local"] as Vector2).x, float(place_b32["members"][1]["height"]), (place_b32["members"][1]["local"] as Vector2).y), "bandit node layouts two member positions equal placement locals plus heights")
 expect(String(agg2_b32["members"][0]["clip"]) == "Idle" and String(agg2_b32["members"][1]["clip"]) == "Run", "bandit node layouts two member clips are Idle and Run by anim selection")
 expect(agg2_b32["members"][0] == game._bandit_node_layout(mem0_b32, place_b32["members"][0], center_b30, "camp", "", 0.0), "bandit node layouts first member equals direct layout")
 expect(agg2_b32["members"][1] == game._bandit_node_layout(mem1_b32, place_b32["members"][1], center_b30, "chase", "", 0.0), "bandit node layouts second member equals direct layout")
 expect(game._bandit_node_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp"], ["", ""], [0.0, 0.0]).is_empty(), "bandit node layouts aligned size mismatch gives empty")
 var bad_place_b32: Dictionary = place_b32.duplicate()
 bad_place_b32.erase("camp_local")
 expect(game._bandit_node_layouts([mem0_b32, mem1_b32], bad_place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0]).is_empty(), "bandit node layouts missing camp local gives empty")
 expect(game._bandit_node_layouts([mem0_b32], asm_b31, Vector2(INF, 0.0), ["camp"], [""], [0.0]).is_empty(), "bandit node layouts non-finite player gives empty")
 var nan_place_b32: Dictionary = place_b32.duplicate()
 nan_place_b32["camp_height"] = NAN
 expect(game._bandit_node_layouts([mem0_b32, mem1_b32], nan_place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0]).is_empty(), "bandit node layouts non-finite camp height gives empty")
 expect(game._bandit_node_layouts([{"x": mx_b31, "z": mz_b31}], asm_b31, camp_pos_b32, ["camp"], [""], [0.0]).is_empty(), "bandit node layouts member missing fields gives empty all-or-nothing")
 var empty_b32: Dictionary = game._bandit_node_layouts([], synth_b32, Vector2.ZERO, [], [], [])
 expect(empty_b32.size() == 3 and empty_b32["members"].size() == 0 and bool(empty_b32["camp_group_visible"]) == true, "bandit node layouts empty aligned arrays return camp group with no members")
 expect(game.get_child_count() == child_count_b32, "bandit node layouts creates no nodes in main scene")
 expect(is_equal_approx(float(mem0_b32["face"]), face0_b32) and is_equal_approx(float(mem0_b32["x"]), x0_b32) and is_equal_approx(float(mem0_b32["hp"]), hp0_b32), "bandit node layouts does not mutate member record scalars")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit node layouts restored default-off with empty registries")
 # Batch 33 (#2 production-wiring prep): pure piv
 # tilt/bob and sk inner-yaw mapping, primitives only.
 # Expected values recomputed directly from the source
 # formulas. No nodes/spawn/playback claim.
 game.enable_bandit_camps = false
 var mem_b33: Dictionary = game._make_bandit_member_record(camp_b32, 0, "viking")
 var child_count_b33: int = game.get_child_count()
 expect(game._bandit_piv_layout(mem_b33, "camp", 0.5, false).is_empty(), "bandit piv layout switch off gives empty")
 game.enable_bandit_camps = true
 mem_b33["dead"] = false
 mem_b33["deadA"] = 0.0
 mem_b33["ph"] = PI / 2.0
 mem_b33["mv"] = false
 mem_b33["atkT"] = 0.0
 var ph_before_b33: float = float(mem_b33["ph"])
 var skinned_b33: Dictionary = game._bandit_piv_layout(mem_b33, "camp", 0.5, true)
 expect(skinned_b33.size() == 6 and skinned_b33["piv_rotation"] == Vector3.ZERO and is_equal_approx(float(skinned_b33["piv_bob_y"]), 0.0), "bandit piv layout skinned resets piv rotation and bob to zero")
 expect(is_equal_approx(float(skinned_b33["sk_inner_yaw"]), PI) and bool(skinned_b33["skinned"]) == true, "bandit piv layout skinned inner yaw equals PI")
 expect(is_equal_approx(float(skinned_b33["ph_after"]), ph_before_b33) and is_equal_approx(float(skinned_b33["deadA_after"]), 0.0), "bandit piv layout skinned leaves ph and deadA unchanged")
 var idle_b33: Dictionary = game._bandit_piv_layout(mem_b33, "camp", 0.0, false)
 expect(is_equal_approx(float(idle_b33["piv_bob_y"]), 0.01) and is_equal_approx(float(idle_b33["piv_rotation"].x), 0.015) and is_equal_approx(float(idle_b33["piv_rotation"].z), 0.0), "bandit piv layout idle alive tilt bob formulas at sin=1")
 mem_b33["mv"] = true
 var chase_b33: Dictionary = game._bandit_piv_layout(mem_b33, "chase", 0.0, false)
 expect(is_equal_approx(float(chase_b33["piv_bob_y"]), 0.06) and is_equal_approx(float(chase_b33["piv_rotation"].x), 0.2) and is_equal_approx(float(chase_b33["piv_rotation"].z), 0.05), "bandit piv layout moving chase tilt bob formulas")
 var walk_b33: Dictionary = game._bandit_piv_layout(mem_b33, "camp", 0.0, false)
 expect(is_equal_approx(float(walk_b33["piv_rotation"].x), 0.09), "bandit piv layout moving non-chase tilt equals 0.09")
 mem_b33["ph"] = 0.0
 var adv_b33: Dictionary = game._bandit_piv_layout(mem_b33, "chase", 0.1, false)
 expect(is_equal_approx(float(adv_b33["ph_after"]), 0.7) and is_equal_approx(float(adv_b33["piv_bob_y"]), absf(sin(0.7)) * 0.06), "bandit piv layout moving advances ph by dt*7 before sin")
 mem_b33["mv"] = false
 var advi_b33: Dictionary = game._bandit_piv_layout(mem_b33, "camp", 0.25, false)
 expect(is_equal_approx(float(advi_b33["ph_after"]), 0.4), "bandit piv layout idle advances ph by dt*1.6")
 mem_b33["mv"] = true
 mem_b33["ph"] = PI / 2.0
 mem_b33["atkT"] = 0.25
 var atk_b33: Dictionary = game._bandit_piv_layout(mem_b33, "chase", 0.0, false)
 expect(is_equal_approx(float(atk_b33["piv_rotation"].x), 0.5) and is_equal_approx(float(atk_b33["piv_bob_y"]), 0.06), "bandit piv layout attack override replaces tilt only")
 mem_b33["atkT"] = 0.0
 mem_b33["dead"] = true
 mem_b33["deadA"] = 0.0
 var dead_b33: Dictionary = game._bandit_piv_layout(mem_b33, "dead", 0.25, false, 0.33)
 expect(is_equal_approx(float(dead_b33["deadA_after"]), 0.6) and is_equal_approx(float(dead_b33["piv_rotation"].x), -1.42272) and is_equal_approx(float(dead_b33["piv_bob_y"]), -0.0936), "bandit piv layout dead tilt bob cubic formulas")
 expect(is_equal_approx(float(dead_b33["piv_rotation"].z), 0.33) and is_equal_approx(float(dead_b33["ph_after"]), PI / 2.0), "bandit piv layout dead carries prior z and leaves ph unchanged")
 mem_b33["deadA"] = 0.9
 var deadcap_b33: Dictionary = game._bandit_piv_layout(mem_b33, "dead", 1.0, false)
 expect(is_equal_approx(float(deadcap_b33["deadA_after"]), 1.0) and is_equal_approx(float(deadcap_b33["piv_rotation"].x), -1.52) and is_equal_approx(float(deadcap_b33["piv_bob_y"]), -0.1), "bandit piv layout dead caps deadA at one with full tilt")
 mem_b33["dead"] = false
 mem_b33["deadA"] = 0.0
 var deadmode_b33: Dictionary = game._bandit_piv_layout(mem_b33, "dead", 0.0, false)
 expect(is_equal_approx(float(deadmode_b33["piv_rotation"].x), 0.0) and is_equal_approx(float(deadmode_b33["deadA_after"]), 0.0), "bandit piv layout dead mode branch applies even when member not dead")
 var miss_b33: Dictionary = mem_b33.duplicate()
 miss_b33.erase("ph")
 expect(game._bandit_piv_layout(miss_b33, "camp", 0.1, false).is_empty(), "bandit piv layout missing ph gives empty")
 var nan_b33: Dictionary = mem_b33.duplicate()
 nan_b33["ph"] = NAN
 expect(game._bandit_piv_layout(nan_b33, "camp", 0.1, false).is_empty(), "bandit piv layout non-finite ph gives empty")
 var range_b33: Dictionary = mem_b33.duplicate()
 range_b33["deadA"] = 1.5
 expect(game._bandit_piv_layout(range_b33, "camp", 0.1, false).is_empty(), "bandit piv layout deadA above one gives empty")
 expect(game._bandit_piv_layout(mem_b33, "camp", -0.1, false).is_empty(), "bandit piv layout negative dt gives empty")
 expect(game._bandit_piv_layout(mem_b33, "camp", 0.1, false, INF).is_empty(), "bandit piv layout non-finite prior z gives empty")
 expect(is_equal_approx(float(mem_b33["ph"]), PI / 2.0) and bool(mem_b33["dead"]) == false, "bandit piv layout does not mutate member record scalars")
 expect(game.get_child_count() == child_count_b33, "bandit piv layout creates no nodes in main scene")
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit piv layout restored default-off with empty registries")
 # Batch 34 (#2 production-wiring prep): pure combined
 # single-member frame layout (batch-31 node + batch-33
 # piv) for one member/mode, primitives only. Direct
 # equivalence calls both parts separately. No nodes,
 # spawn, playback or production-caller claim.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_frame_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0, 0.0, false).is_empty(), "bandit frame layout switch off gives empty")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 mem_b30["dead"] = false
 mem_b30["deadT"] = 0.0
 mem_b30["mv"] = false
 mem_b30["atkT"] = 0.0
 mem_b30["deadA"] = 0.0
 mem_b30["ph"] = PI / 2.0
 var child_count_b34: int = game.get_child_count()
 var frame_b34: Dictionary = game._bandit_frame_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0, 0.0, false)
 expect(frame_b34.size() == 2 and frame_b34["node"] == game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0) and frame_b34["piv"] == game._bandit_piv_layout(mem_b30, "camp", 0.0, false), "bandit frame layout combines direct node and piv layouts for idle alive member")
 expect(String(frame_b34["node"]["clip"]) == "Idle" and bool(frame_b34["node"]["visible"]) == true and is_equal_approx(float(frame_b34["piv"]["piv_bob_y"]), 0.01), "bandit frame layout idle member node visible Idle with piv bob formula")
 mem_b30["mv"] = true
 mem_b30["ph"] = 0.0
 var chase_b34: Dictionary = game._bandit_frame_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "chase", "", 0.0, 0.1, false)
 expect(chase_b34["node"] == game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "chase", "", 0.0) and chase_b34["piv"] == game._bandit_piv_layout(mem_b30, "chase", 0.1, false) and String(chase_b34["node"]["clip"]) == "Run" and is_equal_approx(float(chase_b34["piv"]["ph_after"]), 0.7), "bandit frame layout chase moving member equals direct parts with Run clip and ph advance")
 mem_b30["mv"] = false
 mem_b30["dead"] = true
 mem_b30["deadA"] = 0.0
 mem_b30["ph"] = PI / 2.0
 var dead_b34: Dictionary = game._bandit_frame_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "dead", "", 0.0, 0.25, false, 0.33)
 expect(dead_b34["node"] == game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "dead", "", 0.0) and dead_b34["piv"] == game._bandit_piv_layout(mem_b30, "dead", 0.25, false, 0.33) and String(dead_b34["node"]["clip"]) == "Death" and is_equal_approx(float(dead_b34["piv"]["deadA_after"]), 0.6) and is_equal_approx(float(dead_b34["piv"]["piv_rotation"].z), 0.33), "bandit frame layout dead member equals direct parts with Death clip and carried piv z")
 mem_b30["dead"] = false
 mem_b30["deadA"] = 0.0
 var skin_b34: Dictionary = game._bandit_frame_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0, 0.5, true)
 expect(skin_b34["piv"] == game._bandit_piv_layout(mem_b30, "camp", 0.5, true) and is_equal_approx(float(skin_b34["piv"]["sk_inner_yaw"]), PI) and skin_b34["node"] == game._bandit_node_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0), "bandit frame layout skinned member equals direct parts with inner yaw PI")
 expect(game._bandit_frame_layout(mem_b30, {}, Vector2(mx_b31, mz_b31), "camp", "", 0.0, 0.0, false).is_empty(), "bandit frame layout invalid placement gives empty all-or-nothing")
 expect(game._bandit_frame_layout(mem_b30, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0, -0.1, false).is_empty(), "bandit frame layout negative dt gives empty all-or-nothing")
 var range_b34: Dictionary = mem_b30.duplicate()
 range_b34["deadA"] = 1.5
 expect(game._bandit_frame_layout(range_b34, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0, 0.0, false).is_empty(), "bandit frame layout piv-invalid member gives empty all-or-nothing")
 var miss_b34: Dictionary = mem_b30.duplicate()
 miss_b34.erase("ph")
 expect(game._bandit_frame_layout(miss_b34, am_b31, Vector2(mx_b31, mz_b31), "camp", "", 0.0, 0.0, false).is_empty(), "bandit frame layout missing ph member gives empty")
 expect(is_equal_approx(float(mem_b30["ph"]), PI / 2.0) and is_equal_approx(float(mem_b30["deadA"]), 0.0) and is_equal_approx(float(mem_b30["face"]), 1.25), "bandit frame layout does not mutate member record scalars")
 expect(game.get_child_count() == child_count_b34, "bandit frame layout creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit frame layout restored default-off with empty registries")
 # Batch 35 (#2 production-wiring prep): pure aggregate
 # combined frame layouts for a whole placement plus
 # camp-group (batch-32 primitives + direct batch-34
 # layouts aligned). No nodes/spawn/playback/caller.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0]).is_empty(), "bandit frame layouts switch off gives empty")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var child_count_b35: int = game.get_child_count()
 var agg_b35: Dictionary = game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0])
 expect(agg_b35.size() == 3 and agg_b35.has("camp_group_position") and agg_b35.has("camp_group_visible") and agg_b35["members"] is Array and agg_b35["members"].size() == 2, "bandit frame layouts aggregate has camp group and two members")
 expect(agg_b35["camp_group_position"] == Vector3((place_b32["camp_local"] as Vector2).x, float(place_b32["camp_height"]), (place_b32["camp_local"] as Vector2).y), "bandit frame layouts camp group position equals placement camp local plus height with no invented offset")
 expect(bool(agg_b35["camp_group_visible"]) == true, "bandit frame layouts camp group visible at camp source position within 320")
 expect(bool(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, Vector2(center_b30.x + 500.0, center_b30.y), ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0])["camp_group_visible"]) == false, "bandit frame layouts camp group invisible beyond 320 formula")
 expect(agg_b35["members"][0] == game._bandit_frame_layout(mem0_b32, place_b32["members"][0], center_b30, "camp", "", 0.0, 0.1, false, 0.0), "bandit frame layouts first member equals direct batch34 frame")
 expect(agg_b35["members"][1] == game._bandit_frame_layout(mem1_b32, place_b32["members"][1], center_b30, "chase", "", 0.0, 0.1, false, 0.0), "bandit frame layouts second member equals direct batch34 frame")
 expect(String(agg_b35["members"][0]["node"]["clip"]) == "Idle" and is_equal_approx(float(agg_b35["members"][0]["piv"]["ph_after"]), 0.16), "bandit frame layouts idle member Idle clip with ph advance dt times 1.6")
 expect(String(agg_b35["members"][1]["node"]["clip"]) == "Run" and is_equal_approx(float(agg_b35["members"][1]["piv"]["ph_after"]), 1.7), "bandit frame layouts moving member Run clip with ph advance dt times 7")
 var skinagg_b35: Dictionary = game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0])
 expect(skinagg_b35["members"][0] == game._bandit_frame_layout(mem0_b32, place_b32["members"][0], center_b30, "camp", "", 0.0, 0.1, true, 0.0) and is_equal_approx(float(skinagg_b35["members"][0]["piv"]["sk_inner_yaw"]), PI), "bandit frame layouts skinned member equals direct frame with inner yaw PI")
 var deadmem_b35: Dictionary = mem1_b32.duplicate()
 deadmem_b35["dead"] = true
 deadmem_b35["deadA"] = 0.0
 var deadagg_b35: Dictionary = game._bandit_frame_layouts([mem0_b32, deadmem_b35], place_b32, center_b30, ["camp", "dead"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.33])
 expect(deadagg_b35["members"][1] == game._bandit_frame_layout(deadmem_b35, place_b32["members"][1], center_b30, "dead", "", 0.0, 0.1, false, 0.33) and is_equal_approx(float(deadagg_b35["members"][1]["piv"]["deadA_after"]), 0.24) and is_equal_approx(float(deadagg_b35["members"][1]["piv"]["piv_rotation"].z), 0.33), "bandit frame layouts dead member equals direct frame with deadA advance and carried piv z")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0]).is_empty(), "bandit frame layouts modes size mismatch gives empty")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false], [0.0, 0.0]).is_empty(), "bandit frame layouts skinneds size mismatch gives empty")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0]).is_empty(), "bandit frame layouts piv z befores size mismatch gives empty")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], -0.1, [false, false], [0.0, 0.0]).is_empty(), "bandit frame layouts negative dt gives empty")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, Vector2(INF, 0.0), ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0]).is_empty(), "bandit frame layouts non-finite player gives empty")
 var badplace_b35: Dictionary = place_b32.duplicate()
 badplace_b35.erase("camp_local")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], badplace_b35, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0]).is_empty(), "bandit frame layouts missing camp local gives empty")
 expect(game._bandit_frame_layouts([{"x": mx_b31, "z": mz_b31}], asm_b31, camp_pos_b32, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit frame layouts invalid member gives empty all-or-nothing")
 var rangemem_b35: Dictionary = mem1_b32.duplicate()
 rangemem_b35["deadA"] = 1.5
 expect(game._bandit_frame_layouts([mem0_b32, rangemem_b35], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0]).is_empty(), "bandit frame layouts piv-invalid second member gives empty all-or-nothing")
 expect(game._bandit_frame_layouts([mem0_b32, mem1_b32], place_b32, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, 1], [0.0, 0.0]).is_empty(), "bandit frame layouts non-bool skinned entry gives empty")
 var empty_b35: Dictionary = game._bandit_frame_layouts([], synth_b32, Vector2.ZERO, [], [], [], 0.1, [], [])
 expect(empty_b35.size() == 3 and empty_b35["members"].size() == 0 and bool(empty_b35["camp_group_visible"]) == true, "bandit frame layouts empty aligned arrays return camp group with no members")
 expect(bool(game._bandit_frame_layouts([], synth_b32, Vector2(320.0, 0.0), [], [], [], 0.1, [], [])["camp_group_visible"]) == false, "bandit frame layouts camp group invisible at strict 320 boundary")
 expect(game.get_child_count() == child_count_b35, "bandit frame layouts creates no nodes in main scene")
 expect(is_equal_approx(float(mem0_b32["face"]), face0_b32) and is_equal_approx(float(mem0_b32["x"]), x0_b32) and is_equal_approx(float(mem0_b32["hp"]), hp0_b32) and is_equal_approx(float(mem1_b32["ph"]), 1.0), "bandit frame layouts does not mutate member record scalars")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit frame layouts restored default-off with empty registries")
 # Batch 36 (#2 production-wiring prep): pure
 # assembler-to-frames pipeline (batch-30 assembler
 # then batch-35 aggregate frames). Direct equivalence
 # calls both helpers separately. No nodes/spawn/
 # playback/caller; assembler records are discarded.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem0_b32], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames switch off gives empty")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = null
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem0_b32], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames absent sampler gives empty")
 game._source_chunk_detail_v84 = detail_b26
 var camp_b36: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var mem_b36: Dictionary = game._make_bandit_member_record(camp_b36, 0, "viking")
 camp_b36["members"].append(mem_b36)
 game._bandit_layout_camp(camp_b36, [], false)
 mem_b36["x"] = float(mem_b36["homeX"])
 mem_b36["z"] = float(mem_b36["homeZ"])
 mem_b36["face"] = 0.75
 mem_b36["dead"] = false
 mem_b36["deadT"] = 0.0
 mem_b36["deadA"] = 0.0
 mem_b36["ph"] = PI / 2.0
 mem_b36["mv"] = false
 mem_b36["atkT"] = 0.0
 var child_count_b36: int = game.get_child_count()
 var face_b36: float = float(mem_b36["face"])
 var x_b36: float = float(mem_b36["x"])
 var hp_b36: float = float(mem_b36["hp"])
 var pipe_b36: Dictionary = game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0])
 var direct_place_b36: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 var direct_frames_b36: Dictionary = game._bandit_frame_layouts([mem_b36], direct_place_b36, center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0])
 expect(pipe_b36.size() == 2 and pipe_b36["placement"].size() == 8 and pipe_b36["frames"].size() == 3 and pipe_b36["frames"]["members"].size() == 1, "bandit pre-spawn frames pipeline returns placement and aggregate frames")
 expect(pipe_b36["placement"] == direct_place_b36, "bandit pre-spawn frames placement equals direct batch30 assembler result")
 expect(pipe_b36["frames"] == direct_frames_b36, "bandit pre-spawn frames frames equal direct batch35 aggregate on direct placement")
 expect(int(pipe_b36["placement"]["member_count"]) == 1 and is_equal_approx(float(pipe_b36["placement"]["x"]), center_b30.x) and is_equal_approx(float(pipe_b36["placement"]["z"]), center_b30.y), "bandit pre-spawn frames placement site and member count preserved")
 expect(bool(pipe_b36["frames"]["camp_group_visible"]) == true and pipe_b36["frames"]["camp_group_position"] == Vector3((direct_place_b36["camp_local"] as Vector2).x, float(direct_place_b36["camp_height"]), (direct_place_b36["camp_local"] as Vector2).y), "bandit pre-spawn frames camp group visible at camp with position from placement")
 expect(String(pipe_b36["frames"]["members"][0]["node"]["clip"]) == "Idle" and is_equal_approx(float(pipe_b36["frames"]["members"][0]["piv"]["ph_after"]), PI / 2.0 + 0.16), "bandit pre-spawn frames idle member Idle clip with ph advance dt times 1.6")
 var skinpipe_b36: Dictionary = game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [true], [0.0])
 var skindirect_b36: Dictionary = game._bandit_frame_layouts([mem_b36], direct_place_b36, center_b30, ["camp"], [""], [0.0], 0.1, [true], [0.0])
 expect(skinpipe_b36["frames"] == skindirect_b36 and is_equal_approx(float(skinpipe_b36["frames"]["members"][0]["piv"]["sk_inner_yaw"]), PI), "bandit pre-spawn frames skinned member equals direct frames with inner yaw PI")
 var deadmem_b36: Dictionary = mem_b36.duplicate()
 deadmem_b36["dead"] = true
 deadmem_b36["deadA"] = 0.0
 var deadpipe_b36: Dictionary = game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [deadmem_b36], center_b30, ["dead"], [""], [0.0], 0.1, [false], [0.33])
 var deaddirect_b36: Dictionary = game._bandit_frame_layouts([deadmem_b36], direct_place_b36, center_b30, ["dead"], [""], [0.0], 0.1, [false], [0.33])
 expect(deadpipe_b36["frames"] == deaddirect_b36 and is_equal_approx(float(deadpipe_b36["frames"]["members"][0]["piv"]["deadA_after"]), 0.24) and is_equal_approx(float(deadpipe_b36["frames"]["members"][0]["piv"]["piv_rotation"].z), 0.33), "bandit pre-spawn frames dead member equals direct frames with deadA advance and carried piv z")
 expect(game._bandit_pre_spawn_frames([0.5], 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames exhausted assembler randomness gives empty all-or-nothing")
 expect(game._bandit_pre_spawn_frames(rand_b30, NAN, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames non-finite member randomness gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, Vector2(INF, 0.0), 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames non-finite city gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, -1.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames negative city zone gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], -0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames negative dt gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], Vector2(INF, 0.0), ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames non-finite player gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames empty members size mismatch gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36, mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames too many members size mismatch gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, [], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames modes size mismatch gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false, false], [0.0]).is_empty(), "bandit pre-spawn frames skinneds size mismatch gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], []).is_empty(), "bandit pre-spawn frames piv z befores size mismatch gives empty")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [{"x": mx_b31, "z": mz_b31}], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames invalid member gives empty all-or-nothing")
 var rangemem_b36: Dictionary = mem_b36.duplicate()
 rangemem_b36["deadA"] = 1.5
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [rangemem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [false], [0.0]).is_empty(), "bandit pre-spawn frames piv-invalid member gives empty all-or-nothing")
 expect(game._bandit_pre_spawn_frames(rand_b30, 0.0, city_b30, 600.0, [mem_b36], center_b30, ["camp"], [""], [0.0], 0.1, [1], [0.0]).is_empty(), "bandit pre-spawn frames non-bool skinned entry gives empty")
 expect(game.get_child_count() == child_count_b36, "bandit pre-spawn frames creates no nodes in main scene")
 expect(is_equal_approx(float(mem_b36["face"]), face_b36) and is_equal_approx(float(mem_b36["x"]), x_b36) and is_equal_approx(float(mem_b36["hp"]), hp_b36) and is_equal_approx(float(mem_b36["ph"]), PI / 2.0), "bandit pre-spawn frames does not mutate caller member record scalars")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit pre-spawn frames restored default-off with empty registries")
 # Batch 37 (#2 production-wiring prep): pure
 # update-to-frames pipeline (batch-14 update_one
 # per member, mode/anim derived from its return,
 # refreshed local via batch-27 converter, then
 # batch-35 frames). Direct equivalence: frames
 # equal a direct _bandit_frame_layouts call on
 # the refreshed placement with returned
 # modes/anims, refreshed locals equal direct
 # _bandit_world_to_local calls on updated records.
 # Updates mutate records in place exactly like
 # direct _bandit_update_one calls (batch 14);
 # pre-validated {} mutate nothing. No nodes/
 # spawn/playback/caller.
 var good_h_b37 := func(_x: float, _z: float) -> float: return 10.0
 game._source_chunk_detail_v84 = detail_b26
 game.enable_bandit_camps = true
 var place_b37: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 var orig_local_b37: Vector2 = place_b37["members"][0]["local"]
 var camp_b37: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var mem_b37: Dictionary = game._make_bandit_member_record(camp_b37, 0, "viking")
 camp_b37["members"].append(mem_b37)
 game._bandit_layout_camp(camp_b37, [], false)
 mem_b37["x"] = float(mem_b37["homeX"])
 mem_b37["z"] = float(mem_b37["homeZ"])
 mem_b37["face"] = 0.75
 mem_b37["ph"] = PI / 2.0
 var child_count_b37: int = game.get_child_count()
 var x_b37: float = float(mem_b37["x"])
 game.enable_bandit_camps = false
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames switch off gives empty")
 game.enable_bandit_camps = true
 expect(is_equal_approx(float(mem_b37["x"]), x_b37), "bandit update frames switch off does not mutate member")
 var terrain_backup_b37: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames unavailable source origin gives empty without update")
 expect(is_equal_approx(float(mem_b37["x"]), x_b37), "bandit update frames unavailable origin does not mutate member")
 game.terrain_data = terrain_backup_b37
 var pipe_b37: Dictionary = game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0])
 var direct_frames_b37: Dictionary = game._bandit_frame_layouts([mem_b37], pipe_b37["placement"], center_b30, [String(pipe_b37["updates"][0]["mode"])], [String(pipe_b37["updates"][0]["anim"])], [0.0], 0.1, [false], [0.0])
 expect(pipe_b37.size() == 3 and pipe_b37["updates"].size() == 1 and pipe_b37["frames"].size() == 3 and pipe_b37["frames"]["members"].size() == 1, "bandit update frames pipeline returns updates refreshed placement and aggregate frames")
 expect(pipe_b37["frames"] == direct_frames_b37, "bandit update frames frames equal direct batch35 aggregate on refreshed placement with derived mode and anim")
 expect(String(pipe_b37["updates"][0]["mode"]) == "hide" and bool(pipe_b37["updates"][0]["mv"]) == true and String(pipe_b37["updates"][0]["anim"]) == "Sneak", "bandit update frames day member derives hide mode moving Sneak from update result")
 expect(String(pipe_b37["frames"]["members"][0]["node"]["clip"]) == "Sneak" and is_equal_approx(float(pipe_b37["frames"]["members"][0]["piv"]["ph_after"]), PI / 2.0 + 0.7), "bandit update frames hide member Sneak clip with ph advance dt times 7 while moving")
 expect(pipe_b37["placement"]["members"][0]["local"] == game._bandit_world_to_local(Vector2(float(mem_b37["x"]), float(mem_b37["z"]))) and is_equal_approx(float(pipe_b37["placement"]["members"][0]["height"]), 10.0), "bandit update frames refreshed local and height equal direct conversion and caller height on updated record")
 expect(place_b37["members"][0]["local"] == orig_local_b37, "bandit update frames does not mutate caller placement locals")
 var x_after_b37: float = float(mem_b37["x"])
 var campC_b37: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 campC_b37["alert"] = true
 var memC_b37: Dictionary = game._make_bandit_member_record(campC_b37, 0, "viking")
 campC_b37["members"].append(memC_b37)
 game._bandit_layout_camp(campC_b37, [], false)
 memC_b37["x"] = float(memC_b37["homeX"])
 memC_b37["z"] = float(memC_b37["homeZ"])
 memC_b37["ph"] = PI / 2.0
 var playerC_b37 := Vector2(float(memC_b37["x"]) + 50.0, float(memC_b37["z"]))
 var pipeC_b37: Dictionary = game._bandit_update_frames([memC_b37], place_b37, 0.1, false, playerC_b37, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0])
 var directC_b37: Dictionary = game._bandit_frame_layouts([memC_b37], pipeC_b37["placement"], playerC_b37, ["chase"], ["Run"], [0.0], 0.1, [false], [0.0])
 var directpivC_b37: Dictionary = game._bandit_piv_layout(memC_b37, "chase", 0.1, false, 0.0)
 expect(String(pipeC_b37["updates"][0]["mode"]) == "chase" and bool(pipeC_b37["updates"][0]["mv"]) == true and String(pipeC_b37["updates"][0]["anim"]) == "Run" and absf(float(memC_b37["x"]) - (playerC_b37.x - 49.52)) < 0.001, "bandit update frames alert member derives chase mode moving Run toward player")
 expect(String(pipeC_b37["frames"]["members"][0]["node"]["clip"]) == "Run" and is_equal_approx(float(pipeC_b37["frames"]["members"][0]["piv"]["ph_after"]), float(directpivC_b37["ph_after"])), "bandit update frames chase member Run clip with piv equal to direct piv layout")
 expect(pipeC_b37["placement"]["members"][0]["local"] == game._bandit_world_to_local(Vector2(float(memC_b37["x"]), float(memC_b37["z"]))) and pipeC_b37["placement"]["members"][0]["local"] != orig_local_b37, "bandit update frames chase refreshed local follows updated record not stale placement local")
 expect(pipeC_b37["frames"] == directC_b37 and bool(pipeC_b37["frames"]["camp_group_visible"]) == true, "bandit update frames chase frames equal direct aggregate with camp group visible")
 var campD_b37: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var memD_b37: Dictionary = game._make_bandit_member_record(campD_b37, 0, "viking")
 campD_b37["members"].append(memD_b37)
 game._bandit_layout_camp(campD_b37, [], false)
 memD_b37["x"] = float(memD_b37["homeX"])
 memD_b37["z"] = float(memD_b37["homeZ"])
 memD_b37["dead"] = true
 memD_b37["deadT"] = 0.0
 memD_b37["deadA"] = 0.0
 var pipeD_b37: Dictionary = game._bandit_update_frames([memD_b37], place_b37, 0.1, false, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.33])
 var directD_b37: Dictionary = game._bandit_frame_layouts([memD_b37], pipeD_b37["placement"], center_b30, ["dead"], ["Death"], [0.0], 0.1, [false], [0.33])
 expect(String(pipeD_b37["updates"][0]["mode"]) == "dead" and is_equal_approx(float(memD_b37["deadT"]), 0.1), "bandit update frames dead member derives dead mode and advances deadT in place")
 expect(String(pipeD_b37["frames"]["members"][0]["node"]["clip"]) == "Death" and is_equal_approx(float(pipeD_b37["frames"]["members"][0]["piv"]["deadA_after"]), 0.24) and is_equal_approx(float(pipeD_b37["frames"]["members"][0]["piv"]["piv_rotation"].z), 0.33), "bandit update frames dead member Death clip with deadA advance and carried piv z")
 expect(pipeD_b37["frames"] == directD_b37, "bandit update frames dead frames equal direct aggregate on refreshed placement")
 expect(game._bandit_update_frames([mem_b37], place_b37, -0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames negative dt gives empty")
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, Vector2(INF, 0.0), false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames non-finite player gives empty")
 expect(game._bandit_update_frames([], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames empty members size mismatch gives empty")
 expect(game._bandit_update_frames([mem_b37, mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames too many members size mismatch gives empty")
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [], [false], [0.0]).is_empty(), "bandit update frames random values size mismatch gives empty")
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [1], [0.0]).is_empty(), "bandit update frames non-bool skinned entry gives empty")
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], []).is_empty(), "bandit update frames piv z befores size mismatch gives empty")
 expect(game._bandit_update_frames([mem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], Callable(), [0.0], [false], [0.0]).is_empty(), "bandit update frames invalid height callable gives empty")
 expect(game._bandit_update_frames([{"x": mx_b31, "z": mz_b31}], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames invalid member gives empty before any update")
 var rangemem_b37: Dictionary = mem_b37.duplicate()
 rangemem_b37["deadA"] = 1.5
 expect(game._bandit_update_frames([rangemem_b37], place_b37, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0]).is_empty(), "bandit update frames deadA out of range gives empty before any update")
 expect(is_equal_approx(float(mem_b37["x"]), x_after_b37), "bandit update frames pre-validated empty results do not mutate member")
 expect(game.get_child_count() == child_count_b37, "bandit update frames creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit update frames restored default-off with empty registries")
 # Batch 38 (#2 production-wiring prep): pure
 # successive update-to-frames steps (direct
 # batch-37 calls threaded step by step on the
 # same records). Direct equivalence: a second
 # identically built member runs the two steps as
 # separate _bandit_update_frames calls threading
 # the refreshed placement; wrapper steps/final
 # placement/final frames must equal those direct
 # results exactly. All steps pre-validated before
 # the first update, so invalid later steps mutate
 # nothing. No nodes/spawn/playback/caller.
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var place_b38: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 var orig_local_b38: Vector2 = place_b38["members"][0]["local"]
 var steps_b38: Array = [{"dt": 0.1, "is_day": true, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}, {"dt": 0.1, "is_day": true, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}]
 var camp_b38: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var mem_b38: Dictionary = game._make_bandit_member_record(camp_b38, 0, "viking")
 camp_b38["members"].append(mem_b38)
 game._bandit_layout_camp(camp_b38, [], false)
 mem_b38["x"] = float(mem_b38["homeX"])
 mem_b38["z"] = float(mem_b38["homeZ"])
 mem_b38["face"] = 0.75
 mem_b38["ph"] = PI / 2.0
 var campX_b38: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var memX_b38: Dictionary = game._make_bandit_member_record(campX_b38, 0, "viking")
 campX_b38["members"].append(memX_b38)
 game._bandit_layout_camp(campX_b38, [], false)
 memX_b38["x"] = float(memX_b38["homeX"])
 memX_b38["z"] = float(memX_b38["homeZ"])
 memX_b38["face"] = 0.75
 memX_b38["ph"] = PI / 2.0
 var child_count_b38: int = game.get_child_count()
 var x_b38: float = float(mem_b38["x"])
 game.enable_bandit_camps = false
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, steps_b38, city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps switch off gives empty")
 game.enable_bandit_camps = true
 expect(is_equal_approx(float(mem_b38["x"]), x_b38), "bandit update frames steps switch off does not mutate member")
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, [], city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps empty steps gives empty")
 var terrain_backup_b38: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, steps_b38, city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps unavailable source origin gives empty without update")
 expect(is_equal_approx(float(mem_b38["x"]), x_b38), "bandit update frames steps unavailable origin does not mutate member")
 game.terrain_data = terrain_backup_b38
 var wrap_b38: Dictionary = game._bandit_update_frames_steps([mem_b38], place_b38, steps_b38, city_b30, 600.0, [], good_h_b37, [false], [0.0])
 var dir1_b38: Dictionary = game._bandit_update_frames([memX_b38], place_b38, 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0])
 var dir2_b38: Dictionary = game._bandit_update_frames([memX_b38], dir1_b38["placement"], 0.1, true, center_b30, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0])
 expect(wrap_b38.size() == 3 and wrap_b38["steps"].size() == 2 and wrap_b38["steps"][0].size() == 3 and wrap_b38["steps"][1].size() == 3 and wrap_b38["frames"].size() == 3 and wrap_b38["frames"]["members"].size() == 1, "bandit update frames steps returns per-step results final placement and final frames")
 expect(wrap_b38["steps"][0] == dir1_b38 and wrap_b38["steps"][1] == dir2_b38, "bandit update frames steps per-step results equal direct successive batch37 calls")
 expect(wrap_b38["placement"] == dir2_b38["placement"] and wrap_b38["frames"] == dir2_b38["frames"], "bandit update frames steps final placement and frames equal direct second batch37 call")
 expect(is_equal_approx(float(mem_b38["x"]), float(memX_b38["x"])) and is_equal_approx(float(mem_b38["z"]), float(memX_b38["z"])) and is_equal_approx(float(mem_b38["face"]), float(memX_b38["face"])), "bandit update frames steps member state after two steps equals direct successive calls")
 expect(String(wrap_b38["steps"][0]["updates"][0]["mode"]) == "hide" and String(wrap_b38["steps"][1]["updates"][0]["mode"]) == "hide" and String(wrap_b38["steps"][0]["updates"][0]["anim"]) == "Sneak", "bandit update frames steps hide modes derived per step with first step Sneak")
 expect(String(wrap_b38["steps"][0]["frames"]["members"][0]["node"]["clip"]) == "Sneak" and is_equal_approx(float(wrap_b38["steps"][0]["frames"]["members"][0]["piv"]["ph_after"]), PI / 2.0 + 0.7), "bandit update frames steps first step Sneak clip with ph advance dt times 7 while moving")
 expect(is_equal_approx(float(mem_b38["ph"]), PI / 2.0), "bandit update frames steps ph stays returned-only and is not written back to member")
 expect(place_b38["members"][0]["local"] == orig_local_b38, "bandit update frames steps does not mutate caller placement locals")
 var campC_b38: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 campC_b38["alert"] = true
 var memC_b38: Dictionary = game._make_bandit_member_record(campC_b38, 0, "viking")
 campC_b38["members"].append(memC_b38)
 game._bandit_layout_camp(campC_b38, [], false)
 memC_b38["x"] = float(memC_b38["homeX"])
 memC_b38["z"] = float(memC_b38["homeZ"])
 memC_b38["ph"] = PI / 2.0
 var campCX_b38: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 campCX_b38["alert"] = true
 var memCX_b38: Dictionary = game._make_bandit_member_record(campCX_b38, 0, "viking")
 campCX_b38["members"].append(memCX_b38)
 game._bandit_layout_camp(campCX_b38, [], false)
 memCX_b38["x"] = float(memCX_b38["homeX"])
 memCX_b38["z"] = float(memCX_b38["homeZ"])
 memCX_b38["ph"] = PI / 2.0
 var playerC_b38 := Vector2(float(memC_b38["x"]) + 50.0, float(memC_b38["z"]))
 var stepsC_b38: Array = [{"dt": 0.1, "is_day": false, "player_pos": playerC_b38, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}, {"dt": 0.1, "is_day": false, "player_pos": playerC_b38, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}]
 var wrapC_b38: Dictionary = game._bandit_update_frames_steps([memC_b38], place_b38, stepsC_b38, city_b30, 600.0, [], good_h_b37, [false], [0.0])
 var dirC1_b38: Dictionary = game._bandit_update_frames([memCX_b38], place_b38, 0.1, false, playerC_b38, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0])
 var dirC2_b38: Dictionary = game._bandit_update_frames([memCX_b38], dirC1_b38["placement"], 0.1, false, playerC_b38, false, city_b30, 600.0, [], good_h_b37, [0.0], [false], [0.0])
 expect(String(wrapC_b38["steps"][0]["updates"][0]["mode"]) == "chase" and String(wrapC_b38["steps"][1]["updates"][0]["mode"]) == "chase" and String(wrapC_b38["steps"][0]["updates"][0]["anim"]) == "Run" and String(wrapC_b38["steps"][1]["updates"][0]["anim"]) == "Run", "bandit update frames steps chase modes and Run anims derived per step")
 expect(absf(float(memC_b38["x"]) - (playerC_b38.x - 49.04)) < 0.001 and is_equal_approx(float(memC_b38["x"]), float(memCX_b38["x"])), "bandit update frames steps chase member moved two steps of 0.48 toward player")
 expect(wrapC_b38["steps"][0] == dirC1_b38 and wrapC_b38["steps"][1] == dirC2_b38 and wrapC_b38["frames"] == dirC2_b38["frames"] and wrapC_b38["placement"] == dirC2_b38["placement"], "bandit update frames steps chase results equal direct successive batch37 calls")
 expect(String(wrapC_b38["frames"]["members"][0]["node"]["clip"]) == "Run", "bandit update frames steps chase final frame clip Run")
 var campD_b38: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var memD_b38: Dictionary = game._make_bandit_member_record(campD_b38, 0, "viking")
 campD_b38["members"].append(memD_b38)
 game._bandit_layout_camp(campD_b38, [], false)
 memD_b38["x"] = float(memD_b38["homeX"])
 memD_b38["z"] = float(memD_b38["homeZ"])
 memD_b38["dead"] = true
 memD_b38["deadT"] = 0.0
 memD_b38["deadA"] = 0.0
 var stepsD_b38: Array = [{"dt": 0.1, "is_day": false, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}, {"dt": 0.1, "is_day": false, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}]
 var wrapD_b38: Dictionary = game._bandit_update_frames_steps([memD_b38], place_b38, stepsD_b38, city_b30, 600.0, [], good_h_b37, [false], [0.33])
 expect(is_equal_approx(float(memD_b38["deadT"]), 0.2), "bandit update frames steps dead member deadT advances in place on both steps")
 expect(String(wrapD_b38["steps"][0]["updates"][0]["mode"]) == "dead" and String(wrapD_b38["steps"][1]["updates"][0]["mode"]) == "dead" and String(wrapD_b38["steps"][0]["frames"]["members"][0]["node"]["clip"]) == "Death" and String(wrapD_b38["steps"][1]["frames"]["members"][0]["node"]["clip"]) == "Death", "bandit update frames steps dead modes and Death clips per step")
 expect(is_equal_approx(float(wrapD_b38["steps"][0]["frames"]["members"][0]["piv"]["deadA_after"]), 0.24) and is_equal_approx(float(wrapD_b38["steps"][1]["frames"]["members"][0]["piv"]["deadA_after"]), 0.24) and is_equal_approx(float(memD_b38["deadA"]), 0.0), "bandit update frames steps deadA_after returned per step and member deadA not written back")
 var x_before_invalid_b38: float = float(mem_b38["x"])
 var valid_step_b38: Dictionary = {"dt": 0.1, "is_day": true, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, [valid_step_b38, {"dt": -0.1, "is_day": true, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}], city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps invalid second step negative dt gives empty before any update")
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, [valid_step_b38, {"dt": 0.1, "is_day": true, "player_pos": center_b30, "player_dead": false, "random_values": [], "rob_random": 0.0}], city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps invalid second step random mismatch gives empty before any update")
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, [valid_step_b38, {"dt": NAN, "is_day": true, "player_pos": center_b30, "player_dead": false, "random_values": [0.0], "rob_random": 0.0}], city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps invalid second step NaN dt gives empty before any update")
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, [0.1], city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps non-dictionary step gives empty")
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, [{"dt": 0.1}], city_b30, 600.0, [], good_h_b37, [false], [0.0]).is_empty(), "bandit update frames steps step missing required keys gives empty")
 expect(game._bandit_update_frames_steps([mem_b38], place_b38, steps_b38, city_b30, 600.0, [], good_h_b37, [1], [0.0]).is_empty(), "bandit update frames steps non-bool skinned entry gives empty before any update")
 expect(is_equal_approx(float(mem_b38["x"]), x_before_invalid_b38), "bandit update frames steps pre-validated empty results do not mutate member")
 expect(game.get_child_count() == child_count_b38, "bandit update frames steps creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit update frames steps restored default-off with empty registries")
 # Batch 40 (#2 production-wiring prep): pure
 # relocated-placement link (batch-17
 # _bandit_relocate then batch-28
 # _bandit_local_placement merged to the 8-key
 # placement). Direct equivalence below calls
 # _bandit_relocate + _bandit_local_placement
 # separately on an identical twin camp. No
 # spawn/node/tree/prop/production-caller claim;
 # the pendingMove and >170m gate stays in
 # _bandit_update_all.
 var roads_b40: Array = [[-2100.0, -2000.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 2100.0, 2000.0]]
 var region_b40 := func(_x: float, _z: float) -> Array: return [0.0, 0.95, 0.05, 0.0, 0.0, 0.0]
 var coast_b40 := func(_x: float, _z: float) -> float: return 300.0
 var r2000_b40 := (2000.0 / 4500.0 + 1.0) * 0.5
 var rand_b40: Array = [r2000_b40, r2000_b40, 0.0]
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 var campA_b40: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memA_b40: Dictionary = game._make_bandit_member_record(campA_b40, 0, "viking")
 campA_b40["members"].append(memA_b40)
 game._bandit_layout_camp(campA_b40, [], false)
 memA_b40["x"] = float(memA_b40["homeX"])
 memA_b40["z"] = float(memA_b40["homeZ"])
 campA_b40["pendingMove"] = true
 campA_b40["alert"] = true
 campA_b40["robbed"] = true
 campA_b40["lostT"] = 2.0
 expect(game._bandit_relocated_placement(campA_b40, [campA_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campA_b40["x"]), 0.0) and campA_b40["pendingMove"] == true, "bandit relocated placement switch off gives empty and relocates nothing despite retained sampler")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = null
 expect(game._bandit_relocated_placement(campA_b40, [campA_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campA_b40["x"]), 0.0) and campA_b40["pendingMove"] == true, "bandit relocated placement absent retained fields gives empty before any relocation")
 game._source_chunk_detail_v84 = detail_b26
 var placeA_b40: Dictionary = game._bandit_relocated_placement(campA_b40, [campA_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, [])
 expect(placeA_b40.size() == 8 and int(placeA_b40.get("member_count", -1)) == 1 and placeA_b40["members"].size() == 1 and is_equal_approx(float(placeA_b40["x"]), 2000.0) and is_equal_approx(float(placeA_b40["z"]), 2000.0) and placeA_b40["amb"] == Vector2(2100, 2000), "bandit relocated placement returns 8-key placement at the direct relocation site")
 expect(campA_b40["pendingMove"] == false and campA_b40["alert"] == false and campA_b40["robbed"] == false and is_equal_approx(float(campA_b40["lostT"]), 0.0) and is_equal_approx(float(memA_b40["x"]), float(memA_b40["homeX"])) and is_equal_approx(float(memA_b40["z"]), float(memA_b40["homeZ"])) and is_equal_approx(float(memA_b40["fleeT"]), 0.0), "bandit relocated placement camp fields reset and member stands at new home exactly as direct relocate")
 var campB_b40: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memB_b40: Dictionary = game._make_bandit_member_record(campB_b40, 0, "viking")
 campB_b40["members"].append(memB_b40)
 game._bandit_layout_camp(campB_b40, [], false)
 memB_b40["x"] = float(memB_b40["homeX"])
 memB_b40["z"] = float(memB_b40["homeZ"])
 campB_b40["pendingMove"] = true
 campB_b40["alert"] = true
 campB_b40["robbed"] = true
 campB_b40["lostT"] = 2.0
 var direct_relocated_b40: bool = game._bandit_relocate(campB_b40, [campB_b40], rand_b40.duplicate(), far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, [])
 var placeB_b40: Dictionary = game._bandit_local_placement(campB_b40)
 expect(direct_relocated_b40 and is_equal_approx(float(placeA_b40["x"]), float(campB_b40["x"])) and is_equal_approx(float(placeA_b40["z"]), float(campB_b40["z"])) and placeA_b40["amb"] == campB_b40["amb"], "bandit relocated placement site equals direct relocate on identical twin camp")
 expect(placeA_b40["camp_local"] == placeB_b40["camp_local"] and placeA_b40["ambush_local"] == placeB_b40["ambush_local"] and is_equal_approx(float(placeA_b40["camp_height"]), float(placeB_b40["camp_height"])) and placeA_b40["members"] == placeB_b40["members"], "bandit relocated placement locals and members equal direct local placement after direct relocate")
 expect(is_equal_approx(float(placeA_b40["camp_height"]), float(detail_b26.fields.height(float(placeA_b40["x"]), float(placeA_b40["z"])))), "bandit relocated placement camp height equals real fields height at relocated camp site")
 var pmA_b40: Dictionary = placeA_b40["members"][0]
 expect(pmA_b40["local"] == game._bandit_world_to_local(Vector2(float(memA_b40["x"]), float(memA_b40["z"]))) and pmA_b40["home_local"] == game._bandit_world_to_local(Vector2(float(memA_b40["homeX"]), float(memA_b40["homeZ"]))) and is_equal_approx(float(pmA_b40["height"]), float(detail_b26.fields.height(float(memA_b40["x"]), float(memA_b40["z"])))), "bandit relocated placement member locals and height equal direct conversion and real fields at relocated member")
 var child_count_b40: int = game.get_child_count()
 campA_b40["pendingMove"] = true
 expect(game._bandit_relocated_placement(campA_b40, [campA_b40], [0.5], far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campA_b40["x"]), 2000.0) and campA_b40["pendingMove"] == true, "bandit relocated placement exhausted randomness gives empty and keeps camp site and pendingMove")
 var campC_b40: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memC_b40: Dictionary = game._make_bandit_member_record(campC_b40, 0, "viking")
 campC_b40["members"].append(memC_b40)
 game._bandit_layout_camp(campC_b40, [], false)
 campC_b40["pendingMove"] = true
 expect(game._bandit_relocated_placement(campC_b40, [campC_b40], rand_b40, Vector2(INF, 0.0), zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campC_b40["x"]), 0.0) and campC_b40["pendingMove"] == true, "bandit relocated placement non-finite city gives empty before relocation")
 expect(game._bandit_relocated_placement(campC_b40, [campC_b40], rand_b40, far_city_b14, -1.0, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campC_b40["x"]), 0.0), "bandit relocated placement negative zone gives empty before relocation")
 expect(game._bandit_relocated_placement(campC_b40, [campC_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, Callable(), region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campC_b40["x"]), 0.0), "bandit relocated placement invalid height callable gives empty before relocation")
 var campD_b40: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memD_b40: Dictionary = game._make_bandit_member_record(campD_b40, 0, "viking")
 campD_b40["members"].append(memD_b40)
 game._bandit_layout_camp(campD_b40, [], false)
 memD_b40.erase("homeX")
 campD_b40["pendingMove"] = true
 expect(game._bandit_relocated_placement(campD_b40, [campD_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campD_b40["x"]), 0.0) and campD_b40["pendingMove"] == true, "bandit relocated placement member missing home gives empty before relocation")
 var campE_b40: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memE_b40: Dictionary = game._make_bandit_member_record(campE_b40, 0, "viking")
 campE_b40["members"].append(memE_b40)
 game._bandit_layout_camp(campE_b40, [], false)
 memE_b40["x"] = INF
 campE_b40["pendingMove"] = true
 expect(game._bandit_relocated_placement(campE_b40, [campE_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campE_b40["x"]), 0.0) and campE_b40["pendingMove"] == true, "bandit relocated placement non-finite member coordinate gives empty before relocation")
 var campF_b40: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 campF_b40.erase("amb")
 expect(game._bandit_relocated_placement(campF_b40, [campF_b40], rand_b40, far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, []).is_empty() and is_equal_approx(float(campF_b40["x"]), 0.0), "bandit relocated placement missing amb gives empty before relocation")
 expect(game.get_child_count() == child_count_b40, "bandit relocated placement creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit relocated placement restored default-off with empty registries")
 # Batch 41 (#2 production-wiring prep): pure
 # single-camp relocated-update-frames pipeline
 # (pendingMove/>170 gate + camp alert + batch-37
 # update-to-frames). Direct equivalence below
 # calls _bandit_relocated_placement (gate twin),
 # _bandit_update_camp_alert and
 # _bandit_update_frames separately on identical
 # twin camps. No spawn/node/tree/prop claim.
 var child_count_b41: int = game.get_child_count()
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 var campA_b41: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memA_b41: Dictionary = game._make_bandit_member_record(campA_b41, 0, "viking")
 campA_b41["members"].append(memA_b41)
 game._bandit_layout_camp(campA_b41, [], false)
 memA_b41["x"] = float(memA_b41["homeX"])
 memA_b41["z"] = float(memA_b41["homeZ"])
 campA_b41["pendingMove"] = true
 campA_b41["alert"] = true
 campA_b41["lostT"] = 3.0
 expect(game._bandit_relocated_update_frames(campA_b41, [campA_b41], [memA_b41], {}, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0]).is_empty() and is_equal_approx(float(campA_b41["x"]), 0.0) and campA_b41["pendingMove"] == true and campA_b41["alert"] == true and is_equal_approx(float(campA_b41["lostT"]), 3.0) and is_equal_approx(float(memA_b41["x"]), float(memA_b41["homeX"])), "bandit relocated update frames switch off gives empty and mutates nothing despite retained sampler")
 game.enable_bandit_camps = true
 campA_b41["robbed"] = true
 campA_b41["lostT"] = 2.0
 var resA_b41: Dictionary = game._bandit_relocated_update_frames(campA_b41, [campA_b41], [memA_b41], {}, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 expect(resA_b41.size() == 5 and resA_b41["relocated"] == true and resA_b41["updates"].size() == 1 and int(resA_b41["placement"].get("member_count", -1)) == 1 and is_equal_approx(float(resA_b41["placement"]["x"]), 2000.0) and is_equal_approx(float(resA_b41["placement"]["z"]), 2000.0) and resA_b41["placement"]["amb"] == Vector2(2100, 2000), "bandit relocated update frames gate fires returns five-key result at the batch40 relocation site")
 expect(campA_b41["pendingMove"] == false and campA_b41["alert"] == false and campA_b41["robbed"] == false and is_equal_approx(float(campA_b41["lostT"]), 0.0), "bandit relocated update frames relocation clears camp fields and far alert stays cleared")
 var campB_b41: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memB_b41: Dictionary = game._make_bandit_member_record(campB_b41, 0, "viking")
 campB_b41["members"].append(memB_b41)
 game._bandit_layout_camp(campB_b41, [], false)
 memB_b41["x"] = float(memB_b41["homeX"])
 memB_b41["z"] = float(memB_b41["homeZ"])
 campB_b41["pendingMove"] = true
 campB_b41["alert"] = true
 campB_b41["robbed"] = true
 campB_b41["lostT"] = 2.0
 var direct_place_b41: Dictionary = game._bandit_relocated_placement(campB_b41, [campB_b41], rand_b40.duplicate(), far_city_b14, zone_b14, [], roads_b40, good_h_b14, region_b40, coast_b40, [])
 game._bandit_update_camp_alert(campB_b41, Vector2(1000.0, 0.0), false, true, 0.1)
 var direct_res_b41: Dictionary = game._bandit_update_frames([memB_b41], direct_place_b41, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 expect(resA_b41["placement"] == direct_place_b41 and resA_b41["updates"] == direct_res_b41["updates"] and resA_b41["refreshed_placement"] == direct_res_b41["placement"] and resA_b41["frames"] == direct_res_b41["frames"], "bandit relocated update frames gate result equals direct relocated placement plus alert plus batch37 calls on identical twin")
 expect(is_equal_approx(float(memA_b41["x"]), float(memB_b41["x"])) and is_equal_approx(float(memA_b41["z"]), float(memB_b41["z"])), "bandit relocated update frames member updated in place exactly as twin")
 var campC_b41: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memC_b41: Dictionary = game._make_bandit_member_record(campC_b41, 0, "viking")
 campC_b41["members"].append(memC_b41)
 game._bandit_layout_camp(campC_b41, [], false)
 memC_b41["x"] = float(memC_b41["homeX"])
 memC_b41["z"] = float(memC_b41["homeZ"])
 campC_b41["pendingMove"] = true
 var placeC_b41: Dictionary = game._bandit_local_placement(campC_b41)
 placeC_b41["x"] = float(campC_b41["x"])
 placeC_b41["z"] = float(campC_b41["z"])
 placeC_b41["amb"] = campC_b41["amb"]
 placeC_b41["member_count"] = 1
 var resC_b41: Dictionary = game._bandit_relocated_update_frames(campC_b41, [campC_b41], [memC_b41], placeC_b41, [0.5], roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 expect(resC_b41.size() == 5 and resC_b41["relocated"] == false and is_equal_approx(float(campC_b41["x"]), 0.0) and campC_b41["pendingMove"] == true and resC_b41["placement"] == placeC_b41, "bandit relocated update frames near gate false keeps site and pendingMove and uses caller placement")
 expect(campC_b41["alert"] == true and is_equal_approx(float(campC_b41["lostT"]), 0.0) and String(resC_b41["updates"][0]["mode"]) == "chase", "bandit relocated update frames alert update runs before member update giving chase mode")
 expect(String(resC_b41["frames"]["members"][0]["node"]["clip"]) == "Run", "bandit relocated update frames chase frame clip is Run")
 var campD_b41: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memD_b41: Dictionary = game._make_bandit_member_record(campD_b41, 0, "viking")
 campD_b41["members"].append(memD_b41)
 game._bandit_layout_camp(campD_b41, [], false)
 memD_b41["x"] = float(memD_b41["homeX"])
 memD_b41["z"] = float(memD_b41["homeZ"])
 campD_b41["pendingMove"] = true
 var placeD_b41: Dictionary = game._bandit_local_placement(campD_b41)
 placeD_b41["x"] = float(campD_b41["x"])
 placeD_b41["z"] = float(campD_b41["z"])
 placeD_b41["amb"] = campD_b41["amb"]
 placeD_b41["member_count"] = 1
 game._bandit_update_camp_alert(campD_b41, Vector2(10.0, 0.0), false, true, 0.1)
 var direct_resC_b41: Dictionary = game._bandit_update_frames([memD_b41], placeD_b41, 0.1, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 expect(resC_b41["updates"] == direct_resC_b41["updates"] and resC_b41["refreshed_placement"] == direct_resC_b41["placement"] and resC_b41["frames"] == direct_resC_b41["frames"] and is_equal_approx(float(memC_b41["x"]), float(memD_b41["x"])) and is_equal_approx(float(memC_b41["z"]), float(memD_b41["z"])), "bandit relocated update frames near result equals direct alert plus batch37 calls on identical twin")
 var campE_b41: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memE_b41: Dictionary = game._make_bandit_member_record(campE_b41, 0, "viking")
 campE_b41["members"].append(memE_b41)
 game._bandit_layout_camp(campE_b41, [], false)
 memE_b41["x"] = float(memE_b41["homeX"])
 memE_b41["z"] = float(memE_b41["homeZ"])
 campE_b41["pendingMove"] = true
 var placeE_b41: Dictionary = game._bandit_local_placement(campE_b41)
 placeE_b41["x"] = float(campE_b41["x"])
 placeE_b41["z"] = float(campE_b41["z"])
 placeE_b41["amb"] = campE_b41["amb"]
 placeE_b41["member_count"] = 1
 var resE_b41: Dictionary = game._bandit_relocated_update_frames(campE_b41, [campE_b41], [memE_b41], placeE_b41, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(170.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 expect(resE_b41.size() == 5 and resE_b41["relocated"] == false and is_equal_approx(float(campE_b41["x"]), 0.0) and campE_b41["pendingMove"] == true, "bandit relocated update frames exactly 170m does not fire strict greater-than gate")
 var campF_b41: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memF_b41: Dictionary = game._make_bandit_member_record(campF_b41, 0, "viking")
 campF_b41["members"].append(memF_b41)
 game._bandit_layout_camp(campF_b41, [], false)
 memF_b41["x"] = float(memF_b41["homeX"])
 memF_b41["z"] = float(memF_b41["homeZ"])
 campF_b41["alert"] = true
 campF_b41["lostT"] = 3.0
 var placeF_b41: Dictionary = game._bandit_local_placement(campF_b41)
 placeF_b41["x"] = float(campF_b41["x"])
 placeF_b41["z"] = float(campF_b41["z"])
 placeF_b41["amb"] = campF_b41["amb"]
 placeF_b41["member_count"] = 1
 var memF_x0_b41: float = float(memF_b41["x"])
 expect(game._bandit_relocated_update_frames(campF_b41, [campF_b41], [memF_b41], placeF_b41, rand_b40, roads_b40, [], region_b40, coast_b40, -0.1, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0]).is_empty() and is_equal_approx(float(memF_b41["x"]), memF_x0_b41) and campF_b41["alert"] == true and is_equal_approx(float(campF_b41["lostT"]), 3.0), "bandit relocated update frames negative dt gives empty before relocation alert or update")
 expect(game._bandit_relocated_update_frames(campF_b41, [campF_b41], [memF_b41], placeF_b41, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(INF, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0]).is_empty() and campF_b41["alert"] == true and is_equal_approx(float(campF_b41["lostT"]), 3.0), "bandit relocated update frames non-finite player gives empty before any mutation")
 expect(game._bandit_relocated_update_frames(campF_b41, [campF_b41], [memF_b41], placeF_b41, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [1], [0.0]).is_empty() and is_equal_approx(float(memF_b41["x"]), memF_x0_b41) and is_equal_approx(float(campF_b41["lostT"]), 3.0), "bandit relocated update frames non-bool skinned gives empty before alert or update")
 memF_b41.erase("ph")
 expect(game._bandit_relocated_update_frames(campF_b41, [campF_b41], [memF_b41], placeF_b41, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(10.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0]).is_empty() and is_equal_approx(float(campF_b41["lostT"]), 3.0), "bandit relocated update frames member missing numeric field gives empty before alert or update")
 memF_b41["ph"] = 0.0
 campF_b41["pendingMove"] = true
 expect(game._bandit_relocated_update_frames(campF_b41, [campF_b41], [memF_b41], {}, [0.5], roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0]).is_empty() and is_equal_approx(float(campF_b41["x"]), 0.0) and campF_b41["pendingMove"] == true and campF_b41["alert"] == true and is_equal_approx(float(campF_b41["lostT"]), 3.0) and is_equal_approx(float(memF_b41["x"]), memF_x0_b41), "bandit relocated update frames gate relocation with exhausted randomness gives empty before alert or update")
 expect(game._bandit_relocated_update_frames(campF_b41, [campF_b41], [memF_b41], {}, rand_b40, roads_b40, [], region_b40, coast_b40, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], Callable(), [0.0], [false], [0.0]).is_empty() and is_equal_approx(float(campF_b41["x"]), 0.0) and campF_b41["pendingMove"] == true, "bandit relocated update frames invalid height callable gives empty before relocation")
 expect(game.get_child_count() == child_count_b41, "bandit relocated update frames creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit relocated update frames restored default-off with empty registries")
 var child_count_b42: int = game.get_child_count()
 game.bandit_camp_tree_done = false
 var campA_b42: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memA0_b42: Dictionary = game._make_bandit_member_record(campA_b42, 0, "viking")
 var memA1_b42: Dictionary = game._make_bandit_member_record(campA_b42, 1, "berserk")
 campA_b42["members"].append(memA0_b42)
 campA_b42["members"].append(memA1_b42)
 game._bandit_layout_camp(campA_b42, [], false)
 memA0_b42["hideX"] = 999.0
 memA1_b42["hideX"] = 999.0
 expect(game.enable_bandit_camps == false and game._bandit_tree_done_layout([campA_b42], false, true, [Vector2(93.0, 0.0)]).is_empty() and is_equal_approx(float(memA0_b42["hideX"]), 999.0) and is_equal_approx(float(memA1_b42["hideX"]), 999.0), "bandit tree done layout switch off gives empty and mutates nothing")
 game.enable_bandit_camps = true
 var resNR_b42: Dictionary = game._bandit_tree_done_layout([campA_b42], false, false, [Vector2(93.0, 0.0)])
 expect(resNR_b42.size() == 2 and resNR_b42["tree_done"] == false and int(resNR_b42["laid_out"]) == 0 and is_equal_approx(float(memA0_b42["hideX"]), 999.0), "bandit tree done layout not ready leaves flag false and mutates nothing")
 var resDN_b42: Dictionary = game._bandit_tree_done_layout([campA_b42], true, true, [Vector2(93.0, 0.0)])
 expect(resDN_b42.size() == 2 and resDN_b42["tree_done"] == true and int(resDN_b42["laid_out"]) == 0 and is_equal_approx(float(memA0_b42["hideX"]), 999.0), "bandit tree done layout already done skips the one-time segment")
 var campB_b42: Dictionary = game._make_bandit_camp_record(500.0, 500.0, Vector2(600.0, 500.0))
 var memB_b42: Dictionary = game._make_bandit_member_record(campB_b42, 0, "viking")
 campB_b42["members"].append(memB_b42)
 game._bandit_layout_camp(campB_b42, [], false)
 memB_b42["hideX"] = 999.0
 var campAT_b42: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memAT0_b42: Dictionary = game._make_bandit_member_record(campAT_b42, 0, "viking")
 var memAT1_b42: Dictionary = game._make_bandit_member_record(campAT_b42, 1, "berserk")
 campAT_b42["members"].append(memAT0_b42)
 campAT_b42["members"].append(memAT1_b42)
 game._bandit_layout_camp(campAT_b42, [Vector2(93.0, 0.0)], true)
 var campBT_b42: Dictionary = game._make_bandit_camp_record(500.0, 500.0, Vector2(600.0, 500.0))
 var memBT_b42: Dictionary = game._make_bandit_member_record(campBT_b42, 0, "viking")
 campBT_b42["members"].append(memBT_b42)
 game._bandit_layout_camp(campBT_b42, [Vector2(93.0, 0.0)], true)
 var resF_b42: Dictionary = game._bandit_tree_done_layout([campA_b42, campB_b42], false, true, [Vector2(93.0, 0.0)])
 expect(resF_b42.size() == 2 and resF_b42["tree_done"] == true and int(resF_b42["laid_out"]) == 2 and game.bandit_camp_tree_done == false, "bandit tree done layout fires once returning caller flag true and global untouched")
 expect(is_equal_approx(float(memA0_b42["homeX"]), float(memAT0_b42["homeX"])) and is_equal_approx(float(memA0_b42["homeZ"]), float(memAT0_b42["homeZ"])) and is_equal_approx(float(memA0_b42["hideX"]), float(memAT0_b42["hideX"])) and is_equal_approx(float(memA0_b42["hideZ"]), float(memAT0_b42["hideZ"])) and is_equal_approx(float(memA1_b42["homeX"]), float(memAT1_b42["homeX"])) and is_equal_approx(float(memA1_b42["hideX"]), float(memAT1_b42["hideX"])) and is_equal_approx(float(memA1_b42["hideZ"]), float(memAT1_b42["hideZ"])), "bandit tree done layout first camp homes and hides equal direct layout twin")
 expect(is_equal_approx(float(memA0_b42["hideX"]), 93.0) and is_equal_approx(float(memA0_b42["hideZ"]), 0.0) and is_equal_approx(float(memA1_b42["hideZ"]), 0.0), "bandit tree done layout snaps hides to the near tree as source when done")
 expect(is_equal_approx(float(memB_b42["homeX"]), float(memBT_b42["homeX"])) and is_equal_approx(float(memB_b42["homeZ"]), float(memBT_b42["homeZ"])) and is_equal_approx(float(memB_b42["hideX"]), float(memBT_b42["hideX"])) and is_equal_approx(float(memB_b42["hideZ"]), float(memBT_b42["hideZ"])) and is_equal_approx(float(memB_b42["hideX"]), 593.0) and is_equal_approx(float(memB_b42["hideZ"]), 500.0), "bandit tree done layout second camp far from tree keeps computed hide equal to twin")
 var hideA0_b42: float = float(memA0_b42["hideX"])
 var resS_b42: Dictionary = game._bandit_tree_done_layout([campA_b42, campB_b42], bool(resF_b42["tree_done"]), true, [Vector2(93.0, 0.0)])
 expect(resS_b42.size() == 2 and resS_b42["tree_done"] == true and int(resS_b42["laid_out"]) == 0 and is_equal_approx(float(memA0_b42["hideX"]), hideA0_b42), "bandit tree done layout second call with returned flag is a no-op")
 var resE_b42: Dictionary = game._bandit_tree_done_layout([], false, true, [])
 expect(resE_b42.size() == 2 and resE_b42["tree_done"] == true and int(resE_b42["laid_out"]) == 0, "bandit tree done layout empty camp list still sets the flag as source does")
 memA0_b42["hideX"] = 999.0
 var campD_b42: Dictionary = game._make_bandit_camp_record(900.0, 900.0, Vector2(1000.0, 900.0))
 campD_b42.erase("amb")
 expect(game._bandit_tree_done_layout([campA_b42, campD_b42], false, true, []).is_empty() and is_equal_approx(float(memA0_b42["hideX"]), 999.0), "bandit tree done layout camp missing amb gives empty before any layout")
 var campE_b42: Dictionary = game._make_bandit_camp_record(900.0, 900.0, Vector2(1000.0, 900.0))
 campE_b42["members"].append(123)
 expect(game._bandit_tree_done_layout([campA_b42, campE_b42], false, true, []).is_empty() and is_equal_approx(float(memA0_b42["hideX"]), 999.0), "bandit tree done layout non-dictionary member gives empty before any layout")
 var campF_b42: Dictionary = game._make_bandit_camp_record(INF, 900.0, Vector2(1000.0, 900.0))
 expect(game._bandit_tree_done_layout([campA_b42, campF_b42], false, true, []).is_empty() and is_equal_approx(float(memA0_b42["hideX"]), 999.0), "bandit tree done layout non-finite camp x gives empty before any layout")
 expect(game._bandit_tree_done_layout([123], false, true, []).is_empty(), "bandit tree done layout non-dictionary camp gives empty")
 expect(game.get_child_count() == child_count_b42, "bandit tree done layout creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 game.bandit_camp_tree_done = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit tree done layout restored default-off with empty registries")
 # Batch 43 (#2 production-wiring prep): pure
 # multi-camp update-all orchestrator
 # (batch-42 treeDone segment + batch-41 per camp,
 # is_day via direct _bandit_is_day). Direct
 # equivalence below calls _bandit_tree_done_layout
 # then _bandit_relocated_update_frames per camp
 # separately on identical twin camps. No
 # spawn/node claim. Second camps sit at (500,500):
 # source spawn enforces CAMP_GAP 500 between camps.
 var child_count_b43: int = game.get_child_count()
 game.bandit_camp_tree_done = false
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 var campA_b43: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memA_b43: Dictionary = game._make_bandit_member_record(campA_b43, 0, "viking")
 campA_b43["members"].append(memA_b43)
 game._bandit_layout_camp(campA_b43, [], false)
 memA_b43["x"] = float(memA_b43["homeX"])
 memA_b43["z"] = float(memA_b43["homeZ"])
 memA_b43["hideX"] = 999.0
 campA_b43["pendingMove"] = true
 campA_b43["alert"] = true
 campA_b43["lostT"] = 3.0
 var campB_b43: Dictionary = game._make_bandit_camp_record(500.0, 500.0, Vector2(600.0, 500.0))
 var memB_b43: Dictionary = game._make_bandit_member_record(campB_b43, 0, "viking")
 campB_b43["members"].append(memB_b43)
 game._bandit_layout_camp(campB_b43, [], false)
 memB_b43["x"] = float(memB_b43["homeX"])
 memB_b43["z"] = float(memB_b43["homeZ"])
 campB_b43["alert"] = true
 campB_b43["lostT"] = 2.0
 var placeB_b43: Dictionary = {}
 expect(game.enable_bandit_camps == false and game._bandit_update_all_frames([campA_b43, campB_b43], [{}, placeB_b43], [[memA_b43], [memB_b43]], [rand_b40, [0.5]], roads_b40, [Vector2(93.0, 0.0)], region_b40, coast_b40, false, true, 0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]]).is_empty() and is_equal_approx(float(campA_b43["x"]), 0.0) and campA_b43["pendingMove"] == true and is_equal_approx(float(campA_b43["lostT"]), 3.0) and is_equal_approx(float(memA_b43["hideX"]), 999.0), "bandit update all frames switch off gives empty and mutates nothing despite retained sampler")
 game.enable_bandit_camps = true
 # caller placements are built after enabling: batch-28 local placement is gated by the same switch.
 placeB_b43 = game._bandit_local_placement(campB_b43)
 placeB_b43["x"] = float(campB_b43["x"])
 placeB_b43["z"] = float(campB_b43["z"])
 placeB_b43["amb"] = campB_b43["amb"]
 placeB_b43["member_count"] = 1
 var campAT_b43: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memAT_b43: Dictionary = game._make_bandit_member_record(campAT_b43, 0, "viking")
 campAT_b43["members"].append(memAT_b43)
 game._bandit_layout_camp(campAT_b43, [], false)
 memAT_b43["x"] = float(memAT_b43["homeX"])
 memAT_b43["z"] = float(memAT_b43["homeZ"])
 memAT_b43["hideX"] = 999.0
 campAT_b43["pendingMove"] = true
 campAT_b43["alert"] = true
 campAT_b43["lostT"] = 3.0
 var campBT_b43: Dictionary = game._make_bandit_camp_record(500.0, 500.0, Vector2(600.0, 500.0))
 var memBT_b43: Dictionary = game._make_bandit_member_record(campBT_b43, 0, "viking")
 campBT_b43["members"].append(memBT_b43)
 game._bandit_layout_camp(campBT_b43, [], false)
 memBT_b43["x"] = float(memBT_b43["homeX"])
 memBT_b43["z"] = float(memBT_b43["homeZ"])
 campBT_b43["alert"] = true
 campBT_b43["lostT"] = 2.0
 var placeBT_b43: Dictionary = game._bandit_local_placement(campBT_b43)
 placeBT_b43["x"] = float(campBT_b43["x"])
 placeBT_b43["z"] = float(campBT_b43["z"])
 placeBT_b43["amb"] = campBT_b43["amb"]
 placeBT_b43["member_count"] = 1
 var res_b43: Dictionary = game._bandit_update_all_frames([campA_b43, campB_b43], [{}, placeB_b43], [[memA_b43], [memB_b43]], [rand_b40, [0.5]], roads_b40, [Vector2(93.0, 0.0)], region_b40, coast_b40, false, true, 0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]])
 expect(res_b43.size() == 4 and res_b43["tree_done"] == true and int(res_b43["laid_out"]) == 2 and res_b43["is_day"] == true and res_b43["camps"].size() == 2 and game.bandit_camp_tree_done == false, "bandit update all frames returns caller tree flag laid out both camps and derived day with global untouched")
 expect(res_b43["camps"][0]["relocated"] == true and int(res_b43["camps"][0]["placement"].get("member_count", -1)) == 1 and is_equal_approx(float(res_b43["camps"][0]["placement"]["x"]), 2000.0) and is_equal_approx(float(res_b43["camps"][0]["placement"]["z"]), 2000.0) and res_b43["camps"][0]["placement"]["amb"] == Vector2(2100, 2000) and res_b43["camps"][0]["updates"].size() == 1, "bandit update all frames first camp gate fires relocating to the batch40 site with one update")
 expect(res_b43["camps"][1]["relocated"] == false and res_b43["camps"][1]["placement"] == placeB_b43 and is_equal_approx(float(campB_b43["x"]), 500.0), "bandit update all frames second camp gate false keeps site and uses caller placement")
 var tdT_b43: Dictionary = game._bandit_tree_done_layout([campAT_b43, campBT_b43], false, true, [Vector2(93.0, 0.0)])
 var resAT_b43: Dictionary = game._bandit_relocated_update_frames(campAT_b43, [campAT_b43, campBT_b43], [memAT_b43], {}, rand_b40, roads_b40, [Vector2(93.0, 0.0)], region_b40, coast_b40, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 var resBT_b43: Dictionary = game._bandit_relocated_update_frames(campBT_b43, [campAT_b43, campBT_b43], [memBT_b43], placeBT_b43, [0.5], roads_b40, [Vector2(93.0, 0.0)], region_b40, coast_b40, 0.1, true, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [0.0], [false], [0.0])
 expect(res_b43["camps"][0] == resAT_b43 and res_b43["tree_done"] == tdT_b43["tree_done"] and int(res_b43["laid_out"]) == int(tdT_b43["laid_out"]), "bandit update all frames first camp equals direct treeDone then batch41 twin")
 expect(res_b43["camps"][1] == resBT_b43, "bandit update all frames second camp equals direct batch41 twin")
 expect(is_equal_approx(float(memA_b43["x"]), float(memAT_b43["x"])) and is_equal_approx(float(memA_b43["z"]), float(memAT_b43["z"])) and is_equal_approx(float(memB_b43["x"]), float(memBT_b43["x"])) and is_equal_approx(float(memB_b43["z"]), float(memBT_b43["z"])), "bandit update all frames members updated in place exactly as twins")
 expect(is_equal_approx(float(memA_b43["hideX"]), float(memAT_b43["hideX"])) and is_equal_approx(float(memB_b43["hideX"]), float(memBT_b43["hideX"])), "bandit update all frames member hides equal twins after treeDone and relocation layouts")
 var resS_b43: Dictionary = game._bandit_update_all_frames([campA_b43, campB_b43], [res_b43["camps"][0]["placement"], res_b43["camps"][1]["placement"]], [[memA_b43], [memB_b43]], [rand_b40, [0.5]], roads_b40, [Vector2(93.0, 0.0)], region_b40, coast_b40, bool(res_b43["tree_done"]), true, 0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]])
 expect(resS_b43.size() == 4 and resS_b43["tree_done"] == true and int(resS_b43["laid_out"]) == 0 and resS_b43["camps"].size() == 2, "bandit update all frames second call with returned flag skips the one-time segment")
 var resE_b43: Dictionary = game._bandit_update_all_frames([], [], [], [], roads_b40, [], region_b40, coast_b40, false, true, 0.1, 0.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [], [], [])
 expect(resE_b43.size() == 4 and resE_b43["tree_done"] == true and int(resE_b43["laid_out"]) == 0 and resE_b43["is_day"] == false and resE_b43["camps"].is_empty(), "bandit update all frames empty camp list still sets flag and derives night from env_t")
 var campG_b43: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG_b43: Dictionary = game._make_bandit_member_record(campG_b43, 0, "viking")
 campG_b43["members"].append(memG_b43)
 game._bandit_layout_camp(campG_b43, [], false)
 memG_b43["x"] = float(memG_b43["homeX"])
 memG_b43["z"] = float(memG_b43["homeZ"])
 memG_b43["hideX"] = 999.0
 campG_b43["pendingMove"] = true
 campG_b43["alert"] = true
 campG_b43["lostT"] = 3.0
 var campH_b43: Dictionary = game._make_bandit_camp_record(500.0, 500.0, Vector2(600.0, 500.0))
 var memH_b43: Dictionary = game._make_bandit_member_record(campH_b43, 0, "viking")
 campH_b43["members"].append(memH_b43)
 game._bandit_layout_camp(campH_b43, [], false)
 memH_b43["x"] = float(memH_b43["homeX"])
 memH_b43["z"] = float(memH_b43["homeZ"])
 campH_b43["alert"] = true
 campH_b43["lostT"] = 2.0
 var placeH_b43: Dictionary = game._bandit_local_placement(campH_b43)
 placeH_b43["x"] = float(campH_b43["x"])
 placeH_b43["z"] = float(campH_b43["z"])
 placeH_b43["amb"] = campH_b43["amb"]
 placeH_b43["member_count"] = 1
 expect(game._bandit_update_all_frames([campG_b43, campH_b43], [{}, placeH_b43], [[memG_b43], [memH_b43]], [rand_b40, [0.5]], roads_b40, [], region_b40, coast_b40, false, true, 0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [1]], [[0.0], [0.0]]).is_empty() and is_equal_approx(float(campG_b43["x"]), 0.0) and campG_b43["pendingMove"] == true and is_equal_approx(float(campG_b43["lostT"]), 3.0) and is_equal_approx(float(memG_b43["hideX"]), 999.0) and is_equal_approx(float(campH_b43["lostT"]), 2.0), "bandit update all frames invalid second camp skinned gives empty before treeDone relocation or update on any camp")
 expect(game._bandit_update_all_frames([campG_b43, campH_b43], [{}, placeH_b43], [[memG_b43], [memH_b43]], [rand_b40, [0.5]], roads_b40, [], region_b40, coast_b40, false, true, -0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]]).is_empty() and is_equal_approx(float(campG_b43["lostT"]), 3.0) and is_equal_approx(float(memG_b43["hideX"]), 999.0), "bandit update all frames negative dt gives empty before any mutation")
 expect(game._bandit_update_all_frames([campG_b43, campH_b43], [{}, placeH_b43], [[memG_b43], [memH_b43]], [rand_b40, [0.5]], roads_b40, [], region_b40, coast_b40, false, true, 0.1, INF, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]]).is_empty() and is_equal_approx(float(campG_b43["lostT"]), 3.0), "bandit update all frames non-finite env_t gives empty before any mutation")
 expect(game._bandit_update_all_frames([campG_b43, campH_b43], [{}], [[memG_b43], [memH_b43]], [rand_b40, [0.5]], roads_b40, [], region_b40, coast_b40, false, true, 0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]]).is_empty() and is_equal_approx(float(memG_b43["hideX"]), 999.0), "bandit update all frames outer aligned size mismatch gives empty before any mutation")
 expect(game._bandit_update_all_frames([campG_b43, 123], [{}, {}], [[memG_b43], []], [[], []], roads_b40, [], region_b40, coast_b40, false, true, 0.1, 12.0, Vector2(1000.0, 0.0), false, far_city_b14, zone_b14, [], good_h_b14, [[0.0], [0.0]], [[false], [false]], [[0.0], [0.0]]).is_empty() and is_equal_approx(float(memG_b43["hideX"]), 999.0), "bandit update all frames non-dictionary camp gives empty before any mutation")
 expect(game.get_child_count() == child_count_b43, "bandit update all frames creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 game.bandit_camp_tree_done = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit update all frames restored default-off with empty registries")
  # Batch 44 (#2 production-wiring prep): pure
 # multi-camp spawn assembler threading placed
 # sites into the CAMP_GAP check. Direct twins
 # call batch-30 separately, the second with the
 # first site as existing_camps. Real lists and
 # sampler retained exactly as batch 30; the
 # second/third centres are probe44-verified real
 # gated sites at least 500m from every earlier
 # camp. No spawn/node claim.
 var child_count_b44: int = game.get_child_count()
 var center2_b44 := Vector2(-1375.0, -1125.0)
 var rand2_b44: Array = [(center2_b44.x / 4500.0 + 1.0) * 0.5, (center2_b44.y / 4500.0 + 1.0) * 0.5, 0.0]
 var center3_b44 := Vector2(-625.0, 625.0)
 var rand3_b44: Array = [(center3_b44.x / 4500.0 + 1.0) * 0.5, (center3_b44.y / 4500.0 + 1.0) * 0.5, 0.0]
 var specs_b44: Array = [{"random_values": rand_b30, "member_random": 0.0}, {"random_values": rand2_b44, "member_random": 0.5}]
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_pre_spawn_placements(specs_b44, city_b30, 600.0).is_empty(), "bandit pre-spawn placements switch off gives empty despite retained sampler")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = null
 expect(game._bandit_pre_spawn_placements(specs_b44, city_b30, 600.0).is_empty(), "bandit pre-spawn placements absent sampler gives empty for every spec")
 game._source_chunk_detail_v84 = detail_b26
 var res_b44: Dictionary = game._bandit_pre_spawn_placements(specs_b44, city_b30, 600.0)
 expect(res_b44.size() == 1 and res_b44["camps"].size() == 2, "bandit pre-spawn placements returns one key with both placed camps in order")
 var direct0_b44: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 expect(res_b44["camps"][0] == direct0_b44, "bandit pre-spawn placements first camp equals direct batch30 assembler result")
 var direct1_b44: Dictionary = game._bandit_pre_spawn_placement(rand2_b44, 0.5, city_b30, 600.0, [{"x": float(direct0_b44["x"]), "z": float(direct0_b44["z"])}])
 expect(res_b44["camps"][1] == direct1_b44, "bandit pre-spawn placements second camp equals direct threaded batch30 result")
 var pos0_b44 := Vector2(float(res_b44["camps"][0]["x"]), float(res_b44["camps"][0]["z"]))
 var pos1_b44 := Vector2(float(res_b44["camps"][1]["x"]), float(res_b44["camps"][1]["z"]))
 expect(int(res_b44["camps"][1]["member_count"]) == 2 and pos1_b44.distance_to(pos0_b44) >= 500.0, "bandit pre-spawn placements second camp keeps injected member count and respects five hundred metre gap")
 var specs_gap_b44: Array = [{"random_values": rand_b30, "member_random": 0.0}, {"random_values": rand_b30, "member_random": 0.0}, {"random_values": rand3_b44, "member_random": 0.0}]
 var res_gap_b44: Dictionary = game._bandit_pre_spawn_placements(specs_gap_b44, city_b30, 600.0)
 expect(res_gap_b44.size() == 1 and res_gap_b44["camps"].size() == 2 and is_equal_approx(float(res_gap_b44["camps"][1]["x"]), center3_b44.x) and is_equal_approx(float(res_gap_b44["camps"][1]["z"]), center3_b44.y), "bandit pre-spawn placements camp inside gap of first is skipped and later camp still placed")
 expect(game._bandit_pre_spawn_placements([], city_b30, 600.0).is_empty(), "bandit pre-spawn placements empty spec list gives empty")
 expect(game._bandit_pre_spawn_placements([{"random_values": rand_b30, "member_random": NAN}], city_b30, 600.0).is_empty(), "bandit pre-spawn placements non-finite member randomness gives empty")
 expect(game._bandit_pre_spawn_placements([123], city_b30, 600.0).is_empty(), "bandit pre-spawn placements non-dictionary spec gives empty")
 expect(game._bandit_pre_spawn_placements([{"member_random": 0.0}], city_b30, 600.0).is_empty(), "bandit pre-spawn placements spec missing random values gives empty")
 expect(game._bandit_pre_spawn_placements([{"random_values": [NAN], "member_random": 0.0}], city_b30, 600.0).is_empty(), "bandit pre-spawn placements non-finite injected randomness gives empty")
 expect(game._bandit_pre_spawn_placements([{"random_values": [0.5], "member_random": 0.0}], city_b30, 600.0).is_empty(), "bandit pre-spawn placements exhausted injected randomness places no camp and gives empty")
 expect(game._bandit_pre_spawn_placements(specs_b44, Vector2(INF, 0.0), 600.0).is_empty(), "bandit pre-spawn placements non-finite city gives empty")
 expect(game._bandit_pre_spawn_placements(specs_b44, city_b30, -1.0).is_empty(), "bandit pre-spawn placements negative city zone gives empty")
 expect(game.get_child_count() == child_count_b44, "bandit pre-spawn placements creates no nodes in main scene")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit pre-spawn placements restored default-off with empty registries")
 # Batch 45 (#2 production-wiring prep): pure
 # banPlay36/banAnim36 playback-decision layer
 # over batch-16 clip selection. No node, mixer,
 # clip or playback claim; decision primitives only.
 var child_count_b45: int = game.get_child_count()
 var camp_b45: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(10.0, 0.0))
 var mem_b45: Dictionary = game._make_bandit_member_record(camp_b45, 0, "viking")
 camp_b45["members"].append(mem_b45)
 var avail_b45: Array = ["Idle", "CombatIdle", "Walk", "Run", "Sneak", "Death", "Hit", "Attack1", "Attack2", "Attack3"]
 game.enable_bandit_camps = false
 expect(game._bandit_play_decision(mem_b45, "camp", "", 0.0, avail_b45, true).is_empty(), "bandit play decision switch off gives empty")
 game.enable_bandit_camps = true
 var res_b45: Dictionary = game._bandit_play_decision(mem_b45, "camp", "", 0.0, avail_b45, true)
 expect(res_b45.size() == 9 and String(res_b45["desired"]) == game._bandit_anim_state(mem_b45, "camp", "", 0.0) and String(res_b45["action"]) == "Idle" and res_b45["play"] == true and String(res_b45["next_current"]) == "Idle" and res_b45["once"] == false and is_equal_approx(float(res_b45["fade"]), 0.3) and String(res_b45["crossfade_from"]) == "" and is_equal_approx(float(res_b45["crossfade"]), 0.0) and res_b45["mixer_update"] == true, "bandit play decision still calm plays Idle repeat fade 0.3 with direct anim-state desired")
 res_b45 = game._bandit_play_decision(mem_b45, "camp", "Idle", 0.0, avail_b45, false)
 expect(res_b45["play"] == false and String(res_b45["next_current"]) == "Idle" and String(res_b45["crossfade_from"]) == "" and is_equal_approx(float(res_b45["crossfade"]), 0.0) and res_b45["mixer_update"] == false, "bandit play decision already-current Idle does not play and mixer follows invisible group")
 mem_b45["dead"] = true
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == "Death" and String(res_b45["action"]) == "Death" and res_b45["play"] == true and String(res_b45["next_current"]) == "Death" and res_b45["once"] == true and is_equal_approx(float(res_b45["fade"]), 0.15) and String(res_b45["crossfade_from"]) == "Idle" and is_equal_approx(float(res_b45["crossfade"]), 0.15), "bandit play decision dead branch Death once fade 0.15 crossfading from Idle")
 mem_b45["dead"] = false
 mem_b45["hitT"] = 0.4
 mem_b45["atkT"] = 0.5
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == "Hit" and String(res_b45["action"]) == "Hit" and res_b45["play"] == true and String(res_b45["next_current"]) == "Hit" and res_b45["once"] == true and is_equal_approx(float(res_b45["fade"]), 0.08) and String(res_b45["crossfade_from"]) == "Idle" and is_equal_approx(float(res_b45["crossfade"]), 0.08), "bandit play decision hit branch takes precedence over attack once fade 0.08")
 mem_b45["atkT"] = 0.0
 res_b45 = game._bandit_play_decision(mem_b45, "camp", "Death", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == "Idle" and String(res_b45["action"]) == "Idle" and res_b45["play"] == true and String(res_b45["next_current"]) == "Idle" and res_b45["once"] == false and is_equal_approx(float(res_b45["fade"]), 0.3) and String(res_b45["crossfade_from"]) == "Death" and is_equal_approx(float(res_b45["crossfade"]), 0.3), "bandit play decision current Death suppresses Hit and falls through to Idle crossfading from Death")
 mem_b45["hitT"] = 0.05
 mem_b45["atkT"] = 0.5
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == "Attack1" and String(res_b45["action"]) == "Attack1" and res_b45["play"] == true and res_b45["once"] == true and is_equal_approx(float(res_b45["fade"]), 0.08), "bandit play decision hit boundary strict above 0.05 then attack once fade 0.08")
 mem_b45["hitT"] = 0.0
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Attack2", 0.0, avail_b45, true)
 var res_atk_b45: Dictionary = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.5, avail_b45, true)
 expect(String(res_b45["desired"]) == "Attack2" and res_b45["play"] == false and String(res_b45["next_current"]) == "Attack2" and res_b45["once"] == true and String(res_b45["crossfade_from"]) == "" and String(res_atk_b45["desired"]) == "Attack2" and res_atk_b45["play"] == true and String(res_atk_b45["next_current"]) == "Attack2" and String(res_atk_b45["crossfade_from"]) == "Idle", "bandit play decision attack variant persists without replay and injected random picks variant with crossfade")
 mem_b45["atkT"] = 0.0
 mem_b45["mv"] = true
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.0, avail_b45, true)
 var res_sneak_b45: Dictionary = game._bandit_play_decision(mem_b45, "hide", "Idle", 0.0, avail_b45, true)
 var res_walk_b45: Dictionary = game._bandit_play_decision(mem_b45, "home", "Idle", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == game._bandit_anim_state(mem_b45, "chase", "Idle", 0.0) and String(res_b45["action"]) == "Run" and res_b45["once"] == false and is_equal_approx(float(res_b45["fade"]), 0.2) and String(res_b45["crossfade_from"]) == "Idle" and is_equal_approx(float(res_b45["crossfade"]), 0.2) and String(res_sneak_b45["action"]) == "Sneak" and String(res_walk_b45["action"]) == "Walk", "bandit play decision moving branches Run Sneak Walk repeat default fade 0.2")
 mem_b45["mv"] = false
 camp_b45["alert"] = true
 res_b45 = game._bandit_play_decision(mem_b45, "camp", "Idle", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == "CombatIdle" and String(res_b45["action"]) == "CombatIdle" and res_b45["play"] == true and String(res_b45["next_current"]) == "CombatIdle" and res_b45["once"] == false and is_equal_approx(float(res_b45["fade"]), 0.3) and String(res_b45["crossfade_from"]) == "Idle" and is_equal_approx(float(res_b45["crossfade"]), 0.3), "bandit play decision still alert CombatIdle repeat fade 0.3")
 camp_b45["alert"] = false
 mem_b45["mv"] = true
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.0, ["Idle", "Walk"], true)
 expect(String(res_b45["desired"]) == "Run" and String(res_b45["action"]) == "Idle" and res_b45["play"] == true and String(res_b45["next_current"]) == "Run" and String(res_b45["crossfade_from"]) == "" and is_equal_approx(float(res_b45["crossfade"]), 0.0), "bandit play decision missing Run falls back to Idle action and next current stays requested Run")
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "", 0.0, ["Walk"], true)
 var res_noact_b45: Dictionary = game._bandit_play_decision(mem_b45, "chase", "Walk", 0.0, ["Walk"], true)
 expect(String(res_b45["desired"]) == "Run" and String(res_b45["action"]) == "" and res_b45["play"] == false and String(res_b45["next_current"]) == "" and res_b45["mixer_update"] == true and String(res_noact_b45["action"]) == "" and res_noact_b45["play"] == false and String(res_noact_b45["next_current"]) == "Walk", "bandit play decision missing desired and Idle gives no action no play keeping current")
 mem_b45["mv"] = false
 res_b45 = game._bandit_play_decision(mem_b45, "camp", "Dance", 0.0, avail_b45, true)
 expect(String(res_b45["desired"]) == "Idle" and String(res_b45["action"]) == "Idle" and res_b45["play"] == true and String(res_b45["next_current"]) == "Idle" and String(res_b45["crossfade_from"]) == "" and is_equal_approx(float(res_b45["crossfade"]), 0.0), "bandit play decision current not in available actions plays without crossfade")
 mem_b45["dead"] = true
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Death", 0.0, avail_b45, false)
 var res_mix_b45: Dictionary = game._bandit_play_decision(mem_b45, "chase", "Death", 0.0, avail_b45, true)
 expect(res_b45["play"] == false and String(res_b45["next_current"]) == "Death" and res_b45["mixer_update"] == false and res_mix_b45["play"] == false and res_mix_b45["mixer_update"] == true, "bandit play decision mixer update follows camp group visibility independent of play")
 mem_b45["dead"] = false
 mem_b45["mv"] = true
 camp_b45["alert"] = true
 res_b45 = game._bandit_play_decision(mem_b45, "chase", "Idle", 0.0, avail_b45, true)
 expect(mem_b45["dead"] == false and is_equal_approx(float(mem_b45["hitT"]), 0.0) and is_equal_approx(float(mem_b45["atkT"]), 0.0) and mem_b45["mv"] == true and camp_b45["alert"] == true and avail_b45.size() == 10, "bandit play decision leaves member camp and available lists unmutated")
 mem_b45["mv"] = false
 camp_b45["alert"] = false
 expect(game._bandit_play_decision(mem_b45, "camp", "", NAN, avail_b45, true).is_empty(), "bandit play decision non-finite randomness gives empty")
 mem_b45["dead"] = 1
 expect(game._bandit_play_decision(mem_b45, "camp", "", 0.0, avail_b45, true).is_empty(), "bandit play decision non-bool dead gives empty")
 mem_b45["dead"] = false
 mem_b45.erase("hitT")
 expect(game._bandit_play_decision(mem_b45, "camp", "", 0.0, avail_b45, true).is_empty(), "bandit play decision missing hitT gives empty")
 mem_b45["hitT"] = 0.0
 mem_b45["mv"] = 1
 expect(game._bandit_play_decision(mem_b45, "camp", "", 0.0, avail_b45, true).is_empty(), "bandit play decision non-bool mv gives empty")
 mem_b45["mv"] = false
 camp_b45.erase("alert")
 expect(game._bandit_play_decision(mem_b45, "camp", "", 0.0, avail_b45, true).is_empty(), "bandit play decision camp missing alert gives empty")
 camp_b45["alert"] = false
 expect(game._bandit_play_decision(mem_b45, "camp", "", 0.0, [123], true).is_empty(), "bandit play decision non-string available action gives empty")
 expect(game.get_child_count() == child_count_b45, "bandit play decision creates no nodes in main scene")
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit play decision restored default-off with empty registries")
 # Batch 46 (#2 production-wiring prep): pure
 # banMake visual-branch mapping. Primitives
 # only; no node created or written.
 var child_count_b46: int = game.get_child_count()
 game.enable_bandit_camps = false
 expect(game._bandit_make_visual(0.25, true, 1.85).is_empty(), "bandit make visual switch off gives empty")
 game.enable_bandit_camps = true
 var vis_b46: Dictionary = game._bandit_make_visual(0.25, true, 1.85)
 var cap_b46: Dictionary = vis_b46["capsule"]
 expect(vis_b46.size() == 6 and String(vis_b46["kind"]) == "viking" and String(vis_b46["visual"]) == "prop" and is_equal_approx(float(vis_b46["scale"]), game._bandit_prop_scale(1.85, 1.85)) and is_equal_approx(float(vis_b46["scale"]), 1.0) and vis_b46["cast_shadow"] == false and is_equal_approx(float(vis_b46["pos_y"]), 0.0) and cap_b46.is_empty(), "bandit make visual viking prop branch scale from direct prop scale helper")
 vis_b46 = game._bandit_make_visual(0.5, true, 0.925)
 expect(String(vis_b46["kind"]) == "berserk" and String(vis_b46["visual"]) == "prop" and is_equal_approx(float(vis_b46["scale"]), 2.0), "bandit make visual boundary 0.5 picks berserk and scale halves bounds")
 vis_b46 = game._bandit_make_visual(0.499999, true, 0.0)
 expect(String(vis_b46["kind"]) == "viking" and is_equal_approx(float(vis_b46["scale"]), 1.85), "bandit make visual zero bounds height falls back divisor 1 like source")
 vis_b46 = game._bandit_make_visual(0.75, false, 1.85)
 cap_b46 = vis_b46["capsule"]
 expect(String(vis_b46["kind"]) == "berserk" and String(vis_b46["visual"]) == "capsule" and is_equal_approx(float(vis_b46["scale"]), 1.0) and vis_b46["cast_shadow"] == false and is_equal_approx(float(vis_b46["pos_y"]), 0.95) and cap_b46.size() == 6 and is_equal_approx(float(cap_b46["radius"]), 0.28) and is_equal_approx(float(cap_b46["length"]), 0.9) and int(cap_b46["cap_segments"]) == 4 and int(cap_b46["radial_segments"]) == 8 and int(cap_b46["color"]) == 0x5a4636 and is_equal_approx(float(cap_b46["roughness"]), 0.9), "bandit make visual capsule fallback carries source capsule parameters as data only")
 vis_b46 = game._bandit_make_visual(0.1, false, NAN)
 expect(String(vis_b46["visual"]) == "capsule" and String(vis_b46["kind"]) == "viking", "bandit make visual capsule branch never reads bounds height")
 expect(game._bandit_make_visual(NAN, true, 1.85).is_empty(), "bandit make visual non-finite random gives empty")
 expect(game._bandit_make_visual(0.25, true, NAN).is_empty(), "bandit make visual prop branch non-finite bounds gives empty")
 expect(game._bandit_make_visual(0.25, true, -1.0).is_empty(), "bandit make visual prop branch negative bounds gives empty")
 expect(game._bandit_make_visual(INF, false, 1.85).is_empty(), "bandit make visual infinite random gives empty even in capsule branch")
 expect(game.get_child_count() == child_count_b46, "bandit make visual creates no nodes in main scene")
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit make visual restored default-off with empty registries")
 # Batch 47 (#2 production-wiring prep): pure aggregate
 # frames plus playback decisions (batch 35 + batch 45,
 # skinned members only). No nodes/playback/caller.
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 var camp_b47: Dictionary = game._make_bandit_camp_record(center_b30.x, center_b30.y, Vector2(center_b30.x + 100.0, center_b30.y))
 var mem0_b47: Dictionary = game._make_bandit_member_record(camp_b47, 0, "viking")
 var mem1_b47: Dictionary = game._make_bandit_member_record(camp_b47, 1, "viking")
 camp_b47["members"].append(mem0_b47)
 camp_b47["members"].append(mem1_b47)
 game._bandit_layout_camp(camp_b47, [], false)
 game.enable_bandit_camps = true
 mem0_b47["x"] = float(mem0_b47["homeX"])
 mem0_b47["z"] = float(mem0_b47["homeZ"])
 mem1_b47["x"] = float(mem1_b47["homeX"])
 mem1_b47["z"] = float(mem1_b47["homeZ"])
 mem0_b47["face"] = 0.5
 mem1_b47["face"] = -1.0
 mem1_b47["mv"] = true
 var place_b47: Dictionary = game._bandit_local_placement(camp_b47)
 place_b47["x"] = center_b30.x
 place_b47["z"] = center_b30.y
 var child_count_b47: int = game.get_child_count()
 var face0_b47: float = float(mem0_b47["face"])
 var x0_b47: float = float(mem0_b47["x"])
 var hp0_b47: float = float(mem0_b47["hp"])
 game.enable_bandit_camps = false
 expect(game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b45).is_empty(), "bandit frames play switch off gives empty")
 game.enable_bandit_camps = true
 var agg_b47: Dictionary = game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b45)
 var direct_b47: Dictionary = game._bandit_frame_layouts([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0])
 var direct_play0_b47: Dictionary = game._bandit_play_decision(mem0_b47, "camp", "", 0.0, avail_b45, bool(direct_b47["members"][0]["node"]["visible"]))
 expect(agg_b47.size() == 3 and agg_b47["camp_group_position"] == direct_b47["camp_group_position"] and bool(agg_b47["camp_group_visible"]) == true and agg_b47["members"].size() == 2 and agg_b47["members"][0].size() == 3 and agg_b47["members"][0].has("play"), "bandit frames play aggregate shape and camp group equal direct batch35")
 expect(agg_b47["members"][0] == {"node": direct_b47["members"][0]["node"], "piv": direct_b47["members"][0]["piv"], "play": direct_play0_b47}, "bandit frames play skinned member equals direct frame halves plus direct play decision twin")
 expect(agg_b47["members"][1]["play"].is_empty() and agg_b47["members"][1]["node"] == direct_b47["members"][1]["node"] and agg_b47["members"][1]["piv"] == direct_b47["members"][1]["piv"], "bandit frames play unskinned member has empty play and direct frame halves")
 expect(String(agg_b47["members"][0]["play"]["desired"]) == String(agg_b47["members"][0]["node"]["clip"]) and String(agg_b47["members"][0]["play"]["action"]) == "Idle" and agg_b47["members"][0]["play"]["play"] == true and String(agg_b47["members"][0]["play"]["next_current"]) == "Idle" and agg_b47["members"][0]["play"]["mixer_update"] == true, "bandit frames play skinned idle desired equals node clip and mixer follows member visible")
 var agg_far_b47: Dictionary = game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, Vector2(center_b30.x + 250.0, center_b30.y), ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b45)
 expect(bool(agg_far_b47["camp_group_visible"]) == true and agg_far_b47["members"][0]["node"]["visible"] == false and agg_far_b47["members"][0]["play"]["mixer_update"] == false, "bandit frames play mixer follows member visibility beyond 200 while camp group still visible within 320")
 var direct_un_b47: Dictionary = game._bandit_frame_layouts([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0])
 var agg_un_b47: Dictionary = game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0], avail_b45)
 expect(agg_un_b47["members"][0]["play"].is_empty() and agg_un_b47["members"][1]["play"].is_empty() and agg_un_b47["members"][0]["node"] == direct_un_b47["members"][0]["node"] and agg_un_b47["members"][0]["piv"] == direct_un_b47["members"][0]["piv"], "bandit frames play both unskinned members have empty plays and equal direct unskinned frames")
 var empty_b47: Dictionary = game._bandit_frame_layouts_play([], synth_b32, Vector2.ZERO, [], [], [], 0.1, [], [], avail_b45)
 expect(empty_b47.size() == 3 and empty_b47["members"].size() == 0 and bool(empty_b47["camp_group_visible"]) == true, "bandit frames play empty aligned arrays return camp group with no members")
 expect(game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], [123]).is_empty(), "bandit frames play non-string available action gives empty for skinned")
 expect(game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [false, false], [0.0, 0.0], [123]).is_empty(), "bandit frames play non-string available action gives empty even when all unskinned")
 expect(game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b45).is_empty(), "bandit frames play modes size mismatch gives empty")
 expect(game._bandit_frame_layouts_play([mem0_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [NAN, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b45).is_empty(), "bandit frames play non-finite random gives empty")
 var badmem_b47: Dictionary = mem0_b47.duplicate()
 badmem_b47["dead"] = 1
 var bad_frames_b47: Dictionary = game._bandit_frame_layouts([badmem_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0])
 expect(not bad_frames_b47.is_empty() and game._bandit_frame_layouts_play([badmem_b47, mem1_b47], place_b47, center_b30, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b45).is_empty(), "bandit frames play non-bool dead skinned member gives empty all-or-nothing while direct frames succeed")
 expect(game.get_child_count() == child_count_b47, "bandit frames play creates no nodes in main scene")
 expect(is_equal_approx(float(mem0_b47["face"]), face0_b47) and is_equal_approx(float(mem0_b47["x"]), x0_b47) and is_equal_approx(float(mem0_b47["hp"]), hp0_b47), "bandit frames play does not mutate member record scalars")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit frames play restored default-off with empty registries")
 # Batch 48 (#2 production-wiring prep): pure camp-prop
 # positions composed with placement (direct batch-13
 # descriptors on the proven camp-group position).
 # No nodes/meshes/spawn/caller.
 game.enable_bandit_camps = false
 var synth48: Dictionary = {"camp_local": Vector2(100.0, -50.0), "camp_height": 12.5}
 var synth_local48: Vector2 = synth48["camp_local"]
 expect(game._bandit_camp_prop_positions(synth48).is_empty(), "bandit camp prop positions switch off gives empty")
 game.enable_bandit_camps = true
 var props48: Dictionary = game._bandit_camp_prop_positions(synth48)
 expect(props48.size() == 2 and props48["props"].size() == 4, "bandit camp prop positions shape is group plus four props")
 expect(props48["camp_group_position"] == Vector3(100.0, 12.5, -50.0), "bandit camp prop positions group equals camp_local camp_height Vector3")
 var twin_ok48 := true
 var direct_props48: Array = game._bandit_camp_prop_layout()
 if props48["props"].size() != direct_props48.size():
  twin_ok48 = false
 else:
  for i48 in range(direct_props48.size()):
   var dp48: Dictionary = direct_props48[i48]
   var op48: Dictionary = props48["props"][i48]
   var dlp48: Vector3 = dp48["pos"]
   if String(op48["key"]) != String(dp48["key"]) or not is_equal_approx(float(op48["height"]), float(dp48["height"])) or not is_equal_approx(float(op48["rotY"]), float(dp48["rotY"])) or op48["local_pos"] != dlp48 or op48["position"] != Vector3(100.0, 12.5, -50.0) + dlp48:
    twin_ok48 = false
 expect(twin_ok48, "bandit camp prop positions equal direct batch13 descriptors composed on group")
 var tent_pos48: Vector3 = props48["props"][0]["position"]
 var fire_pos48: Vector3 = props48["props"][3]["position"]
 expect(round(tent_pos48.x * 1000.0) == 96400.0 and round(tent_pos48.y * 1000.0) == 12500.0 and round(tent_pos48.z * 1000.0) == -52400.0, "bandit camp prop tent position composed on camp group")
 expect(round(fire_pos48.x * 1000.0) == 100000.0 and round(fire_pos48.y * 1000.0) == 12650.0 and round(fire_pos48.z * 1000.0) == -49800.0, "bandit camp prop fire position keeps 0.15 local y offset")
 expect(game._bandit_camp_prop_positions({"camp_local": Vector2(1.0, 2.0), "camp_height": 7})["camp_group_position"] == Vector3(1.0, 7.0, 2.0), "bandit camp prop positions accepts integer camp height")
 var real_props48: Dictionary = game._bandit_camp_prop_positions(place_b47)
 expect(real_props48["camp_group_position"] == direct_b47["camp_group_position"], "bandit camp prop positions real placement group equals direct batch35 camp group")
 var real_first48: Vector3 = real_props48["props"][0]["position"]
 var direct_first_pos48: Vector3 = direct_props48[0]["pos"]
 expect(real_first48 == direct_b47["camp_group_position"] + direct_first_pos48, "bandit camp prop real tent position equals direct group plus direct descriptor")
 expect(game._bandit_camp_prop_positions({}).is_empty(), "bandit camp prop positions empty placement gives empty")
 expect(game._bandit_camp_prop_positions({"camp_local": Vector2.ZERO}).is_empty(), "bandit camp prop positions missing camp height gives empty")
 expect(game._bandit_camp_prop_positions({"camp_local": Vector3.ZERO, "camp_height": 1.0}).is_empty(), "bandit camp prop positions non-Vector2 camp local gives empty")
 expect(game._bandit_camp_prop_positions({"camp_local": Vector2.ZERO, "camp_height": "12"}).is_empty(), "bandit camp prop positions string camp height gives empty")
 expect(game._bandit_camp_prop_positions({"camp_local": Vector2(NAN, 0.0), "camp_height": 1.0}).is_empty(), "bandit camp prop positions non-finite camp local gives empty")
 expect(game._bandit_camp_prop_positions({"camp_local": Vector2.ZERO, "camp_height": INF}).is_empty(), "bandit camp prop positions infinite camp height gives empty")
 expect(game.get_child_count() == child_count_b47, "bandit camp prop positions creates no nodes in main scene")
 expect(synth48.size() == 2 and synth48["camp_local"] == synth_local48 and is_equal_approx(float(synth48["camp_height"]), 12.5), "bandit camp prop positions does not mutate placement")
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit camp prop positions restored default-off with empty registries")
 # Batch 49 (#2 production-wiring prep): pure
 # BAN36.init / banSkin36 setup mapping.
 # No nodes/clone/mixer/materials/caller.
 game.enable_bandit_camps = false
 var raw_anims49: Array = ["tpl|Idle", "Walk", "tpl|Run", "Idle"]
 expect(game._bandit36_init_decision(0, "loaded", raw_anims49, [false, true, false], true).is_empty(), "bandit36 init switch off gives empty")
 expect(game._bandit_skin36_setup(true, false, 2, ["Idle"]).is_empty(), "bandit skin36 setup switch off gives empty")
 game.enable_bandit_camps = true
 var init49: Dictionary = game._bandit36_init_decision(0, "loaded", raw_anims49, [false, true, false], true)
 expect(init49.size() == 7 and bool(init49["started"]) == true and int(init49["ok"]) == 1 and bool(init49["tpl_present"]) == true, "bandit36 init loaded from zero sets ok one with template")
 expect(init49["clips"] == ["Idle", "Walk", "Run"], "bandit36 init clips normalized after last pipe and deduplicated in first order")
 expect(init49["env_intensities"] == [0.3, 0.0, 0.3] and bool(init49["mesh_cast_shadow"]) == false and bool(init49["mesh_frustum_culled"]) == false, "bandit36 init env intensity only on non-transparent materials and mesh flags off")
 expect(game._bandit36_init_decision(0, "loaded", raw_anims49, [false, true], false)["env_intensities"] == [0.0, 0.0], "bandit36 init no charenv leaves all env intensities zero")
 expect(game._bandit36_init_decision(0, "loaded", [], [], true)["clips"].size() == 0, "bandit36 init loaded with no animations gives empty clips")
 expect(game._bandit36_init_decision(0, "loaded", ["x|"], [], true)["clips"] == [""], "bandit36 init clip name ending in pipe normalizes to empty key")
 var noop49: Dictionary = game._bandit36_init_decision(1, "loaded", raw_anims49, [false], true)
 expect(noop49.size() == 2 and bool(noop49["started"]) == false and int(noop49["ok"]) == 1, "bandit36 init already ready returns without starting")
 expect(game._bandit36_init_decision(2, "load_fail", [], [], true) == {"started": false, "ok": 2}, "bandit36 init still loading returns without starting")
 expect(game._bandit36_init_decision(-1, "loaded", raw_anims49, [], true) == {"started": false, "ok": -1}, "bandit36 init failed state returns without starting")
 expect(game._bandit36_init_decision(1, "bogus", [123], [1], true) == {"started": false, "ok": 1}, "bandit36 init already ready returns before outcome validation")
 var loadfail49: Dictionary = game._bandit36_init_decision(0, "load_fail", raw_anims49, [false], true)
 expect(int(loadfail49["ok"]) == -1 and bool(loadfail49["tpl_present"]) == false and loadfail49["clips"].size() == 0 and loadfail49["env_intensities"].size() == 0, "bandit36 init load failure sets ok minus one without template or clips")
 expect(game._bandit36_init_decision(0, "build_fail", raw_anims49, [false], true) == loadfail49, "bandit36 init build failure equals load failure state")
 expect(game._bandit36_init_decision(0, "init_fail", raw_anims49, [false], true) == loadfail49, "bandit36 init init failure equals load failure state")
 var reskinfail49: Dictionary = game._bandit36_init_decision(0, "reskin_fail", raw_anims49, [false, true], true)
 expect(int(reskinfail49["ok"]) == -1 and bool(reskinfail49["tpl_present"]) == true and reskinfail49["clips"] == ["Idle", "Walk", "Run"] and reskinfail49["env_intensities"] == [0.3, 0.0], "bandit36 init reskin failure keeps template clips and env with ok minus one")
 expect(game._bandit36_init_decision(0, "bogus", [], [], true).is_empty(), "bandit36 init unknown outcome gives empty")
 expect(game._bandit36_init_decision(0, "loaded", [123], [], true).is_empty(), "bandit36 init non-string animation name gives empty")
 expect(game._bandit36_init_decision(0, "loaded", [], [1], true).is_empty(), "bandit36 init non-bool material flag gives empty")
 expect(game._bandit_skin36_setup(false, false, 2, ["Idle"]).is_empty(), "bandit skin36 setup without template gives empty no-op")
 expect(game._bandit_skin36_setup(true, true, 2, ["Idle"]).is_empty(), "bandit skin36 setup already skinned gives empty no-op")
 var skin49: Dictionary = game._bandit_skin36_setup(true, false, 2, init49["clips"])
 expect(skin49.size() == 7 and int(skin49["cleared_children"]) == 2 and bool(skin49["skinned"]) == true and String(skin49["cur"]) == "", "bandit skin36 setup clears piv children and starts with no current action")
 expect(is_equal_approx(float(skin49["inner_yaw"]), PI) and skin49["piv_rotation"] == Vector3.ZERO and skin49["piv_position"] == Vector3.ZERO, "bandit skin36 setup inner yaw PI and piv rotation position zeroed")
 expect(skin49["acts"] == init49["clips"], "bandit skin36 setup acts equal direct init clips twin")
 expect(game._bandit_skin36_setup(true, false, 0, [])["cleared_children"] == 0, "bandit skin36 setup zero piv children clears zero")
 expect(game._bandit_skin36_setup(true, false, -1, ["Idle"]).is_empty(), "bandit skin36 setup negative piv child count gives empty")
 expect(game._bandit_skin36_setup(true, false, 1, [123]).is_empty(), "bandit skin36 setup non-string clip gives empty")
 expect(game.get_child_count() == child_count_b47, "bandit36 setup creates no nodes in main scene")
 expect(raw_anims49 == ["tpl|Idle", "Walk", "tpl|Run", "Idle"], "bandit36 init does not mutate raw animation names")
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit36 setup restored default-off with empty registries")

 # Batch 50 (#2 production-wiring prep): pure
 # banMake single-member assembly (batch 46
 # visual + batch 10 record + batch 49 init/
 # skin decisions, in source banMake order).
 # No nodes/clone/mixer/spawn/caller.
 var child_count_b50: int = game.get_child_count()
 var camp_b50: Dictionary = game._make_bandit_camp_record(100.0, 200.0, Vector2(300.0, 200.0))
 var raw50: Array = ["tpl|Idle", "Walk", "tpl|Run", "Idle"]
 game.enable_bandit_camps = false
 expect(game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 0, 0, "loaded", raw50, [false], true, false, []).is_empty(), "bandit make assembly switch off gives empty")
 expect(camp_b50["members"].size() == 0, "bandit make assembly switch off appends no member")
 game.enable_bandit_camps = true
 var asm50: Dictionary = game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 0, 0, "loaded", raw50, [false, true, false], true, false, [])
 var rec50: Dictionary = asm50["record"]
 var skin50: Dictionary = asm50["skin"]
 expect(asm50.size() == 5 and String(asm50["kind"]) == "viking" and String(rec50["kind"]) == "viking", "bandit make assembly viking prop member has five keys and record kind from visual twin")
 expect(asm50["visual"] == game._bandit_make_visual(0.25, true, 1.85), "bandit make assembly visual equals direct make visual twin")
 expect(asm50["init"] == game._bandit36_init_decision(0, "loaded", raw50, [false, true, false], true), "bandit make assembly init equals direct init decision twin")
 expect(is_equal_approx(float(rec50["hp"]), 70.0) and is_equal_approx(float(rec50["x"]), 100.0) and is_equal_approx(float(rec50["z"]), 200.0) and is_equal_approx(float(rec50["homeX"]), 100.0) and is_equal_approx(float(rec50["hideZ"]), 200.0) and int(rec50["ph"]) == 0 and bool(rec50["dead"]) == false, "bandit make assembly record fields start at camp centre with index phase like source")
 expect(skin50 == game._bandit_skin36_setup(true, false, 1, ["Idle", "Walk", "Run"]) and int(skin50["cleared_children"]) == 1 and skin50["acts"] == ["Idle", "Walk", "Run"], "bandit make assembly skin equals direct skin twin clearing the one visual child")
 expect(camp_b50["members"].size() == 0, "bandit make assembly does not append the record to camp members")
 asm50 = game._bandit_make_assembly(0.75, false, NAN, camp_b50, 3, 0, "loaded", raw50, [true], true, false, [])
 rec50 = asm50["record"]
 expect(String(asm50["kind"]) == "berserk" and String(asm50["visual"]["visual"]) == "capsule" and int(rec50["ph"]) == 3 and asm50["skin"]["acts"] == ["Idle", "Walk", "Run"], "bandit make assembly capsule branch ignores bounds and phases record by member index")
 asm50 = game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 1, 2, "loaded", raw50, [false], true, false, [])
 expect(int(asm50["init"]["ok"]) == 2 and asm50["skin"].is_empty(), "bandit make assembly while template loading leaves member unskinned")
 asm50 = game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 1, 1, "bogus", [123], [1], true, true, ["Idle", "Run"])
 expect(asm50["init"] == {"started": false, "ok": 1} and asm50["skin"]["acts"] == ["Idle", "Run"], "bandit make assembly already-ready init keeps caller template clips without validating outcome")
 asm50 = game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 1, -1, "loaded", raw50, [false], true, false, ["Idle"])
 expect(int(asm50["init"]["ok"]) == -1 and asm50["skin"].is_empty(), "bandit make assembly failed init state keeps absent template unskinned")
 asm50 = game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 1, 0, "load_fail", raw50, [false], true, true, ["Idle"])
 expect(int(asm50["init"]["ok"]) == -1 and asm50["skin"].is_empty(), "bandit make assembly load failure skips skin despite caller template state")
 asm50 = game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 1, 0, "reskin_fail", raw50, [false], true, false, [])
 expect(int(asm50["init"]["ok"]) == -1 and asm50["skin"]["acts"] == ["Idle", "Walk", "Run"], "bandit make assembly reskin failure keeps template and still skins member")
 expect(game._bandit_make_assembly(NAN, true, 1.85, camp_b50, 0, 0, "loaded", raw50, [false], true, false, []).is_empty(), "bandit make assembly non-finite random gives empty")
 expect(game._bandit_make_assembly(0.25, true, NAN, camp_b50, 0, 0, "loaded", raw50, [false], true, false, []).is_empty(), "bandit make assembly prop branch non-finite bounds gives empty")
 expect(game._bandit_make_assembly(0.25, true, 1.85, {"z": 200.0}, 0, 0, "loaded", raw50, [false], true, false, []).is_empty(), "bandit make assembly camp missing x gives empty")
 expect(game._bandit_make_assembly(0.25, true, 1.85, {"x": INF, "z": 200.0}, 0, 0, "loaded", raw50, [false], true, false, []).is_empty(), "bandit make assembly camp infinite x gives empty")
 expect(game._bandit_make_assembly(0.25, true, 1.85, {"x": "100", "z": 200.0}, 0, 0, "loaded", raw50, [false], true, false, []).is_empty(), "bandit make assembly camp string x gives empty")
 expect(game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 0, 0, "bogus", raw50, [false], true, false, []).is_empty(), "bandit make assembly unknown init outcome gives empty")
 expect(game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 0, 0, "loaded", [123], [false], true, false, []).is_empty(), "bandit make assembly malformed raw animation name gives empty")
 expect(game._bandit_make_assembly(0.25, true, 1.85, camp_b50, 0, 1, "loaded", raw50, [false], true, true, [123]).is_empty(), "bandit make assembly malformed caller clip names with template gives empty")
 expect(camp_b50["members"].size() == 0 and raw50 == ["tpl|Idle", "Walk", "tpl|Run", "Idle"], "bandit make assembly invalid calls mutate neither camp members nor raw names")
 expect(game.get_child_count() == child_count_b50, "bandit make assembly creates no nodes in main scene")
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit make assembly restored default-off with empty registries")

 # Batch 51 (#2 production-wiring prep): pure
 # spawnBandits assembly (batch-30 route per
 # camp with CAMP_GAP threading, batch-48
 # props on the placement, batch-50 member
 # assemblies laid out and set home on a
 # local synthetic camp). No spawn/nodes.
 var child_count_b51: int = game.get_child_count()
 var raw_b51: Array = ["tpl|Idle", "Walk", "tpl|Run", "Idle"]
 var m0_b51: Dictionary = {"random_value": 0.25, "prop_present": true, "bounds_height": 1.85, "ok_before": 0, "outcome": "loaded", "raw_anim_names": raw_b51, "material_transparent": [false, true, false], "charenv_present": true, "tpl_present_before": false, "clip_names_before": []}
 var specs_b51: Array = [{"random_values": rand_b30, "member_random": 0.0, "members": [m0_b51]}, {"random_values": rand2_b44, "member_random": 0.5, "members": [{"random_value": 0.75, "prop_present": false, "bounds_height": NAN, "ok_before": 1, "outcome": "bogus", "raw_anim_names": [123], "material_transparent": [1], "charenv_present": true, "tpl_present_before": true, "clip_names_before": ["Idle", "Run"]}, {"random_value": 0.25, "prop_present": true, "bounds_height": 1.85, "ok_before": 0, "outcome": "reskin_fail", "raw_anim_names": raw_b51, "material_transparent": [false], "charenv_present": true, "tpl_present_before": false, "clip_names_before": []}]}]
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = detail_b26
 expect(game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0).is_empty(), "bandit spawn assemblies switch off gives empty despite retained sampler")
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = null
 expect(game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0).is_empty(), "bandit spawn assemblies absent sampler places no camp and gives empty")
 game._source_chunk_detail_v84 = detail_b26
 var res_b51: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(res_b51.size() == 1 and res_b51["camps"].size() == 2 and int(res_b51["camps"][0]["member_count"]) == 1 and res_b51["camps"][0]["assemblies"].size() == 1 and res_b51["camps"][0]["placement_members"].size() == 1 and res_b51["camps"][0]["props"]["props"].size() == 4 and int(res_b51["camps"][1]["member_count"]) == 2 and res_b51["camps"][1]["assemblies"].size() == 2, "bandit spawn assemblies shape is one key with both camps counts props and assemblies")
 var direct0_b51: Dictionary = game._bandit_pre_spawn_placement(rand_b30, 0.0, city_b30, 600.0)
 var direct1_b51: Dictionary = game._bandit_pre_spawn_placement(rand2_b44, 0.5, city_b30, 600.0, [{"x": float(direct0_b51["x"]), "z": float(direct0_b51["z"])}])
 expect(is_equal_approx(float(res_b51["camps"][0]["x"]), float(direct0_b51["x"])) and is_equal_approx(float(res_b51["camps"][0]["z"]), float(direct0_b51["z"])) and res_b51["camps"][0]["amb"] == direct0_b51["amb"] and res_b51["camps"][0]["camp_local"] == direct0_b51["camp_local"] and is_equal_approx(float(res_b51["camps"][0]["camp_height"]), float(direct0_b51["camp_height"])) and res_b51["camps"][0]["ambush_local"] == direct0_b51["ambush_local"] and res_b51["camps"][0]["placement_members"] == direct0_b51["members"], "bandit spawn assemblies first camp placement equals direct batch30 twin")
 expect(is_equal_approx(float(res_b51["camps"][1]["x"]), float(direct1_b51["x"])) and is_equal_approx(float(res_b51["camps"][1]["z"]), float(direct1_b51["z"])) and res_b51["camps"][1]["amb"] == direct1_b51["amb"] and res_b51["camps"][1]["camp_local"] == direct1_b51["camp_local"] and is_equal_approx(float(res_b51["camps"][1]["camp_height"]), float(direct1_b51["camp_height"])) and res_b51["camps"][1]["ambush_local"] == direct1_b51["ambush_local"] and res_b51["camps"][1]["placement_members"] == direct1_b51["members"], "bandit spawn assemblies second camp placement equals direct threaded batch30 twin")
 expect(res_b51["camps"][0]["props"] == game._bandit_camp_prop_positions(direct0_b51) and res_b51["camps"][1]["props"] == game._bandit_camp_prop_positions(direct1_b51), "bandit spawn assemblies props equal direct batch48 twins on placements")
 var campM0_b51: Dictionary = game._make_bandit_camp_record(float(direct0_b51["x"]), float(direct0_b51["z"]), direct0_b51["amb"])
 var asmM0_b51: Dictionary = game._bandit_make_assembly(0.25, true, 1.85, campM0_b51, 0, 0, "loaded", raw_b51, [false, true, false], true, false, [])
 campM0_b51["members"].append(asmM0_b51["record"])
 game._bandit_layout_camp(campM0_b51, [], false)
 asmM0_b51["record"]["x"] = float(asmM0_b51["record"]["homeX"])
 asmM0_b51["record"]["z"] = float(asmM0_b51["record"]["homeZ"])
 expect(res_b51["camps"][0]["assemblies"][0]["visual"] == asmM0_b51["visual"] and res_b51["camps"][0]["assemblies"][0]["init"] == asmM0_b51["init"] and res_b51["camps"][0]["assemblies"][0]["skin"] == asmM0_b51["skin"] and String(res_b51["camps"][0]["assemblies"][0]["kind"]) == String(asmM0_b51["kind"]), "bandit spawn assemblies first camp visual init skin equal direct make assembly twin")
 expect(String(res_b51["camps"][0]["assemblies"][0]["record"]["kind"]) == String(asmM0_b51["record"]["kind"]) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["hp"]), float(asmM0_b51["record"]["hp"])) and int(res_b51["camps"][0]["assemblies"][0]["record"]["ph"]) == int(asmM0_b51["record"]["ph"]) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["x"]), float(asmM0_b51["record"]["x"])) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["z"]), float(asmM0_b51["record"]["z"])) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["homeX"]), float(asmM0_b51["record"]["homeX"])) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["homeZ"]), float(asmM0_b51["record"]["homeZ"])) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["hideX"]), float(asmM0_b51["record"]["hideX"])) and is_equal_approx(float(res_b51["camps"][0]["assemblies"][0]["record"]["hideZ"]), float(asmM0_b51["record"]["hideZ"])), "bandit spawn assemblies first camp record laid out and set home equals manual twin")
 var campM1_b51: Dictionary = game._make_bandit_camp_record(float(direct1_b51["x"]), float(direct1_b51["z"]), direct1_b51["amb"])
 var asmM10_b51: Dictionary = game._bandit_make_assembly(0.75, false, NAN, campM1_b51, 0, 1, "bogus", [123], [1], true, true, ["Idle", "Run"])
 var asmM11_b51: Dictionary = game._bandit_make_assembly(0.25, true, 1.85, campM1_b51, 1, 0, "reskin_fail", raw_b51, [false], true, false, [])
 campM1_b51["members"].append(asmM10_b51["record"])
 campM1_b51["members"].append(asmM11_b51["record"])
 game._bandit_layout_camp(campM1_b51, [], false)
 asmM10_b51["record"]["x"] = float(asmM10_b51["record"]["homeX"])
 asmM10_b51["record"]["z"] = float(asmM10_b51["record"]["homeZ"])
 asmM11_b51["record"]["x"] = float(asmM11_b51["record"]["homeX"])
 asmM11_b51["record"]["z"] = float(asmM11_b51["record"]["homeZ"])
 expect(res_b51["camps"][1]["assemblies"][0]["visual"] == asmM10_b51["visual"] and res_b51["camps"][1]["assemblies"][0]["init"] == {"started": false, "ok": 1} and res_b51["camps"][1]["assemblies"][0]["skin"]["acts"] == ["Idle", "Run"] and String(res_b51["camps"][1]["assemblies"][0]["kind"]) == "berserk" and String(res_b51["camps"][1]["assemblies"][0]["visual"]["visual"]) == "capsule" and int(res_b51["camps"][1]["assemblies"][0]["record"]["ph"]) == 0, "bandit spawn assemblies second camp first member capsule already-ready assembly equals direct twin")
 expect(res_b51["camps"][1]["assemblies"][1]["visual"] == asmM11_b51["visual"] and int(res_b51["camps"][1]["assemblies"][1]["init"]["ok"]) == -1 and res_b51["camps"][1]["assemblies"][1]["skin"]["acts"] == ["Idle", "Walk", "Run"] and String(res_b51["camps"][1]["assemblies"][1]["kind"]) == "viking" and int(res_b51["camps"][1]["assemblies"][1]["record"]["ph"]) == 1, "bandit spawn assemblies second camp second member reskin-fail assembly equals direct twin")
 expect(is_equal_approx(float(res_b51["camps"][1]["assemblies"][0]["record"]["homeX"]), float(asmM10_b51["record"]["homeX"])) and is_equal_approx(float(res_b51["camps"][1]["assemblies"][0]["record"]["x"]), float(asmM10_b51["record"]["x"])) and is_equal_approx(float(res_b51["camps"][1]["assemblies"][1]["record"]["hideZ"]), float(asmM11_b51["record"]["hideZ"])) and is_equal_approx(float(res_b51["camps"][1]["assemblies"][1]["record"]["z"]), float(asmM11_b51["record"]["z"])), "bandit spawn assemblies second camp records laid out and set home equal manual twins")
 expect(specs_b51.size() == 2 and specs_b51[1]["members"].size() == 2 and specs_b51[1]["members"][0]["clip_names_before"] == ["Idle", "Run"] and specs_b51[1]["members"][0]["tpl_present_before"] == true and raw_b51 == ["tpl|Idle", "Walk", "tpl|Run", "Idle"] and m0_b51["outcome"] == "loaded", "bandit spawn assemblies specs and raw names are not mutated")
 expect(game.get_child_count() == child_count_b51, "bandit spawn assemblies creates no nodes in main scene")
 var pos0_b51 := Vector2(float(res_b51["camps"][0]["x"]), float(res_b51["camps"][0]["z"]))
 var pos1_b51 := Vector2(float(res_b51["camps"][1]["x"]), float(res_b51["camps"][1]["z"]))
 expect(pos1_b51.distance_to(pos0_b51) >= 500.0, "bandit spawn assemblies respects five hundred metre camp gap")
 expect(game._bandit_spawn_assemblies([], city_b30, 600.0).is_empty(), "bandit spawn assemblies empty spec list gives empty")
 expect(game._bandit_spawn_assemblies([123], city_b30, 600.0).is_empty(), "bandit spawn assemblies non-dictionary spec gives empty")
 expect(game._bandit_spawn_assemblies([{"random_values": rand_b30, "member_random": 0.0}], city_b30, 600.0).is_empty(), "bandit spawn assemblies spec missing members gives empty")
 expect(game._bandit_spawn_assemblies([{"random_values": rand_b30, "member_random": 0.0, "members": []}], city_b30, 600.0).is_empty(), "bandit spawn assemblies member count mismatch gives empty")
 expect(game._bandit_spawn_assemblies([{"random_values": rand_b30, "member_random": 0.0, "members": [{"random_value": 0.25}]}], city_b30, 600.0).is_empty(), "bandit spawn assemblies member spec missing inputs gives empty")
 var badm_b51: Dictionary = m0_b51.duplicate()
 badm_b51["random_value"] = NAN
 expect(game._bandit_spawn_assemblies([{"random_values": rand_b30, "member_random": 0.0, "members": [badm_b51]}], city_b30, 600.0).is_empty(), "bandit spawn assemblies member non-finite random gives empty")
 expect(game._bandit_spawn_assemblies(specs_b51, Vector2(INF, 0.0), 600.0).is_empty(), "bandit spawn assemblies non-finite city gives empty")
 expect(game._bandit_spawn_assemblies(specs_b51, city_b30, -1.0).is_empty(), "bandit spawn assemblies negative city zone gives empty")
 expect(game._bandit_spawn_assemblies([{"random_values": [0.5], "member_random": 0.0, "members": [m0_b51]}], city_b30, 600.0).is_empty(), "bandit spawn assemblies exhausted injected randomness places no camp and gives empty")
 var specs_gap_b51: Array = [{"random_values": rand_b30, "member_random": 0.0, "members": [m0_b51.duplicate()]}, {"random_values": rand_b30, "member_random": 0.0, "members": [m0_b51.duplicate()]}, {"random_values": rand3_b44, "member_random": 0.0, "members": [m0_b51.duplicate()]}]
 var res_gap_b51: Dictionary = game._bandit_spawn_assemblies(specs_gap_b51, city_b30, 600.0)
 expect(res_gap_b51.size() == 1 and res_gap_b51["camps"].size() == 2 and is_equal_approx(float(res_gap_b51["camps"][1]["x"]), center3_b44.x) and is_equal_approx(float(res_gap_b51["camps"][1]["z"]), center3_b44.y) and res_gap_b51["camps"][1]["assemblies"].size() == 1, "bandit spawn assemblies camp inside gap is skipped and later camp still placed")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit spawn assemblies restored default-off with empty registries")

 # Batch 52 (#2 production-wiring prep): pure
 # spawn-to-frames/play over direct batch-51
 # output (batch-47 per placed camp). No
 # spawn/nodes/mixer/playback/caller.
 var child_count_b52: int = game.get_child_count()
 var avail_b52: Array = ["Idle", "Walk", "Run"]
 var frames_b52: Array = [{"modes": ["camp"], "current_anims": [""], "random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0]}, {"modes": ["camp", "chase"], "current_anims": ["", ""], "random_values": [0.0, 0.0], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0]}]
 var frame1_b52: Dictionary = {"modes": ["camp"], "current_anims": [""], "random_values": [0.0], "skinneds": [false], "piv_z_befores": [0.0]}
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var spawn_b52: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(spawn_b52.size() == 1 and spawn_b52["camps"].size() == 2, "bandit spawn frames play precondition direct batch51 spawn has two camps")
 var player_b52 := Vector2(float(spawn_b52["camps"][0]["x"]), float(spawn_b52["camps"][0]["z"]))
 var place0_b52: Dictionary = {"x": float(spawn_b52["camps"][0]["x"]), "z": float(spawn_b52["camps"][0]["z"]), "camp_local": spawn_b52["camps"][0]["camp_local"], "camp_height": float(spawn_b52["camps"][0]["camp_height"]), "members": spawn_b52["camps"][0]["placement_members"]}
 var place1_b52: Dictionary = {"x": float(spawn_b52["camps"][1]["x"]), "z": float(spawn_b52["camps"][1]["z"]), "camp_local": spawn_b52["camps"][1]["camp_local"], "camp_height": float(spawn_b52["camps"][1]["camp_height"]), "members": spawn_b52["camps"][1]["placement_members"]}
 var direct0_b52: Dictionary = game._bandit_frame_layouts_play([spawn_b52["camps"][0]["assemblies"][0]["record"]], place0_b52, player_b52, ["camp"], [""], [0.0], 0.1, [true], [0.0], avail_b52)
 var direct1_b52: Dictionary = game._bandit_frame_layouts_play([spawn_b52["camps"][1]["assemblies"][0]["record"], spawn_b52["camps"][1]["assemblies"][1]["record"]], place1_b52, player_b52, ["camp", "chase"], ["", ""], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b52)
 expect(not direct0_b52.is_empty() and not direct1_b52.is_empty(), "bandit spawn frames play direct batch47 twins are non-empty for both camps")
 var face0_b52: float = float(spawn_b52["camps"][0]["assemblies"][0]["record"]["face"])
 var x1_b52: float = float(spawn_b52["camps"][1]["assemblies"][1]["record"]["x"])
 var hp1_b52: float = float(spawn_b52["camps"][1]["assemblies"][1]["record"]["hp"])
 game.enable_bandit_camps = false
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, frames_b52, 0.1, avail_b52).is_empty(), "bandit spawn frames play switch off gives empty despite valid spawn result")
 game.enable_bandit_camps = true
 var res_b52: Dictionary = game._bandit_spawn_frames_play(spawn_b52, player_b52, frames_b52, 0.1, avail_b52)
 expect(res_b52.size() == 1 and res_b52["camps"].size() == 2 and res_b52["camps"][0].size() == 6 and int(res_b52["camps"][0]["member_count"]) == 1 and res_b52["camps"][0]["frames"]["members"].size() == 1 and int(res_b52["camps"][1]["member_count"]) == 2 and res_b52["camps"][1]["frames"]["members"].size() == 2, "bandit spawn frames play shape is one key with both camps counts and frame members")
 expect(res_b52["camps"][0]["frames"] == direct0_b52, "bandit spawn frames play first camp frames equal direct batch47 twin")
 expect(res_b52["camps"][1]["frames"] == direct1_b52, "bandit spawn frames play second camp frames equal direct batch47 twin")
 expect(res_b52["camps"][0]["frames"]["camp_group_position"] == direct0_b52["camp_group_position"] and bool(res_b52["camps"][0]["frames"]["camp_group_visible"]) == bool(direct0_b52["camp_group_visible"]) and res_b52["camps"][1]["frames"]["camp_group_position"] == direct1_b52["camp_group_position"], "bandit spawn frames play camp group position and visibility equal direct twins")
 expect(not res_b52["camps"][0]["frames"]["members"][0]["play"].is_empty() and String(res_b52["camps"][0]["frames"]["members"][0]["play"]["desired"]) == String(res_b52["camps"][0]["frames"]["members"][0]["node"]["clip"]) and bool(res_b52["camps"][0]["frames"]["members"][0]["play"]["play"]) == true, "bandit spawn frames play skinned first member play decision equals node clip with play")
 expect(not res_b52["camps"][1]["frames"]["members"][0]["play"].is_empty() and res_b52["camps"][1]["frames"]["members"][1]["play"].is_empty() and res_b52["camps"][1]["frames"]["members"][1]["node"] == direct1_b52["members"][1]["node"], "bandit spawn frames play second camp skinned member has play and unskinned member has empty play with direct node")
 expect(is_equal_approx(float(spawn_b52["camps"][0]["assemblies"][0]["record"]["face"]), face0_b52) and is_equal_approx(float(spawn_b52["camps"][1]["assemblies"][1]["record"]["x"]), x1_b52) and is_equal_approx(float(spawn_b52["camps"][1]["assemblies"][1]["record"]["hp"]), hp1_b52) and spawn_b52["camps"].size() == 2, "bandit spawn frames play does not mutate spawn result or member record scalars")
 expect(game.get_child_count() == child_count_b52, "bandit spawn frames play creates no nodes in main scene")
 expect(game._bandit_spawn_frames_play({}, player_b52, frames_b52, 0.1, avail_b52).is_empty(), "bandit spawn frames play empty spawn result gives empty")
 expect(game._bandit_spawn_frames_play({"camps": 123}, player_b52, frames_b52, 0.1, avail_b52).is_empty(), "bandit spawn frames play non-array camps gives empty")
 expect(game._bandit_spawn_frames_play({"camps": []}, player_b52, [], 0.1, avail_b52).is_empty(), "bandit spawn frames play empty camps gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, [], 0.1, avail_b52).is_empty(), "bandit spawn frames play frame inputs size mismatch gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, [frames_b52[0], {"modes": [], "current_anims": [], "random_values": [], "piv_z_befores": []}], 0.1, avail_b52).is_empty(), "bandit spawn frames play frame input missing skinneds gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, [{"modes": [], "current_anims": [""], "random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0]}, frames_b52[1]], 0.1, avail_b52).is_empty(), "bandit spawn frames play modes size mismatch gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, Vector2(INF, 0.0), frames_b52, 0.1, avail_b52).is_empty(), "bandit spawn frames play non-finite player gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, frames_b52, -0.1, avail_b52).is_empty(), "bandit spawn frames play negative dt gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, frames_b52, NAN, avail_b52).is_empty(), "bandit spawn frames play non-finite dt gives empty")
 expect(game._bandit_spawn_frames_play(spawn_b52, player_b52, frames_b52, 0.1, [123]).is_empty(), "bandit spawn frames play non-string available action gives empty")
 expect(game._bandit_spawn_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "assemblies": [{"record": {}}]}]}, player_b52, [frame1_b52], 0.1, avail_b52).is_empty(), "bandit spawn frames play camp missing placement members gives empty")
 expect(game._bandit_spawn_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "placement_members": [{}], "assemblies": [{}]}]}, player_b52, [frame1_b52], 0.1, avail_b52).is_empty(), "bandit spawn frames play assembly missing record gives empty")
 expect(game._bandit_spawn_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 2, "placement_members": [{}], "assemblies": [{"record": {}}]}]}, player_b52, [{"modes": ["camp", "camp"], "current_anims": ["", ""], "random_values": [0.0, 0.0], "skinneds": [false, false], "piv_z_befores": [0.0, 0.0]}], 0.1, avail_b52).is_empty(), "bandit spawn frames play member count mismatch gives empty")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit spawn frames play restored default-off with empty registries")
 # Batch 53 (#2 production-wiring prep): pure
 # spawn-to-update-to-frames/play over direct
 # batch-51 output (direct batch-37 update,
 # then direct batch-47 on updated records).
 var child_count_b53: int = game.get_child_count()
 var good_h_b53 := func(_x: float, _z: float) -> float: return 10.0
 var avail_b53: Array = ["Idle", "Walk", "Run"]
 var inputs_b53: Array = [{"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0]}, {"update_random_values": [0.0, 0.0], "play_random_values": [0.0, 0.0], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0]}]
 var frame1_b53: Dictionary = {"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0]}
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var spawnA_b53: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 var spawnB_b53: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(spawnA_b53.size() == 1 and spawnA_b53["camps"].size() == 2 and spawnB_b53.size() == 1 and spawnB_b53["camps"].size() == 2, "bandit spawn update frames play precondition twin direct batch51 spawns have two camps each")
 var player_b53 := Vector2(float(spawnA_b53["camps"][0]["x"]), float(spawnA_b53["camps"][0]["z"]))
 var placeB0_b53: Dictionary = {"x": float(spawnB_b53["camps"][0]["x"]), "z": float(spawnB_b53["camps"][0]["z"]), "camp_local": spawnB_b53["camps"][0]["camp_local"], "camp_height": float(spawnB_b53["camps"][0]["camp_height"]), "members": spawnB_b53["camps"][0]["placement_members"]}
 var placeB1_b53: Dictionary = {"x": float(spawnB_b53["camps"][1]["x"]), "z": float(spawnB_b53["camps"][1]["z"]), "camp_local": spawnB_b53["camps"][1]["camp_local"], "camp_height": float(spawnB_b53["camps"][1]["camp_height"]), "members": spawnB_b53["camps"][1]["placement_members"]}
 var upd0_b53: Dictionary = game._bandit_update_frames([spawnB_b53["camps"][0]["assemblies"][0]["record"]], placeB0_b53, 0.1, true, player_b53, false, city_b30, 600.0, [], good_h_b53, [0.0], [true], [0.0])
 var upd1_b53: Dictionary = game._bandit_update_frames([spawnB_b53["camps"][1]["assemblies"][0]["record"], spawnB_b53["camps"][1]["assemblies"][1]["record"]], placeB1_b53, 0.1, true, player_b53, false, city_b30, 600.0, [], good_h_b53, [0.0, 0.0], [true, false], [0.0, 0.0])
 var frames0_b53: Dictionary = game._bandit_frame_layouts_play([spawnB_b53["camps"][0]["assemblies"][0]["record"]], upd0_b53["placement"], player_b53, [String(upd0_b53["updates"][0]["mode"])], [String(upd0_b53["updates"][0]["anim"])], [0.0], 0.1, [true], [0.0], avail_b53)
 var frames1_b53: Dictionary = game._bandit_frame_layouts_play([spawnB_b53["camps"][1]["assemblies"][0]["record"], spawnB_b53["camps"][1]["assemblies"][1]["record"]], upd1_b53["placement"], player_b53, [String(upd1_b53["updates"][0]["mode"]), String(upd1_b53["updates"][1]["mode"])], [String(upd1_b53["updates"][0]["anim"]), String(upd1_b53["updates"][1]["anim"])], [0.0, 0.0], 0.1, [true, false], [0.0, 0.0], avail_b53)
 expect(not upd0_b53.is_empty() and not upd1_b53.is_empty() and not frames0_b53.is_empty() and not frames1_b53.is_empty(), "bandit spawn update frames play direct batch37 then batch47 twins are non-empty for both camps")
 var xA0_b53: float = float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"])
 game.enable_bandit_camps = false
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, inputs_b53, avail_b53).is_empty() and is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b53), "bandit spawn update frames play switch off gives empty without updating records")
 game.enable_bandit_camps = true
 var terrain_b53: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, inputs_b53, avail_b53).is_empty() and is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b53), "bandit spawn update frames play unavailable source origin gives empty without updating records")
 game.terrain_data = terrain_b53
 var res_b53: Dictionary = game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, inputs_b53, avail_b53)
 expect(res_b53.size() == 1 and res_b53["camps"].size() == 2 and res_b53["camps"][0].size() == 8 and res_b53["camps"][1].size() == 8 and int(res_b53["camps"][0]["member_count"]) == 1 and res_b53["camps"][0]["updates"].size() == 1 and res_b53["camps"][0]["frames"]["members"].size() == 1 and int(res_b53["camps"][1]["member_count"]) == 2 and res_b53["camps"][1]["updates"].size() == 2 and res_b53["camps"][1]["frames"]["members"].size() == 2, "bandit spawn update frames play shape is one key with both camps counts updates and frame members")
 expect(res_b53["camps"][0]["updates"] == upd0_b53["updates"], "bandit spawn update frames play first camp updates equal direct batch37 twin")
 expect(res_b53["camps"][1]["updates"] == upd1_b53["updates"], "bandit spawn update frames play second camp updates equal direct batch37 twin")
 expect(res_b53["camps"][0]["placement"] == upd0_b53["placement"], "bandit spawn update frames play first camp placement equal refreshed direct batch37 placement")
 expect(res_b53["camps"][1]["placement"] == upd1_b53["placement"], "bandit spawn update frames play second camp placement equal refreshed direct batch37 placement")
 expect(res_b53["camps"][0]["frames"] == frames0_b53, "bandit spawn update frames play first camp frames equal direct batch47 twin on updated records")
 expect(res_b53["camps"][1]["frames"] == frames1_b53, "bandit spawn update frames play second camp frames equal direct batch47 twin on updated records")
 expect(not res_b53["camps"][0]["frames"]["members"][0]["play"].is_empty() and String(res_b53["camps"][0]["frames"]["members"][0]["play"]["desired"]) == String(res_b53["camps"][0]["frames"]["members"][0]["node"]["clip"]) and bool(res_b53["camps"][0]["frames"]["members"][0]["play"]["play"]) == (String(upd0_b53["updates"][0]["anim"]) != String(res_b53["camps"][0]["frames"]["members"][0]["play"]["desired"])), "bandit spawn update frames play skinned first member play decision equals node clip and plays only when desired differs from updated anim")
 expect(not res_b53["camps"][1]["frames"]["members"][0]["play"].is_empty() and res_b53["camps"][1]["frames"]["members"][1]["play"].is_empty(), "bandit spawn update frames play second camp skinned member has play and unskinned member has empty play")
 expect(is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"]), float(spawnB_b53["camps"][0]["assemblies"][0]["record"]["x"])) and is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["z"]), float(spawnB_b53["camps"][0]["assemblies"][0]["record"]["z"])), "bandit spawn update frames play first camp final record position equals direct twin")
 expect(is_equal_approx(float(spawnA_b53["camps"][1]["assemblies"][1]["record"]["x"]), float(spawnB_b53["camps"][1]["assemblies"][1]["record"]["x"])) and is_equal_approx(float(spawnA_b53["camps"][1]["assemblies"][1]["record"]["hp"]), float(spawnB_b53["camps"][1]["assemblies"][1]["record"]["hp"])), "bandit spawn update frames play second camp second member final scalars equal direct twin")
 expect(game.get_child_count() == child_count_b53, "bandit spawn update frames play creates no nodes in main scene")
 var xsent_b53: float = float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"])
 expect(game._bandit_spawn_update_frames_play({}, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [], avail_b53).is_empty(), "bandit spawn update frames play empty spawn result gives empty")
 expect(game._bandit_spawn_update_frames_play({"camps": 123}, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [], avail_b53).is_empty(), "bandit spawn update frames play non-array camps gives empty")
 expect(game._bandit_spawn_update_frames_play({"camps": []}, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [], avail_b53).is_empty(), "bandit spawn update frames play empty camps gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [], avail_b53).is_empty() and is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"]), xsent_b53), "bandit spawn update frames play inputs size mismatch gives empty without updating")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [inputs_b53[0], {"update_random_values": [0.0, 0.0], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0]}], avail_b53).is_empty() and is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"]), xsent_b53), "bandit spawn update frames play second camp missing play random values gives empty before any update")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [{"update_random_values": [], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0]}, inputs_b53[1]], avail_b53).is_empty(), "bandit spawn update frames play first camp update random size mismatch gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [inputs_b53[0], {"update_random_values": [0.0, 0.0], "play_random_values": [0.0, NAN], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0]}], avail_b53).is_empty() and is_equal_approx(float(spawnA_b53["camps"][0]["assemblies"][0]["record"]["x"]), xsent_b53), "bandit spawn update frames play second camp non-finite play random gives empty before any update")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [{"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [1], "piv_z_befores": [0.0]}, inputs_b53[1]], avail_b53).is_empty(), "bandit spawn update frames play non-bool skinned entry gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [{"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [INF]}, inputs_b53[1]], avail_b53).is_empty(), "bandit spawn update frames play non-finite piv z gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, Vector2(INF, 0.0), false, true, 0.1, city_b30, 600.0, [], good_h_b53, inputs_b53, avail_b53).is_empty(), "bandit spawn update frames play non-finite player gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, -0.1, city_b30, 600.0, [], good_h_b53, inputs_b53, avail_b53).is_empty(), "bandit spawn update frames play negative dt gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, NAN, city_b30, 600.0, [], good_h_b53, inputs_b53, avail_b53).is_empty(), "bandit spawn update frames play non-finite dt gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, inputs_b53, [123]).is_empty(), "bandit spawn update frames play non-string available action gives empty")
 expect(game._bandit_spawn_update_frames_play(spawnA_b53, player_b53, false, true, 0.1, city_b30, 600.0, [], Callable(), inputs_b53, avail_b53).is_empty(), "bandit spawn update frames play invalid height callable gives empty")
 expect(game._bandit_spawn_update_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "assemblies": [{"record": {}}]}]}, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [frame1_b53], avail_b53).is_empty(), "bandit spawn update frames play camp missing placement members gives empty")
 expect(game._bandit_spawn_update_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 2, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {}}]}]}, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [{"update_random_values": [0.0, 0.0], "play_random_values": [0.0, 0.0], "skinneds": [false, false], "piv_z_befores": [0.0, 0.0]}], avail_b53).is_empty(), "bandit spawn update frames play member count mismatch gives empty")
 expect(game._bandit_spawn_update_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {"dead": false}}]}]}, player_b53, false, true, 0.1, city_b30, 600.0, [], good_h_b53, [frame1_b53], avail_b53).is_empty(), "bandit spawn update frames play deep invalid member record gives empty")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit spawn update frames play restored default-off with empty registries")
 # Batch 54 (#2 production-wiring prep): pure
 # successive spawn-to-update-to-frames/play
 # steps over direct batch-51 output (per
 # step direct batch-37 update, then direct
 # batch-47 on updated records, threading
 # refreshed placement like repeated frames).
 var child_count_b54: int = game.get_child_count()
 var avail_b54: Array = ["Idle", "Walk", "Run"]
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var spawnA_b54: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 var spawnB_b54: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(spawnA_b54.size() == 1 and spawnA_b54["camps"].size() == 2 and spawnB_b54.size() == 1 and spawnB_b54["camps"].size() == 2, "bandit spawn update frames play steps precondition twin direct batch51 spawns have two camps each")
 var player_b54 := Vector2(float(spawnA_b54["camps"][0]["x"]), float(spawnA_b54["camps"][0]["z"]))
 var steps_b54: Array = [[{"dt": 0.1, "is_day": true, "player_pos": player_b54, "player_dead": false, "update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0], "rob_random": 0.0}, {"dt": 0.05, "is_day": true, "player_pos": player_b54, "player_dead": false, "update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0], "rob_random": 0.0}], [{"dt": 0.1, "is_day": true, "player_pos": player_b54, "player_dead": false, "update_random_values": [0.0, 0.0], "play_random_values": [0.0, 0.0], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0], "rob_random": 0.0}, {"dt": 0.05, "is_day": true, "player_pos": player_b54, "player_dead": false, "update_random_values": [0.0, 0.0], "play_random_values": [0.0, 0.0], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0], "rob_random": 0.0}]]
 var bag_b54: Dictionary = {}
 var membersB0_b54: Array = [spawnB_b54["camps"][0]["assemblies"][0]["record"]]
 var membersB1_b54: Array = [spawnB_b54["camps"][1]["assemblies"][0]["record"], spawnB_b54["camps"][1]["assemblies"][1]["record"]]
 var cur0_b54: Dictionary = {"x": float(spawnB_b54["camps"][0]["x"]), "z": float(spawnB_b54["camps"][0]["z"]), "camp_local": spawnB_b54["camps"][0]["camp_local"], "camp_height": float(spawnB_b54["camps"][0]["camp_height"]), "members": spawnB_b54["camps"][0]["placement_members"]}
 var cur1_b54: Dictionary = {"x": float(spawnB_b54["camps"][1]["x"]), "z": float(spawnB_b54["camps"][1]["z"]), "camp_local": spawnB_b54["camps"][1]["camp_local"], "camp_height": float(spawnB_b54["camps"][1]["camp_height"]), "members": spawnB_b54["camps"][1]["placement_members"]}
 var twin_steps0_b54: Array = []
 var twin_steps1_b54: Array = []
 for ci_b54 in range(2):
  var members_b54: Array = membersB0_b54 if ci_b54 == 0 else membersB1_b54
  var cur_b54: Dictionary = cur0_b54 if ci_b54 == 0 else cur1_b54
  var twin_cur_b54: Array = []
  for step_b54_v in (steps_b54[ci_b54] as Array):
   var step_b54: Dictionary = step_b54_v
   var upd_b54: Dictionary = game._bandit_update_frames(members_b54, cur_b54, float(step_b54["dt"]), bool(step_b54["is_day"]), step_b54["player_pos"], bool(step_b54["player_dead"]), city_b30, 600.0, [], good_h_b53, step_b54["update_random_values"], step_b54["skinneds"], step_b54["piv_z_befores"], 0, bag_b54, [], float(step_b54["rob_random"]), [])
   var modes_b54: Array = []
   var anims_b54: Array = []
   for u_b54_v in (upd_b54["updates"] as Array):
    var u_b54: Dictionary = u_b54_v
    modes_b54.append(String(u_b54["mode"]))
    anims_b54.append(String(u_b54["anim"]))
   var fr_b54: Dictionary = game._bandit_frame_layouts_play(members_b54, upd_b54["placement"], step_b54["player_pos"], modes_b54, anims_b54, step_b54["play_random_values"], float(step_b54["dt"]), step_b54["skinneds"], step_b54["piv_z_befores"], avail_b54)
   twin_cur_b54.append({"updates": upd_b54["updates"], "placement": upd_b54["placement"], "frames": fr_b54})
   cur_b54 = upd_b54["placement"]
  if ci_b54 == 0:
   twin_steps0_b54 = twin_cur_b54
   cur0_b54 = cur_b54
  else:
   twin_steps1_b54 = twin_cur_b54
   cur1_b54 = cur_b54
 expect(twin_steps0_b54.size() == 2 and not (twin_steps0_b54[0]["frames"] as Dictionary).is_empty() and not (twin_steps0_b54[1]["frames"] as Dictionary).is_empty(), "bandit spawn update frames play steps direct twin first camp has two non-empty step frames")
 expect(twin_steps1_b54.size() == 2 and not (twin_steps1_b54[0]["frames"] as Dictionary).is_empty() and not (twin_steps1_b54[1]["frames"] as Dictionary).is_empty(), "bandit spawn update frames play steps direct twin second camp has two non-empty step frames")
 var xA0_b54: float = float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"])
 game.enable_bandit_camps = false
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, steps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b54), "bandit spawn update frames play steps switch off gives empty without updating records")
 game.enable_bandit_camps = true
 var terrain_b54: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, steps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b54), "bandit spawn update frames play steps unavailable source origin gives empty without updating records")
 game.terrain_data = terrain_b54
 var res_b54: Dictionary = game._bandit_spawn_update_frames_play_steps(spawnA_b54, steps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54)
 expect(res_b54.size() == 1 and res_b54["camps"].size() == 2 and res_b54["camps"][0].size() == 8 and res_b54["camps"][1].size() == 8 and int(res_b54["camps"][0]["member_count"]) == 1 and res_b54["camps"][0]["steps"].size() == 2 and res_b54["camps"][0]["frames"]["members"].size() == 1 and int(res_b54["camps"][1]["member_count"]) == 2 and res_b54["camps"][1]["steps"].size() == 2 and res_b54["camps"][1]["frames"]["members"].size() == 2, "bandit spawn update frames play steps shape is one key with both camps counts steps and final frame members")
 expect((res_b54["camps"][0]["steps"][0] as Dictionary).size() == 3 and (res_b54["camps"][0]["steps"][1] as Dictionary).size() == 3 and (res_b54["camps"][1]["steps"][0] as Dictionary).size() == 3 and (res_b54["camps"][1]["steps"][1] as Dictionary).size() == 3, "bandit spawn update frames play steps every step entry has updates placement and frames keys")
 expect(res_b54["camps"][0]["steps"] == twin_steps0_b54, "bandit spawn update frames play steps first camp steps equal direct threaded batch37 then batch47 twins")
 expect(res_b54["camps"][1]["steps"] == twin_steps1_b54, "bandit spawn update frames play steps second camp steps equal direct threaded batch37 then batch47 twins")
 expect(res_b54["camps"][0]["placement"] == cur0_b54, "bandit spawn update frames play steps first camp final placement equals direct twin final refreshed placement")
 expect(res_b54["camps"][1]["placement"] == cur1_b54, "bandit spawn update frames play steps second camp final placement equals direct twin final refreshed placement")
 expect(res_b54["camps"][0]["frames"] == twin_steps0_b54[1]["frames"], "bandit spawn update frames play steps first camp final frames equal direct twin final step frames")
 expect(res_b54["camps"][1]["frames"] == twin_steps1_b54[1]["frames"], "bandit spawn update frames play steps second camp final frames equal direct twin final step frames")
 expect(not res_b54["camps"][0]["frames"]["members"][0]["play"].is_empty() and String(res_b54["camps"][0]["frames"]["members"][0]["play"]["desired"]) == String(res_b54["camps"][0]["frames"]["members"][0]["node"]["clip"]) and bool(res_b54["camps"][0]["frames"]["members"][0]["play"]["play"]) == (String(res_b54["camps"][0]["steps"][1]["updates"][0]["anim"]) != String(res_b54["camps"][0]["frames"]["members"][0]["play"]["desired"])), "bandit spawn update frames play steps first camp final skinned play equals node clip and plays only when desired differs from final updated anim")
 expect(not res_b54["camps"][1]["frames"]["members"][0]["play"].is_empty() and res_b54["camps"][1]["frames"]["members"][1]["play"].is_empty(), "bandit spawn update frames play steps second camp final skinned member has play and unskinned member has empty play")
 expect(is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), float(spawnB_b54["camps"][0]["assemblies"][0]["record"]["x"])) and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["z"]), float(spawnB_b54["camps"][0]["assemblies"][0]["record"]["z"])), "bandit spawn update frames play steps first camp final record position equals direct twin")
 expect(is_equal_approx(float(spawnA_b54["camps"][1]["assemblies"][1]["record"]["x"]), float(spawnB_b54["camps"][1]["assemblies"][1]["record"]["x"])) and is_equal_approx(float(spawnA_b54["camps"][1]["assemblies"][1]["record"]["hp"]), float(spawnB_b54["camps"][1]["assemblies"][1]["record"]["hp"])), "bandit spawn update frames play steps second camp second member final record scalars equal direct twin")
 expect(game.get_child_count() == child_count_b54, "bandit spawn update frames play steps creates no nodes in main scene")
 var xSent_b54: float = float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"])
 expect(game._bandit_spawn_update_frames_play_steps({}, steps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty(), "bandit spawn update frames play steps empty spawn result gives empty")
 expect(game._bandit_spawn_update_frames_play_steps({"camps": 123}, steps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty(), "bandit spawn update frames play steps non-array camps gives empty")
 expect(game._bandit_spawn_update_frames_play_steps({"camps": []}, [], city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty(), "bandit spawn update frames play steps empty camps gives empty")
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, [steps_b54[0]], city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps steps size mismatch gives empty without updating records")
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, [[], steps_b54[1]], city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps empty first camp steps gives empty without updating records")
 var step1_54: Dictionary = {"dt": 0.1, "is_day": true, "player_pos": player_b54, "player_dead": false, "update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0], "rob_random": 0.0}
 var badSteps_b54: Array = steps_b54.duplicate(true)
 (badSteps_b54[1][1] as Dictionary).erase("play_random_values")
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps second camp second step missing play random gives empty without updating any camp")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[0][0]["update_random_values"] = []
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps first camp step update random size mismatch gives empty without updating records")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[1][1]["play_random_values"] = [0.0, NAN]
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps second camp second step non-finite play random gives empty without updating records")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[0][1]["skinneds"] = [1]
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps non-bool skinned gives empty without updating records")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[1][0]["piv_z_befores"] = [0.0, INF]
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps non-finite piv gives empty without updating records")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[1][1]["dt"] = -0.1
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps negative second step dt gives empty without updating records")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[0][0]["player_pos"] = Vector2(INF, 0.0)
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps non-finite step player gives empty without updating records")
 badSteps_b54 = steps_b54.duplicate(true)
 badSteps_b54[0][0] = 123
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, badSteps_b54, city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps non-dictionary step gives empty without updating records")
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, steps_b54, city_b30, 600.0, [], good_h_b53, [123], 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps non-string available action gives empty without updating records")
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, steps_b54, city_b30, 600.0, [], Callable(), avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps invalid height callable gives empty without updating records")
 expect(game._bandit_spawn_update_frames_play_steps(spawnA_b54, steps_b54, city_b30, -1.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty() and is_equal_approx(float(spawnA_b54["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b54), "bandit spawn update frames play steps negative city zone gives empty without updating records")
 expect(game._bandit_spawn_update_frames_play_steps({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "assemblies": [{"record": {}}]}]}, [[step1_54]], city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty(), "bandit spawn update frames play steps camp missing placement members gives empty")
 expect(game._bandit_spawn_update_frames_play_steps({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 2, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {}}]}]}, [[{"dt": 0.1, "is_day": true, "player_pos": player_b54, "player_dead": false, "update_random_values": [0.0, 0.0], "play_random_values": [0.0, 0.0], "skinneds": [false, false], "piv_z_befores": [0.0, 0.0], "rob_random": 0.0}]], city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty(), "bandit spawn update frames play steps member count mismatch gives empty")
 expect(game._bandit_spawn_update_frames_play_steps({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {"dead": false}}]}]}, [[step1_54]], city_b30, 600.0, [], good_h_b53, avail_b54, 0, bag_b54).is_empty(), "bandit spawn update frames play steps deep invalid member record gives empty")
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit spawn update frames play steps restored default-off with empty registries")
 # Batch 55 (#2 production-wiring prep): pure
 # spawn-to-relocated-update-to-frames/play
 # over direct batch-51 output (first-record
 # camp anchors, direct batch-43 once, then
 # direct batch-47 per camp on refreshed
 # placements). Camp0 pendingMove=true with a
 # far player relocates to the batch-40 site;
 # camp1 gate stays false and uses its spawn
 # placement. Twin below is direct batch-43
 # then direct batch-47 calls on spawnB.
 var child_count_b55: int = game.get_child_count()
 var avail_b55: Array = ["Idle", "Walk", "Run"]
 var global_tree_b55: bool = game.bandit_camp_tree_done
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var spawnA_b55: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 var spawnB_b55: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(spawnA_b55.size() == 1 and spawnA_b55["camps"].size() == 2 and spawnB_b55.size() == 1 and spawnB_b55["camps"].size() == 2, "bandit spawn relocated update frames play precondition twin direct batch51 spawns have two camps each")
 var campA0_b55: Dictionary = spawnA_b55["camps"][0]["assemblies"][0]["record"]["camp"]
 var campA1_b55: Dictionary = spawnA_b55["camps"][1]["assemblies"][0]["record"]["camp"]
 var campB0_b55: Dictionary = spawnB_b55["camps"][0]["assemblies"][0]["record"]["camp"]
 var campB1_b55: Dictionary = spawnB_b55["camps"][1]["assemblies"][0]["record"]["camp"]
 campA0_b55["pendingMove"] = true
 campB0_b55["pendingMove"] = true
 var player_b55 := Vector2(1000.0, 0.0)
 var relocate_b55: Array = [rand_b40.duplicate(), [0.5]]
 var relocateT_b55: Array = [rand_b40.duplicate(), [0.5]]
 var inputs_b55: Array = [{"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [true], "piv_z_befores": [0.0]}, {"update_random_values": [0.0, 0.0], "play_random_values": [0.0, 0.0], "skinneds": [true, false], "piv_z_befores": [0.0, 0.0]}]
 var bagA_b55: Dictionary = {}
 var bagB_b55: Dictionary = {}
 var membersB0_b55: Array = [spawnB_b55["camps"][0]["assemblies"][0]["record"]]
 var membersB1_b55: Array = [spawnB_b55["camps"][1]["assemblies"][0]["record"], spawnB_b55["camps"][1]["assemblies"][1]["record"]]
 var placeB0_b55: Dictionary = {"x": float(spawnB_b55["camps"][0]["x"]), "z": float(spawnB_b55["camps"][0]["z"]), "camp_local": spawnB_b55["camps"][0]["camp_local"], "camp_height": float(spawnB_b55["camps"][0]["camp_height"]), "members": spawnB_b55["camps"][0]["placement_members"]}
 var placeB1_b55: Dictionary = {"x": float(spawnB_b55["camps"][1]["x"]), "z": float(spawnB_b55["camps"][1]["z"]), "camp_local": spawnB_b55["camps"][1]["camp_local"], "camp_height": float(spawnB_b55["camps"][1]["camp_height"]), "members": spawnB_b55["camps"][1]["placement_members"]}
 var twin_all_b55: Dictionary = game._bandit_update_all_frames([campB0_b55, campB1_b55], [placeB0_b55, placeB1_b55], [membersB0_b55, membersB1_b55], relocateT_b55, roads_b40, [], region_b40, coast_b40, false, true, 0.1, 12.0, player_b55, false, city_b30, 600.0, [], good_h_b53, [[0.0], [0.0, 0.0]], [[true], [true, false]], [[0.0], [0.0, 0.0]], 0, bagB_b55, [], 0.0, [])
 var twin_frames_b55: Array = [{}, {}]
 if not twin_all_b55.is_empty() and twin_all_b55.has("camps") and (twin_all_b55["camps"] as Array).size() == 2:
  for ci_b55 in range(2):
   var membersT_b55: Array = membersB0_b55 if ci_b55 == 0 else membersB1_b55
   var playT_b55: Array = [0.0] if ci_b55 == 0 else [0.0, 0.0]
   var skinT_b55: Array = [true] if ci_b55 == 0 else [true, false]
   var pivT_b55: Array = [0.0] if ci_b55 == 0 else [0.0, 0.0]
   var modesT_b55: Array = []
   var animsT_b55: Array = []
   for uT_b55_v in ((twin_all_b55["camps"][ci_b55] as Dictionary)["updates"] as Array):
    var uT_b55: Dictionary = uT_b55_v
    modesT_b55.append(String(uT_b55["mode"]))
    animsT_b55.append(String(uT_b55["anim"]))
   twin_frames_b55[ci_b55] = game._bandit_frame_layouts_play(membersT_b55, (twin_all_b55["camps"][ci_b55] as Dictionary)["refreshed_placement"], player_b55, modesT_b55, animsT_b55, playT_b55, 0.1, skinT_b55, pivT_b55, avail_b55)
 expect(twin_all_b55.size() == 4 and twin_all_b55["tree_done"] == true and int(twin_all_b55["laid_out"]) == 2 and twin_all_b55["is_day"] == true and (twin_all_b55["camps"][0] as Dictionary)["relocated"] == true and (twin_all_b55["camps"][1] as Dictionary)["relocated"] == false and not (twin_frames_b55[0] as Dictionary).is_empty() and not (twin_frames_b55[1] as Dictionary).is_empty(), "bandit spawn relocated update frames play direct twin batch43 then batch47 relocates first camp only")
 var xA0_b55: float = float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"])
 game.enable_bandit_camps = false
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and campA0_b55["pendingMove"] == true and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b55), "bandit spawn relocated update frames play switch off gives empty without relocating or updating")
 game.enable_bandit_camps = true
 var terrain_b55: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and campA0_b55["pendingMove"] == true and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b55), "bandit spawn relocated update frames play unavailable source origin gives empty without relocating or updating")
 game.terrain_data = terrain_b55
 var res_b55: Dictionary = game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55)
 expect(res_b55.size() == 4 and res_b55["tree_done"] == true and int(res_b55["laid_out"]) == 2 and res_b55["is_day"] == true and res_b55["camps"].size() == 2 and res_b55["camps"][0].size() == 10 and res_b55["camps"][0]["relocated"] == true and int(res_b55["camps"][0]["member_count"]) == 1 and is_equal_approx(float(res_b55["camps"][0]["placement"]["x"]), 2000.0) and is_equal_approx(float(res_b55["camps"][0]["placement"]["z"]), 2000.0) and res_b55["camps"][0]["frames"]["members"].size() == 1 and res_b55["camps"][1]["relocated"] == false and int(res_b55["camps"][1]["member_count"]) == 2 and res_b55["camps"][1]["frames"]["members"].size() == 2, "bandit spawn relocated update frames play shape is four keys with treeDone day and relocated first camp at batch40 site")
 expect(res_b55["camps"][0]["placement"] == (twin_all_b55["camps"][0] as Dictionary)["placement"] and res_b55["camps"][0]["updates"] == (twin_all_b55["camps"][0] as Dictionary)["updates"] and res_b55["camps"][0]["refreshed_placement"] == (twin_all_b55["camps"][0] as Dictionary)["refreshed_placement"] and res_b55["camps"][0]["frames"] == twin_frames_b55[0], "bandit spawn relocated update frames play first camp placement updates refreshed and frames equal direct batch43 then batch47 twin")
 expect(res_b55["camps"][1]["placement"] == (twin_all_b55["camps"][1] as Dictionary)["placement"] and res_b55["camps"][1]["updates"] == (twin_all_b55["camps"][1] as Dictionary)["updates"] and res_b55["camps"][1]["refreshed_placement"] == (twin_all_b55["camps"][1] as Dictionary)["refreshed_placement"] and res_b55["camps"][1]["frames"] == twin_frames_b55[1], "bandit spawn relocated update frames play second camp placement updates refreshed and frames equal direct batch43 then batch47 twin")
 expect(res_b55["tree_done"] == twin_all_b55["tree_done"] and int(res_b55["laid_out"]) == int(twin_all_b55["laid_out"]) and res_b55["is_day"] == twin_all_b55["is_day"], "bandit spawn relocated update frames play outer treeDone laidOut and isDay equal direct batch43 twin")
 expect(campA0_b55["pendingMove"] == false and campA0_b55["alert"] == false and campA0_b55["robbed"] == false and is_equal_approx(float(campA0_b55["lostT"]), 0.0), "bandit spawn relocated update frames play relocation clears first camp fields and far alert stays cleared")
 expect(is_equal_approx(float(campA1_b55["x"]), float(spawnB_b55["camps"][1]["x"])) and is_equal_approx(float(campA1_b55["z"]), float(spawnB_b55["camps"][1]["z"])) and campA1_b55["pendingMove"] == false, "bandit spawn relocated update frames play second camp keeps spawn site and pendingMove false")
 expect(is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), float(spawnB_b55["camps"][0]["assemblies"][0]["record"]["x"])) and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["z"]), float(spawnB_b55["camps"][0]["assemblies"][0]["record"]["z"])), "bandit spawn relocated update frames play first camp final record position equals direct twin")
 expect(is_equal_approx(float(spawnA_b55["camps"][1]["assemblies"][1]["record"]["x"]), float(spawnB_b55["camps"][1]["assemblies"][1]["record"]["x"])) and is_equal_approx(float(spawnA_b55["camps"][1]["assemblies"][1]["record"]["hp"]), float(spawnB_b55["camps"][1]["assemblies"][1]["record"]["hp"])), "bandit spawn relocated update frames play second camp second member final record scalars equal direct twin")
 expect(not res_b55["camps"][0]["frames"]["members"][0]["play"].is_empty() and String(res_b55["camps"][0]["frames"]["members"][0]["play"]["desired"]) == String(res_b55["camps"][0]["frames"]["members"][0]["node"]["clip"]) and bool(res_b55["camps"][0]["frames"]["members"][0]["play"]["play"]) == (String(res_b55["camps"][0]["updates"][0]["anim"]) != String(res_b55["camps"][0]["frames"]["members"][0]["play"]["desired"])), "bandit spawn relocated update frames play first camp skinned play equals node clip and plays only when desired differs from updated anim")
 expect(not res_b55["camps"][1]["frames"]["members"][0]["play"].is_empty() and res_b55["camps"][1]["frames"]["members"][1]["play"].is_empty(), "bandit spawn relocated update frames play second camp skinned member has play and unskinned member has empty play")
 expect(game.get_child_count() == child_count_b55, "bandit spawn relocated update frames play creates no nodes in main scene")
 expect(game.bandit_camp_tree_done == global_tree_b55, "bandit spawn relocated update frames play never reads or writes global treeDone flag")
 var xSent_b55: float = float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"])
 expect(game._bandit_spawn_relocated_update_frames_play({}, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty(), "bandit spawn relocated update frames play empty spawn result gives empty")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, [inputs_b55[0]], avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play update inputs size mismatch gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, [[0.5]], roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play relocate inputs size mismatch gives empty without updating")
 var badInputs_b55: Array = inputs_b55.duplicate(true)
 (badInputs_b55[1] as Dictionary).erase("play_random_values")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, badInputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play second camp missing play random gives empty without updating any camp")
 badInputs_b55 = inputs_b55.duplicate(true)
 badInputs_b55[1]["update_random_values"] = [0.0, NAN]
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, badInputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play second camp non-finite update random gives empty without updating")
 badInputs_b55 = inputs_b55.duplicate(true)
 badInputs_b55[1]["skinneds"] = [true, 1]
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, badInputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play non-bool skinned gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, [123], 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play non-string available action gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], Callable(), inputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play invalid height callable gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], Callable(), coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play invalid region callable gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, -1.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play negative city zone gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, -0.1, 12.0, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play negative dt gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play(spawnA_b55, player_b55, false, 0.1, NAN, relocate_b55, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, inputs_b55, avail_b55, 0, bagA_b55).is_empty() and is_equal_approx(float(spawnA_b55["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b55), "bandit spawn relocated update frames play non-finite env time gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "assemblies": [{"record": {}}]}]}, player_b55, false, 0.1, 12.0, [[0.5]], roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, [[{"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [false], "piv_z_befores": [0.0]}]], avail_b55, 0, bagA_b55).is_empty(), "bandit spawn relocated update frames play camp missing placement members gives empty")
 expect(game._bandit_spawn_relocated_update_frames_play({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {"dead": false}}]}]}, player_b55, false, 0.1, 12.0, [[0.5]], roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, [[{"update_random_values": [0.0], "play_random_values": [0.0], "skinneds": [false], "piv_z_befores": [0.0]}]], avail_b55, 0, bagA_b55).is_empty(), "bandit spawn relocated update frames play deep invalid member record gives empty")
 # Batch 56 (#2 production-wiring prep): pure
 # successive spawn-to-relocated-update-to-
 # frames/play steps over direct batch-51
 # output (first-record camp anchors, direct
 # batch-43 once per caller step threading
 # treeDone and refreshed placements, then
 # direct batch-47 per camp). Step 0 camp0
 # pendingMove=true with a far player
 # relocates to the batch-40 site; step 1
 # reuses the refreshed placement with
 # pendingMove already cleared so no camp
 # relocates. Twin is repeated direct
 # batch-43 then batch-47 on spawnB.
 var child_count_b56: int = game.get_child_count()
 var avail_b56: Array = ["Idle", "Walk", "Run"]
 var global_tree_b56: bool = game.bandit_camp_tree_done
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var spawnA_b56: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 var spawnB_b56: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(spawnA_b56.size() == 1 and spawnA_b56["camps"].size() == 2 and spawnB_b56.size() == 1 and spawnB_b56["camps"].size() == 2, "bandit spawn relocated update frames play steps precondition twin direct batch51 spawns have two camps each")
 var campA0_b56: Dictionary = spawnA_b56["camps"][0]["assemblies"][0]["record"]["camp"]
 var campA1_b56: Dictionary = spawnA_b56["camps"][1]["assemblies"][0]["record"]["camp"]
 var campB0_b56: Dictionary = spawnB_b56["camps"][0]["assemblies"][0]["record"]["camp"]
 var campB1_b56: Dictionary = spawnB_b56["camps"][1]["assemblies"][0]["record"]["camp"]
 campA0_b56["pendingMove"] = true
 campB0_b56["pendingMove"] = true
 var player_b56 := Vector2(1000.0, 0.0)
 var stepsA_b56: Array = [{"dt": 0.1, "env_t": 12.0, "player_pos": player_b56, "player_dead": false, "relocate_random_per_camp": [rand_b40.duplicate(), [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}, {"dt": 0.1, "env_t": 12.0, "player_pos": player_b56, "player_dead": false, "relocate_random_per_camp": [[0.5], [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}]
 var stepsB_b56: Array = [{"dt": 0.1, "env_t": 12.0, "player_pos": player_b56, "player_dead": false, "relocate_random_per_camp": [rand_b40.duplicate(), [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}, {"dt": 0.1, "env_t": 12.0, "player_pos": player_b56, "player_dead": false, "relocate_random_per_camp": [[0.5], [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}]
 var bagA_b56: Dictionary = {}
 var bagB_b56: Dictionary = {}
 var membersB0_b56: Array = [spawnB_b56["camps"][0]["assemblies"][0]["record"]]
 var membersB1_b56: Array = [spawnB_b56["camps"][1]["assemblies"][0]["record"], spawnB_b56["camps"][1]["assemblies"][1]["record"]]
 var placeB0_b56: Dictionary = {"x": float(spawnB_b56["camps"][0]["x"]), "z": float(spawnB_b56["camps"][0]["z"]), "camp_local": spawnB_b56["camps"][0]["camp_local"], "camp_height": float(spawnB_b56["camps"][0]["camp_height"]), "members": spawnB_b56["camps"][0]["placement_members"]}
 var placeB1_b56: Dictionary = {"x": float(spawnB_b56["camps"][1]["x"]), "z": float(spawnB_b56["camps"][1]["z"]), "camp_local": spawnB_b56["camps"][1]["camp_local"], "camp_height": float(spawnB_b56["camps"][1]["camp_height"]), "members": spawnB_b56["camps"][1]["placement_members"]}
 var twin_outer_b56: Array = []
 var twin_frames_b56: Array = [[{}, {}], [{}, {}]]
 var twin_cur_place_b56: Array = [placeB0_b56, placeB1_b56]
 var twin_tree_b56: bool = false
 var twin_laid_b56: int = 0
 for si_b56 in range(2):
  var stepT_b56: Dictionary = stepsB_b56[si_b56]
  var allT_b56: Dictionary = game._bandit_update_all_frames([campB0_b56, campB1_b56], twin_cur_place_b56, [membersB0_b56, membersB1_b56], stepT_b56["relocate_random_per_camp"], roads_b40, [], region_b40, coast_b40, twin_tree_b56, true, float(stepT_b56["dt"]), float(stepT_b56["env_t"]), player_b56, false, city_b30, 600.0, [], good_h_b53, stepT_b56["update_random_per_camp"], stepT_b56["skinneds_per_camp"], stepT_b56["piv_z_befores_per_camp"], 0, bagB_b56, [], float(stepT_b56["rob_random"]), [])
  twin_outer_b56.append(allT_b56)
  if not allT_b56.is_empty() and allT_b56.has("camps") and (allT_b56["camps"] as Array).size() == 2:
   twin_tree_b56 = bool(allT_b56["tree_done"])
   twin_laid_b56 += int(allT_b56["laid_out"])
   var next_place_t_b56: Array = []
   for ci_b56 in range(2):
    var membersT_b56: Array = membersB0_b56 if ci_b56 == 0 else membersB1_b56
    var modesT_b56: Array = []
    var animsT_b56: Array = []
    for uT_b56_v in ((allT_b56["camps"][ci_b56] as Dictionary)["updates"] as Array):
     var uT_b56: Dictionary = uT_b56_v
     modesT_b56.append(String(uT_b56["mode"]))
     animsT_b56.append(String(uT_b56["anim"]))
    var framesT_b56: Dictionary = game._bandit_frame_layouts_play(membersT_b56, (allT_b56["camps"][ci_b56] as Dictionary)["refreshed_placement"], player_b56, modesT_b56, animsT_b56, (stepT_b56["play_random_per_camp"] as Array)[ci_b56], float(stepT_b56["dt"]), (stepT_b56["skinneds_per_camp"] as Array)[ci_b56], (stepT_b56["piv_z_befores_per_camp"] as Array)[ci_b56], avail_b56)
    var tf_row_b56: Array = twin_frames_b56[ci_b56]
    tf_row_b56[si_b56] = framesT_b56
    next_place_t_b56.append((allT_b56["camps"][ci_b56] as Dictionary)["refreshed_placement"])
   twin_cur_place_b56 = next_place_t_b56
 expect(twin_outer_b56.size() == 2 and (twin_outer_b56[0] as Dictionary).size() == 4 and (twin_outer_b56[1] as Dictionary).size() == 4 and twin_tree_b56 == true and twin_laid_b56 == 2 and (twin_outer_b56[0]["camps"][0] as Dictionary)["relocated"] == true and (twin_outer_b56[0]["camps"][1] as Dictionary)["relocated"] == false and (twin_outer_b56[1]["camps"][0] as Dictionary)["relocated"] == false and (twin_outer_b56[1]["camps"][1] as Dictionary)["relocated"] == false and not (twin_frames_b56[0][0] as Dictionary).is_empty() and not (twin_frames_b56[0][1] as Dictionary).is_empty() and not (twin_frames_b56[1][0] as Dictionary).is_empty() and not (twin_frames_b56[1][1] as Dictionary).is_empty(), "bandit spawn relocated update frames play steps direct twin repeated batch43 then batch47 relocates only in first step")
 var xA0_b56: float = float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"])
 game.enable_bandit_camps = false
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and campA0_b56["pendingMove"] == true and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b56), "bandit spawn relocated update frames play steps switch off gives empty without relocating or updating")
 game.enable_bandit_camps = true
 var terrain_b56: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and campA0_b56["pendingMove"] == true and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b56), "bandit spawn relocated update frames play steps unavailable source origin gives empty without relocating or updating")
 game.terrain_data = terrain_b56
 var res_b56: Dictionary = game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56)
 expect(res_b56.size() == 4 and res_b56["tree_done"] == true and int(res_b56["laid_out"]) == 2 and res_b56["is_day"] == true and res_b56["camps"].size() == 2 and res_b56["camps"][0].size() == 11 and res_b56["camps"][0]["steps"].size() == 2 and res_b56["camps"][0]["steps"][0].size() == 5 and res_b56["camps"][0]["steps"][0]["relocated"] == true and is_equal_approx(float(res_b56["camps"][0]["steps"][0]["placement"]["x"]), 2000.0) and is_equal_approx(float(res_b56["camps"][0]["steps"][0]["placement"]["z"]), 2000.0) and res_b56["camps"][0]["steps"][1]["relocated"] == false and res_b56["camps"][0]["frames"]["members"].size() == 1 and res_b56["camps"][1]["steps"].size() == 2 and res_b56["camps"][1]["steps"][0]["relocated"] == false and res_b56["camps"][1]["steps"][1]["relocated"] == false and res_b56["camps"][1]["frames"]["members"].size() == 2, "bandit spawn relocated update frames play steps shape is four keys with camp steps treeDone total and first-step relocation only")
 expect(res_b56["camps"][0]["steps"][0]["placement"] == (twin_outer_b56[0]["camps"][0] as Dictionary)["placement"] and res_b56["camps"][0]["steps"][0]["updates"] == (twin_outer_b56[0]["camps"][0] as Dictionary)["updates"] and res_b56["camps"][0]["steps"][0]["refreshed_placement"] == (twin_outer_b56[0]["camps"][0] as Dictionary)["refreshed_placement"] and res_b56["camps"][0]["steps"][0]["frames"] == twin_frames_b56[0][0], "bandit spawn relocated update frames play steps first camp first step equals direct repeated batch43 then batch47 twin")
 expect(res_b56["camps"][0]["steps"][1]["placement"] == (twin_outer_b56[1]["camps"][0] as Dictionary)["placement"] and res_b56["camps"][0]["steps"][1]["updates"] == (twin_outer_b56[1]["camps"][0] as Dictionary)["updates"] and res_b56["camps"][0]["steps"][1]["refreshed_placement"] == (twin_outer_b56[1]["camps"][0] as Dictionary)["refreshed_placement"] and res_b56["camps"][0]["steps"][1]["frames"] == twin_frames_b56[0][1], "bandit spawn relocated update frames play steps first camp second step equals direct repeated batch43 then batch47 twin")
 expect(res_b56["camps"][1]["steps"][0]["placement"] == (twin_outer_b56[0]["camps"][1] as Dictionary)["placement"] and res_b56["camps"][1]["steps"][0]["updates"] == (twin_outer_b56[0]["camps"][1] as Dictionary)["updates"] and res_b56["camps"][1]["steps"][0]["refreshed_placement"] == (twin_outer_b56[0]["camps"][1] as Dictionary)["refreshed_placement"] and res_b56["camps"][1]["steps"][0]["frames"] == twin_frames_b56[1][0] and res_b56["camps"][1]["steps"][1]["placement"] == (twin_outer_b56[1]["camps"][1] as Dictionary)["placement"] and res_b56["camps"][1]["steps"][1]["updates"] == (twin_outer_b56[1]["camps"][1] as Dictionary)["updates"] and res_b56["camps"][1]["steps"][1]["refreshed_placement"] == (twin_outer_b56[1]["camps"][1] as Dictionary)["refreshed_placement"] and res_b56["camps"][1]["steps"][1]["frames"] == twin_frames_b56[1][1], "bandit spawn relocated update frames play steps second camp both steps equal direct repeated twin")
 expect(res_b56["tree_done"] == twin_tree_b56 and int(res_b56["laid_out"]) == twin_laid_b56 and res_b56["is_day"] == (twin_outer_b56[1] as Dictionary)["is_day"], "bandit spawn relocated update frames play steps outer treeDone total laidOut and final isDay equal direct twin")
 expect(res_b56["camps"][0]["placement"] == res_b56["camps"][0]["steps"][1]["placement"] and res_b56["camps"][0]["updates"] == res_b56["camps"][0]["steps"][1]["updates"] and res_b56["camps"][0]["refreshed_placement"] == res_b56["camps"][0]["steps"][1]["refreshed_placement"] and res_b56["camps"][0]["frames"] == res_b56["camps"][0]["steps"][1]["frames"] and res_b56["camps"][0]["relocated"] == false, "bandit spawn relocated update frames play steps camp top-level placement updates refreshed frames and relocated mirror final step")
 expect(res_b56["camps"][0]["steps"][1]["placement"] == res_b56["camps"][0]["steps"][0]["refreshed_placement"] and res_b56["camps"][1]["steps"][1]["placement"] == res_b56["camps"][1]["steps"][0]["refreshed_placement"], "bandit spawn relocated update frames play steps second step placement threads first step refreshed placement")
 expect(campA0_b56["pendingMove"] == false and campA0_b56["alert"] == false and campA0_b56["robbed"] == false and is_equal_approx(float(campA0_b56["lostT"]), 0.0), "bandit spawn relocated update frames play steps relocation in first step clears first camp fields")
 expect(is_equal_approx(float(campA1_b56["x"]), float(spawnB_b56["camps"][1]["x"])) and is_equal_approx(float(campA1_b56["z"]), float(spawnB_b56["camps"][1]["z"])) and campA1_b56["pendingMove"] == false, "bandit spawn relocated update frames play steps second camp keeps spawn site and pendingMove false")
 expect(is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), float(spawnB_b56["camps"][0]["assemblies"][0]["record"]["x"])) and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["z"]), float(spawnB_b56["camps"][0]["assemblies"][0]["record"]["z"])) and is_equal_approx(float(spawnA_b56["camps"][1]["assemblies"][1]["record"]["hp"]), float(spawnB_b56["camps"][1]["assemblies"][1]["record"]["hp"])), "bandit spawn relocated update frames play steps final record scalars equal direct twin")
 expect(not res_b56["camps"][0]["frames"]["members"][0]["play"].is_empty() and String(res_b56["camps"][0]["frames"]["members"][0]["play"]["desired"]) == String(res_b56["camps"][0]["frames"]["members"][0]["node"]["clip"]) and bool(res_b56["camps"][0]["frames"]["members"][0]["play"]["play"]) == (String(res_b56["camps"][0]["updates"][0]["anim"]) != String(res_b56["camps"][0]["frames"]["members"][0]["play"]["desired"])), "bandit spawn relocated update frames play steps final first camp skinned play equals node clip and plays only when desired differs from updated anim")
 expect(not res_b56["camps"][1]["frames"]["members"][0]["play"].is_empty() and res_b56["camps"][1]["frames"]["members"][1]["play"].is_empty(), "bandit spawn relocated update frames play steps final second camp skinned member has play and unskinned member has empty play")
 expect(game.get_child_count() == child_count_b56, "bandit spawn relocated update frames play steps creates no nodes in main scene")
 expect(game.bandit_camp_tree_done == global_tree_b56, "bandit spawn relocated update frames play steps never reads or writes global treeDone flag")
 var xSent_b56: float = float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"])
 expect(game._bandit_spawn_relocated_update_frames_play_steps({}, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps empty spawn result gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, [], roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps empty steps gives empty without updating")
 var badSteps_b56: Array = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary).erase("play_random_per_camp")
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step missing play random gives empty without updating any camp")
 badSteps_b56 = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary)["update_random_per_camp"] = [[0.0], [0.0, NAN]]
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step non-finite update random gives empty without updating")
 badSteps_b56 = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary)["skinneds_per_camp"] = [[true], [true, 1]]
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step non-bool skinned gives empty without updating")
 badSteps_b56 = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary)["relocate_random_per_camp"] = [[0.5]]
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step relocate size mismatch gives empty without updating")
 badSteps_b56 = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary)["dt"] = -0.1
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step negative dt gives empty without updating")
 badSteps_b56 = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary)["env_t"] = NAN
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step non-finite env time gives empty without updating")
 badSteps_b56 = stepsA_b56.duplicate(true)
 (badSteps_b56[1] as Dictionary)["player_dead"] = 1
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, badSteps_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps second step non-bool player dead gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, [123], 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps non-string available action gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], Callable(), avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps invalid height callable gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], Callable(), coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps invalid region callable gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps(spawnA_b56, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, -1.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty() and is_equal_approx(float(spawnA_b56["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b56), "bandit spawn relocated update frames play steps negative city zone gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {"dead": false}}]}]}, stepsA_b56, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b56, 0, bagA_b56).is_empty(), "bandit spawn relocated update frames play steps deep invalid member record gives empty")
 # Batch 57 (#2 production-wiring prep): pure
 # spawn-to-relocated steps with the batch-39
 # ENV day-wrap threaded between steps over
 # direct batch-51 output. prev_t=23.9 day=0:
 # step0 dt0.1 no wrap (no pendingMove, no
 # relocation), step1 dt4.0 wraps (marked 2,
 # day1) so camp0 far from the player
 # relocates this same step to the batch-40
 # site while camp1 relocates to (-2000,-2000)
 # with its own injected randomness; step2
 # dt0.1 no wrap and neither camp relocates.
 # Twin is direct batch-39 then batch-43 with
 # env_t = advanced t, then batch-47, per step.
 var child_count_b57: int = game.get_child_count()
 var avail_b57: Array = ["Idle", "Walk", "Run"]
 var global_tree_b57: bool = game.bandit_camp_tree_done
 game.enable_bandit_camps = true
 game._source_chunk_detail_v84 = detail_b26
 var spawnA_b57: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 var spawnB_b57: Dictionary = game._bandit_spawn_assemblies(specs_b51, city_b30, 600.0)
 expect(spawnA_b57.size() == 1 and spawnA_b57["camps"].size() == 2 and spawnB_b57.size() == 1 and spawnB_b57["camps"].size() == 2, "bandit spawn relocated steps day wrap precondition twin direct batch51 spawns have two camps each")
 var campA0_b57: Dictionary = spawnA_b57["camps"][0]["assemblies"][0]["record"]["camp"]
 var campA1_b57: Dictionary = spawnA_b57["camps"][1]["assemblies"][0]["record"]["camp"]
 var campB0_b57: Dictionary = spawnB_b57["camps"][0]["assemblies"][0]["record"]["camp"]
 var campB1_b57: Dictionary = spawnB_b57["camps"][1]["assemblies"][0]["record"]["camp"]
 var player_b57 := Vector2(1000.0, 0.0)
 var stepsA_b57: Array = [{"dt": 0.1, "player_pos": player_b57, "player_dead": false, "relocate_random_per_camp": [[0.5], [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}, {"dt": 4.0, "player_pos": player_b57, "player_dead": false, "relocate_random_per_camp": [rand_b40.duplicate(), [(-2000.0 / 4500.0 + 1.0) * 0.5, (-2000.0 / 4500.0 + 1.0) * 0.5, 0.0]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}, {"dt": 0.1, "player_pos": player_b57, "player_dead": false, "relocate_random_per_camp": [[0.5], [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}]
 var stepsB_b57: Array = [{"dt": 0.1, "player_pos": player_b57, "player_dead": false, "relocate_random_per_camp": [[0.5], [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}, {"dt": 4.0, "player_pos": player_b57, "player_dead": false, "relocate_random_per_camp": [rand_b40.duplicate(), [(-2000.0 / 4500.0 + 1.0) * 0.5, (-2000.0 / 4500.0 + 1.0) * 0.5, 0.0]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}, {"dt": 0.1, "player_pos": player_b57, "player_dead": false, "relocate_random_per_camp": [[0.5], [0.5]], "update_random_per_camp": [[0.0], [0.0, 0.0]], "play_random_per_camp": [[0.0], [0.0, 0.0]], "skinneds_per_camp": [[true], [true, false]], "piv_z_befores_per_camp": [[0.0], [0.0, 0.0]], "rob_random": 0.0}]
 var bagA_b57: Dictionary = {}
 var bagB_b57: Dictionary = {}
 var membersB0_b57: Array = [spawnB_b57["camps"][0]["assemblies"][0]["record"]]
 var membersB1_b57: Array = [spawnB_b57["camps"][1]["assemblies"][0]["record"], spawnB_b57["camps"][1]["assemblies"][1]["record"]]
 var placeB0_b57: Dictionary = {"x": float(spawnB_b57["camps"][0]["x"]), "z": float(spawnB_b57["camps"][0]["z"]), "camp_local": spawnB_b57["camps"][0]["camp_local"], "camp_height": float(spawnB_b57["camps"][0]["camp_height"]), "members": spawnB_b57["camps"][0]["placement_members"]}
 var placeB1_b57: Dictionary = {"x": float(spawnB_b57["camps"][1]["x"]), "z": float(spawnB_b57["camps"][1]["z"]), "camp_local": spawnB_b57["camps"][1]["camp_local"], "camp_height": float(spawnB_b57["camps"][1]["camp_height"]), "members": spawnB_b57["camps"][1]["placement_members"]}
 var twin_outer_b57: Array = []
 var twin_env_b57: Array = []
 var twin_frames_b57: Array = [[{}, {}, {}], [{}, {}, {}]]
 var twin_cur_place_b57: Array = [placeB0_b57, placeB1_b57]
 var twin_tree_b57: bool = false
 var twin_laid_b57: int = 0
 var twin_t_b57: float = 23.9
 var twin_day_b57: int = 0
 for si_b57 in range(3):
  var stepT_b57: Dictionary = stepsB_b57[si_b57]
  var envT_b57: Dictionary = game._bandit_env_advance_day(twin_t_b57, float(stepT_b57["dt"]), twin_day_b57, [campB0_b57, campB1_b57])
  twin_env_b57.append(envT_b57)
  if not envT_b57.is_empty() and envT_b57.has("t") and envT_b57.has("day"):
   twin_t_b57 = float(envT_b57["t"])
   twin_day_b57 = int(envT_b57["day"])
  var allT_b57: Dictionary = game._bandit_update_all_frames([campB0_b57, campB1_b57], twin_cur_place_b57, [membersB0_b57, membersB1_b57], stepT_b57["relocate_random_per_camp"], roads_b40, [], region_b40, coast_b40, twin_tree_b57, true, float(stepT_b57["dt"]), twin_t_b57, player_b57, false, city_b30, 600.0, [], good_h_b53, stepT_b57["update_random_per_camp"], stepT_b57["skinneds_per_camp"], stepT_b57["piv_z_befores_per_camp"], 0, bagB_b57, [], float(stepT_b57["rob_random"]), [])
  twin_outer_b57.append(allT_b57)
  if not allT_b57.is_empty() and allT_b57.has("camps") and (allT_b57["camps"] as Array).size() == 2:
   twin_tree_b57 = bool(allT_b57["tree_done"])
   twin_laid_b57 += int(allT_b57["laid_out"])
   var next_place_t_b57: Array = []
   for ci_b57 in range(2):
    var membersT_b57: Array = membersB0_b57 if ci_b57 == 0 else membersB1_b57
    var modesT_b57: Array = []
    var animsT_b57: Array = []
    for uT_b57_v in ((allT_b57["camps"][ci_b57] as Dictionary)["updates"] as Array):
     var uT_b57: Dictionary = uT_b57_v
     modesT_b57.append(String(uT_b57["mode"]))
     animsT_b57.append(String(uT_b57["anim"]))
    var framesT_b57: Dictionary = game._bandit_frame_layouts_play(membersT_b57, (allT_b57["camps"][ci_b57] as Dictionary)["refreshed_placement"], player_b57, modesT_b57, animsT_b57, (stepT_b57["play_random_per_camp"] as Array)[ci_b57], float(stepT_b57["dt"]), (stepT_b57["skinneds_per_camp"] as Array)[ci_b57], (stepT_b57["piv_z_befores_per_camp"] as Array)[ci_b57], avail_b57)
    var tf_row_b57: Array = twin_frames_b57[ci_b57]
    tf_row_b57[si_b57] = framesT_b57
    next_place_t_b57.append((allT_b57["camps"][ci_b57] as Dictionary)["refreshed_placement"])
   twin_cur_place_b57 = next_place_t_b57
 expect(twin_outer_b57.size() == 3 and twin_env_b57.size() == 3 and (twin_env_b57[0] as Dictionary)["wrapped"] == false and int((twin_env_b57[0] as Dictionary)["marked"]) == 0 and (twin_env_b57[1] as Dictionary)["wrapped"] == true and int((twin_env_b57[1] as Dictionary)["marked"]) == 2 and int((twin_env_b57[1] as Dictionary)["day"]) == 1 and (twin_env_b57[2] as Dictionary)["wrapped"] == false and twin_tree_b57 == true and twin_laid_b57 == 2 and (twin_outer_b57[0]["camps"][0] as Dictionary)["relocated"] == false and (twin_outer_b57[0]["camps"][1] as Dictionary)["relocated"] == false and (twin_outer_b57[1]["camps"][0] as Dictionary)["relocated"] == true and (twin_outer_b57[1]["camps"][1] as Dictionary)["relocated"] == true and (twin_outer_b57[2]["camps"][0] as Dictionary)["relocated"] == false and (twin_outer_b57[2]["camps"][1] as Dictionary)["relocated"] == false and not (twin_frames_b57[0][0] as Dictionary).is_empty() and not (twin_frames_b57[0][1] as Dictionary).is_empty() and not (twin_frames_b57[0][2] as Dictionary).is_empty() and not (twin_frames_b57[1][1] as Dictionary).is_empty(), "bandit spawn relocated steps day wrap direct twin batch39 then batch43 then batch47 wraps only in second step and relocates first camp that step")
 var xA0_b57: float = float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"])
 campA0_b57["pendingMove"] = true
 game.enable_bandit_camps = false
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and campA0_b57["pendingMove"] == true and campA1_b57["pendingMove"] == false and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b57), "bandit spawn relocated steps day wrap switch off gives empty without marking pendingMove or updating")
 game.enable_bandit_camps = true
 var terrain_b57: Dictionary = game.terrain_data
 game.terrain_data = {}
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and campA1_b57["pendingMove"] == false and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xA0_b57), "bandit spawn relocated steps day wrap unavailable source origin gives empty without marking or updating")
 game.terrain_data = terrain_b57
 campA0_b57["pendingMove"] = false
 var res_b57: Dictionary = game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57)
 expect(res_b57.size() == 6 and res_b57["tree_done"] == true and int(res_b57["laid_out"]) == 2 and res_b57["is_day"] == false and int(res_b57["day"]) == 1 and is_equal_approx(float(res_b57["env_t"]), 0.0120001) and res_b57["camps"].size() == 2 and res_b57["camps"][0].size() == 11 and res_b57["camps"][0]["steps"].size() == 3 and res_b57["camps"][0]["steps"][0].size() == 6 and res_b57["camps"][0]["steps"][0]["relocated"] == false and res_b57["camps"][0]["steps"][1]["relocated"] == true and is_equal_approx(float(res_b57["camps"][0]["steps"][1]["placement"]["x"]), 2000.0) and is_equal_approx(float(res_b57["camps"][0]["steps"][1]["placement"]["z"]), 2000.0) and res_b57["camps"][0]["steps"][2]["relocated"] == false and res_b57["camps"][1]["steps"][0]["relocated"] == false and res_b57["camps"][1]["steps"][1]["relocated"] == true and res_b57["camps"][1]["steps"][2]["relocated"] == false and res_b57["camps"][0]["frames"]["members"].size() == 1 and res_b57["camps"][1]["frames"]["members"].size() == 2, "bandit spawn relocated steps day wrap shape is six keys with computed env chain and wrap-step relocation for both camps")
 expect(res_b57["camps"][0]["steps"][0]["env"] == twin_env_b57[0] and res_b57["camps"][0]["steps"][1]["env"] == twin_env_b57[1] and res_b57["camps"][0]["steps"][2]["env"] == twin_env_b57[2] and res_b57["camps"][1]["steps"][0]["env"] == twin_env_b57[0] and res_b57["camps"][1]["steps"][1]["env"] == twin_env_b57[1] and res_b57["camps"][1]["steps"][2]["env"] == twin_env_b57[2] and (res_b57["camps"][0]["steps"][0]["env"] as Dictionary)["wrapped"] == false and int((res_b57["camps"][0]["steps"][0]["env"] as Dictionary)["marked"]) == 0 and int((res_b57["camps"][0]["steps"][0]["env"] as Dictionary)["day"]) == 0 and (res_b57["camps"][0]["steps"][1]["env"] as Dictionary)["wrapped"] == true and int((res_b57["camps"][0]["steps"][1]["env"] as Dictionary)["marked"]) == 2 and int((res_b57["camps"][0]["steps"][1]["env"] as Dictionary)["day"]) == 1 and is_equal_approx(float((res_b57["camps"][0]["steps"][1]["env"] as Dictionary)["t"]), 0.0093334), "bandit spawn relocated steps day wrap per-step env dicts equal direct batch39 twin for both camps")
 expect(res_b57["camps"][0]["steps"][0]["placement"] == (twin_outer_b57[0]["camps"][0] as Dictionary)["placement"] and res_b57["camps"][0]["steps"][0]["updates"] == (twin_outer_b57[0]["camps"][0] as Dictionary)["updates"] and res_b57["camps"][0]["steps"][0]["refreshed_placement"] == (twin_outer_b57[0]["camps"][0] as Dictionary)["refreshed_placement"] and res_b57["camps"][0]["steps"][0]["frames"] == twin_frames_b57[0][0], "bandit spawn relocated steps day wrap first camp first step equals direct batch39 batch43 batch47 twin")
 expect(res_b57["camps"][0]["steps"][1]["placement"] == (twin_outer_b57[1]["camps"][0] as Dictionary)["placement"] and res_b57["camps"][0]["steps"][1]["updates"] == (twin_outer_b57[1]["camps"][0] as Dictionary)["updates"] and res_b57["camps"][0]["steps"][1]["refreshed_placement"] == (twin_outer_b57[1]["camps"][0] as Dictionary)["refreshed_placement"] and res_b57["camps"][0]["steps"][1]["frames"] == twin_frames_b57[0][1], "bandit spawn relocated steps day wrap first camp wrap step equals direct twin")
 expect(res_b57["camps"][0]["steps"][2]["placement"] == (twin_outer_b57[2]["camps"][0] as Dictionary)["placement"] and res_b57["camps"][0]["steps"][2]["updates"] == (twin_outer_b57[2]["camps"][0] as Dictionary)["updates"] and res_b57["camps"][0]["steps"][2]["refreshed_placement"] == (twin_outer_b57[2]["camps"][0] as Dictionary)["refreshed_placement"] and res_b57["camps"][0]["steps"][2]["frames"] == twin_frames_b57[0][2], "bandit spawn relocated steps day wrap first camp third step equals direct twin")
 expect(res_b57["camps"][1]["steps"][0]["placement"] == (twin_outer_b57[0]["camps"][1] as Dictionary)["placement"] and res_b57["camps"][1]["steps"][0]["updates"] == (twin_outer_b57[0]["camps"][1] as Dictionary)["updates"] and res_b57["camps"][1]["steps"][0]["refreshed_placement"] == (twin_outer_b57[0]["camps"][1] as Dictionary)["refreshed_placement"] and res_b57["camps"][1]["steps"][0]["frames"] == twin_frames_b57[1][0] and res_b57["camps"][1]["steps"][1]["placement"] == (twin_outer_b57[1]["camps"][1] as Dictionary)["placement"] and res_b57["camps"][1]["steps"][1]["updates"] == (twin_outer_b57[1]["camps"][1] as Dictionary)["updates"] and res_b57["camps"][1]["steps"][1]["refreshed_placement"] == (twin_outer_b57[1]["camps"][1] as Dictionary)["refreshed_placement"] and res_b57["camps"][1]["steps"][1]["frames"] == twin_frames_b57[1][1] and res_b57["camps"][1]["steps"][2]["placement"] == (twin_outer_b57[2]["camps"][1] as Dictionary)["placement"] and res_b57["camps"][1]["steps"][2]["updates"] == (twin_outer_b57[2]["camps"][1] as Dictionary)["updates"] and res_b57["camps"][1]["steps"][2]["refreshed_placement"] == (twin_outer_b57[2]["camps"][1] as Dictionary)["refreshed_placement"] and res_b57["camps"][1]["steps"][2]["frames"] == twin_frames_b57[1][2], "bandit spawn relocated steps day wrap second camp all steps equal direct twin")
 expect(res_b57["tree_done"] == twin_tree_b57 and int(res_b57["laid_out"]) == twin_laid_b57 and res_b57["is_day"] == (twin_outer_b57[2] as Dictionary)["is_day"] and is_equal_approx(float(res_b57["env_t"]), float((twin_env_b57[2] as Dictionary)["t"])) and int(res_b57["day"]) == int((twin_env_b57[2] as Dictionary)["day"]), "bandit spawn relocated steps day wrap outer treeDone laidOut isDay env_t and day equal direct twin")
 expect(res_b57["camps"][0]["placement"] == res_b57["camps"][0]["steps"][2]["placement"] and res_b57["camps"][0]["updates"] == res_b57["camps"][0]["steps"][2]["updates"] and res_b57["camps"][0]["refreshed_placement"] == res_b57["camps"][0]["steps"][2]["refreshed_placement"] and res_b57["camps"][0]["frames"] == res_b57["camps"][0]["steps"][2]["frames"] and res_b57["camps"][0]["relocated"] == false, "bandit spawn relocated steps day wrap camp top-level fields mirror final step")
 expect(res_b57["camps"][0]["steps"][2]["placement"] == res_b57["camps"][0]["steps"][1]["refreshed_placement"] and res_b57["camps"][1]["steps"][2]["placement"] == res_b57["camps"][1]["steps"][1]["refreshed_placement"] and res_b57["camps"][0]["steps"][1]["placement"] != res_b57["camps"][0]["steps"][0]["refreshed_placement"] and res_b57["camps"][1]["steps"][1]["placement"] != res_b57["camps"][1]["steps"][0]["refreshed_placement"], "bandit spawn relocated steps day wrap placements thread refreshed placements across steps and wrap-step relocation rebuilds placement instead of threading stale placement")
 expect(campA0_b57["pendingMove"] == false and campA1_b57["pendingMove"] == false, "bandit spawn relocated steps day wrap both camps clear pendingMove after wrap-step relocation")
 expect(is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), float(spawnB_b57["camps"][0]["assemblies"][0]["record"]["x"])) and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["z"]), float(spawnB_b57["camps"][0]["assemblies"][0]["record"]["z"])) and is_equal_approx(float(spawnA_b57["camps"][1]["assemblies"][1]["record"]["hp"]), float(spawnB_b57["camps"][1]["assemblies"][1]["record"]["hp"])), "bandit spawn relocated steps day wrap final record scalars equal direct twin")
 expect(not res_b57["camps"][0]["frames"]["members"][0]["play"].is_empty() and String(res_b57["camps"][0]["frames"]["members"][0]["play"]["desired"]) == String(res_b57["camps"][0]["frames"]["members"][0]["node"]["clip"]) and bool(res_b57["camps"][0]["frames"]["members"][0]["play"]["play"]) == (String(res_b57["camps"][0]["updates"][0]["anim"]) != String(res_b57["camps"][0]["frames"]["members"][0]["play"]["desired"])), "bandit spawn relocated steps day wrap final first camp skinned play equals node clip and plays only when desired differs from updated anim")
 expect(not res_b57["camps"][1]["frames"]["members"][0]["play"].is_empty() and res_b57["camps"][1]["frames"]["members"][1]["play"].is_empty(), "bandit spawn relocated steps day wrap final second camp skinned member has play and unskinned member has empty play")
 expect(game.get_child_count() == child_count_b57, "bandit spawn relocated steps day wrap creates no nodes in main scene")
 expect(game.bandit_camp_tree_done == global_tree_b57, "bandit spawn relocated steps day wrap never reads or writes global treeDone flag")
 var xSent_b57: float = float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"])
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap({}, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap empty spawn result gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, [], 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap empty steps gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 24.0, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap prev_t at day length gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, NAN, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap non-finite prev_t gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, -1, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap negative day gives empty without updating")
 var badSteps_b57: Array = stepsA_b57.duplicate(true)
 (badSteps_b57[2] as Dictionary).erase("dt")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, badSteps_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap third step missing dt gives empty without updating any camp")
 badSteps_b57 = stepsA_b57.duplicate(true)
 (badSteps_b57[2] as Dictionary)["dt"] = -0.1
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, badSteps_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap third step negative dt gives empty without updating")
 badSteps_b57 = stepsA_b57.duplicate(true)
 (badSteps_b57[2] as Dictionary)["update_random_per_camp"] = [[0.0], [0.0, NAN]]
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, badSteps_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap third step non-finite update random gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, [123], 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap non-string available action gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], Callable(), avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap invalid height callable gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, -1.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap negative city zone gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawnA_b57, stepsA_b57, 23.9, 0, roads_b40, [], Callable(), coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty() and is_equal_approx(float(spawnA_b57["camps"][0]["assemblies"][0]["record"]["x"]), xSent_b57), "bandit spawn relocated steps day wrap invalid region callable gives empty without updating")
 expect(game._bandit_spawn_relocated_update_frames_play_steps_day_wrap({"camps": [{"x": 1.0, "z": 2.0, "camp_local": Vector2.ZERO, "camp_height": 1.0, "member_count": 1, "placement_members": [{"local": Vector2.ZERO, "height": 1.0}], "assemblies": [{"record": {"dead": false}}]}]}, stepsA_b57, 23.9, 0, roads_b40, [], region_b40, coast_b40, false, true, city_b30, 600.0, [], good_h_b53, avail_b57, 0, bagA_b57).is_empty(), "bandit spawn relocated steps day wrap deep invalid member record gives empty")
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit spawn relocated steps day wrap restored default-off with empty registries")
 game.enable_bandit_camps = false
 game._source_chunk_detail_v84 = null
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty(), "bandit spawn relocated update frames play restored default-off with empty registries")
 # Batch 60 (#2 GS-audit defect D8): _bandit_update_all honors the
 # enable_bandit_camps kill switch like its guarded siblings - OFF is a
 # no-op (no treeDone relayout, alert update or member update), ON keeps
 # the pre-existing behavior. No production caller/spawn/nodes added.
 var campG_b60: Dictionary = game._make_bandit_camp_record(0.0, 0.0, Vector2(100.0, 0.0))
 var memG_b60: Dictionary = game._make_bandit_member_record(campG_b60, 0, "viking")
 campG_b60["members"].append(memG_b60)
 memG_b60["homeX"] = 999.0
 memG_b60["hideX"] = 999.0
 memG_b60["x"] = 42.0
 memG_b60["z"] = 43.0
 game.bandit_camps.append(campG_b60)
 game.bandit_camp_members.append(memG_b60)
 expect(game.enable_bandit_camps == false and game.bandit_camp_tree_done == false, "bandit update_all guard starts default-off with treeDone false")
 game._bandit_update_all(0.1, 12.0, Vector2(0.0, 0.0), false, true, [], far_city_b14, zone_b14, [], good_h_b14)
 expect(game.bandit_camp_tree_done == false and is_equal_approx(float(memG_b60["homeX"]), 999.0) and is_equal_approx(float(memG_b60["hideX"]), 999.0) and campG_b60["alert"] == false and is_equal_approx(float(campG_b60["lostT"]), 0.0) and is_equal_approx(float(memG_b60["x"]), 42.0) and is_equal_approx(float(memG_b60["z"]), 43.0), "bandit update_all switch off is a no-op mutating nothing")
 game.enable_bandit_camps = true
 game._bandit_update_all(0.1, 12.0, Vector2(0.0, 0.0), false, true, [], far_city_b14, zone_b14, [], good_h_b14)
 expect(game.bandit_camp_tree_done == true and absf(float(memG_b60["homeX"]) - 4.5)  < 0.01 and absf(float(memG_b60["hideX"]) - 93.0) < 0.001 and campG_b60["alert"] == true, "bandit update_all switch on relayouts treeDone and sets alert as before")
 game.bandit_camps.clear()
 game.bandit_camp_members.clear()
 campG_b60["members"].clear()
 game.bandit_camp_tree_done = false
 game.enable_bandit_camps = false
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game.bandit_camp_members.is_empty() and game.bandit_camp_tree_done == false, "bandit update_all guard restored default-off with empty registries")
 # Batch 70 (V58/V61 farm placements): pure farmFor/cityFarm/wildPlan
 # placement plans (part-002:1362-1419) with caller predicates. No nodes are
 # created and no switch changes. Poultry is unreachable inside farmFor by
 # the source okF ring check (73-5.5 < 68), so the permissive farmFor plan
 # has exactly the cattle and sheep groups; deer kinds west of x=0 keep the
 # JS truncated-modulo undefined slots as "" exactly as the source behaves.
 var dry_t_b70 := func(x: float, z: float) -> bool: return true
 var solid_f_b70 := func(x: float, z: float) -> bool: return false
 var road_big_b70 := func(x: float, z: float) -> float: return 999.0
 var coast_big_b70 := func(x: float, z: float) -> float: return 999.0
 var vil_big_b70 := func(x: float, z: float) -> float: return 9999.0
 var region_nat_b70 := func(x: float, z: float) -> Array: return [0.0, 1.0]
 var region_bad_b70 := func(x: float, z: float): return 7
 var camp_no_b70 := func(x: float, z: float) -> bool: return false
 var dry_bad_b70 := func(x: float, z: float): return 7
 var children_before_b70: int = game.get_child_count()
 expect(is_equal_approx(game._fauna_pop_v70(0.2), 0.6) and is_equal_approx(game._fauna_pop_v70(0.8), 1.0), "farm pop factor follows source POP threshold")
 var fill_b70: Dictionary = game._fauna_fill_plan_v70(Vector2(0.0, 0.0), 12.0, ["cow"], 4248, dry_t_b70, solid_f_b70, true)
 var fst_b70: Array = [4248]
 var fang_b70: float = game._rngf_next_v59(fst_b70) * 6.283
 var frr_b70: float = (0.25 + 0.7 * game._rngf_next_v59(fst_b70)) * 12.0
 var fx_b70: float = cos(fang_b70) * frr_b70
 var fz_b70: float = sin(fang_b70) * frr_b70
 var fm0_b70: Dictionary = (fill_b70.get("members", []) as Array)[0] if not fill_b70.is_empty() and not (fill_b70.get("members", []) as Array).is_empty() else {}
 expect(not fm0_b70.is_empty() and is_equal_approx(float(fm0_b70["x"]), fx_b70) and is_equal_approx(float(fm0_b70["z"]), fz_b70) and is_equal_approx(float(fm0_b70["face"]), game._hash_v59(int(fx_b70 * 10.0), int(fz_b70 * 10.0), 7) * 6.283), "farm fill first member and face twin the source rngF/hash")
 var cattle_st_b70: Array = [((80486690 ^ (6 * 7919)) & 0xFFFFFFFF)]
 var cattle_roll_b70: float = game._rngf_next_v59(cattle_st_b70)
 expect(game._farm_kinds_v70("cattle", 80486690, 1.0) == ["cow", "cow", "bull" if cattle_roll_b70 < 0.65 else "cow"], "farm cattle kinds twin the source fresh rngF roll")
 expect(game._farm_kinds_v70("sheep", 80486690, 1.0) == ["sheep", "sheep", "ram", "woolsheep", "sheep", "raven"] and game._farm_kinds_v70("sheep", 80486690, 0.6) == ["sheep", "sheep", "ram", "woolsheep"], "farm sheep kinds follow pop factor")
 expect(game._farm_kinds_v70("poultry", 80486690, 1.0) == ["chicken", "chicken", "chicken", "goose", "goose"] and game._farm_kinds_v70("poultry", 80486690, 0.6) == ["chicken", "chicken", "chicken", "goose"], "farm poultry kinds follow pop factor")
 var village_b70 := {"x": -700.6226827623323, "z": 163.98954949646585, "seed": 80486690, "city": false}
 var farm_b70: Dictionary = game._farm_for_plan_v70(village_b70, dry_t_b70, road_big_b70, solid_f_b70, 1.0)
 var farm_groups_b70: Array = farm_b70.get("groups", [])
 expect(farm_groups_b70.size() == 2 and String(farm_groups_b70[0]["kind"]) == "cattle" and String(farm_groups_b70[1]["kind"]) == "sheep", "farmFor permissive plan has cattle and sheep groups only (poultry ring unreachable in source)")
 expect(String(farm_groups_b70[0]["key"]) == "v80486690cattle" and (farm_groups_b70[0]["members"] as Array).size() == 3 and (farm_groups_b70[1]["members"] as Array).size() == 6, "farmFor group keys and member counts match kinds")
 var farm06_b70: Dictionary = game._farm_for_plan_v70(village_b70, dry_t_b70, road_big_b70, solid_f_b70, 0.6)
 expect((farm06_b70.get("groups", []) as Array).size() == 2 and (farm06_b70["groups"][1]["members"] as Array).size() == 4, "farmFor pop 0.6 drops sheep extras")
 var members_in_rad_b70 := true
 for grp_b70 in farm_groups_b70:
  var centre_b70 := Vector2(float(grp_b70["x"]), float(grp_b70["z"]))
  for mem_b70 in grp_b70["members"]:
   if Vector2(float(mem_b70["x"]), float(mem_b70["z"])).distance_to(centre_b70) >= float(grp_b70["rad"]) + 3.0:
    members_in_rad_b70 = false
 expect(members_in_rad_b70, "farmFor members stay inside group radius plus source 3 m allowance")
 expect(game._farm_for_plan_v70({"x": 0.0, "z": 0.0}, dry_t_b70, road_big_b70, solid_f_b70, 1.0).is_empty(), "farmFor missing seed gives empty")
 expect(game._farm_for_plan_v70(village_b70, Callable(), road_big_b70, solid_f_b70, 1.0).is_empty(), "farmFor invalid dry callable gives empty")
 expect(game._farm_for_plan_v70(village_b70, dry_t_b70, road_big_b70, solid_f_b70, 0.0).is_empty(), "farmFor zero pop factor gives empty")
 expect(game._farm_for_plan_v70(village_b70, dry_bad_b70, road_big_b70, solid_f_b70, 1.0).is_empty(), "farmFor non-bool dry result gives empty")
 var city60_b70: Dictionary = game._city_farm_plan_v70(Vector2.ZERO, Vector2(0.0, 110.0), 60.0, dry_t_b70, road_big_b70, solid_f_b70)
 var city60_picks_b70: Array = city60_b70.get("picks", [])
 expect(city60_picks_b70.size() == 3 and is_equal_approx(float(city60_picks_b70[0]["x"]), 250.0 * cos(1.05)) and is_equal_approx(float(city60_picks_b70[0]["z"]), 250.0 * sin(1.05)), "cityFarm CITY_DR 60 first pick twins rr 250 at angle 1.05")
 expect(game._city_farm_kinds_v70("cattle") == ["cow", "bull", "cow"] and game._city_farm_kinds_v70("sheep") == ["sheep", "woolsheep", "sheep", "ram", "raven"] and game._city_farm_kinds_v70("poultry") == ["chicken", "chicken", "goose", "chicken", "goose"], "cityFarm kind lists match source")
 var city_groups_b70: Array = city60_b70.get("groups", [])
 expect(city_groups_b70.size() == 3 and (city_groups_b70[1]["members"] as Array).size() == 5 and String(city_groups_b70[2]["key"]) == "citypoultry", "cityFarm groups keys and member counts match")
 var city00_b70: Dictionary = game._city_farm_plan_v70(Vector2.ZERO, Vector2(0.0, 110.0), 0.0, dry_t_b70, road_big_b70, solid_f_b70)
 var city00_picks_b70: Array = city00_b70.get("picks", [])
 expect(city00_picks_b70.size() == 3 and is_equal_approx(float(city00_picks_b70[0]["x"]), 190.0 * cos(1.05)) and is_equal_approx(float(city00_picks_b70[0]["z"]), 190.0 * sin(1.05)), "cityFarm CITY_DR 0 first pick twins rr 190")
 expect(game._city_farm_plan_v70(Vector2.ZERO, Vector2.ZERO, -1.0, dry_t_b70, road_big_b70, solid_f_b70).is_empty(), "cityFarm negative CITY_DR gives empty")
 var deer_pos_b70: Dictionary = {}
 var deer_neg_b70: Dictionary = {}
 var wolf_b70: Dictionary = {}
 var bird_b70: Dictionary = {}
 var deer_cell_b70: Array = []
 for ci_b70 in range(-4, 5):
  for cj_b70 in range(-4, 5):
   var wp_b70: Dictionary = game._wild_plan_v70(ci_b70, cj_b70, Vector2.ZERO, Vector2.ZERO, 600.0, 210.0, 5000.0, 5000.0, dry_t_b70, coast_big_b70, road_big_b70, vil_big_b70, region_nat_b70, camp_no_b70)
   for wp_entry_b70 in wp_b70.get("plans", []):
    var wtype_b70: String = String(wp_entry_b70["type"])
    if wtype_b70 == "deer" and float(wp_entry_b70["x"]) > 0.0 and deer_pos_b70.is_empty():
     deer_pos_b70 = wp_entry_b70
     deer_cell_b70 = [ci_b70, cj_b70]
    elif wtype_b70 == "deer" and deer_neg_b70.is_empty():
     deer_neg_b70 = wp_entry_b70
    elif wtype_b70 == "wolf" and wolf_b70.is_empty():
     wolf_b70 = wp_entry_b70
    elif (wtype_b70 == "eagle" or wtype_b70 == "raven") and bird_b70.is_empty():
     bird_b70 = wp_entry_b70
 expect(not deer_pos_b70.is_empty() and not wolf_b70.is_empty() and not bird_b70.is_empty(), "wildPlan permissive scan finds deer wolf and bird plans")
 expect(int(deer_pos_b70.get("n", 0)) >= 3 and int(deer_pos_b70.get("n", 0)) <= 5, "wildPlan deer count within source 3..5")
 var deer_kinds_b70: Array = game._wild_kinds_v70(deer_pos_b70, 1.0)
 var cycle_b70: Array = ["deer", "deer-red", "deer", "deer-olive", "deer-black"]
 var deer_expect_b70: Array = []
 var dbase_b70: int = int(float(deer_pos_b70["x"]) * 7.0)
 for dk_b70 in range(int(deer_pos_b70["n"])):
  var dsum_b70: int = dk_b70 + dbase_b70
  var drem_b70: int = dsum_b70 - int(dsum_b70 / 5) * 5
  deer_expect_b70.append(String(cycle_b70[drem_b70]) if drem_b70 >= 0 else "")
 expect(deer_kinds_b70 == deer_expect_b70, "wild deer kinds twin source cycle with JS truncated modulo")
 expect(game._wild_kinds_v70(wolf_b70, 1.0).is_empty() and wolf_b70.has("v"), "wild wolf plan carries v and deferred kinds")
 var bird_kinds_b70: Array = game._wild_kinds_v70(bird_b70, 1.0)
 var bird_ok_b70: bool = bird_kinds_b70.size() == int(bird_b70["n"])
 for bk_b70 in bird_kinds_b70:
  bird_ok_b70 = bird_ok_b70 and String(bk_b70) == String(bird_b70["type"])
 expect(bird_ok_b70, "wild bird kinds repeat plan type n times")
 if not deer_cell_b70.is_empty():
  expect(game._wild_plan_v70(int(deer_cell_b70[0]), int(deer_cell_b70[1]), Vector2.ZERO, Vector2.ZERO, 600.0, 210.0, 5000.0, 5000.0, dry_t_b70, coast_big_b70, road_big_b70, vil_big_b70, region_bad_b70, camp_no_b70).is_empty(), "wildPlan invalid region result gives empty")
 else:
  expect(false, "wildPlan invalid region result gives empty (no deer cell found)")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false, "farm plans create no nodes and leave switches unchanged")
 # Batch 71 (FAUNA inst descriptors + spawnWild deer/bird fills): pure
 # inst() primitives and spawnWild fill plans (part-002:1284-1334,
 # :1410-1416). No nodes, no spawn, no switch lifted; heights injected.
 var height_b71 := func(x: float, z: float) -> float: return 1.7
 var height_bad_b71 := func(x: float, z: float): return "bad"
 expect(game._fauna_kb_v71("deer-red") == "deer" and game._fauna_kb_v71("hdeer") == "deer" and game._fauna_kb_v71("cow") == "cow" and game._fauna_kb_v71("") == "", "fauna kb maps deer kinds and empty")
 var consts_deer_b71: Dictionary = game._fauna_consts_v71("deer-red")
 expect(String(consts_deer_b71.get("kb", "")) == "deer" and is_equal_approx(float(consts_deer_b71.get("spd", 0.0)), 0.6) and is_equal_approx(float(consts_deer_b71.get("size", 0.0)), 1.2) and String(consts_deer_b71.get("graze", "")) == "Graze", "fauna consts deer-red twins SPD SIZE GRAZE by kb")
 var consts_chick_b71: Dictionary = game._fauna_consts_v71("chicken")
 expect(is_equal_approx(float(consts_chick_b71.get("spd", 0.0)), 0.3) and is_equal_approx(float(consts_chick_b71.get("size", 0.0)), 0.3) and String(consts_chick_b71.get("graze", "")) == "Peck", "fauna consts chicken twins source tables")
 var consts_crow_b71: Dictionary = game._fauna_consts_v71("crow")
 expect(is_equal_approx(float(consts_crow_b71.get("spd", 0.0)), 0.3) and is_equal_approx(float(consts_crow_b71.get("size", 0.0)), 0.4) and String(consts_crow_b71.get("graze", "")) == "Peck", "fauna consts crow twins post-1293 additions")
 var consts_sheep_b71: Dictionary = game._fauna_consts_v71("sheep")
 expect(is_equal_approx(float(consts_sheep_b71.get("cref", 0.0)), 1.17) and is_equal_approx(float(game._fauna_consts_v71("cow").get("cref", -1.0)), 0.0) and game._fauna_consts_v71("").is_empty(), "fauna consts cref 1.17 only raw sheep kinds and empty kind gives empty")
 var consts_unknown_b71: Dictionary = game._fauna_consts_v71("nosuchkind")
 expect(is_equal_approx(float(consts_unknown_b71.get("spd", 0.0)), 0.4) and is_equal_approx(float(consts_unknown_b71.get("size", 0.0)), 0.8) and String(consts_unknown_b71.get("graze", "x")) == "", "fauna consts unknown kinds fall back to inst defaults")
 expect(game._fauna_scene_v71("cow") != null and game._fauna_scene_v71("cow").resource_path == "res://assets/animals36/cow-lite.glb" and game._fauna_scene_v71("bull").resource_path == "res://assets/animals36/bull-lite.glb" and game._fauna_scene_v71("deer-red").resource_path == "res://assets/animals36/stag-red-lite.glb" and game._fauna_scene_v71("eagle").resource_path == "res://assets/animals/eagle.glb", "fauna scene map twins F36 lite paths")
 expect(game._fauna_scene_v71("wolf") == null and game._fauna_scene_v71("wolf-black") == null and game._fauna_scene_v71("nosuchkind") == null and game._fauna_scene_v71("") == null, "fauna scene wolf and unknown kinds stay null for deferred pen kinds")
 var member_b71: Dictionary = game._fauna_member_v71("deer-red", 10.0, 20.0, 4.0, 5.0, height_b71)
 expect(not member_b71.is_empty() and String(member_b71.get("k", "")) == "deer-red" and String(member_b71.get("kb", "")) == "deer" and is_equal_approx(float(member_b71.get("sz", 0.0)), 1.2) and is_equal_approx(float(member_b71.get("ref", 0.0)), 0.6) and String(member_b71.get("graze", "")) == "Graze" and is_equal_approx(float(member_b71.get("y", 0.0)), 1.7) and is_equal_approx(float(member_b71.get("hx", 0.0)), 6.0) and is_equal_approx(float(member_b71.get("hz", 0.0)), 15.0) and String(member_b71.get("state", "")) == "idle" and is_equal_approx(float(member_b71.get("face", 0.0)), game._hash_v59(100, 200, 7) * 6.283), "fauna member deer-red twins inst record fields face and home offsets")
 expect(game._fauna_member_v71("wolf", 10.0, 20.0, 4.0, 5.0, height_b71).is_empty() and game._fauna_member_v71("deer", 10.0, 20.0, 4.0, 5.0, height_bad_b71).is_empty() and game._fauna_member_v71("deer", 10.0, 20.0, 4.0, 5.0, Callable()).is_empty(), "fauna member wolf deferred and bad height shapes give empty")
 var farm_members_b71: Dictionary = game._farm_group_members_v71(farm_b70, height_b71)
 var farm_member_groups_b71: Array = farm_members_b71.get("groups", [])
 expect(farm_member_groups_b71.size() == 2 and (farm_member_groups_b71[0]["members"] as Array).size() == 3 and (farm_member_groups_b71[1]["members"] as Array).size() == 6, "farm groups compose inst descriptors cattle 3 sheep 6")
 var farm_first_b71: Dictionary = (farm_member_groups_b71[0]["members"] as Array)[0] if farm_member_groups_b71.size() == 2 else {}
 expect(not farm_first_b71.is_empty() and is_equal_approx(float(farm_first_b71.get("y", 0.0)), 1.7) and is_equal_approx(float(farm_first_b71.get("hx", 0.0)), float((farm_groups_b70[0]["members"] as Array)[0]["x"]) - float(farm_member_groups_b71[0]["x"])) and is_equal_approx(float(farm_first_b71.get("hz", 0.0)), float((farm_groups_b70[0]["members"] as Array)[0]["z"]) - float(farm_member_groups_b71[0]["z"])), "farm first inst descriptor y and home offsets twin fill member and group centre")
 var city_members_b71: Dictionary = game._farm_group_members_v71(city60_b70, height_b71)
 expect((city_members_b71.get("groups", []) as Array).size() == 3, "city farm groups compose inst descriptors")
 expect(game._farm_group_members_v71({}, height_b71).is_empty() and game._farm_group_members_v71(farm_b70, height_bad_b71).is_empty() and game._farm_group_members_v71(farm_b70, Callable()).is_empty(), "farm compose invalid plan or height gives empty all-or-nothing")
 var vil_small_b71 := func(x: float, z: float) -> float: return 10.0
 expect(game._wild_ok_v71(500.0, 500.0, Vector2.ZERO, 210.0, dry_t_b70, vil_big_b70, coast_big_b70) == 1 and game._wild_ok_v71(500.0, 500.0, Vector2.ZERO, 210.0, dry_t_b70, vil_small_b71, coast_big_b70) == 0 and game._wild_ok_v71(500.0, 500.0, Vector2.ZERO, 210.0, dry_bad_b70, vil_big_b70, coast_big_b70) == -1, "wildOk tri-state permissive rejected and invalid dry")
 var wild_far_b71 := Vector2(10000.0, 10000.0)
 var deer_fill_b71: Dictionary = game._wild_fill_plan_v71(deer_pos_b70, 1.0, wild_far_b71, 210.0, dry_t_b70, vil_big_b70, coast_big_b70)
 expect(not deer_fill_b71.is_empty() and is_equal_approx(float(deer_fill_b71.get("rad", 0.0)), 14.0) and bool(deer_fill_b71.get("flee", false)) == true and int(deer_fill_b71.get("seed", -1)) == int(game._hash_v59(int(float(deer_pos_b70["x"])), int(float(deer_pos_b70["z"])), 5) * 1000000000.0) and (deer_fill_b71.get("members", []) as Array).size() == (deer_fill_b71.get("kinds", []) as Array).size(), "wild deer fill rad flee seed and member count twin spawnWild")
 if not deer_fill_b71.is_empty() and not (deer_fill_b71.get("members", []) as Array).is_empty():
  var deer_fill_st_b71: Array = [int(deer_fill_b71.get("seed", 0))]
  var d_ang_b71: float = game._rngf_next_v59(deer_fill_st_b71) * 6.283
  var d_rr_b71: float = (0.25 + 0.7 * game._rngf_next_v59(deer_fill_st_b71)) * 14.0
  var d_fm_b71: Dictionary = (deer_fill_b71["members"] as Array)[0]
  expect(is_equal_approx(float(d_fm_b71.get("x", 0.0)), float(deer_pos_b70["x"]) + cos(d_ang_b71) * d_rr_b71) and is_equal_approx(float(d_fm_b71.get("z", 0.0)), float(deer_pos_b70["z"]) + sin(d_ang_b71) * d_rr_b71), "wild deer fill first member twins fill rngF seed stream")
 else:
  expect(false, "wild deer fill first member twins fill rngF seed stream (no members)")
 var bird_fill_b71: Dictionary = game._wild_fill_plan_v71(bird_b70, 1.0, wild_far_b71, 210.0, dry_t_b70, vil_big_b70, coast_big_b70)
 expect(not bird_fill_b71.is_empty() and is_equal_approx(float(bird_fill_b71.get("rad", 0.0)), 6.0) and bool(bird_fill_b71.get("flee", true)) == false and (bird_fill_b71.get("kinds", []) as Array).size() == int(bird_b70["n"]) and (bird_fill_b71.get("members", []) as Array).size() == int(bird_b70["n"]), "wild bird fill rad kinds and member count twin spawnWild")
 expect(game._wild_fill_plan_v71(wolf_b70, 1.0, wild_far_b71, 210.0, dry_t_b70, vil_big_b70, coast_big_b70).is_empty() and game._wild_fill_plan_v71(deer_pos_b70, 0.0, wild_far_b71, 210.0, dry_t_b70, vil_big_b70, coast_big_b70).is_empty() and game._wild_fill_plan_v71(deer_pos_b70, 1.0, wild_far_b71, 210.0, dry_bad_b70, vil_big_b70, coast_big_b70).is_empty(), "wild fill wolf deferred zero pop and invalid dry give empty")
 if not deer_neg_b70.is_empty() and float(deer_neg_b70["x"]) < 0.0:
  var west_raw_b71: Array = game._wild_kinds_v70(deer_neg_b70, 1.0)
  var west_filtered_b71: int = 0
  for wk_b71 in west_raw_b71:
   if String(wk_b71) != "":
    west_filtered_b71 += 1
  var west_fill_b71: Dictionary = game._wild_fill_plan_v71(deer_neg_b70, 1.0, wild_far_b71, 210.0, dry_t_b70, vil_big_b70, coast_big_b70)
  expect(west_filtered_b71 < west_raw_b71.size() and west_filtered_b71 > 0 and not west_fill_b71.is_empty() and (west_fill_b71.get("members", []) as Array).size() == west_filtered_b71 and (west_fill_b71.get("kinds", []) as Array).size() == west_filtered_b71, "wild west deer fill drops JS undefined empty kinds exactly")
 else:
  expect(false, "wild west deer fill drops JS undefined empty kinds exactly (no west deer found)")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false, "fauna inst descriptors and wild fills create no nodes and leave switches unchanged")
 # Batch 72 (FAUNA manage decisions): pure manage() want/spawn/remove
 # key decisions (part-002:1429-1441) over caller live keys and caller
 # wild plans. The H0 hunt branch and the over 720 m wolf cull stay
 # deferred with HUNT36 / the wolf pen. No groups spawned or killed.
 var wild_mix_b72 := func(i: int, j: int) -> Array: return [{"type": "deer", "x": 100.0, "z": 0.0, "n": 3}] if i == 0 and j == 0 else ([{"type": "wolf", "x": 200.0, "z": 0.0, "n": 2, "v": 0.1}] if i == 1 and j == 0 else [])
 var wild_every_b72 := func(i: int, j: int) -> Array: return [{"type": "deer", "x": 10.0, "z": 0.0, "n": 3}]
 var wild_far_b72 := func(i: int, j: int) -> Array: return [{"type": "deer", "x": 600.0, "z": 0.0, "n": 3}] if i == 0 and j == 0 else []
 var wild_bad_b72 := func(i: int, j: int): return 7
 var wild_badplan_b72 := func(i: int, j: int) -> Array: return [{"type": "deer", "x": 0.0}] if i == 0 and j == 0 else []
 var wild_atpos_b72 := func(i: int, j: int) -> Array: return [{"type": "deer", "x": -490.0, "z": 0.0, "n": 3}]
 var villages_b72: Array = [{"x": 100.0, "z": 0.0, "seed": 11, "city": false}, {"x": 500.0, "z": 0.0, "seed": 22, "city": false}, {"x": 500.0, "z": 0.0, "seed": 33, "city": false}, {"x": 800.0, "z": 0.0, "seed": 44, "city": false}, {"x": 50.0, "z": 0.0, "seed": 55, "city": true}]
 var live_b72: Array = ["V22", "V44", "C", "K", "P", "W0,0:0", "W9,9:0"]
 var manage_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), live_b72, true, false, true, true, wild_mix_b72)
 var want_b72: Array = manage_b72.get("want", [])
 expect(not manage_b72.is_empty() and want_b72.has("V11") and want_b72.has("V22") and not want_b72.has("V33") and not want_b72.has("V44") and not want_b72.has("V55"), "manage villages want near and live-mid, skip far not-live and city-flagged")
 expect(want_b72.has("C") and want_b72.has("K") and want_b72.has("P") and want_b72.has("W0,0:0") and want_b72.has("W1,0:0"), "manage city crows peacocks and wild wants follow source distances and keys")
 expect(manage_b72.get("spawn_farms", []) == ["V11"] and manage_b72.get("spawn_city", true) == false and manage_b72.get("spawn_crows", true) == false and manage_b72.get("spawn_peacocks", true) == false and manage_b72.get("spawn_wild", []) == [] and manage_b72.get("remove", []) == ["V44", "W9,9:0"], "manage live keys spawn nothing, wolf wild wanted but not spawned without wolf_ok, far live removed in order")
 var fresh_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), [], true, true, true, true, wild_mix_b72)
 expect(fresh_b72.get("spawn_farms", []) == ["V11"] and fresh_b72.get("spawn_city", false) == true and fresh_b72.get("spawn_crows", false) == true and fresh_b72.get("spawn_peacocks", false) == true and fresh_b72.get("spawn_wild", []) == ["W0,0:0", "W1,0:0"] and (fresh_b72.get("remove", []) as Array).is_empty(), "manage fresh keys spawn farms city crows peacocks and both wild incl wolf with wolf_ok")
 var nulls_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), [], true, false, false, false, wild_mix_b72)
 var nulls_want_b72: Array = nulls_b72.get("want", [])
 expect(nulls_want_b72.has("C") and not nulls_want_b72.has("K") and not nulls_want_b72.has("P") and nulls_b72.get("spawn_crows", true) == false and nulls_b72.get("spawn_peacocks", true) == false and nulls_b72.get("spawn_wild", []) == ["W0,0:0"], "manage crows_ok and peacocks_ok false mirror source null returns deleting K and P")
 var deadcity_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), ["K", "P"], false, false, true, true, wild_mix_b72)
 var deadcity_want_b72: Array = deadcity_b72.get("want", [])
 expect(deadcity_want_b72.has("C") and not deadcity_want_b72.has("K") and not deadcity_want_b72.has("P") and deadcity_b72.get("remove", []) == ["K", "P"], "manage city not live still wants C but removes live K and P")
 var cells_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), [], Vector2(0.0, 10000.0), [], true, false, true, true, wild_every_b72)
 var cells_want_b72: Array = cells_b72.get("want", [])
 var cells_first_b72: Dictionary = {"k": String(cells_want_b72[0])} if cells_want_b72.size() == 25 else {}
 expect(cells_want_b72.size() == 25 and (cells_b72.get("spawn_wild", []) as Array).size() == 25 and String(cells_first_b72.get("k", "")) == "W-2,-2:0", "manage wild scans the 5x5 cells around the player cell in source order")
 var hyst_live_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), [], Vector2(0.0, 10000.0), ["W0,0:0"], true, false, true, true, wild_far_b72)
 var hyst_fresh_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), [], Vector2(0.0, 10000.0), [], true, false, true, true, wild_far_b72)
 expect((hyst_live_b72.get("want", []) as Array).has("W0,0:0") and (hyst_live_b72.get("spawn_wild", ["x"]) as Array).is_empty() and not (hyst_fresh_b72.get("want", []) as Array).has("W0,0:0"), "manage wild live hysteresis keeps 600 m plan wanted without spawn while fresh far plan is skipped")
 expect(game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), [], true, false, true, true, wild_bad_b72).is_empty() and game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), [], true, false, true, true, wild_badplan_b72).is_empty(), "manage non-array wild result and malformed wild plan give empty")
 expect(game._fauna_manage_plan_v72(Vector2(0.0, 0.0), [{"x": 0.0, "z": 0.0}], Vector2(0.0, 300.0), [], true, false, true, true, wild_mix_b72).is_empty() and game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), ["V11", "V11"], true, false, true, true, wild_mix_b72).is_empty() and game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), [], true, false, true, true, Callable()).is_empty(), "manage bad village shape duplicate live keys and invalid wild callable give empty")
 var negcell_b72: Dictionary = game._fauna_manage_plan_v72(Vector2(-500.0, 0.0), [], Vector2(0.0, 10000.0), [], true, false, true, true, wild_atpos_b72)
 var neg_want_b72: Array = negcell_b72.get("want", [])
 var neg_first_b72: Dictionary = {"k": String(neg_want_b72[0])} if neg_want_b72.size() == 25 else {}
 var neg_last_b72: Dictionary = {"k": String(neg_want_b72[neg_want_b72.size() - 1])} if neg_want_b72.size() == 25 else {}
 expect(neg_want_b72.size() == 25 and String(neg_first_b72.get("k", "")) == "W-4,-2:0" and String(neg_last_b72.get("k", "")) == "W0,2:0", "manage negative player cell uses floor twin ci minus 2..ci plus 2")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false, "manage decisions create no nodes and leave switches unchanged")
 # Batch 73 (FAUNA think/step decisions): pure think()/step() state and
 # movement decisions (part-002:1488-1516) over batch-71 member descriptors
 # with caller-injected random draws and predicates. No node moved, no clip
 # played, no switch lifted; perch/hunt/tick rendering stay deferred.
 var rand_state_b73: Dictionary = {"vals": [0.5], "i": 0}
 var rand_b73 := func() -> float:
  var vals_b73: Array = rand_state_b73["vals"]
  var at_b73: int = mini(int(rand_state_b73["i"]), vals_b73.size() - 1)
  rand_state_b73["i"] = int(rand_state_b73["i"]) + 1
  return float(vals_b73[at_b73])
 var ok_t_b73 := func(x: float, z: float) -> bool: return true
 var ok_f_b73 := func(x: float, z: float) -> bool: return false
 var vil_far_b73 := func(x: float, z: float) -> float: return 100.0
 var vil_near_b73 := func(x: float, z: float) -> float: return 10.0
 expect(is_equal_approx(game._fauna_run_spd_v73("deer"), 3.6) and is_equal_approx(game._fauna_run_spd_v73("wolf"), 3.2) and is_equal_approx(game._fauna_run_spd_v73("cow"), 3.6), "fauna run speed twins deer wolf and fallback")
 var step_member_b73: Dictionary = game._fauna_member_v71("cow", 0.0, 0.0, 0.0, 0.0, height_b71)
 step_member_b73["t"] = 1.0
 step_member_b73["face"] = 0.0
 var plain_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 10.0, "members": [step_member_b73]}
 var step_ok_b73: Dictionary = game._fauna_step_plan_v73(step_member_b73, plain_group_b73, 0.5, 0.0, 2.0, "Walk", 1.0, false, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73)
 var step_ok_member_b73: Dictionary = step_ok_b73.get("member", {})
 expect(not step_ok_b73.is_empty() and is_equal_approx(float(step_ok_member_b73.get("z", -9.0)), 1.0) and is_equal_approx(float(step_ok_member_b73.get("x", -9.0)), 0.0) and step_ok_b73.get("moved", false) == true and is_equal_approx(float(step_ok_b73.get("ts", -9.0)), 2.0) and is_equal_approx(float(step_ok_b73.get("fade", -9.0)), 0.35), "fauna step straight twin moves one metre with ts and walk fade")
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var step_block_b73: Dictionary = game._fauna_step_plan_v73(step_member_b73, plain_group_b73, 0.1, 0.0, 2.0, "Walk", 1.0, false, ok_f_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73)
 var step_block_member_b73: Dictionary = step_block_b73.get("member", {})
 expect(step_block_b73.get("moved", true) == false and String(step_block_member_b73.get("state", "")) == "idle" and is_equal_approx(float(step_block_member_b73.get("t", -9.0)), 2.0) and is_equal_approx(float(step_block_member_b73.get("z", -9.0)), 0.0), "fauna step blocked walk resets idle with random t")
 var flee_member_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 flee_member_b73["t"] = 1.0
 flee_member_b73["face"] = 0.0
 flee_member_b73["fleeT"] = 2.0
 var run_block_b73: Dictionary = game._fauna_step_plan_v73(flee_member_b73, plain_group_b73, 0.1, 0.0, 4.6, "Run", 3.6, true, ok_f_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_near_b73, rand_b73)
 var run_block_member_b73: Dictionary = run_block_b73.get("member", {})
 expect(run_block_b73.get("moved", true) == false and is_equal_approx(float(run_block_member_b73.get("fleeT", -9.0)), 0.3) and is_equal_approx(float(run_block_b73.get("fade", -9.0)), 0.2), "fauna step blocked run keeps flee fallback clamped")
 var run_fallback_b73: Dictionary = game._fauna_step_plan_v73(flee_member_b73, plain_group_b73, 0.1, 0.0, 4.6, "Run", 3.6, true, ok_f_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73)
 expect(run_fallback_b73.get("moved", false) == true, "fauna step run fallback moves when dry and far from city and villages")
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var run_vil_block_b73: Dictionary = game._fauna_step_plan_v73(flee_member_b73, plain_group_b73, 0.1, 0.0, 4.6, "Run", 3.6, true, ok_f_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_near_b73, rand_b73)
 expect(run_vil_block_b73.get("moved", true) == false and game._fauna_step_plan_v73(flee_member_b73, plain_group_b73, 0.1, 0.0, 2.0, "Walk", 0.0, false, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73).is_empty(), "fauna step run fallback blocked near villages and zero ref gives empty")
 var shy_member_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 shy_member_b73["t"] = 1.0
 shy_member_b73["face"] = PI / 2.0
 var shy_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 10.0, "flee": false, "members": [shy_member_b73]}
 var shy_b73: Dictionary = game._fauna_think_plan_v73(shy_group_b73, 0, Vector2(-2.0, 0.0), 0.0, [], 0.5, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var shy_members_b73: Array = shy_b73.get("group", {}).get("members", [])
 var shy_out_b73: Dictionary = shy_members_b73[0] if shy_members_b73.size() > 0 else {}
 expect(shy_b73.get("clip", "") == "Walk" and shy_b73.get("via_step", false) == true and String(shy_out_b73.get("state", "")) == "shy" and is_equal_approx(float(shy_out_b73.get("tx", -9.0)), 5.0) and is_equal_approx(float(shy_out_b73.get("x", -9.0)), 0.72), "fauna think shy twin targets away and steps walk at ref times 2.4")
 var arrive_member_b73: Dictionary = game._fauna_member_v71("cow", 0.0, 0.0, 0.0, 0.0, height_b71)
 arrive_member_b73["t"] = 0.5
 arrive_member_b73["state"] = "walk"
 arrive_member_b73["tx"] = 0.0
 arrive_member_b73["tz"] = 0.0
 var arrive_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 10.0, "flee": false, "members": [arrive_member_b73]}
 rand_state_b73["vals"] = [0.5, 0.99]
 rand_state_b73["i"] = 0
 var arrive_b73: Dictionary = game._fauna_think_plan_v73(arrive_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var arrive_members_b73: Array = arrive_b73.get("group", {}).get("members", [])
 var arrive_out_b73: Dictionary = arrive_members_b73[0] if arrive_members_b73.size() > 0 else {}
 expect(arrive_b73.get("clip", "") == "Idle" and arrive_b73.get("via_step", true) == false and String(arrive_out_b73.get("state", "")) == "idle" and is_equal_approx(float(arrive_out_b73.get("t", -9.0)), 2.5), "fauna think walk arrival resets idle t 1 plus rand times 3")
 var graze_member_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 graze_member_b73["t"] = 0.1
 var graze_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 10.0, "flee": false, "members": [graze_member_b73]}
 rand_state_b73["vals"] = [0.1, 0.5]
 rand_state_b73["i"] = 0
 var graze_b73: Dictionary = game._fauna_think_plan_v73(graze_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.2, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var graze_members_b73: Array = graze_b73.get("group", {}).get("members", [])
 var graze_out_b73: Dictionary = graze_members_b73[0] if graze_members_b73.size() > 0 else {}
 expect(graze_b73.get("clip", "") == "Graze" and is_equal_approx(float(graze_b73.get("fade", -9.0)), 0.7) and String(graze_out_b73.get("state", "")) == "graze" and is_equal_approx(float(graze_out_b73.get("t", -9.0)), 8.5), "fauna think graze decision q under half sets t 5 plus rand times 7")
 var idle_member_b73: Dictionary = game._fauna_member_v71("cow", 0.0, 0.0, 0.0, 0.0, height_b71)
 idle_member_b73["t"] = 0.1
 var idle_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 10.0, "flee": false, "members": [idle_member_b73]}
 rand_state_b73["vals"] = [0.6, 0.5, 0.99]
 rand_state_b73["i"] = 0
 var idle_b73: Dictionary = game._fauna_think_plan_v73(idle_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var idle_members_b73: Array = idle_b73.get("group", {}).get("members", [])
 var idle_out_b73: Dictionary = idle_members_b73[0] if idle_members_b73.size() > 0 else {}
 expect(idle_b73.get("clip", "") == "Idle" and String(idle_out_b73.get("state", "")) == "idle" and is_equal_approx(float(idle_out_b73.get("t", -9.0)), 5.0) and int(rand_state_b73["i"]) == 3, "fauna think idle decision consumes q t and extra roll draws")
 var pick_member_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 pick_member_b73["t"] = 0.05
 var pick_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 10.0, "flee": false, "members": [pick_member_b73]}
 rand_state_b73["vals"] = [0.9, 0.0, 0.25, 0.5]
 rand_state_b73["i"] = 0
 var pick_b73: Dictionary = game._fauna_think_plan_v73(pick_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var pick_members_b73: Array = pick_b73.get("group", {}).get("members", [])
 var pick_out_b73: Dictionary = pick_members_b73[0] if pick_members_b73.size() > 0 else {}
 expect(String(pick_out_b73.get("state", "")) == "walk" and is_equal_approx(float(pick_out_b73.get("tx", -9.0)), 5.0) and is_equal_approx(float(pick_out_b73.get("tz", -9.0)), 0.0) and is_equal_approx(float(pick_out_b73.get("spd", -9.0)), 0.72) and is_equal_approx(float(pick_out_b73.get("t", -9.0)), 0.0), "fauna think walk pick twin angle zero rr sqrt quarter rad ten spd ref times 1.2")
 var flee_a_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 flee_a_b73["t"] = 1.0
 flee_a_b73["face"] = PI / 2.0 - 0.25
 var flee_b_b73: Dictionary = game._fauna_member_v71("deer", 1.0, 0.0, 1.0, 0.0, height_b71)
 flee_b_b73["t"] = 1.0
 var flee_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 14.0, "flee": true, "members": [flee_a_b73, flee_b_b73]}
 rand_state_b73["vals"] = [0.0, 0.5]
 rand_state_b73["i"] = 0
 var flee_b73: Dictionary = game._fauna_think_plan_v73(flee_group_b73, 0, Vector2(-5.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var flee_members_b73: Array = flee_b73.get("group", {}).get("members", [])
 var flee_out_b73: Dictionary = flee_members_b73[0] if flee_members_b73.size() > 0 else {}
 var flee_other_b73: Dictionary = flee_members_b73[1] if flee_members_b73.size() > 1 else {}
 expect(flee_b73.get("clip", "") == "Run" and flee_b73.get("moved", false) == true and is_equal_approx(float(flee_out_b73.get("fleeT", -9.0)), 3.9) and is_equal_approx(float(flee_other_b73.get("fleeT", -9.0)), 4.5) and is_equal_approx(float(flee_other_b73.get("thx", -9.0)), -5.0), "fauna think flee group stamps every member then steps run")
 var wolf_member_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 wolf_member_b73["t"] = 1.0
 wolf_member_b73["face"] = PI / 2.0 - 0.25
 var wolf_group_b73: Dictionary = {"x": 0.0, "z": 0.0, "rad": 14.0, "flee": true, "members": [wolf_member_b73]}
 rand_state_b73["vals"] = [0.25]
 rand_state_b73["i"] = 0
 var wolf_b73: Dictionary = game._fauna_think_plan_v73(wolf_group_b73, 0, Vector2(100.0, 0.0), 0.0, [{"x": -5.0, "z": 0.0, "dead": false}, {"x": 0.0, "z": 0.0, "dead": true}], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var wolf_members_b73: Array = wolf_b73.get("group", {}).get("members", [])
 var wolf_out_b73: Dictionary = wolf_members_b73[0] if wolf_members_b73.size() > 0 else {}
 expect(wolf_b73.get("clip", "") == "Run" and is_equal_approx(float(wolf_out_b73.get("thx", -9.0)), -5.0) and is_equal_approx(float(wolf_out_b73.get("tz", -9.0)), 0.0), "fauna think flee wolf threat picks first live wolf inside box")
 var exp_member_b73: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b71)
 exp_member_b73["t"] = 9.0
 exp_member_b73["fleeT"] = 0.05
 exp_member_b73["thx"] = -5.0
 exp_member_b73["thz"] = 0.0
 exp_member_b73["face"] = PI / 2.0 - 0.25
 var exp_group_b73: Dictionary = {"x": 10.0, "z": 0.0, "rad": 14.0, "flee": true, "members": [exp_member_b73]}
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var exp_b73: Dictionary = game._fauna_think_plan_v73(exp_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {})
 var exp_group_out_b73: Dictionary = exp_b73.get("group", {})
 var exp_members_b73: Array = exp_group_out_b73.get("members", [])
 var exp_out_b73: Dictionary = exp_members_b73[0] if exp_members_b73.size() > 0 else {}
 expect(exp_b73.get("clip", "") == "Run" and String(exp_out_b73.get("state", "")) == "idle" and is_equal_approx(float(exp_out_b73.get("t", -9.0)), 3.0) and is_equal_approx(float(exp_group_out_b73.get("x", -9.0)), 5.0), "fauna think flee expiry resets idle t and drifts group halfway")
 var bad_t_b73: Dictionary = graze_member_b73.duplicate(true)
 bad_t_b73.erase("t")
 var bad_rand_b73 := func() -> float: return 2.0
 var before_bad_b73: float = float(graze_member_b73["t"])
 var bad_think_b73: Dictionary = game._fauna_think_plan_v73(graze_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.2, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, bad_rand_b73, {})
 expect(game._fauna_think_plan_v73({"x": 0.0, "z": 0.0, "rad": 10.0, "flee": false, "members": [bad_t_b73]}, 0, Vector2(100.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {}).is_empty() and bad_think_b73.is_empty() and is_equal_approx(before_bad_b73, float(graze_member_b73["t"])) and graze_member_b73["state"] == "idle", "fauna think missing t and bad random give empty without mutating originals")
 expect(game._fauna_think_plan_v73(graze_group_b73, 7, Vector2(100.0, 0.0), 0.0, [], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {}).is_empty() and game._fauna_think_plan_v73(graze_group_b73, 0, Vector2(100.0, 0.0), 0.0, [{"x": 0.0}], 0.1, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {}).is_empty() and game._fauna_think_plan_v73(graze_group_b73, 0, Vector2(100.0, 0.0), 0.0, [], 0.1, Callable(), dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, rand_b73, {}).is_empty(), "fauna think bad index bad wolf and invalid ok give empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false, "fauna think step decisions create no nodes and leave switches unchanged")
 # Batch 74 (FAUNA tick decisions): pure tick() visibility selection
 # (part-002:1528-1530) and per-animal render/mixer gating (:1537-1538)
 # over batch-71 descriptors. No node visibility written, no mixer
 # driven, no frustum/camera work; perch/hunt rendering stays deferred.
 var members_b74: Array = [{"x": 10.0, "z": 0.0}, {"x": 0.0, "z": 20.0}, {"x": 200.0, "z": 0.0}, {"x": 150.0, "z": 0.0}, {"x": 30.0, "z": 40.0}, {"x": -10.0, "z": 0.0}]
 var wolves_b74: Array = [{"v14": true}, {}, {"v14": false}]
 var vis_b74: Dictionary = game._fauna_tick_vis_plan_v74(members_b74, Vector2.ZERO, 0.35, 2, wolves_b74)
 var dists_b74: Array = vis_b74.get("d", [])
 var visflags_b74: Array = vis_b74.get("vis", [])
 expect(not vis_b74.is_empty() and dists_b74.size() == 6 and is_equal_approx(float(dists_b74[0]), 10.0) and is_equal_approx(float(dists_b74[4]), 50.0) and is_equal_approx(float(dists_b74[5]), 10.0) and visflags_b74 == [true, true, false, false, true, true], "fauna tick vis distances and strict 150 boundary select candidates")
 expect(vis_b74.get("order", []) == [0, 5, 1, 4] and int(vis_b74.get("near", -1)) == 4 and int(vis_b74.get("maxv", -1)) == 14 and not members_b74[0].has("d") and not members_b74[0].has("vis"), "fauna tick vis stable nearest order and originals untouched")
 expect(vis_b74.get("stats", {}) == {"n": 6, "near": 4, "groups": 2, "wolves": 3, "wolves_v14": 1}, "fauna tick vis stats counts groups wolves and v14")
 var many_b74: Array = []
 for mi_b74 in range(16):
  many_b74.append({"x": float(mi_b74 + 1), "z": 0.0})
 var low_b74: Dictionary = game._fauna_tick_vis_plan_v74(many_b74, Vector2.ZERO, 0.35, 1, [])
 var low_vis_b74: Array = low_b74.get("vis", [])
 expect(int(low_b74.get("near", -1)) == 16 and int(low_b74.get("maxv", -1)) == 14 and low_vis_b74.size() == 16 and low_vis_b74[13] == true and low_vis_b74[14] == false and low_vis_b74[15] == false, "fauna tick vis low pop caps visible at nearest 14")
 var high_b74: Dictionary = game._fauna_tick_vis_plan_v74(many_b74, Vector2.ZERO, 0.6, 1, [])
 var high_vis_b74: Array = high_b74.get("vis", [])
 expect(int(high_b74.get("maxv", -1)) == 24 and high_vis_b74.size() == 16 and high_vis_b74[15] == true, "fauna tick vis pop 0.6 boundary gives MAXV 24 all visible")
 var empty_b74: Dictionary = game._fauna_tick_vis_plan_v74([], Vector2.ZERO, 1.0, 0, [])
 expect(not empty_b74.is_empty() and int(empty_b74.get("near", -1)) == 0 and empty_b74.get("stats", {}) == {"n": 0, "near": 0, "groups": 0, "wolves": 0, "wolves_v14": 0}, "fauna tick vis empty list gives zero stats not empty plan")
 expect(game._fauna_tick_vis_plan_v74([{"x": 1.0}], Vector2.ZERO, 0.35, 1, []).is_empty() and game._fauna_tick_vis_plan_v74([7], Vector2.ZERO, 0.35, 1, []).is_empty() and game._fauna_tick_vis_plan_v74(members_b74, Vector2(INF, 0.0), 0.35, 1, []).is_empty(), "fauna tick vis missing coord non-dict and infinite player give empty")
 expect(game._fauna_tick_vis_plan_v74(members_b74, Vector2.ZERO, -1.0, 1, []).is_empty() and game._fauna_tick_vis_plan_v74(members_b74, Vector2.ZERO, 0.35, -1, []).is_empty() and game._fauna_tick_vis_plan_v74(members_b74, Vector2.ZERO, 0.35, 1, [{"v14": 1}]).is_empty(), "fauna tick vis negative pop groups and non-bool v14 give empty")
 var near_render_b74: Dictionary = game._fauna_tick_render_plan_v74(30.0, true, true, true, 0.2, 0.1, 0, 0.0)
 expect(near_render_b74.get("on", false) == true and near_render_b74.get("cast_shadow", false) == true and near_render_b74.get("mixer_update", false) == true and is_equal_approx(float(near_render_b74.get("mixer_dt", -9.0)), 0.3) and is_equal_approx(float(near_render_b74.get("acc_next", -9.0)), 0.0), "fauna tick render near animal updates mixer and casts shadow")
 var odd_render_b74: Dictionary = game._fauna_tick_render_plan_v74(50.0, true, true, true, 0.2, 0.1, 1, 0.0)
 expect(odd_render_b74.get("on", false) == true and odd_render_b74.get("cast_shadow", true) == false and odd_render_b74.get("mixer_update", true) == false and is_equal_approx(float(odd_render_b74.get("acc_next", -9.0)), 0.3), "fauna tick render mid odd frame accumulates without mixer or shadow")
 var even_render_b74: Dictionary = game._fauna_tick_render_plan_v74(50.0, true, true, false, 0.2, 0.1, 1, 0.2)
 expect(even_render_b74.get("mixer_update", false) == true and is_equal_approx(float(even_render_b74.get("mixer_dt", -9.0)), 0.3) and is_equal_approx(float(even_render_b74.get("acc_next", -9.0)), 0.0), "fauna tick render hx trunc parity even frame updates mixer")
 var far_render_b74: Dictionary = game._fauna_tick_render_plan_v74(100.0, true, true, true, 0.55, 0.2, 0, 0.0)
 expect(far_render_b74.get("on", false) == true and far_render_b74.get("cast_shadow", true) == false and far_render_b74.get("mixer_update", true) == false and is_equal_approx(float(far_render_b74.get("acc_next", -9.0)), 0.6), "fauna tick render far animal clamps acc at 0.6 without mixer")
 var hidden_render_b74: Dictionary = game._fauna_tick_render_plan_v74(10.0, false, true, true, 0.5, 0.2, 0, 0.0)
 expect(hidden_render_b74.get("on", true) == false and hidden_render_b74.get("cast_shadow", false) == true and hidden_render_b74.get("mixer_update", true) == false and is_equal_approx(float(hidden_render_b74.get("acc_next", -9.0)), 0.6), "fauna tick render invisible keeps source shadow flag and clamped acc")
 var frustum_render_b74: Dictionary = game._fauna_tick_render_plan_v74(10.0, true, false, true, 0.1, 0.1, 0, 0.0)
 expect(frustum_render_b74.get("on", true) == false and frustum_render_b74.get("mixer_update", true) == false and is_equal_approx(float(frustum_render_b74.get("acc_next", -9.0)), 0.2), "fauna tick render frustum off hides and accumulates")
 expect(game._fauna_tick_render_plan_v74(-1.0, true, true, true, 0.0, 0.1, 0, 0.0).is_empty() and game._fauna_tick_render_plan_v74(10.0, true, true, true, 0.0, -0.1, 0, 0.0).is_empty() and game._fauna_tick_render_plan_v74(10.0, true, true, true, 0.0, 0.1, -1, 0.0).is_empty() and game._fauna_tick_render_plan_v74(10.0, true, true, true, 0.0, 0.1, 0, INF).is_empty(), "fauna tick render negative dist dt frame and infinite hx give empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick decisions create no nodes and leave switches unchanged")
 # Batch 75 (FAUNA perch decisions): pure perchThink() (part-002:1456)
 # over inst() records with caller-injected act presence and random
 # draws in source order. No node moved, no clip played; the hop arc
 # height stays a decision for the caller tick y.
 var perch_base_b75: Dictionary = {"x": 10.0, "z": 0.0, "face": 0.0, "t": 5.0, "state": "idle", "hop": 0.0, "hy": 0.0, "extra": "", "extra_t": 0.0}
 var perch_hop_b75: Dictionary = perch_base_b75.duplicate()
 perch_hop_b75["hop"] = 1.2
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perch_mid_b75: Dictionary = game._fauna_perch_plan_v75(perch_hop_b75, Vector2(100.0, 0.0), 0.3, rand_b73, true, true, {})
 var perch_mid_out_b75: Dictionary = perch_mid_b75.get("member", {})
 expect(perch_mid_b75.get("clip", "") == "Fly" and is_equal_approx(float(perch_mid_b75.get("fade", -9.0)), 0.15) and perch_mid_b75.get("hopping", false) == true and is_equal_approx(float(perch_mid_out_b75.get("hop", -9.0)), 0.9) and is_equal_approx(float(perch_mid_out_b75.get("hy", -9.0)), sin(PI * 0.625) * 1.5) and is_equal_approx(float(perch_mid_out_b75.get("face", -9.0)), 0.42) and is_equal_approx(float(perch_mid_out_b75.get("t", -9.0)), 4.7) and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perch_hop_b75["hop"]), 1.2), "fauna perch hop arc advances decrement face and hy with no draws and original untouched")
 var perch_land_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_land_b75_in["hop"] = 0.2
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perch_land_b75: Dictionary = game._fauna_perch_plan_v75(perch_land_b75_in, Vector2(100.0, 0.0), 0.5, rand_b73, false, true, {})
 var perch_land_out_b75: Dictionary = perch_land_b75.get("member", {})
 expect(perch_land_b75.get("clip", "") == "Flap" and perch_land_b75.get("hopping", true) == false and is_equal_approx(float(perch_land_out_b75.get("hop", -9.0)), 0.0) and is_equal_approx(float(perch_land_out_b75.get("hy", -9.0)), 0.0) and String(perch_land_out_b75.get("state", "")) == "idle" and is_equal_approx(float(perch_land_out_b75.get("t", -9.0)), 4.5) and int(rand_state_b73["i"]) == 1, "fauna perch hop landing resets idle hy and random t with Flap intent")
 var perch_start_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_start_b75_in["t"] = 0.1
 rand_state_b73["vals"] = [0.1]
 rand_state_b73["i"] = 0
 var perch_start_b75: Dictionary = game._fauna_perch_plan_v75(perch_start_b75_in, Vector2(100.0, 0.0), 0.2, rand_b73, true, true, {})
 var perch_start_out_b75: Dictionary = perch_start_b75.get("member", {})
 expect(String(perch_start_b75.get("clip", "x")) == "" and perch_start_b75.get("hopping", false) == true and is_equal_approx(float(perch_start_out_b75.get("hop", -9.0)), 2.4) and String(perch_start_out_b75.get("state", "")) == "idle" and is_equal_approx(float(perch_start_out_b75.get("t", -9.0)), -0.1) and int(rand_state_b73["i"]) == 1, "fauna perch expired t low q starts hop with no play intent and one draw")
 var perch_near_b75_in: Dictionary = perch_base_b75.duplicate()
 rand_state_b73["vals"] = [0.05, 0.9]
 rand_state_b73["i"] = 0
 var perch_near_b75: Dictionary = game._fauna_perch_plan_v75(perch_near_b75_in, Vector2(12.0, 0.0), 0.1, rand_b73, false, true, {})
 expect(String(perch_near_b75.get("clip", "x")) == "" and perch_near_b75.get("hopping", false) == true and is_equal_approx(float((perch_near_b75.get("member", {}) as Dictionary).get("hop", -9.0)), 2.4) and int(rand_state_b73["i"]) == 2, "fauna perch near player proximity draw then high q still starts hop")
 var perch_noact_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_noact_b75_in["t"] = 0.05
 rand_state_b73["vals"] = [0.1, 0.5, 0.9]
 rand_state_b73["i"] = 0
 var perch_noact_b75: Dictionary = game._fauna_perch_plan_v75(perch_noact_b75_in, Vector2(100.0, 0.0), 0.1, rand_b73, false, false, {})
 var perch_noact_out_b75: Dictionary = perch_noact_b75.get("member", {})
 expect(perch_noact_b75.get("clip", "") == "Peck" and String(perch_noact_out_b75.get("state", "")) == "graze" and is_equal_approx(float(perch_noact_out_b75.get("t", -9.0)), 4.0) and is_equal_approx(float(perch_noact_out_b75.get("face", -9.0)), 0.0) and int(rand_state_b73["i"]) == 3, "fauna perch low q without fly or flap falls through to graze Peck")
 var perch_idle_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_idle_b75_in["t"] = 0.05
 rand_state_b73["vals"] = [0.6, 0.25, 0.1, 0.75, 0.99]
 rand_state_b73["i"] = 0
 var perch_idle_b75: Dictionary = game._fauna_perch_plan_v75(perch_idle_b75_in, Vector2(100.0, 0.0), 0.1, rand_b73, true, true, {})
 var perch_idle_out_b75: Dictionary = perch_idle_b75.get("member", {})
 expect(perch_idle_b75.get("clip", "") == "Idle" and String(perch_idle_out_b75.get("state", "")) == "idle" and is_equal_approx(float(perch_idle_out_b75.get("t", -9.0)), 3.0) and is_equal_approx(float(perch_idle_out_b75.get("face", -9.0)), 0.55) and int(rand_state_b73["i"]) == 5, "fauna perch idle decision turns face on low draw then flap roll draw fails to Idle")
 var perch_graze_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_graze_b75_in["state"] = "graze"
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perch_graze_b75: Dictionary = game._fauna_perch_plan_v75(perch_graze_b75_in, Vector2(100.0, 0.0), 0.1, rand_b73, true, true, {})
 expect(perch_graze_b75.get("clip", "") == "Peck" and is_equal_approx(float(perch_graze_b75.get("fade", -9.0)), 0.3) and int(rand_state_b73["i"]) == 0, "fauna perch ongoing graze plays Peck with no draws")
 var perch_extra_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_extra_b75_in["extra"] = "Flap"
 perch_extra_b75_in["extra_t"] = 0.05
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perch_extra_b75: Dictionary = game._fauna_perch_plan_v75(perch_extra_b75_in, Vector2(100.0, 0.0), 0.1, rand_b73, true, true, {})
 var perch_extra_out_b75: Dictionary = perch_extra_b75.get("member", {})
 expect(perch_extra_b75.get("clip", "") == "Flap" and is_equal_approx(float(perch_extra_b75.get("fade", -9.0)), 0.2) and String(perch_extra_out_b75.get("extra", "x")) == "" and is_equal_approx(float(perch_extra_out_b75.get("extra_t", -9.0)), -0.05) and int(rand_state_b73["i"]) == 0, "fauna perch active extra decrements clears at zero and plays extra clip")
 rand_state_b73["vals"] = [0.03]
 rand_state_b73["i"] = 0
 var perch_roll_b75: Dictionary = game._fauna_perch_plan_v75(perch_base_b75, Vector2(100.0, 0.0), 1.0, rand_b73, false, true, {"Flap": 1.7})
 var perch_roll_out_b75: Dictionary = perch_roll_b75.get("member", {})
 expect(perch_roll_b75.get("clip", "") == "Idle" and String(perch_roll_out_b75.get("extra", "")) == "Flap" and is_equal_approx(float(perch_roll_out_b75.get("extra_t", -9.0)), 1.7) and int(rand_state_b73["i"]) == 1, "fauna perch flap roll stamps extra with clip duration while Idle plays")
 rand_state_b73["vals"] = [0.03]
 rand_state_b73["i"] = 0
 var perch_noflap_b75: Dictionary = game._fauna_perch_plan_v75(perch_base_b75, Vector2(100.0, 0.0), 1.0, rand_b73, false, false, {"Flap": 1.7})
 expect(perch_noflap_b75.get("clip", "") == "Idle" and String((perch_noflap_b75.get("member", {}) as Dictionary).get("extra", "x")) == "" and int(rand_state_b73["i"]) == 1, "fauna perch flap roll without flap act stamps no extra")
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perch_rollmiss_b75: Dictionary = game._fauna_perch_plan_v75(perch_base_b75, Vector2(100.0, 0.0), 1.0, rand_b73, false, true, {"Flap": 1.7})
 expect(perch_rollmiss_b75.get("clip", "") == "Idle" and String((perch_rollmiss_b75.get("member", {}) as Dictionary).get("extra", "x")) == "" and int(rand_state_b73["i"]) == 1, "fauna perch flap roll draw above threshold stamps no extra")
 rand_state_b73["vals"] = [0.5, 0.99]
 rand_state_b73["i"] = 0
 var perch_proxmiss_b75: Dictionary = game._fauna_perch_plan_v75(perch_base_b75, Vector2(12.0, 0.0), 0.1, rand_b73, true, true, {"Flap": 1.7})
 expect(perch_proxmiss_b75.get("clip", "") == "Idle" and is_equal_approx(float((perch_proxmiss_b75.get("member", {}) as Dictionary).get("t", -9.0)), 4.9) and int(rand_state_b73["i"]) == 2, "fauna perch proximity draw above dt threshold skips decision then rolls flap")
 var perch_skip_b75_in: Dictionary = perch_base_b75.duplicate()
 perch_skip_b75_in["t"] = 0.05
 rand_state_b73["vals"] = [0.6, 0.5, 0.9, 0.99]
 rand_state_b73["i"] = 0
 var perch_skip_b75: Dictionary = game._fauna_perch_plan_v75(perch_skip_b75_in, Vector2(12.0, 0.0), 0.1, rand_b73, false, false, {})
 var perch_skip_out_b75: Dictionary = perch_skip_b75.get("member", {})
 expect(String(perch_skip_out_b75.get("state", "")) == "idle" and is_equal_approx(float(perch_skip_out_b75.get("t", -9.0)), 4.0) and int(rand_state_b73["i"]) == 4, "fauna perch expired t near player skips proximity draw in source order")
 var bad_rand_b75 := func() -> float: return 2.0
 expect(game._fauna_perch_plan_v75(perch_base_b75, Vector2(100.0, 0.0), -0.1, rand_b73, true, true, {}).is_empty() and game._fauna_perch_plan_v75({"x": 10.0, "z": 0.0, "face": 0.0, "state": "idle"}, Vector2(100.0, 0.0), 0.1, rand_b73, true, true, {}).is_empty() and game._fauna_perch_plan_v75({"x": 10.0, "z": 0.0, "face": 0.0, "t": 5.0, "state": "idle", "extra": 7}, Vector2(100.0, 0.0), 0.1, rand_b73, true, true, {}).is_empty(), "fauna perch negative dt missing t and non-string extra give empty")
 rand_state_b73["vals"] = [0.03]
 rand_state_b73["i"] = 0
 expect(game._fauna_perch_plan_v75(perch_base_b75, Vector2(100.0, 0.0), 1.0, bad_rand_b75, false, true, {"Flap": 1.7}).is_empty() and game._fauna_perch_plan_v75(perch_base_b75, Vector2(100.0, 0.0), 1.0, rand_b73, false, true, {}).is_empty(), "fauna perch out-of-range random and flap roll without duration give empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and is_equal_approx(float(perch_base_b75["t"]), 5.0), "fauna perch decisions create no nodes leave switches unchanged and originals untouched")
 # Batch 76 (FAUNA tick prologue): pure tick() start/lazy/wq/timer
 # decisions (part-002:1521-1530) over caller-owned gate/timer
 # values. No gate written, no manage/wolfTick/visibility run; the
 # batch-74 vis plan stays the recomputation twin for vis_due.
 var tick_waitload_b76: Dictionary = game._fauna_tick_prologue_plan_v76(false, false, true, 0.0, false, 0.0, 0.0, 0.1, true)
 expect(String(tick_waitload_b76.get("phase", "")) == "wait_load" and tick_waitload_b76.get("started_after", true) == false and tick_waitload_b76.get("wq_after", true) == false and tick_waitload_b76.get("need_wolf_reskin", true) == false and is_equal_approx(float(tick_waitload_b76.get("sp_t_after", -9.0)), 0.0) and tick_waitload_b76.get("manage_due", true) == false and tick_waitload_b76.get("wolf_tick", true) == false and tick_waitload_b76.get("frame_advance", true) == false and is_equal_approx(float(tick_waitload_b76.get("vis_t_after", -9.0)), 0.0) and tick_waitload_b76.get("vis_due", true) == false, "fauna tick prologue load not done waits with timers untouched")
 var tick_nomodel_b76: Dictionary = game._fauna_tick_prologue_plan_v76(false, true, false, 0.0, false, 0.7, 0.2, 0.1, false)
 expect(String(tick_nomodel_b76.get("phase", "")) == "wait_load" and tick_nomodel_b76.get("started_after", true) == false and is_equal_approx(float(tick_nomodel_b76.get("sp_t_after", -9.0)), 0.7) and is_equal_approx(float(tick_nomodel_b76.get("vis_t_after", -9.0)), 0.2) and tick_nomodel_b76.get("frame_advance", true) == false, "fauna tick prologue models not ready waits with timers untouched")
 var tick_start_b76: Dictionary = game._fauna_tick_prologue_plan_v76(false, true, true, 0.0, false, 0.7, 0.2, 0.1, true)
 expect(String(tick_start_b76.get("phase", "")) == "start_now" and tick_start_b76.get("started_after", false) == true and tick_start_b76.get("wq_after", true) == false and tick_start_b76.get("need_wolf_reskin", true) == false and is_equal_approx(float(tick_start_b76.get("sp_t_after", -9.0)), 0.7) and tick_start_b76.get("manage_due", true) == false and tick_start_b76.get("wolf_tick", true) == false and tick_start_b76.get("frame_advance", true) == false and is_equal_approx(float(tick_start_b76.get("vis_t_after", -9.0)), 0.2) and tick_start_b76.get("vis_due", true) == false, "fauna tick prologue ready starts without running timers or frame")
 var tick_lazy_b76: Dictionary = game._fauna_tick_prologue_plan_v76(true, true, true, 1499.0, false, 0.7, 0.2, 0.1, true)
 expect(String(tick_lazy_b76.get("phase", "")) == "wait_lazy" and tick_lazy_b76.get("started_after", false) == true and tick_lazy_b76.get("wq_after", true) == false and tick_lazy_b76.get("need_wolf_reskin", true) == false and is_equal_approx(float(tick_lazy_b76.get("sp_t_after", -9.0)), 0.7) and tick_lazy_b76.get("manage_due", true) == false and tick_lazy_b76.get("wolf_tick", true) == false and tick_lazy_b76.get("frame_advance", true) == false and is_equal_approx(float(tick_lazy_b76.get("vis_t_after", -9.0)), 0.2) and tick_lazy_b76.get("vis_due", true) == false, "fauna tick prologue inside lazy window waits before wq and timers")
 var tick_first_b76: Dictionary = game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, false, 0.0, 0.0, 0.1, false)
 expect(String(tick_first_b76.get("phase", "")) == "run" and tick_first_b76.get("need_wolf_reskin", false) == true and tick_first_b76.get("wq_after", false) == true and is_equal_approx(float(tick_first_b76.get("sp_t_after", -9.0)), 1.0) and tick_first_b76.get("manage_due", false) == true and tick_first_b76.get("wolf_tick", true) == false and tick_first_b76.get("frame_advance", false) == true and is_equal_approx(float(tick_first_b76.get("vis_t_after", -9.0)), 0.25) and tick_first_b76.get("vis_due", false) == true, "fauna tick prologue at lazy boundary flags reskin manage wolf-off frame and vis due")
 var tick_run_b76: Dictionary = game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, true, 0.5, 0.3, 0.1, true)
 expect(String(tick_run_b76.get("phase", "")) == "run" and tick_run_b76.get("need_wolf_reskin", true) == false and tick_run_b76.get("wq_after", false) == true and is_equal_approx(float(tick_run_b76.get("sp_t_after", -9.0)), 0.4) and tick_run_b76.get("manage_due", true) == false and tick_run_b76.get("wolf_tick", false) == true and tick_run_b76.get("frame_advance", false) == true and is_equal_approx(float(tick_run_b76.get("vis_t_after", -9.0)), 0.2) and tick_run_b76.get("vis_due", true) == false, "fauna tick prologue running tick decrements timers and gates wolfTick")
 var tick_exact_b76: Dictionary = game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, true, 0.1, 0.1, 0.1, false)
 expect(tick_exact_b76.get("manage_due", false) == true and is_equal_approx(float(tick_exact_b76.get("sp_t_after", -9.0)), 1.0) and tick_exact_b76.get("vis_due", false) == true and is_equal_approx(float(tick_exact_b76.get("vis_t_after", -9.0)), 0.25) and tick_exact_b76.get("wolf_tick", true) == false, "fauna tick prologue timers landing exactly on zero are due and reset")
 var tick_zerodt_b76: Dictionary = game._fauna_tick_prologue_plan_v76(true, true, true, 2000.0, true, 0.5, 0.25, 0.0, true)
 expect(String(tick_zerodt_b76.get("phase", "")) == "run" and is_equal_approx(float(tick_zerodt_b76.get("sp_t_after", -9.0)), 0.5) and tick_zerodt_b76.get("manage_due", true) == false and is_equal_approx(float(tick_zerodt_b76.get("vis_t_after", -9.0)), 0.25) and tick_zerodt_b76.get("vis_due", true) == false and tick_zerodt_b76.get("frame_advance", false) == true and tick_zerodt_b76.get("wolf_tick", false) == true, "fauna tick prologue zero dt advances frame without making timers due")
 var tick_waitwq_b76: Dictionary = game._fauna_tick_prologue_plan_v76(false, false, true, 0.0, true, 0.7, 0.2, 0.1, true)
 expect(String(tick_waitwq_b76.get("phase", "")) == "wait_load" and tick_waitwq_b76.get("wq_after", false) == true and tick_waitwq_b76.get("need_wolf_reskin", true) == false and is_equal_approx(float(tick_waitwq_b76.get("sp_t_after", -9.0)), 0.7) and is_equal_approx(float(tick_waitwq_b76.get("vis_t_after", -9.0)), 0.2), "fauna tick prologue wait preserves an already-done wq flag")
 var tick_startwq_b76: Dictionary = game._fauna_tick_prologue_plan_v76(false, true, true, 0.0, true, 0.7, 0.2, 0.1, true)
 expect(String(tick_startwq_b76.get("phase", "")) == "start_now" and tick_startwq_b76.get("started_after", false) == true and tick_startwq_b76.get("wq_after", false) == true and tick_startwq_b76.get("need_wolf_reskin", true) == false and tick_startwq_b76.get("frame_advance", true) == false and is_equal_approx(float(tick_startwq_b76.get("sp_t_after", -9.0)), 0.7), "fauna tick prologue start preserves wq and runs nothing else that tick")
 var tick_gate_b76: Dictionary = game._fauna_tick_prologue_plan_v76(false, false, false, 9999.0, false, 0.7, 0.2, 0.1, true)
 expect(String(tick_gate_b76.get("phase", "")) == "wait_load" and tick_gate_b76.get("started_after", true) == false and tick_gate_b76.get("need_wolf_reskin", true) == false and tick_gate_b76.get("frame_advance", true) == false and is_equal_approx(float(tick_gate_b76.get("sp_t_after", -9.0)), 0.7) and is_equal_approx(float(tick_gate_b76.get("vis_t_after", -9.0)), 0.2), "fauna tick prologue started gate precedes lazy window even with large elapsed")
 var tick_large_b76: Dictionary = game._fauna_tick_prologue_plan_v76(true, true, true, 5000.0, true, 0.2, 0.1, 5.0, true)
 expect(tick_large_b76.get("manage_due", false) == true and is_equal_approx(float(tick_large_b76.get("sp_t_after", -9.0)), 1.0) and tick_large_b76.get("vis_due", false) == true and is_equal_approx(float(tick_large_b76.get("vis_t_after", -9.0)), 0.25), "fauna tick prologue large dt resets due timers instead of keeping negative leftovers")
 expect(game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, true, 0.5, 0.3, -0.1, true).is_empty() and game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, true, 0.5, 0.3, INF, true).is_empty(), "fauna tick prologue negative or infinite dt gives empty")
 expect(game._fauna_tick_prologue_plan_v76(true, true, true, -1.0, true, 0.5, 0.3, 0.1, true).is_empty() and game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, true, INF, 0.3, 0.1, true).is_empty(), "fauna tick prologue negative elapsed and infinite sp timer give empty")
 expect(game._fauna_tick_prologue_plan_v76(true, true, true, 1500.0, true, 0.5, INF, 0.1, true).is_empty(), "fauna tick prologue infinite vis timer gives empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick prologue decisions create no nodes and leave switches unchanged")
  # Batch 77 (FAUNA wolfTick): pure wolfTick() speed/timeScale/
 # death-tilt decisions (part-002:1422-1427) over duplicated caller
 # wolf records. No node, mixer or clip touched; the batch-76
 # prologue wolf_tick gate stays the caller decision to run this.
 var wolf_fast_b77: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_fast_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_fast_b77], 0.5, false)
 var wolf_fast_dec_b77: Dictionary = (wolf_fast_plan_b77.get("decisions", []) as Array)[0] if (wolf_fast_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(int(wolf_fast_plan_b77.get("count", -1)) == 1 and int(wolf_fast_plan_b77.get("processed", -1)) == 1 and is_equal_approx(float(wolf_fast_dec_b77.get("sp", -9.0)), 10.0) and is_equal_approx(float(wolf_fast_dec_b77.get("vs", -9.0)), 9.0) and is_equal_approx(float(wolf_fast_dec_b77.get("walk_ts", -9.0)), 1.5) and is_equal_approx(float(wolf_fast_dec_b77.get("gallop_ts", -9.0)), 2.1) and is_equal_approx(float(wolf_fast_dec_b77.get("attack_ts", -9.0)), 2.0) and is_equal_approx(float(wolf_fast_dec_b77.get("tl", -9.0)), 0.0) and is_equal_approx(float(wolf_fast_dec_b77.get("rot_z", -9.0)), 0.0) and is_equal_approx(float(wolf_fast_dec_b77.get("pos_y", -9.0)), 0.0), "fauna wolfTick vanilla fast wolf caps speed at 9 and clamps timeScales")
 var wolf_fast_out_b77: Dictionary = (wolf_fast_plan_b77.get("wolves", []) as Array)[0] if (wolf_fast_plan_b77.get("wolves", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_fast_out_b77.get("px", -9.0)), 3.0) and is_equal_approx(float(wolf_fast_out_b77.get("pz", -9.0)), 4.0) and is_equal_approx(float(wolf_fast_out_b77.get("vs", -9.0)), 9.0) and is_equal_approx(float(wolf_fast_out_b77.get("tl", -9.0)), 0.0) and is_equal_approx(float(wolf_fast_b77["px"]), 0.0) and is_equal_approx(float(wolf_fast_b77["vs"]), 0.0), "fauna wolfTick writes px pz vs tl only on the owned copy")
 var wolf_fast_w36_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_fast_b77], 0.5, true)
 var wolf_fast_w36_dec_b77: Dictionary = (wolf_fast_w36_b77.get("decisions", []) as Array)[0] if (wolf_fast_w36_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_fast_w36_dec_b77.get("vs", -9.0)), 9.0) and is_equal_approx(float(wolf_fast_w36_dec_b77.get("walk_ts", -9.0)), 1.9) and is_equal_approx(float(wolf_fast_w36_dec_b77.get("gallop_ts", -9.0)), 1.125) and is_equal_approx(float(wolf_fast_w36_dec_b77.get("attack_ts", -9.0)), 1.3), "fauna wolfTick w36 table clamps walk gallop and attack at real-clip speeds")
 var wolf_smooth_b77: Dictionary = {"x": 0.32, "z": 0.0, "px": 0.0, "pz": 0.0, "vs": 1.6, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_smooth_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_smooth_b77], 0.1, false)
 var wolf_smooth_dec_b77: Dictionary = (wolf_smooth_plan_b77.get("decisions", []) as Array)[0] if (wolf_smooth_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_smooth_dec_b77.get("sp", -9.0)), 3.2) and is_equal_approx(float(wolf_smooth_dec_b77.get("vs", -9.0)), 2.56) and is_equal_approx(float(wolf_smooth_dec_b77.get("walk_ts", -9.0)), 0.8) and is_equal_approx(float(wolf_smooth_dec_b77.get("gallop_ts", -9.0)), 0.9) and is_equal_approx(float(wolf_smooth_dec_b77.get("attack_ts", -9.0)), 2.0), "fauna wolfTick vs smoothing by dt*6 partial factor gives mid timeScales")
 var wolf_nopx_b77: Dictionary = {"x": 7.0, "z": 9.0, "vs": 3.2, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_nopx_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_nopx_b77], 0.1, false)
 var wolf_nopx_dec_b77: Dictionary = (wolf_nopx_plan_b77.get("decisions", []) as Array)[0] if (wolf_nopx_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 var wolf_nopx_out_b77: Dictionary = (wolf_nopx_plan_b77.get("wolves", []) as Array)[0] if (wolf_nopx_plan_b77.get("wolves", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_nopx_dec_b77.get("sp", -9.0)), 0.0) and is_equal_approx(float(wolf_nopx_dec_b77.get("vs", -9.0)), 1.28) and is_equal_approx(float(wolf_nopx_out_b77.get("px", -9.0)), 7.0) and is_equal_approx(float(wolf_nopx_out_b77.get("pz", -9.0)), 9.0), "fauna wolfTick missing px pz falls back to x z for zero speed")
 var wolf_dead_b77: Dictionary = {"x": 5.0, "z": 5.0, "px": 5.0, "pz": 5.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": true, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_dead_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_dead_b77], 0.1, false)
 var wolf_dead_dec_b77: Dictionary = (wolf_dead_plan_b77.get("decisions", []) as Array)[0] if (wolf_dead_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_dead_dec_b77.get("tl", -9.0)), 0.5) and is_equal_approx(float(wolf_dead_dec_b77.get("rot_z", -9.0)), 0.725) and is_equal_approx(float(wolf_dead_dec_b77.get("pos_y", -9.0)), 0.05), "fauna wolfTick dead wolf eases corpse tilt by dt*5")
 var wolf_decay_src_b77: Dictionary = wolf_dead_b77.duplicate(true)
 wolf_decay_src_b77["dead"] = false
 wolf_decay_src_b77["tl"] = 1.0
 var wolf_decay_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_decay_src_b77], 0.05, false)
 var wolf_decay_dec_b77: Dictionary = (wolf_decay_plan_b77.get("decisions", []) as Array)[0] if (wolf_decay_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_decay_dec_b77.get("tl", -9.0)), 0.75) and is_equal_approx(float(wolf_decay_dec_b77.get("rot_z", -9.0)), 1.0875) and is_equal_approx(float(wolf_decay_dec_b77.get("pos_y", -9.0)), 0.075), "fauna wolfTick alive wolf decays corpse tilt back toward zero")
 var wolf_skip_a_b77: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": false, "g_visible": true, "has_child": true}
 var wolf_skip_b_b77: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": true, "g_visible": false, "has_child": true}
 var wolf_skip_c_b77: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": true, "g_visible": true, "has_child": false}
 var wolf_skip_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_skip_a_b77, wolf_skip_b_b77, wolf_skip_c_b77], 0.1, false)
 var wolf_skip_outs_b77: Array = wolf_skip_plan_b77.get("wolves", [])
 expect(int(wolf_skip_plan_b77.get("count", -1)) == 3 and int(wolf_skip_plan_b77.get("processed", -1)) == 0 and (wolf_skip_plan_b77.get("decisions", []) as Array).is_empty() and wolf_skip_outs_b77.size() == 3 and is_equal_approx(float((wolf_skip_outs_b77[0] as Dictionary).get("vs", -9.0)), 2.0) and is_equal_approx(float((wolf_skip_outs_b77[1] as Dictionary).get("px", -9.0)), 0.0) and is_equal_approx(float((wolf_skip_outs_b77[2] as Dictionary).get("tl", -9.0)), 0.25), "fauna wolfTick non-v14 invisible and childless wolves are skipped unchanged")
 var wolf_zero_b77: Dictionary = {"x": 5.0, "z": 5.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.8, "v14": true, "g_visible": true, "has_child": true, "dead": true, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_zero_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_zero_b77], 0.0, false)
 var wolf_zero_dec_b77: Dictionary = (wolf_zero_plan_b77.get("decisions", []) as Array)[0] if (wolf_zero_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 var wolf_zero_out_b77: Dictionary = (wolf_zero_plan_b77.get("wolves", []) as Array)[0] if (wolf_zero_plan_b77.get("wolves", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_zero_dec_b77.get("sp", -9.0)), 0.0) and is_equal_approx(float(wolf_zero_dec_b77.get("vs", -9.0)), 2.0) and is_equal_approx(float(wolf_zero_dec_b77.get("tl", -9.0)), 0.8) and is_equal_approx(float(wolf_zero_dec_b77.get("rot_z", -9.0)), 1.16) and is_equal_approx(float(wolf_zero_out_b77.get("px", -9.0)), 5.0), "fauna wolfTick zero dt keeps vs and tl while still recording px pz")
 var wolf_noclips_b77: Dictionary = {"x": 2.0, "z": 2.0, "px": 2.0, "pz": 2.0, "vs": 1.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": false, "has_gallop": false, "has_attack": false}
 var wolf_noclips_plan_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_noclips_b77], 0.1, true)
 var wolf_noclips_dec_b77: Dictionary = (wolf_noclips_plan_b77.get("decisions", []) as Array)[0] if (wolf_noclips_plan_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_noclips_dec_b77.get("walk_ts", -9.0)), -1.0) and is_equal_approx(float(wolf_noclips_dec_b77.get("gallop_ts", -9.0)), -1.0) and is_equal_approx(float(wolf_noclips_dec_b77.get("attack_ts", -9.0)), -1.0), "fauna wolfTick absent clips report minus one timeScales on both tables")
 var wolf_stop_b77: Dictionary = {"x": 2.0, "z": 2.0, "px": 2.0, "pz": 2.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_stop_w36_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_stop_b77], 0.1, true)
 var wolf_stop_w36_dec_b77: Dictionary = (wolf_stop_w36_b77.get("decisions", []) as Array)[0] if (wolf_stop_w36_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_stop_w36_dec_b77.get("walk_ts", -9.0)), 0.5) and is_equal_approx(float(wolf_stop_w36_dec_b77.get("gallop_ts", -9.0)), 0.55) and is_equal_approx(float(wolf_stop_w36_dec_b77.get("attack_ts", -9.0)), 1.3), "fauna wolfTick w36 stopped wolf hits lower timeScale clamps")
 var wolf_stop_van_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_stop_b77], 0.1, false)
 var wolf_stop_van_dec_b77: Dictionary = (wolf_stop_van_b77.get("decisions", []) as Array)[0] if (wolf_stop_van_b77.get("decisions", []) as Array).size() == 1 else {}
 expect(is_equal_approx(float(wolf_stop_van_dec_b77.get("walk_ts", -9.0)), 0.45) and is_equal_approx(float(wolf_stop_van_dec_b77.get("gallop_ts", -9.0)), 0.9) and is_equal_approx(float(wolf_stop_van_dec_b77.get("attack_ts", -9.0)), 2.0), "fauna wolfTick vanilla stopped wolf hits lower timeScale clamps")
 var wolf_multi_b77: Dictionary = game._fauna_wolf_tick_plan_v77([wolf_skip_a_b77, wolf_stop_b77, wolf_fast_b77], 0.1, false)
 var wolf_multi_decs_b77: Array = wolf_multi_b77.get("decisions", [])
 expect(int(wolf_multi_b77.get("count", -1)) == 3 and int(wolf_multi_b77.get("processed", -1)) == 2 and wolf_multi_decs_b77.size() == 2 and int((wolf_multi_decs_b77[0] as Dictionary).get("index", -1)) == 1 and int((wolf_multi_decs_b77[1] as Dictionary).get("index", -1)) == 2, "fauna wolfTick multi input keeps decisions in input order with skipped index omitted")
 expect(game._fauna_wolf_tick_plan_v77([wolf_fast_b77], -0.1, false).is_empty() and game._fauna_wolf_tick_plan_v77([wolf_fast_b77], INF, false).is_empty(), "fauna wolfTick negative or infinite dt gives empty")
 expect(game._fauna_wolf_tick_plan_v77([{"z": 1.0}], 0.1, false).is_empty() and game._fauna_wolf_tick_plan_v77(["wolf"], 0.1, false).is_empty() and game._fauna_wolf_tick_plan_v77([{"x": 1.0, "z": 1.0, "v14": 1}], 0.1, false).is_empty() and game._fauna_wolf_tick_plan_v77([{"x": 1.0, "z": 1.0, "vs": INF}], 0.1, false).is_empty(), "fauna wolfTick missing x non-dict non-bool v14 and infinite vs give empty")
 var wolf_empty_b77: Dictionary = game._fauna_wolf_tick_plan_v77([], 0.1, false)
 expect(int(wolf_empty_b77.get("count", -1)) == 0 and int(wolf_empty_b77.get("processed", -1)) == 0 and (wolf_empty_b77.get("wolves", [1]) as Array).is_empty() and (wolf_empty_b77.get("decisions", [1]) as Array).is_empty() and game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and is_equal_approx(float(wolf_fast_b77["px"]), 0.0), "fauna wolfTick empty input is valid decisions create no nodes leave switches unchanged and originals untouched")
  # Batch 78 (FAUNA tick member): pure tick() route/y/transform
 # decisions (part-002:1533-1535) over caller post-route member
 # copies. No think/perch run here, no node written; frustum and
 # mixer gating stay the batch-74 plan.
 var tickm_near_b78: Dictionary = {"x": 10.0, "z": 20.0, "face": 0.5}
 var tickm_near_plan_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_near_b78, 0.1, 219.9, 3.0, Vector2(4.0, 5.0))
 var tickm_near_out_b78: Dictionary = tickm_near_plan_b78.get("member", {})
 expect(tickm_near_plan_b78.get("skipped_hunt", true) == false and String(tickm_near_plan_b78.get("route", "")) == "think" and tickm_near_plan_b78.get("route_runs", false) == true and tickm_near_plan_b78.get("is_perch", true) == false and tickm_near_plan_b78.get("y_set", false) == true and is_equal_approx(float(tickm_near_plan_b78.get("y", -9.0)), 3.0) and is_equal_approx(float(tickm_near_plan_b78.get("pos_x", -9.0)), 6.0) and is_equal_approx(float(tickm_near_plan_b78.get("pos_y", -9.0)), 3.0) and is_equal_approx(float(tickm_near_plan_b78.get("pos_z", -9.0)), 15.0) and is_equal_approx(float(tickm_near_plan_b78.get("rot_y", -9.0)), 0.5) and is_equal_approx(float(tickm_near_out_b78.get("y", -9.0)), 3.0) and not tickm_near_b78.has("y"), "fauna tick member near non-perch routes think and decides ground y with org-relative position")
 var tickm_edge_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_near_b78, 0.1, 220.0, 3.0, Vector2(4.0, 5.0))
 expect(String(tickm_edge_b78.get("route", "?")) == "none" and tickm_edge_b78.get("route_runs", true) == false and tickm_edge_b78.get("y_set", false) == true and is_equal_approx(float(tickm_edge_b78.get("y", -9.0)), 3.0), "fauna tick member dist exactly 220 does not run route but still decides y")
 var tickm_perchfar_b78: Dictionary = {"x": 1.0, "z": 2.0, "face": 1.0, "has_perch": true, "perch_y": 12.0, "hy": 1.5}
 var tickm_perchfar_plan_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_perchfar_b78, 0.1, 500.0, 99.0, Vector2(0.0, 0.0))
 expect(String(tickm_perchfar_plan_b78.get("route", "?")) == "none" and tickm_perchfar_plan_b78.get("is_perch", false) == true and is_equal_approx(float(tickm_perchfar_plan_b78.get("y", -9.0)), 13.5) and is_equal_approx(float(tickm_perchfar_plan_b78.get("pos_y", -9.0)), 13.5), "fauna tick member far perch skips route but y is perch plus hy not ground")
 var tickm_perch_b78: Dictionary = {"x": 1.0, "z": 2.0, "face": 1.0, "has_perch": true, "perch_y": 12.0, "hy": 2.0}
 var tickm_perch_plan_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_perch_b78, 0.1, 10.0, 99.0, Vector2(0.0, 0.0))
 expect(String(tickm_perch_plan_b78.get("route", "")) == "perch" and tickm_perch_plan_b78.get("route_runs", false) == true and is_equal_approx(float(tickm_perch_plan_b78.get("y", -9.0)), 14.0), "fauna tick member near perch routes perch and y is perch plus hy")
 var tickm_perchnohy_b78: Dictionary = {"x": 1.0, "z": 2.0, "face": 1.0, "has_perch": true, "perch_y": 12.0}
 var tickm_perchnohy_plan_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_perchnohy_b78, 0.1, 10.0, 99.0, Vector2(0.0, 0.0))
 expect(is_equal_approx(float(tickm_perchnohy_plan_b78.get("y", -9.0)), 12.0), "fauna tick member perch without hy uses perch height plus zero")
 var tickm_dt0_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_near_b78, 0.0, 10.0, 7.0, Vector2(4.0, 5.0))
 expect(String(tickm_dt0_b78.get("route", "?")) == "none" and tickm_dt0_b78.get("route_runs", true) == false and is_equal_approx(float(tickm_dt0_b78.get("y", -9.0)), 7.0), "fauna tick member zero dt runs no route but still decides ground y")
 var tickm_hunt_b78: Dictionary = {"x": 3.0, "z": 4.0, "face": 2.0, "y": 7.0, "hunt": true, "has_perch": true, "perch_y": 12.0, "hy": 9.0}
 var tickm_hunt_plan_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_hunt_b78, 1.0, 1.0, 99.0, Vector2(1.0, 1.0))
 var tickm_hunt_out_b78: Dictionary = tickm_hunt_plan_b78.get("member", {})
 expect(tickm_hunt_plan_b78.get("skipped_hunt", false) == true and String(tickm_hunt_plan_b78.get("route", "")) == "hunt_skip" and tickm_hunt_plan_b78.get("route_runs", true) == false and tickm_hunt_plan_b78.get("y_set", true) == false and is_equal_approx(float(tickm_hunt_plan_b78.get("y", -9.0)), 7.0) and is_equal_approx(float(tickm_hunt_out_b78.get("y", -9.0)), 7.0) and is_equal_approx(float(tickm_hunt_b78["y"]), 7.0), "fauna tick member hunt animal is skipped with y untouched")
 var tickm_neg_b78: Dictionary = {"x": -10.0, "z": -20.0, "face": -1.0}
 var tickm_neg_plan_b78: Dictionary = game._fauna_tick_member_plan_v78(tickm_neg_b78, 0.1, 300.0, -2.0, Vector2(-4.0, -5.0))
 expect(is_equal_approx(float(tickm_neg_plan_b78.get("pos_x", 9.0)), -6.0) and is_equal_approx(float(tickm_neg_plan_b78.get("pos_z", 9.0)), -15.0) and is_equal_approx(float(tickm_neg_plan_b78.get("pos_y", 9.0)), -2.0) and is_equal_approx(float(tickm_neg_plan_b78.get("rot_y", 9.0)), -1.0), "fauna tick member negative coords and org offset give signed position and rotation decisions")
 expect(game._fauna_tick_member_plan_v78(tickm_near_b78, -0.1, 100.0, 3.0, Vector2(4.0, 5.0)).is_empty(), "fauna tick member negative dt gives empty")
 expect(game._fauna_tick_member_plan_v78(tickm_near_b78, 0.1, INF, 3.0, Vector2(4.0, 5.0)).is_empty() and game._fauna_tick_member_plan_v78(tickm_near_b78, 0.1, -1.0, 3.0, Vector2(4.0, 5.0)).is_empty(), "fauna tick member infinite or negative dist gives empty")
 expect(game._fauna_tick_member_plan_v78(tickm_near_b78, 0.1, 100.0, INF, Vector2(4.0, 5.0)).is_empty() and game._fauna_tick_member_plan_v78(tickm_near_b78, 0.1, 100.0, 3.0, Vector2(INF, 5.0)).is_empty(), "fauna tick member infinite ground or org gives empty")
 expect(game._fauna_tick_member_plan_v78({"x": 1.0, "z": 2.0}, 0.1, 100.0, 3.0, Vector2(0.0, 0.0)).is_empty(), "fauna tick member missing face gives empty")
 expect(game._fauna_tick_member_plan_v78({"x": 1.0, "z": 2.0, "face": 0.0, "has_perch": true}, 0.1, 100.0, 3.0, Vector2(0.0, 0.0)).is_empty(), "fauna tick member perch without perch_y gives empty")
 expect(game._fauna_tick_member_plan_v78({"x": 1.0, "z": 2.0, "face": 0.0, "hunt": 1}, 0.1, 100.0, 3.0, Vector2(0.0, 0.0)).is_empty(), "fauna tick member non-bool hunt gives empty")
 expect(game._fauna_tick_member_plan_v78({"x": 1.0, "z": 2.0, "face": 0.0, "has_perch": true, "perch_y": 12.0, "hy": INF}, 0.1, 100.0, 3.0, Vector2(0.0, 0.0)).is_empty(), "fauna tick member infinite hy gives empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and not tickm_perch_b78.has("y"), "fauna tick member decisions create no nodes leave switches unchanged and originals untouched")
  # Batch 79 (FAUNA tick sphere): pure tick() frustum sphere
 # decisions (part-002:1536) over caller member copies. The
 # frustum intersection itself stays caller camera work; vis
 # false short-circuits it exactly as the source does.
 var ticksph_on_b79: Dictionary = {"x": 10.0, "z": 20.0, "y": 3.0, "sz": 2.0, "vis": true}
 var ticksph_on_plan_b79: Dictionary = game._fauna_tick_sphere_plan_v79(ticksph_on_b79, Vector2(4.0, 5.0), true)
 expect(ticksph_on_plan_b79.get("vis", false) == true and ticksph_on_plan_b79.get("frustum_on", false) == true and ticksph_on_plan_b79.get("sphere_needed", false) == true and ticksph_on_plan_b79.get("sphere_tested", false) == true and ticksph_on_plan_b79.get("on", false) == true and is_equal_approx(float(ticksph_on_plan_b79.get("center_x", -9.0)), 6.0) and is_equal_approx(float(ticksph_on_plan_b79.get("center_y", -9.0)), 4.2) and is_equal_approx(float(ticksph_on_plan_b79.get("center_z", -9.0)), 15.0) and is_equal_approx(float(ticksph_on_plan_b79.get("radius", -9.0)), 4.3), "fauna tick sphere vis and frustum on gives center radius and on decisions")
 var ticksph_offfrustum_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": 10.0, "z": 20.0, "y": 3.0, "sz": 2.0, "vis": true }, Vector2(4.0, 5.0), false)
 expect(ticksph_offfrustum_b79.get("sphere_tested", false) == true and ticksph_offfrustum_b79.get("on", true) == false and is_equal_approx(float(ticksph_offfrustum_b79.get("center_y", -9.0)), 4.2) and is_equal_approx(float(ticksph_offfrustum_b79.get("radius", -9.0)), 4.3), "fauna tick sphere vis with frustum off stays off while center and radius are still returned")
 var ticksph_novis_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": 10.0, "z": 20.0, "y": 3.0, "sz": 2.0, "vis": false }, Vector2(4.0, 5.0), true)
 expect(ticksph_novis_b79.get("vis", true) == false and ticksph_novis_b79.get("sphere_needed", true) == false and ticksph_novis_b79.get("sphere_tested", true) == false and ticksph_novis_b79.get("on", true) == false and is_equal_approx(float(ticksph_novis_b79.get("center_x", -9.0)), 6.0) and is_equal_approx(float(ticksph_novis_b79.get("radius", -9.0)), 4.3), "fauna tick sphere vis false short-circuits sphere test and forces on false")
 var ticksph_default_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": 10.0, "z": 20.0, "y": 3.0, "sz": 2.0 }, Vector2(4.0, 5.0), true)
 expect(ticksph_default_b79.get("vis", true) == false and ticksph_default_b79.get("sphere_needed", true) == false and ticksph_default_b79.get("on", true) == false, "fauna tick sphere missing vis defaults false and needs no sphere")
 var ticksph_sz0_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": 1.0, "z": 2.0, "y": 5.0, "sz": 0.0, "vis": true }, Vector2(0.0, 0.0), true)
 expect(is_equal_approx(float(ticksph_sz0_b79.get("center_y", -9.0)), 5.0) and is_equal_approx(float(ticksph_sz0_b79.get("radius", -9.0)), 1.5) and ticksph_sz0_b79.get("on", false) == true, "fauna tick sphere zero sz gives center at y and radius 1.5")
 var ticksph_big_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": 0.0, "z": 0.0, "y": 10.0, "sz": 10.0, "vis": true }, Vector2(0.0, 0.0), true)
 expect(is_equal_approx(float(ticksph_big_b79.get("center_y", -9.0)), 16.0) and is_equal_approx(float(ticksph_big_b79.get("radius", -9.0)), 15.5), "fauna tick sphere larger sz scales offset and radius")
 var ticksph_neg_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": -10.0, "z": -20.0, "y": -3.0, "sz": 2.0, "vis": true }, Vector2(-4.0, -5.0), true)
 expect(is_equal_approx(float(ticksph_neg_b79.get("center_x", 9.0)), -6.0) and is_equal_approx(float(ticksph_neg_b79.get("center_z", 9.0)), -15.0) and is_equal_approx(float(ticksph_neg_b79.get("center_y", 9.0)), -1.8) and is_equal_approx(float(ticksph_neg_b79.get("radius", 9.0)), 4.3), "fauna tick sphere negative coords org and y give signed center math")
 var ticksph_int_b79: Dictionary = game._fauna_tick_sphere_plan_v79({ "x": 10, "z": 20, "y": 3, "sz": 2, "vis": true }, Vector2(4.0, 5.0), true)
 expect(is_equal_approx(float(ticksph_int_b79.get("center_x", -9.0)), 6.0) and is_equal_approx(float(ticksph_int_b79.get("center_y", -9.0)), 4.2) and is_equal_approx(float(ticksph_int_b79.get("radius", -9.0)), 4.3) and ticksph_int_b79.get("on", false) == true, "fauna tick sphere integer numeric inputs are accepted as floats")
 expect(not ticksph_on_b79.has("center_x") and is_equal_approx(float(ticksph_on_b79["sz"]), 2.0) and ticksph_on_b79["vis"] == true, "fauna tick sphere leaves original member untouched")
 expect(game._fauna_tick_sphere_plan_v79({ "x": 1.0, "z": 2.0, "y": 3.0, "vis": true }, Vector2(0.0, 0.0), true).is_empty(), "fauna tick sphere missing sz gives empty")
 expect(game._fauna_tick_sphere_plan_v79({ "x": 1.0, "z": 2.0, "y": 3.0, "sz": -1.0, "vis": true }, Vector2(0.0, 0.0), true).is_empty(), "fauna tick sphere negative sz gives empty")
 expect(game._fauna_tick_sphere_plan_v79({ "x": 1.0, "z": 2.0, "sz": 2.0, "vis": true }, Vector2(0.0, 0.0), true).is_empty(), "fauna tick sphere missing y gives empty")
 expect(game._fauna_tick_sphere_plan_v79({ "x": 1.0, "z": 2.0, "y": 3.0, "sz": 2.0, "vis": 1 }, Vector2(0.0, 0.0), true).is_empty(), "fauna tick sphere non-bool vis gives empty")
 expect(game._fauna_tick_sphere_plan_v79({ "x": INF, "z": 2.0, "y": 3.0, "sz": 2.0, "vis": true }, Vector2(0.0, 0.0), true).is_empty(), "fauna tick sphere infinite x gives empty")
 expect(game._fauna_tick_sphere_plan_v79({ "x": 1.0, "z": 2.0, "y": 3.0, "sz": 2.0, "vis": true }, Vector2(INF, 0.0), true).is_empty(), "fauna tick sphere infinite org gives empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick sphere decisions create no nodes and leave switches unchanged")
 # Batch 80 (FAUNA tick perch linkage): pure tick() route linkage
 # decisions (part-002:1534) over caller pre-route member copies.
 # The perch route delegates to the batch-75 perch plan; think,
 # none and hunt routes never touch rand_at. No node written.
 var perchlink_base_b80: Dictionary = {"x": 10.0, "z": 0.0, "face": 0.0, "t": 5.0, "state": "graze", "hop": 0.0, "hy": 0.0, "extra": "", "extra_t": 0.0, "has_perch": true, "perch_y": 12.0}
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perchlink_graze_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 var perchlink_graze_out_b80: Dictionary = perchlink_graze_b80.get("member_after", {})
 expect(perchlink_graze_b80.get("skipped_hunt", true) == false and String(perchlink_graze_b80.get("route", "")) == "perch" and perchlink_graze_b80.get("route_runs", false) == true and perchlink_graze_b80.get("perch_runs", false) == true and String(perchlink_graze_b80.get("clip", "?")) == "Peck" and is_equal_approx(float(perchlink_graze_b80.get("fade", -9.0)), 0.3) and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perchlink_graze_out_b80.get("t", -9.0)), 4.9) and is_equal_approx(float(perchlink_base_b80["t"]), 5.0), "fauna tick perch linkage near graze perch runs batch-75 plan with Peck and no draws")
 var perchlink_hopmem_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_hopmem_b80["hop"] = 1.2
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perchlink_hop_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_hopmem_b80, 0.3, 10.0, Vector2(100.0, 0.0), rand_b73, true, false, {})
 var perchlink_hop_out_b80: Dictionary = perchlink_hop_b80.get("member_after", {})
 expect(String(perchlink_hop_b80.get("route", "")) == "perch" and String(perchlink_hop_b80.get("clip", "?")) == "Fly" and is_equal_approx(float(perchlink_hop_b80.get("fade", -9.0)), 0.15) and is_equal_approx(float(perchlink_hop_out_b80.get("hop", -9.0)), 0.9) and is_equal_approx(float(perchlink_hop_out_b80.get("hy", -9.0)), sin(PI * 0.625) * 1.5) and is_equal_approx(float(perchlink_hop_out_b80.get("face", -9.0)), 0.42) and is_equal_approx(float(perchlink_hop_out_b80.get("t", -9.0)), 4.7) and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perchlink_hopmem_b80["hop"]), 1.2), "fauna tick perch linkage hop arc returns Fly with arc hy face and t decisions")
 var perchlink_expiredmem_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_expiredmem_b80["t"] = 0.1
 perchlink_expiredmem_b80["state"] = "idle"
 rand_state_b73["vals"] = [0.1]
 rand_state_b73["i"] = 0
 var perchlink_expired_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_expiredmem_b80, 0.2, 10.0, Vector2(100.0, 0.0), rand_b73, true, false, {})
 var perchlink_expired_out_b80: Dictionary = perchlink_expired_b80.get("member_after", {})
 expect(perchlink_expired_b80.get("perch_runs", false) == true and String(perchlink_expired_b80.get("clip", "?")) == "" and is_equal_approx(float(perchlink_expired_out_b80.get("hop", -9.0)), 2.4) and is_equal_approx(float(perchlink_expired_out_b80.get("t", -9.0)), -0.1) and int(rand_state_b73["i"]) == 1, "fauna tick perch linkage expired t starts hop with one draw and no clip")
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perchlink_far_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.1, 500.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 var perchlink_far_out_b80: Dictionary = perchlink_far_b80.get("member_after", {})
 expect(String(perchlink_far_b80.get("route", "?")) == "none" and perchlink_far_b80.get("route_runs", true) == false and perchlink_far_b80.get("perch_runs", true) == false and String(perchlink_far_b80.get("clip", "?")) == "" and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perchlink_far_out_b80.get("t", -9.0)), 5.0), "fauna tick perch linkage far perch runs no route and leaves member unchanged")
 rand_state_b73["i"] = 0
 var perchlink_edge_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.1, 220.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 expect(String(perchlink_edge_b80.get("route", "?")) == "none" and perchlink_edge_b80.get("perch_runs", true) == false and int(rand_state_b73["i"]) == 0, "fauna tick perch linkage dist exactly 220 runs no route")
 rand_state_b73["i"] = 0
 var perchlink_dt0_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.0, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 var perchlink_dt0_out_b80: Dictionary = perchlink_dt0_b80.get("member_after", {})
 expect(String(perchlink_dt0_b80.get("route", "?")) == "none" and perchlink_dt0_b80.get("perch_runs", true) == false and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perchlink_dt0_out_b80.get("t", -9.0)), 5.0), "fauna tick perch linkage zero dt runs no route")
 var perchlink_thinkmem_b80: Dictionary = {"x": 10.0, "z": 0.0, "face": 0.5}
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perchlink_think_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_thinkmem_b80, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 var perchlink_think_out_b80: Dictionary = perchlink_think_b80.get("member_after", {})
 expect(String(perchlink_think_b80.get("route", "")) == "think" and perchlink_think_b80.get("route_runs", false) == true and perchlink_think_b80.get("perch_runs", true) == false and perchlink_think_b80.get("is_perch", true) == false and perchlink_think_b80.get("skipped_hunt", true) == false and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perchlink_think_out_b80.get("face", -9.0)), 0.5) and not perchlink_think_out_b80.has("t"), "fauna tick perch linkage near non-perch routes think without draws and unchanged member")
 var perchlink_thinkbad_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_thinkmem_b80, 0.1, 10.0, Vector2(100.0, 0.0), bad_rand_b75, false, false, {})
 expect(not perchlink_thinkbad_b80.is_empty() and String(perchlink_thinkbad_b80.get("route", "")) == "think" and perchlink_thinkbad_b80.get("perch_runs", true) == false, "fauna tick perch linkage think route never calls rand")
 var perchlink_huntmem_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_huntmem_b80["hunt"] = true
 rand_state_b73["i"] = 0
 var perchlink_hunt_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_huntmem_b80, 1.0, 1.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 var perchlink_hunt_out_b80: Dictionary = perchlink_hunt_b80.get("member_after", {})
 expect(perchlink_hunt_b80.get("skipped_hunt", false) == true and String(perchlink_hunt_b80.get("route", "")) == "hunt_skip" and perchlink_hunt_b80.get("route_runs", true) == false and perchlink_hunt_b80.get("perch_runs", true) == false and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(perchlink_hunt_out_b80.get("t", -9.0)), 5.0), "fauna tick perch linkage hunt animal skips route with member unchanged")
 var perchlink_landmem_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_landmem_b80["hop"] = 0.2
 perchlink_landmem_b80["state"] = "idle"
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var perchlink_land_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_landmem_b80, 0.5, 10.0, Vector2(100.0, 0.0), rand_b73, false, true, {})
 var perchlink_land_out_b80: Dictionary = perchlink_land_b80.get("member_after", {})
 expect(String(perchlink_land_b80.get("clip", "?")) == "Flap" and is_equal_approx(float(perchlink_land_out_b80.get("hop", -9.0)), 0.0) and is_equal_approx(float(perchlink_land_out_b80.get("hy", -9.0)), 0.0) and String(perchlink_land_out_b80.get("state", "")) == "idle" and is_equal_approx(float(perchlink_land_out_b80.get("t", -9.0)), 4.5) and int(rand_state_b73["i"]) == 1, "fauna tick perch linkage hop landing draws once resets hop and hy and idles")
 var perchlink_extramem_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_extramem_b80["state"] = "idle"
 perchlink_extramem_b80["extra"] = "Flap"
 perchlink_extramem_b80["extra_t"] = 0.05
 rand_state_b73["i"] = 0
 var perchlink_extra_b80: Dictionary = game._fauna_tick_perch_link_plan_v80(perchlink_extramem_b80, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {})
 var perchlink_extra_out_b80: Dictionary = perchlink_extra_b80.get("member_after", {})
 expect(String(perchlink_extra_b80.get("route", "")) == "perch" and String(perchlink_extra_b80.get("clip", "?")) == "Flap" and is_equal_approx(float(perchlink_extra_b80.get("fade", -9.0)), 0.2) and String(perchlink_extra_out_b80.get("extra", "?")) == "" and is_equal_approx(float(perchlink_extra_out_b80.get("extra_t", -9.0)), -0.05) and int(rand_state_b73["i"]) == 0, "fauna tick perch linkage active extra continues with fade 0.2 and no draws")
 expect(game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, -0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty() and game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.1, INF, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty() and game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.1, -1.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty(), "fauna tick perch linkage negative dt infinite dist and negative dist give empty")
 expect(game._fauna_tick_perch_link_plan_v80(perchlink_base_b80, 0.1, 10.0, Vector2(INF, 0.0), rand_b73, false, false, {}).is_empty() and game._fauna_tick_perch_link_plan_v80({"x": 1.0, "z": 2.0, "has_perch": true, "perch_y": 12.0}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty(), "fauna tick perch linkage infinite player pos and missing face give empty")
 var perchlink_badhy_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_badhy_b80["hy"] = INF
 expect(game._fauna_tick_perch_link_plan_v80({"x": 1.0, "z": 2.0, "face": 0.0, "has_perch": true}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty() and game._fauna_tick_perch_link_plan_v80({"x": 1.0, "z": 2.0, "face": 0.0, "hunt": 1}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty() and game._fauna_tick_perch_link_plan_v80(perchlink_badhy_b80, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty(), "fauna tick perch linkage perch without perch_y non-bool hunt and infinite hy give empty")
 var perchlink_idlemem_b80: Dictionary = perchlink_base_b80.duplicate(true)
 perchlink_idlemem_b80["state"] = "idle"
 expect(game._fauna_tick_perch_link_plan_v80({"x": 10.0, "z": 0.0, "face": 0.0, "state": "graze", "hop": 0.0, "hy": 0.0, "extra": "", "extra_t": 0.0, "has_perch": true, "perch_y": 12.0}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}).is_empty() and game._fauna_tick_perch_link_plan_v80(perchlink_idlemem_b80, 1.0, 10.0, Vector2(100.0, 0.0), bad_rand_b75, false, true, {"Flap": 1.7}).is_empty(), "fauna tick perch linkage perch run missing t and out-of-range random give empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and is_equal_approx(float(perchlink_base_b80["t"]), 5.0) and is_equal_approx(float(perchlink_hopmem_b80["hop"]), 1.2), "fauna tick perch linkage decisions create no nodes leave switches unchanged and originals untouched")
 # Batch 81 (FAUNA tick member wiring): pure tick() per-animal
 # wiring (part-002:1533-1538) composing batch-80 route linkage,
 # batch-78 y/transform, batch-79 sphere and batch-74 render in
 # source order. Think stays caller-owned; hunt skips as continue.
 var tickwire_base_b81: Dictionary = {"x": 10.0, "z": 0.0, "face": 0.0, "t": 5.0, "state": "graze", "hop": 0.0, "hy": 0.0, "extra": "", "extra_t": 0.0, "has_perch": true, "perch_y": 12.0, "sz": 2.0, "vis": true}
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var tickwire_graze_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(4.0, 5.0), true, true, 0.2, 0, 0.0)
 var tickwire_graze_out_b81: Dictionary = tickwire_graze_b81.get("member", {})
 expect(tickwire_graze_b81.get("skipped_hunt", true) == false and String(tickwire_graze_b81.get("route", "")) == "perch" and tickwire_graze_b81.get("route_runs", false) == true and tickwire_graze_b81.get("perch_runs", false) == true and tickwire_graze_b81.get("is_perch", false) == true and String(tickwire_graze_b81.get("clip", "?")) == "Peck" and is_equal_approx(float(tickwire_graze_b81.get("fade", -9.0)), 0.3) and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(tickwire_graze_b81.get("y", -9.0)), 12.0) and is_equal_approx(float(tickwire_graze_b81.get("pos_x", -9.0)), 6.0) and is_equal_approx(float(tickwire_graze_b81.get("pos_y", -9.0)), 12.0) and is_equal_approx(float(tickwire_graze_b81.get("pos_z", -9.0)), -5.0) and is_equal_approx(float(tickwire_graze_b81.get("rot_y", -9.0)), 0.0) and tickwire_graze_b81.get("sphere_needed", false) == true and tickwire_graze_b81.get("sphere_tested", false) == true and is_equal_approx(float(tickwire_graze_b81.get("center_x", -9.0)), 6.0) and is_equal_approx(float(tickwire_graze_b81.get("center_y", -9.0)), 13.2) and is_equal_approx(float(tickwire_graze_b81.get("center_z", -9.0)), -5.0) and is_equal_approx(float(tickwire_graze_b81.get("radius", -9.0)), 4.3) and tickwire_graze_b81.get("on", false) == true and tickwire_graze_b81.get("cast_shadow", false) == true and tickwire_graze_b81.get("mixer_update", false) == true and is_equal_approx(float(tickwire_graze_b81.get("mixer_dt", -9.0)), 0.3) and is_equal_approx(float(tickwire_graze_b81.get("acc_next", -9.0)), 0.0) and is_equal_approx(float(tickwire_graze_out_b81.get("y", -9.0)), 12.0) and not tickwire_base_b81.has("y"), "fauna tick member wiring near graze perch composes route y sphere and mixer decisions")
 var tickwire_hopmem_b81: Dictionary = tickwire_base_b81.duplicate(true)
 tickwire_hopmem_b81["hop"] = 1.2
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var tickwire_hop_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_hopmem_b81, {}, 0.3, 10.0, Vector2(100.0, 0.0), rand_b73, true, false, {}, 99.0, Vector2(0.0, 0.0), true, false, 0.0, 0, 0.0)
 var tickwire_hop_out_b81: Dictionary = tickwire_hop_b81.get("member", {})
 expect(String(tickwire_hop_b81.get("clip", "?")) == "Fly" and is_equal_approx(float(tickwire_hop_b81.get("fade", -9.0)), 0.15) and is_equal_approx(float(tickwire_hop_out_b81.get("hop", -9.0)), 0.9) and is_equal_approx(float(tickwire_hop_out_b81.get("hy", -9.0)), sin(PI * 0.625) * 1.5) and is_equal_approx(float(tickwire_hop_out_b81.get("face", -9.0)), 0.42) and is_equal_approx(float(tickwire_hop_b81.get("y", -9.0)), 12.0 + sin(PI * 0.625) * 1.5) and is_equal_approx(float(tickwire_hop_b81.get("pos_y", -9.0)), 12.0 + sin(PI * 0.625) * 1.5) and is_equal_approx(float(tickwire_hop_b81.get("rot_y", -9.0)), 0.42) and is_equal_approx(float(tickwire_hop_b81.get("center_y", -9.0)), 12.0 + sin(PI * 0.625) * 1.5 + 1.2) and is_equal_approx(float(tickwire_hop_b81.get("radius", -9.0)), 4.3) and tickwire_hop_b81.get("on", false) == true and tickwire_hop_b81.get("cast_shadow", true) == false and tickwire_hop_b81.get("mixer_update", false) == true and is_equal_approx(float(tickwire_hopmem_b81["hop"]), 1.2), "fauna tick member wiring perch hop arc carries hy face y and sphere through the composition")
 var tickwire_far_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 500.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(4.0, 5.0), true, true, 0.55, 0, 0.0)
 expect(String(tickwire_far_b81.get("route", "?")) == "none" and tickwire_far_b81.get("route_runs", true) == false and tickwire_far_b81.get("perch_runs", true) == false and String(tickwire_far_b81.get("clip", "?")) == "" and is_equal_approx(float(tickwire_far_b81.get("y", -9.0)), 12.0) and tickwire_far_b81.get("y_set", false) == true and is_equal_approx(float(tickwire_far_b81.get("acc_next", -9.0)), 0.6) and tickwire_far_b81.get("mixer_update", true) == false and tickwire_far_b81.get("cast_shadow", true) == false and int(rand_state_b73["i"]) == 0, "fauna tick member wiring far perch runs no route still decides perch y and clamps acc in render")
 var tickwire_edge_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 220.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0)
 expect(String(tickwire_edge_b81.get("route", "?")) == "none" and tickwire_edge_b81.get("perch_runs", true) == false and is_equal_approx(float(tickwire_edge_b81.get("y", -9.0)), 12.0) and int(rand_state_b73["i"]) == 0, "fauna tick member wiring dist exactly 220 runs no route but still decides perch y")
 var tickwire_dt0_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.0, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(0.0, 0.0), true, true, 0.1, 0, 0.0)
 expect(String(tickwire_dt0_b81.get("route", "?")) == "none" and tickwire_dt0_b81.get("route_runs", true) == false and tickwire_dt0_b81.get("perch_runs", true) == false and is_equal_approx(float(tickwire_dt0_b81.get("y", -9.0)), 12.0) and int(rand_state_b73["i"]) == 0, "fauna tick member wiring zero dt runs no route still decides perch y")
 var tickwire_thinkmem_b81: Dictionary = {"x": 10.0, "z": 20.0, "face": 0.5, "sz": 2.0, "vis": true}
 var tickwire_thinkcopy_b81: Dictionary = {"x": 16.0, "z": 26.0, "face": 1.25, "sz": 2.0, "vis": true}
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var tickwire_think_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_thinkmem_b81, tickwire_thinkcopy_b81, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(4.0, 5.0), true, true, 0.0, 0, 0.0)
 expect(String(tickwire_think_b81.get("route", "")) == "think" and tickwire_think_b81.get("route_runs", false) == true and tickwire_think_b81.get("perch_runs", true) == false and tickwire_think_b81.get("is_perch", true) == false and int(rand_state_b73["i"]) == 0 and is_equal_approx(float(tickwire_think_b81.get("y", -9.0)), 3.0) and is_equal_approx(float(tickwire_think_b81.get("pos_x", -9.0)), 12.0) and is_equal_approx(float(tickwire_think_b81.get("pos_y", -9.0)), 3.0) and is_equal_approx(float(tickwire_think_b81.get("pos_z", -9.0)), 21.0) and is_equal_approx(float(tickwire_think_b81.get("rot_y", -9.0)), 1.25) and is_equal_approx(float(tickwire_think_b81.get("center_x", -9.0)), 12.0) and is_equal_approx(float(tickwire_think_b81.get("center_y", -9.0)), 4.2) and is_equal_approx(float(tickwire_think_b81.get("center_z", -9.0)), 21.0) and tickwire_think_b81.get("on", false) == true and tickwire_think_b81.get("cast_shadow", false) == true and tickwire_think_b81.get("mixer_update", false) == true and not tickwire_thinkcopy_b81.has("y") and not tickwire_thinkmem_b81.has("y"), "fauna tick member wiring near think consumes caller think copy with ground y and org-relative transform")
 var tickwire_thinkbad_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_thinkmem_b81, tickwire_thinkcopy_b81, 0.1, 10.0, Vector2(100.0, 0.0), bad_rand_b75, false, false, {}, 3.0, Vector2(4.0, 5.0), true, true, 0.0, 0, 0.0)
 expect(not tickwire_thinkbad_b81.is_empty() and String(tickwire_thinkbad_b81.get("route", "")) == "think" and tickwire_thinkbad_b81.get("perch_runs", true) == false and String(tickwire_thinkbad_b81.get("clip", "?")) == "", "fauna tick member wiring think route never calls rand")
 expect(game._fauna_tick_member_wiring_plan_v81(tickwire_thinkmem_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(4.0, 5.0), true, true, 0.0, 0, 0.0).is_empty(), "fauna tick member wiring think route with empty think copy gives empty")
 var tickwire_huntmem_b81: Dictionary = tickwire_base_b81.duplicate(true)
 tickwire_huntmem_b81["hunt"] = true
 tickwire_huntmem_b81["y"] = 7.0
 tickwire_huntmem_b81.erase("sz")
 tickwire_huntmem_b81.erase("vis")
 rand_state_b73["i"] = 0
 var tickwire_hunt_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_huntmem_b81, {}, 1.0, 1.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, INF, Vector2(INF, 0.0), true, true, 0.25, 0, 0.0)
 expect(tickwire_hunt_b81.get("skipped_hunt", false) == true and String(tickwire_hunt_b81.get("route", "")) == "hunt_skip" and tickwire_hunt_b81.get("route_runs", true) == false and tickwire_hunt_b81.get("perch_runs", true) == false and String(tickwire_hunt_b81.get("clip", "?")) == "" and tickwire_hunt_b81.get("y_set", true) == false and is_equal_approx(float(tickwire_hunt_b81.get("y", -9.0)), 7.0) and tickwire_hunt_b81.get("sphere_needed", true) == false and tickwire_hunt_b81.get("sphere_tested", true) == false and tickwire_hunt_b81.get("on", true) == false and tickwire_hunt_b81.get("cast_shadow", true) == false and tickwire_hunt_b81.get("mixer_update", true) == false and is_equal_approx(float(tickwire_hunt_b81.get("mixer_dt", -9.0)), 0.0) and is_equal_approx(float(tickwire_hunt_b81.get("acc_next", -9.0)), 0.25) and int(rand_state_b73["i"]) == 0, "fauna tick member wiring hunt animal short-circuits without ground org or sz validation and acc unchanged")
 var tickwire_landmem_b81: Dictionary = tickwire_base_b81.duplicate(true)
 tickwire_landmem_b81["hop"] = 0.2
 tickwire_landmem_b81["state"] = "idle"
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var tickwire_land_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_landmem_b81, {}, 0.5, 10.0, Vector2(100.0, 0.0), rand_b73, false, true, {}, 99.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0)
 var tickwire_land_out_b81: Dictionary = tickwire_land_b81.get("member", {})
 expect(String(tickwire_land_b81.get("clip", "?")) == "Flap" and is_equal_approx(float(tickwire_land_out_b81.get("hop", -9.0)), 0.0) and is_equal_approx(float(tickwire_land_out_b81.get("hy", -9.0)), 0.0) and String(tickwire_land_out_b81.get("state", "")) == "idle" and is_equal_approx(float(tickwire_land_out_b81.get("t", -9.0)), 4.5) and is_equal_approx(float(tickwire_land_b81.get("y", -9.0)), 12.0) and is_equal_approx(float(tickwire_land_b81.get("center_y", -9.0)), 13.2) and int(rand_state_b73["i"]) == 1, "fauna tick member wiring hop landing draws once resets hop and hy and still decides perch y")
 var tickwire_novis_b81: Dictionary = tickwire_base_b81.duplicate(true)
 tickwire_novis_b81["vis"] = false
 var tickwire_novisplan_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_novis_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(0.0, 0.0), true, true, 0.1, 0, 0.0)
 expect(String(tickwire_novisplan_b81.get("clip", "?")) == "Peck" and tickwire_novisplan_b81.get("vis", true) == false and tickwire_novisplan_b81.get("sphere_needed", true) == false and tickwire_novisplan_b81.get("sphere_tested", true) == false and tickwire_novisplan_b81.get("on", true) == false and is_equal_approx(float(tickwire_novisplan_b81.get("center_y", -9.0)), 13.2) and is_equal_approx(float(tickwire_novisplan_b81.get("radius", -9.0)), 4.3) and tickwire_novisplan_b81.get("cast_shadow", false) == true and tickwire_novisplan_b81.get("mixer_update", true) == false and is_equal_approx(float(tickwire_novisplan_b81.get("acc_next", -9.0)), 0.2), "fauna tick member wiring vis false short-circuits sphere and mixer but cast shadow still follows shadow and dist")
 var tickwire_frustum_b81: Dictionary = game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(0.0, 0.0), false, true, 0.1, 0, 0.0)
 expect(tickwire_frustum_b81.get("vis", false) == true and tickwire_frustum_b81.get("sphere_tested", false) == true and tickwire_frustum_b81.get("on", true) == false and is_equal_approx(float(tickwire_frustum_b81.get("center_y", -9.0)), 13.2) and tickwire_frustum_b81.get("cast_shadow", false) == true and tickwire_frustum_b81.get("mixer_update", true) == false and is_equal_approx(float(tickwire_frustum_b81.get("acc_next", -9.0)), 0.2), "fauna tick member wiring frustum off tests sphere but stays off with shadow following dist")
 expect(game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, -0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0).is_empty() and game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, INF, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0).is_empty() and game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 10.0, Vector2(INF, 0.0), rand_b73, false, false, {}, 3.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0).is_empty(), "fauna tick member wiring negative dt infinite dist and infinite player pos give empty")
 expect(game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, INF, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0).is_empty() and game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(INF, 0.0), true, true, 0.0, 0, 0.0).is_empty(), "fauna tick member wiring infinite ground or org on non-hunt route gives empty")
 var tickwire_nosz_b81: Dictionary = tickwire_base_b81.duplicate(true)
 tickwire_nosz_b81.erase("sz")
 expect(game._fauna_tick_member_wiring_plan_v81(tickwire_nosz_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0).is_empty() and game._fauna_tick_member_wiring_plan_v81(tickwire_base_b81, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(0.0, 0.0), true, true, -1.0, 0, 0.0).is_empty() and game._fauna_tick_member_wiring_plan_v81(tickwire_thinkmem_b81, {"x": 1.0, "z": 2.0, "sz": 2.0, "vis": true}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(0.0, 0.0), true, true, 0.0, 0, 0.0).is_empty(), "fauna tick member wiring missing sz negative acc and think copy missing face give empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and is_equal_approx(float(tickwire_base_b81["t"]), 5.0) and not tickwire_base_b81.has("y") and is_equal_approx(float(tickwire_hopmem_b81["hop"]), 1.2) and is_equal_approx(float(tickwire_huntmem_b81["y"]), 7.0) and not tickwire_thinkcopy_b81.has("y"), "fauna tick member wiring decisions create no nodes leave switches unchanged and originals untouched")
 # Batch 82 (FAUNA live-K crows): pure crows() perch-group creation
 # decisions (part-002:1446-1454) over caller solids. Not the
 # batch-60 tile builder; no node created, no raycast executed.
 var height_b82 := func(x: float, z: float) -> float: return 0.0
 var height_bad_b82 := func(x: float, z: float) -> String: return "flat"
 var ray_null_b82 := func(x: float, z: float) -> Variant: return null
 var ray_high_b82 := func(x: float, z: float) -> float: return 20.0
 var ray_low_b82 := func(x: float, z: float) -> float: return 2.0
 var ray_bad_b82 := func(x: float, z: float) -> String: return "roof"
 var ray_state_b82: Dictionary = {"n": 0}
 var ray_count_b82 := func(x: float, z: float) -> float:
  ray_state_b82["n"] = int(ray_state_b82["n"]) + 1
  return 20.0
 var solid_a_b82: Dictionary = {"x": 0.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}
 var crows_null_b82: Dictionary = game._fauna_crows_plan_v82([], false, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 expect(crows_null_b82.get("ok", true) == false and crows_null_b82.get("groups", [1]).is_empty() and crows_null_b82.get("perches", [1]).is_empty(), "fauna crows no solids mirrors the source null return")
 var crows_empty_b82: Dictionary = game._fauna_crows_plan_v82([], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_bad_b82)
 expect(crows_empty_b82.get("ok", false) == true and crows_empty_b82.get("groups", [1]).is_empty() and crows_empty_b82.get("perches", [1]).is_empty(), "fauna crows empty solids is a truthy empty result")
 var crows_one_b82: Dictionary = game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 var one_groups_b82: Array = crows_one_b82.get("groups", [])
 var one_g0_b82: Dictionary = one_groups_b82[0] if one_groups_b82.size() == 1 else {}
 var one_member_b82: Dictionary = one_g0_b82.get("member", {})
 var expect_x_b82: float = 0.0 + (game._hash_v59(0, 0, 43) - 0.5) * 4.0 * 0.5
 var expect_z_b82: float = 0.0 + (game._hash_v59(0, 0, 47) - 0.5) * 4.0 * 0.5
 expect(crows_one_b82.get("ok", false) == true and one_groups_b82.size() == 1 and String(one_g0_b82.get("kind", "?")) == "perch" and String(one_g0_b82.get("key", "?")) == "perch0" and String(one_g0_b82.get("crow_kind", "?")) == "crow" and int(one_g0_b82.get("index", -1)) == 0 and is_equal_approx(float(one_g0_b82.get("rad", -9.0)), 0.3) and one_g0_b82.get("ok", true) == false and is_equal_approx(float(one_g0_b82.get("perch", -9.0)), 8.01) and is_equal_approx(float(one_g0_b82.get("x", -9.0)), expect_x_b82) and is_equal_approx(float(one_g0_b82.get("z", -9.0)), expect_z_b82) and String(one_member_b82.get("kb", "?")) == "crow" and is_equal_approx(float(one_member_b82.get("face", -9.0)), game._hash_v59(int(expect_x_b82), int(expect_z_b82), 51) * 6.283) and is_equal_approx(float(one_member_b82.get("perch_y", -9.0)), 8.01) and one_member_b82.get("has_perch", false) == true and is_equal_approx(float(one_member_b82.get("hx", -9.0)), 0.0) and is_equal_approx(float(one_member_b82.get("hz", -9.0)), 0.0), "fauna crows single valid solid gives perch group with hash offsets face51 and member perch keys")
 var crows_ray_b82: Dictionary = game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_high_b82)
 var ray_groups_b82: Array = crows_ray_b82.get("groups", [])
 var ray_perches_b82: Array = crows_ray_b82.get("perches", [])
 expect(ray_groups_b82.size() == 1 and ray_perches_b82.size() == 1 and is_equal_approx(float((ray_groups_b82[0] as Dictionary).get("perch", -9.0)), 20.01) and is_equal_approx(float((ray_perches_b82[0] as Dictionary).get("y", -9.0)), 20.0), "fauna crows raycast twin above ground plus 2.5 refines the perch height")
 var crows_raylow_b82: Dictionary = game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_low_b82)
 var raylow_groups_b82: Array = crows_raylow_b82.get("groups", [])
 expect(raylow_groups_b82.size() == 1 and is_equal_approx(float((raylow_groups_b82[0] as Dictionary).get("perch", -9.0)), 8.01), "fauna crows raycast twin at or below the find filter keeps the solid top")
 expect(game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_bad_b82).is_empty(), "fauna crows non-numeric raycast twin result gives empty")
 var crows_filters_b82: Dictionary = game._fauna_crows_plan_v82([{"x": 0.0, "z": 0.0, "hw": 4.0, "hd": 4.0}, {"x": 0.0, "z": 0.0, "top": 0.0, "hw": 4.0, "hd": 4.0}, {"x": 0.0, "z": 0.0, "top": 8.0, "hw": 1.6, "hd": 4.0}, {"x": 0.0, "z": 0.0, "top": 8.0, "hw": 9.0, "hd": 4.0}, {"x": 0.0, "z": 0.0, "top": 3.0, "hw": 4.0, "hd": 4.0}, {"x": 0.0, "z": 0.0, "top": 13.1, "hw": 4.0, "hd": 4.0}, {"x": 141.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 expect(crows_filters_b82.get("ok", false) == true and crows_filters_b82.get("groups", [1]).is_empty() and crows_filters_b82.get("perches", [1]).is_empty(), "fauna crows filters skip missing zero top strict extents low high height and far city solids")
 var crows_bounds_b82: Dictionary = game._fauna_crows_plan_v82([{"x": 0.0, "z": 0.0, "top": 13.0, "hw": 4.0, "hd": 4.0}, {"x": 140.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 var bound_vals_b82: Array = []
 for bg_v in (crows_bounds_b82.get("groups", []) as Array):
  bound_vals_b82.append(float((bg_v as Dictionary).get("perch", -9.0)))
 bound_vals_b82.sort()
 expect(bound_vals_b82.size() == 2 and is_equal_approx(float(bound_vals_b82[0]), 8.01) and is_equal_approx(float(bound_vals_b82[1]), 13.01), "fauna crows boundary height 13 and city distance 140 solids are accepted")
 ray_state_b82["n"] = 0
 var crows_space_b82: Dictionary = game._fauna_crows_plan_v82([solid_a_b82, {"x": 5.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_count_b82)
 var space_groups_b82: Array = crows_space_b82.get("groups", [])
 expect(space_groups_b82.size() == 1 and int(ray_state_b82["n"]) == 1 and is_equal_approx(float((space_groups_b82[0] as Dictionary).get("perch", -9.0)), 20.01), "fauna crows centres closer than 28 skip before any raycast twin call")
 var crows_kinds_b82: Dictionary = game._fauna_crows_plan_v82([{"x": 0.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 40.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 80.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 var kind_groups_b82: Array = crows_kinds_b82.get("groups", [])
 var ravens_b82: int = 0
 for kg_v in kind_groups_b82:
  if String((kg_v as Dictionary).get("crow_kind", "")) == "raven":
   ravens_b82 += 1
 expect(kind_groups_b82.size() == 3 and ravens_b82 == 1 and String((kind_groups_b82[0] as Dictionary).get("key", "?")) == "perch0" and String((kind_groups_b82[1] as Dictionary).get("key", "?")) == "perch1" and String((kind_groups_b82[2] as Dictionary).get("key", "?")) == "perch2" and String((kind_groups_b82[2] as Dictionary).get("crow_kind", "?")) == "raven" and int((kind_groups_b82[2] as Dictionary).get("index", -1)) == 2, "fauna crows third accepted group is the raven with sequential perch keys")
 var crows_max_b82: Dictionary = game._fauna_crows_plan_v82([{"x": 0.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 40.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 80.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 120.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 0.0, "z": 40.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 40.0, "z": 40.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 80.0, "z": 40.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 120.0, "z": 40.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 0.0, "z": 80.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 var max_groups_b82: Array = crows_max_b82.get("groups", [])
 expect(max_groups_b82.size() == 7 and crows_max_b82.get("perches", []).size() == 7 and String((max_groups_b82[6] as Dictionary).get("key", "?")) == "perch6", "fauna crows creation stops at seven groups")
 var kind_perches_b82: Array = crows_kinds_b82.get("perches", [])
 var round_ok_b82: bool = kind_perches_b82.size() == kind_groups_b82.size()
 if round_ok_b82:
  for ri2 in range(kind_groups_b82.size()):
   var kg2_b82: Dictionary = kind_groups_b82[ri2]
   var kp2_b82: Dictionary = kind_perches_b82[ri2]
   if String(kp2_b82.get("kind", "?")) != String(kg2_b82.get("crow_kind", "")) or not is_equal_approx(float(kp2_b82.get("x", -9.0)), snappedf(float(kg2_b82.get("x", 0.0)), 0.1)) or not is_equal_approx(float(kp2_b82.get("z", -9.0)), snappedf(float(kg2_b82.get("z", 0.0)), 0.1)) or not is_equal_approx(float(kp2_b82.get("y", -9.0)), snappedf(float(kg2_b82.get("perch", 0.0)) - 0.01, 0.01)):
    round_ok_b82 = false
 expect(round_ok_b82 and kind_groups_b82.size() == 3, "fauna crows perch records mirror the groups with toFixed rounding")
 var sort_key_a_b82: float = game._hash_v59(int(0.0 * 10.0), int(0.0 * 10.0), 41)
 var sort_key_b_b82: float = game._hash_v59(int(40.0 * 10.0), int(0.0 * 10.0), 41)
 var crows_sort_b82: Dictionary = game._fauna_crows_plan_v82([{"x": 0.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 40.0, "z": 0.0, "top": 9.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82)
 var sort_groups_b82: Array = crows_sort_b82.get("groups", [])
 var sort_first_x_b82: float = 0.0 if sort_key_a_b82 < sort_key_b_b82 else 40.0
 expect(sort_groups_b82.size() == 2 and not is_equal_approx(sort_key_a_b82, sort_key_b_b82) and is_equal_approx(float((sort_groups_b82[0] as Dictionary).get("solid_x", -9.0)), sort_first_x_b82), "fauna crows candidates are taken in hash41 sort order")
 expect(game._fauna_crows_plan_v82([{"z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82).is_empty() and game._fauna_crows_plan_v82([{"x": 0.0, "z": 0.0, "top": 8.0, "hw": "wide", "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82).is_empty() and game._fauna_crows_plan_v82([{"x": INF, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82).is_empty(), "fauna crows invalid solid shapes give empty")
 expect(game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 150.0, height_bad_b82, ray_null_b82).is_empty() and game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 150.0, height_b82, ray_null_b82).is_empty() == false and game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(0.0, 0.0), 10.0, height_b82, ray_null_b82).is_empty() and game._fauna_crows_plan_v82([solid_a_b82], true, Vector2(INF, 0.0), 150.0, height_b82, ray_null_b82).is_empty(), "fauna crows invalid height result and city shape give empty")
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and solid_a_b82.size() == 5 and is_equal_approx(float(solid_a_b82["top"]), 8.0) and not solid_a_b82.has("member") and not solid_a_b82.has("perch"), "fauna crows decisions create no nodes leave switches unchanged and originals untouched")
 # Batch 83 (FAUNA node instantiation): inst() node creation from a
 # decided member descriptor into a caller-owned parent (part-002:
 # 1329-1336). The parent here is a temporary test node freed below;
 # no production caller and no switch change.
 var height_b83 := func(x: float, z: float) -> float: return 5.0
 var parent_b83 := Node3D.new()
 var inst_perch_b83: Dictionary = game._fauna_instantiate_v83(one_member_b82, parent_b83)
 var inst_visual_b83: Node3D = inst_perch_b83.get("visual", null) as Node3D
 expect(not inst_perch_b83.is_empty() and inst_visual_b83 != null and inst_visual_b83.get_parent() == parent_b83 and parent_b83.get_child_count() == 1 and inst_perch_b83.get("instantiated", false) == true and String(inst_perch_b83.get("k", "?")) == "crow" and String(inst_perch_b83.get("kb", "?")) == "crow", "fauna instantiation perch crow member creates a node under the caller parent")
 expect(is_equal_approx(float(inst_perch_b83.get("node_y", -9.0)), 8.01) and inst_visual_b83 != null and is_equal_approx(inst_visual_b83.position.x, float(one_member_b82["x"])) and is_equal_approx(inst_visual_b83.position.y, 8.01) and is_equal_approx(inst_visual_b83.position.z, float(one_member_b82["z"])) and is_equal_approx(inst_visual_b83.rotation.y, float(one_member_b82["face"])), "fauna instantiation perch member starts at perch_y with member x z and face")
 expect(inst_visual_b83 != null and inst_visual_b83.visible == false and bool(one_member_b82.get("vis", true)) == false, "fauna instantiation node starts hidden like the source inst")
 var inst_clips_b83: Array = inst_perch_b83.get("clips", [])
 var inst_anim_b83: AnimationPlayer = inst_perch_b83.get("anim", null) as AnimationPlayer
 var inst_expect_clip_b83: String = "Idle" if inst_clips_b83.has("Idle") else (String(inst_clips_b83[0]) if inst_clips_b83.size() > 0 else "")
 expect(inst_anim_b83 != null and inst_clips_b83.size() > 0 and inst_anim_b83.current_animation == inst_expect_clip_b83, "fauna instantiation binds the animation player and plays idle or the first clip fallback")
 expect(not one_member_b82.has("visual") and not one_member_b82.has("anim") and not one_member_b82.has("instantiated") and is_equal_approx(float(one_member_b82.get("perch_y", -9.0)), 8.01), "fauna instantiation leaves the input member dictionary untouched")
 var ground_member_b83: Dictionary = game._fauna_member_v71("chicken", 10.0, 20.0, 10.0, 20.0, height_b83)
 var inst_ground_b83: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b83)
 var ground_visual_b83: Node3D = inst_ground_b83.get("visual", null) as Node3D
 expect(not ground_member_b83.is_empty() and not inst_ground_b83.is_empty() and ground_visual_b83 != null and parent_b83.get_child_count() == 2 and is_equal_approx(float(inst_ground_b83.get("node_y", -9.0)), 5.0) and is_equal_approx(ground_visual_b83.position.y, 5.0) and is_equal_approx(ground_visual_b83.rotation.y, float(ground_member_b83["face"])), "fauna instantiation ground member starts at its caller ground height")
 var badface_b83: Dictionary = ground_member_b83.duplicate()
 badface_b83.erase("face")
 expect(game._fauna_instantiate_v83(badface_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation missing face gives empty and adds nothing")
 var badx_b83: Dictionary = ground_member_b83.duplicate()
 badx_b83["x"] = INF
 expect(game._fauna_instantiate_v83(badx_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation infinite x gives empty and adds nothing")
 var wolf_member_b83: Dictionary = {"k": "wolf", "x": 0.0, "z": 0.0, "y": 0.0, "face": 0.0}
 expect(game._fauna_instantiate_v83(wolf_member_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation wolf kind stays with the deferred wolf pen and adds nothing")
 expect(game._fauna_instantiate_v83(ground_member_b83, null).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation without a parent gives empty")
 var badperch_b83: Dictionary = one_member_b82.duplicate()
 badperch_b83.erase("perch_y")
 expect(game._fauna_instantiate_v83(badperch_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation perch member without perch_y gives empty and adds nothing")
 var badperchflag_b83: Dictionary = one_member_b82.duplicate()
 badperchflag_b83["has_perch"] = "yes"
 expect(game._fauna_instantiate_v83(badperchflag_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation non-bool has_perch gives empty and adds nothing")
 var badkind_b83: Dictionary = ground_member_b83.duplicate()
 badkind_b83.erase("k")
 expect(game._fauna_instantiate_v83(badkind_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation missing kind gives empty and adds nothing")
 var bady_b83: Dictionary = ground_member_b83.duplicate()
 bady_b83["y"] = "high"
 expect(game._fauna_instantiate_v83(bady_b83, parent_b83).is_empty() and parent_b83.get_child_count() == 2, "fauna instantiation non-numeric ground y gives empty and adds nothing")
 var inst_second_b83: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b83)
 var second_visual_b83: Node3D = inst_second_b83.get("visual", null) as Node3D
 expect(second_visual_b83 != null and ground_visual_b83 != null and second_visual_b83 != ground_visual_b83 and parent_b83.get_child_count() == 3, "fauna instantiation of the same member again creates a distinct second node")
 parent_b83.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna instantiation adds no nodes under the game and leaves switches unchanged")
 # Batch 84 (FAUNA instantiated registration): batch-83 inst()
 # outputs registered into caller-owned live list + group
 # (part-002:1334 F.list/grp.mem pushes). No node created here
 # beyond the batch-83 instantiation into a temporary parent.
 var parent_b84 := Node3D.new()
 var inst_perch_b84: Dictionary = game._fauna_instantiate_v83(one_member_b82, parent_b84)
 var perch_visual_b84: Node3D = inst_perch_b84.get("visual", null) as Node3D
 var inst_ground_b84: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b84)
 var ground_visual_b84: Node3D = inst_ground_b84.get("visual", null) as Node3D
 var live_b84: Array = []
 var group_b84: Dictionary = {"kind": "poultry", "key": "test84", "x": 10.0, "z": 20.0, "rad": 5.5, "members": []}
 var reg_ground_b84: Dictionary = game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, group_b84)
 var group_members_b84: Array = group_b84.get("members", [])
 expect(not reg_ground_b84.is_empty() and reg_ground_b84.get("registered", false) == true and String(reg_ground_b84.get("group_key", "?")) == "test84" and live_b84.size() == 1 and group_members_b84.size() == 1 and (live_b84[0] as Dictionary).get("visual", null) == ground_visual_b84 and (group_members_b84[0] as Dictionary).get("visual", null) == ground_visual_b84 and reg_ground_b84.get("visual", null) == ground_visual_b84, "fauna registration appends an instantiated member to the caller live list and members group")
 expect(not inst_ground_b84.has("registered") and not inst_ground_b84.has("group_key") and reg_ground_b84.has("registered") and String(reg_ground_b84.get("k", "?")) == "chicken", "fauna registration returns a registered copy and leaves the instantiated input untouched")
 var crows_group_b84: Dictionary = {"kind": "perch", "key": "perch0", "x": 0.0, "z": 0.0, "rad": 0.3, "member": one_member_b82.duplicate()}
 var reg_perch_b84: Dictionary = game._fauna_register_instantiated_v84(inst_perch_b84, live_b84, crows_group_b84)
 var crows_member_b84: Dictionary = crows_group_b84.get("member", {})
 expect(not reg_perch_b84.is_empty() and live_b84.size() == 2 and String(reg_perch_b84.get("group_key", "?")) == "perch0" and crows_member_b84.get("visual", null) == perch_visual_b84 and crows_member_b84.get("registered", false) == true, "fauna registration replaces the singular perch member descriptor with the registered copy")
 var inst_second_b84: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b84)
 var second_visual_b84: Node3D = inst_second_b84.get("visual", null) as Node3D
 var reg_second_b84: Dictionary = game._fauna_register_instantiated_v84(inst_second_b84, live_b84, group_b84)
 expect(not reg_second_b84.is_empty() and second_visual_b84 != null and second_visual_b84 != ground_visual_b84 and live_b84.size() == 3 and group_members_b84.size() == 2 and reg_second_b84.get("visual", null) == second_visual_b84, "fauna registration accepts a second distinct instantiation of the same descriptor")
 expect(game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects the same visual already in live list and group with nothing appended")
 var fresh_group_b84: Dictionary = {"kind": "poultry", "key": "fresh84", "members": []}
 expect(game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, fresh_group_b84).is_empty() and live_b84.size() == 3 and (fresh_group_b84.get("members", [1]) as Array).is_empty(), "fauna registration rejects a visual present only in the live list and appends to neither side")
 var fresh_live_b84: Array = []
 expect(game._fauna_register_instantiated_v84(inst_ground_b84, fresh_live_b84, group_b84).is_empty() and fresh_live_b84.is_empty() and group_members_b84.size() == 2, "fauna registration rejects a visual present only in the group and appends to neither side")
 expect(game._fauna_register_instantiated_v84(ground_member_b83, live_b84, group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a descriptor that was never instantiated")
 var flag_off_b84: Dictionary = inst_ground_b84.duplicate()
 flag_off_b84["instantiated"] = false
 expect(game._fauna_register_instantiated_v84(flag_off_b84, live_b84, group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects an instantiated flag of false")
 var no_visual_b84: Dictionary = inst_ground_b84.duplicate()
 no_visual_b84.erase("visual")
 expect(game._fauna_register_instantiated_v84(no_visual_b84, live_b84, group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a member without a visual")
 var null_visual_b84: Dictionary = inst_ground_b84.duplicate()
 null_visual_b84["visual"] = null
 expect(game._fauna_register_instantiated_v84(null_visual_b84, live_b84, group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a null visual")
 var orphan_b84 := Node3D.new()
 var orphan_member_b84: Dictionary = inst_ground_b84.duplicate()
 orphan_member_b84["visual"] = orphan_b84
 var orphan_rejected_b84: bool = game._fauna_register_instantiated_v84(orphan_member_b84, live_b84, group_b84).is_empty()
 orphan_b84.free()
 expect(orphan_rejected_b84 and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a parentless visual")
 var nokind_b84: Dictionary = inst_ground_b84.duplicate()
 nokind_b84.erase("k")
 var emptykind_b84: Dictionary = inst_ground_b84.duplicate()
 emptykind_b84["k"] = ""
 expect(game._fauna_register_instantiated_v84(nokind_b84, live_b84, group_b84).is_empty() and game._fauna_register_instantiated_v84(emptykind_b84, live_b84, group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a missing or empty kind")
 var bare_group_b84: Dictionary = {"kind": "poultry", "key": "bare84"}
 var badmembers_group_b84: Dictionary = {"kind": "poultry", "key": "bad84", "members": "nope"}
 expect(game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, bare_group_b84).is_empty() and game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, badmembers_group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a group with neither member slot or a non-array members slot")
 var bothof_group_b84: Dictionary = {"kind": "perch", "key": "both84", "members": [], "member": {}}
 var badmember_group_b84: Dictionary = {"kind": "perch", "key": "bad85", "member": "nope"}
 expect(game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, bothof_group_b84).is_empty() and game._fauna_register_instantiated_v84(inst_ground_b84, live_b84, badmember_group_b84).is_empty() and live_b84.size() == 3 and group_members_b84.size() == 2, "fauna registration rejects a group with both member slots or a non-dictionary singular slot")
 parent_b84.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna registration adds no nodes under the game and leaves switches unchanged")
 # Batch 85 (FAUNA group spawn wiring): decided farm/perch group
 # plans fed through batch-83 instantiation into batch-84
 # registration in caller-owned containers (part-002:1334/1354).
 # The parent is a temporary test node freed below; no production
 # caller and no switch change.
 var parent_b85 := Node3D.new()
 var live_b85: Array = []
 var chicken_b85: Dictionary = game._fauna_member_v71("chicken", 12.0, 22.0, 10.0, 20.0, height_b83)
 var group_b85: Dictionary = {"kind": "poultry", "key": "test85", "x": 10.0, "z": 20.0, "rad": 5.5, "members": [ground_member_b83.duplicate(), chicken_b85.duplicate()]}
 var spawn_b85: Dictionary = game._fauna_spawn_group_v85(group_b85, live_b85, parent_b85)
 var spawn_members_b85: Array = group_b85.get("members", [])
 var spawn_ret_b85: Array = spawn_b85.get("members", [])
 var spawn_vis0_b85: Node = null
 var spawn_vis1_b85: Node = null
 if spawn_ret_b85.size() == 2:
  spawn_vis0_b85 = (spawn_ret_b85[0] as Dictionary).get("visual", null) as Node
  spawn_vis1_b85 = (spawn_ret_b85[1] as Dictionary).get("visual", null) as Node
 expect(not spawn_b85.is_empty() and int(spawn_b85.get("count", -1)) == 2 and String(spawn_b85.get("group_key", "?")) == "test85" and parent_b85.get_child_count() == 2 and live_b85.size() == 2 and spawn_members_b85.size() == 2 and spawn_ret_b85.size() == 2 and spawn_vis0_b85 != null and spawn_vis1_b85 != null and spawn_vis0_b85 != spawn_vis1_b85 and spawn_vis0_b85.get_parent() == parent_b85 and spawn_vis1_b85.get_parent() == parent_b85 and (spawn_ret_b85[0] as Dictionary).get("registered", false) == true and (spawn_ret_b85[1] as Dictionary).get("registered", false) == true and String((spawn_ret_b85[0] as Dictionary).get("group_key", "?")) == "test85" and (live_b85[0] as Dictionary).get("visual", null) == spawn_vis0_b85 and (live_b85[1] as Dictionary).get("visual", null) == spawn_vis1_b85 and (spawn_members_b85[0] as Dictionary).get("visual", null) == spawn_vis0_b85 and (spawn_members_b85[1] as Dictionary).get("visual", null) == spawn_vis1_b85, "fauna group spawn instantiates and registers a members group into caller live list and parent")
 expect(not ground_member_b83.has("visual") and not ground_member_b83.has("instantiated") and not ground_member_b83.has("registered") and not chicken_b85.has("visual") and not chicken_b85.has("instantiated") and not chicken_b85.has("registered") and spawn_vis0_b85 != null and is_equal_approx(float((spawn_ret_b85[0] as Dictionary).get("node_y", -9.0)), 5.0) and is_equal_approx(spawn_vis0_b85.position.y, 5.0) and String((spawn_ret_b85[0] as Dictionary).get("k", "?")) == "chicken", "fauna group spawn leaves input descriptors untouched and starts ground members at caller height")
 var perch_group_b85: Dictionary = {"kind": "perch", "key": "perch0", "x": 0.0, "z": 0.0, "rad": 0.3, "member": one_member_b82.duplicate()}
 var spawn_perch_b85: Dictionary = game._fauna_spawn_group_v85(perch_group_b85, live_b85, parent_b85)
 var perch_member_b85: Dictionary = perch_group_b85.get("member", {})
 var perch_visual_b85: Node3D = perch_member_b85.get("visual", null) as Node3D
 expect(not spawn_perch_b85.is_empty() and int(spawn_perch_b85.get("count", -1)) == 1 and parent_b85.get_child_count() == 3 and live_b85.size() == 3 and perch_visual_b85 != null and perch_member_b85.get("visual", null) == perch_visual_b85 and perch_member_b85.get("registered", false) == true and String(perch_member_b85.get("group_key", "?")) == "perch0" and is_equal_approx(float(perch_member_b85.get("node_y", -9.0)), 8.01) and is_equal_approx(perch_visual_b85.position.y, 8.01) and perch_visual_b85.visible == false and (live_b85[2] as Dictionary).get("visual", null) == perch_visual_b85, "fauna group spawn spawns a singular perch group registered at perch_y hidden")
 var group_b85b: Dictionary = {"kind": "poultry", "key": "test85b", "members": [ground_member_b83.duplicate()]}
 var spawn_b85b: Dictionary = game._fauna_spawn_group_v85(group_b85b, live_b85, parent_b85)
 var members_b85b: Array = group_b85b.get("members", [])
 var vis_b85b: Node = (members_b85b[0] as Dictionary).get("visual", null) as Node if members_b85b.size() == 1 else null
 expect(not spawn_b85b.is_empty() and int(spawn_b85b.get("count", -1)) == 1 and parent_b85.get_child_count() == 4 and live_b85.size() == 4 and members_b85b.size() == 1 and vis_b85b != null and vis_b85b != spawn_vis0_b85 and String((members_b85b[0] as Dictionary).get("group_key", "?")) == "test85b", "fauna group spawn of the same descriptor again creates a distinct registered node")
 var empty_group_b85: Dictionary = {"kind": "poultry", "key": "empty85", "members": []}
 var spawn_empty_b85: Dictionary = game._fauna_spawn_group_v85(empty_group_b85, live_b85, parent_b85)
 expect(not spawn_empty_b85.is_empty() and int(spawn_empty_b85.get("count", -1)) == 0 and (spawn_empty_b85.get("members", [1]) as Array).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn empty members group is a valid no-op spawn")
 var badface_b85: Dictionary = ground_member_b83.duplicate()
 badface_b85.erase("face")
 var bad_group_b85: Dictionary = {"kind": "poultry", "key": "bad85x", "members": [ground_member_b83.duplicate(), badface_b85]}
 var bad_members_b85: Array = bad_group_b85.get("members", [])
 expect(game._fauna_spawn_group_v85(bad_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4 and bad_members_b85.size() == 2 and not (bad_members_b85[0] as Dictionary).has("visual") and not (bad_members_b85[0] as Dictionary).has("registered"), "fauna group spawn missing face in any member gives empty spawns nothing and leaves group untouched")
 var wolf_group_b85: Dictionary = {"kind": "wolf", "key": "wolf85", "members": [{"k": "wolf", "x": 0.0, "z": 0.0, "y": 0.0, "face": 0.0}]}
 expect(game._fauna_spawn_group_v85(wolf_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4 and (wolf_group_b85.get("members", []) as Array).size() == 1, "fauna group spawn wolf kind stays with the deferred wolf pen and spawns nothing")
 var null_parent_group_b85: Dictionary = {"kind": "poultry", "key": "null85", "members": [ground_member_b83.duplicate()]}
 var null_parent_members_b85: Array = null_parent_group_b85.get("members", [])
 expect(game._fauna_spawn_group_v85(null_parent_group_b85, live_b85, null).is_empty() and live_b85.size() == 4 and null_parent_members_b85.size() == 1 and not (null_parent_members_b85[0] as Dictionary).has("visual"), "fauna group spawn without a parent gives empty and leaves group untouched")
 var both_group_b85: Dictionary = {"kind": "perch", "key": "both85", "members": [], "member": {}}
 expect(game._fauna_spawn_group_v85(both_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects a group with both member slots")
 var bare_group_b85: Dictionary = {"kind": "poultry", "key": "bare85"}
 var badmembers_group_b85: Dictionary = {"kind": "poultry", "key": "bad85m", "members": "nope"}
 expect(game._fauna_spawn_group_v85(bare_group_b85, live_b85, parent_b85).is_empty() and game._fauna_spawn_group_v85(badmembers_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects a group with neither member slot or a non-array members slot")
 var already_b85: Dictionary = ground_member_b83.duplicate()
 already_b85["instantiated"] = true
 var already_group_b85: Dictionary = {"kind": "poultry", "key": "already85", "members": [already_b85]}
 expect(game._fauna_spawn_group_v85(already_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects an already instantiated descriptor")
 var infx_b85: Dictionary = ground_member_b83.duplicate()
 infx_b85["x"] = INF
 var infx_group_b85: Dictionary = {"kind": "poultry", "key": "infx85", "members": [infx_b85]}
 expect(game._fauna_spawn_group_v85(infx_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects an infinite x descriptor")
 var badperch_b85: Dictionary = one_member_b82.duplicate()
 badperch_b85.erase("perch_y")
 var badperch_group_b85: Dictionary = {"kind": "perch", "key": "badperch85", "member": badperch_b85}
 expect(game._fauna_spawn_group_v85(badperch_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects a perch member without perch_y")
 var badflag_b85: Dictionary = one_member_b82.duplicate()
 badflag_b85["has_perch"] = "yes"
 var badflag_group_b85: Dictionary = {"kind": "perch", "key": "badflag85", "member": badflag_b85}
 expect(game._fauna_spawn_group_v85(badflag_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects a non-bool has_perch")
 var badkey_group_b85: Dictionary = {"kind": "poultry", "key": 85, "members": [ground_member_b83.duplicate()]}
 expect(game._fauna_spawn_group_v85(badkey_group_b85, live_b85, parent_b85).is_empty() and parent_b85.get_child_count() == 4 and live_b85.size() == 4, "fauna group spawn rejects a non-string group key")
 parent_b85.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna group spawn adds no nodes under the game and leaves switches unchanged")
 # Batch 86 (FAUNA killGroup removal): a spawned+registered
 # group (batch-85 output) killed from caller-owned containers
 # (part-002:1357) - dead flag, member visuals freed, live list
 # and groups list spliced, sibling group untouched. The parent
 # is a temporary test node freed below; no production caller
 # and no switch change.
 var parent_b86 := Node3D.new()
 var live_b86: Array = []
 var groups_b86: Array = []
 var group_b86: Dictionary = {"kind": "poultry", "key": "test86", "x": 10.0, "z": 20.0, "rad": 5.5, "members": [ground_member_b83.duplicate(), ground_member_b83.duplicate()]}
 var spawn_b86: Dictionary = game._fauna_spawn_group_v85(group_b86, live_b86, parent_b86)
 groups_b86.append(group_b86)
 var members_b86a: Array = group_b86.get("members", [])
 var vis_a1_b86: Node = (members_b86a[0] as Dictionary).get("visual", null) as Node if members_b86a.size() == 2 else null
 var vis_a2_b86: Node = (members_b86a[1] as Dictionary).get("visual", null) as Node if members_b86a.size() == 2 else null
 var group_b86b: Dictionary = {"kind": "poultry", "key": "test86b", "members": [ground_member_b83.duplicate()]}
 var spawn_b86b: Dictionary = game._fauna_spawn_group_v85(group_b86b, live_b86, parent_b86)
 groups_b86.append(group_b86b)
 var members_b86b: Array = group_b86b.get("members", [])
 var vis_b_b86: Node = (members_b86b[0] as Dictionary).get("visual", null) as Node if members_b86b.size() == 1 else null
 var perch_group_b86: Dictionary = {"kind": "perch", "key": "perch86", "x": 0.0, "z": 0.0, "rad": 0.3, "member": one_member_b82.duplicate()}
 var spawn_perch_b86: Dictionary = game._fauna_spawn_group_v85(perch_group_b86, live_b86, parent_b86)
 groups_b86.append(perch_group_b86)
 var perch_member_b86: Dictionary = perch_group_b86.get("member", {})
 var vis_c_b86: Node = perch_member_b86.get("visual", null) as Node
 var kill_a_b86: Dictionary = game._fauna_kill_group_v86(group_b86, live_b86, groups_b86)
 expect(not spawn_b86.is_empty() and not spawn_b86b.is_empty() and not spawn_perch_b86.is_empty() and parent_b86.get_child_count() == 2 and live_b86.size() == 2 and groups_b86.size() == 2 and not kill_a_b86.is_empty() and kill_a_b86.get("dead", false) == true and int(kill_a_b86.get("removed", -1)) == 2 and String(kill_a_b86.get("group_key", "?")) == "test86" and (kill_a_b86.get("members", [1]) as Array).is_empty(), "fauna kill group removes a spawned members group from caller containers and reports the removal")
 expect(group_b86.get("dead", false) == true and (group_b86.get("members", [1]) as Array).is_empty(), "fauna kill group marks the group dead and clears its members like g.mem.length=0")
 expect(live_b86.size() == 2 and (live_b86[0] as Dictionary).get("visual", null) == vis_b_b86 and (live_b86[1] as Dictionary).get("visual", null) == vis_c_b86, "fauna kill group splices only the killed members out of the caller live list")
 expect(parent_b86.get_child_count() == 2 and vis_b_b86 != null and vis_b_b86.get_parent() == parent_b86 and vis_c_b86 != null and vis_c_b86.get_parent() == parent_b86, "fauna kill group frees only the killed visuals from the parent")
 expect(groups_b86.size() == 2 and String((groups_b86[0] as Dictionary).get("key", "?")) == "test86b" and String((groups_b86[1] as Dictionary).get("key", "?")) == "perch86", "fauna kill group splices the killed group out of the caller groups list")
 expect(not is_instance_valid(vis_a1_b86) and not is_instance_valid(vis_a2_b86) and vis_b_b86 != null and is_instance_valid(vis_b_b86), "fauna kill group freed visuals are invalid while the sibling visual stays valid")
 var kill_c_b86: Dictionary = game._fauna_kill_group_v86(perch_group_b86, live_b86, groups_b86)
 expect(not kill_c_b86.is_empty() and kill_c_b86.get("dead", false) == true and int(kill_c_b86.get("removed", -1)) == 1 and String(kill_c_b86.get("group_key", "?")) == "perch86", "fauna kill group removes a spawned singular perch group and reports one removal")
 expect(perch_group_b86.get("dead", false) == true and not perch_group_b86.has("member"), "fauna kill group marks the singular group dead and erases its member slot")
 expect(live_b86.size() == 1 and parent_b86.get_child_count() == 1 and groups_b86.size() == 1 and String((groups_b86[0] as Dictionary).get("key", "?")) == "test86b" and not is_instance_valid(vis_c_b86) and vis_b_b86 != null and is_instance_valid(vis_b_b86) and vis_b_b86.get_parent() == parent_b86, "fauna kill group leaves the sibling group, live list, parent and groups list with only that sibling")
 var both_group_b86: Dictionary = {"kind": "perch", "key": "both86", "members": members_b86b.duplicate(), "member": {}}
 expect(game._fauna_kill_group_v86(both_group_b86, live_b86, groups_b86).is_empty() and live_b86.size() == 1 and parent_b86.get_child_count() == 1 and groups_b86.size() == 1 and vis_b_b86 != null and is_instance_valid(vis_b_b86), "fauna kill group rejects a group with both member slots and changes nothing")
 var badkey_group_b86: Dictionary = {"kind": "poultry", "key": 86, "members": members_b86b.duplicate()}
 expect(game._fauna_kill_group_v86(badkey_group_b86, live_b86, groups_b86).is_empty() and live_b86.size() == 1 and parent_b86.get_child_count() == 1 and vis_b_b86 != null and is_instance_valid(vis_b_b86), "fauna kill group rejects a non-string group key and changes nothing")
 expect(game._fauna_kill_group_v86(group_b86, live_b86, groups_b86).is_empty() and live_b86.size() == 1 and parent_b86.get_child_count() == 1 and groups_b86.size() == 1, "fauna kill group rejects an already dead group and changes nothing")
 var unreg_group_b86: Dictionary = {"kind": "poultry", "key": "unreg86", "members": [ground_member_b83.duplicate()]}
 expect(game._fauna_kill_group_v86(unreg_group_b86, live_b86, groups_b86).is_empty() and live_b86.size() == 1 and parent_b86.get_child_count() == 1 and groups_b86.size() == 1, "fauna kill group rejects a never-registered uninstantiated member and changes nothing")
 var dup_group_b86: Dictionary = {"kind": "poultry", "key": "dup86", "members": [members_b86b[0], members_b86b[0]]}
 expect(game._fauna_kill_group_v86(dup_group_b86, live_b86, groups_b86).is_empty() and live_b86.size() == 1 and parent_b86.get_child_count() == 1 and vis_b_b86 != null and is_instance_valid(vis_b_b86) and vis_b_b86.get_parent() == parent_b86, "fauna kill group rejects a duplicate visual in the group and changes nothing")
 var nodict_group_b86: Dictionary = {"kind": "poultry", "key": "nodict86", "members": [42]}
 var bare_group_b86: Dictionary = {"kind": "poultry", "key": "bare86"}
 expect(game._fauna_kill_group_v86(nodict_group_b86, live_b86, groups_b86).is_empty() and game._fauna_kill_group_v86(bare_group_b86, live_b86, groups_b86).is_empty() and live_b86.size() == 1 and parent_b86.get_child_count() == 1 and groups_b86.size() == 1, "fauna kill group rejects a non-dictionary member or a group with neither member slot")
 parent_b86.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna kill group adds no nodes under the game and leaves switches unchanged")
 # Batch 87 (FAUNA manage live wiring): a batch-72 manage plan
 # plus caller-decided spawn groups applied to a caller-owned
 # live map through batch-85 spawn and batch-86 kill, in source
 # order (part-002:1429-1440). The parent is a temporary test
 # node freed below; no production caller and no switch change.
 var wild_empty_b87 := func(i: int, j: int) -> Array: return []
 var parent_b87 := Node3D.new()
 var live_b87: Array = []
 var groups_b87: Array = []
 var live_map_b87: Dictionary = {}
 var manage_a_b87: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 300.0), [], true, false, true, true, wild_mix_b72)
 var farm_group_b87: Dictionary = {"kind": "poultry", "key": "v11poultry", "x": 100.0, "z": 0.0, "rad": 5.5, "k2": true, "members": [ground_member_b83.duplicate(), ground_member_b83.duplicate()]}
 var city_group_b87: Dictionary = {"kind": "poultry", "key": "citypoultry", "x": 0.0, "z": 300.0, "rad": 5.5, "k2": true, "members": [ground_member_b83.duplicate()]}
 var perch_group_b87: Dictionary = {"kind": "perch", "key": "perch0", "x": 0.0, "z": 0.0, "rad": 0.3, "member": one_member_b82.duplicate()}
 var peacock_member_b87: Dictionary = game._fauna_member_v71("peacock", 4.0, -70.0, 0.0, -78.0, height_b83)
 var peacock_group_b87: Dictionary = {"kind": "peacock", "key": "pea215", "x": 0.0, "z": -78.0, "rad": 3.5, "k2": true, "members": [peacock_member_b87]}
 var deer_member_b87: Dictionary = game._fauna_member_v71("deer", 100.0, 3.0, 100.0, 0.0, height_b83)
 var wild_group_b87: Dictionary = {"kind": "deer", "key": "W0,0:0", "x": 100.0, "z": 0.0, "rad": 14.0, "members": [deer_member_b87]}
 var spawn_groups_b87: Dictionary = {"V11": [farm_group_b87], "C": [city_group_b87], "K": [perch_group_b87], "P": [peacock_group_b87], "W0,0:0": [wild_group_b87]}
 var apply_a_b87: Dictionary = game._fauna_manage_apply_v87(manage_a_b87, spawn_groups_b87, live_map_b87, live_b87, groups_b87, parent_b87)
 var farm_members_b87: Array = farm_group_b87.get("members", [])
 var city_members_b87: Array = city_group_b87.get("members", [])
 var peacock_members_b87: Array = peacock_group_b87.get("members", [])
 var wild_members_b87: Array = wild_group_b87.get("members", [])
 var perch_member_b87: Dictionary = perch_group_b87.get("member", {})
 var vis_farm0_b87: Node = (farm_members_b87[0] as Dictionary).get("visual", null) as Node if farm_members_b87.size() == 2 else null
 var vis_farm1_b87: Node = (farm_members_b87[1] as Dictionary).get("visual", null) as Node if farm_members_b87.size() == 2 else null
 var vis_city_b87: Node = (city_members_b87[0] as Dictionary).get("visual", null) as Node if city_members_b87.size() == 1 else null
 var vis_perch_b87: Node = perch_member_b87.get("visual", null) as Node
 var vis_peacock_b87: Node = (peacock_members_b87[0] as Dictionary).get("visual", null) as Node if peacock_members_b87.size() == 1 else null
 var vis_deer_b87: Node = (wild_members_b87[0] as Dictionary).get("visual", null) as Node if wild_members_b87.size() == 1 else null
 expect(not manage_a_b87.is_empty() and manage_a_b87.get("spawn_farms", []) == ["V11"] and manage_a_b87.get("spawn_city", false) == true and manage_a_b87.get("spawn_crows", false) == true and manage_a_b87.get("spawn_peacocks", false) == true and manage_a_b87.get("spawn_wild", []) == ["W0,0:0"] and not apply_a_b87.is_empty() and apply_a_b87.get("spawned", []) == ["V11", "C", "K", "P", "W0,0:0"] and (apply_a_b87.get("removed", [1]) as Array).is_empty() and int(apply_a_b87.get("spawned_groups", -1)) == 5 and int(apply_a_b87.get("spawned_members", -1)) == 6 and int(apply_a_b87.get("removed_members", -1)) == 0, "fauna manage apply spawns farm city crows peacocks and wild keys in source order from the batch-72 plan")
 expect(live_map_b87.size() == 5 and live_b87.size() == 6 and groups_b87.size() == 5 and parent_b87.get_child_count() == 6 and live_map_b87.has("V11") and live_map_b87.has("C") and live_map_b87.has("K") and live_map_b87.has("P") and live_map_b87.has("W0,0:0"), "fauna manage apply sets the live map live list groups list and parent to the spawned keys only")
 expect(vis_farm0_b87 != null and vis_farm1_b87 != null and vis_farm0_b87 != vis_farm1_b87 and vis_farm0_b87.get_parent() == parent_b87 and vis_farm1_b87.get_parent() == parent_b87 and vis_city_b87 != null and vis_city_b87.get_parent() == parent_b87 and vis_perch_b87 != null and vis_perch_b87.get_parent() == parent_b87 and vis_peacock_b87 != null and vis_peacock_b87.get_parent() == parent_b87 and vis_deer_b87 != null and vis_deer_b87.get_parent() == parent_b87, "fauna manage apply parents distinct spawned visuals for every spawned group")
 expect(farm_members_b87.size() == 2 and (farm_members_b87[0] as Dictionary).get("registered", false) == true and String((farm_members_b87[0] as Dictionary).get("group_key", "?")) == "v11poultry" and is_equal_approx(float((farm_members_b87[0] as Dictionary).get("node_y", -9.0)), 5.0) and perch_member_b87.get("registered", false) == true and String(perch_member_b87.get("group_key", "?")) == "perch0" and is_equal_approx(float(perch_member_b87.get("node_y", -9.0)), 8.01) and vis_perch_b87.visible == false and String((peacock_members_b87[0] as Dictionary).get("k", "?")) == "peacock" and String((wild_members_b87[0] as Dictionary).get("k", "?")) == "deer", "fauna manage apply registers spawned members with their group keys heights and perch placement")
 expect(String((groups_b87[0] as Dictionary).get("key", "?")) == "v11poultry" and String((groups_b87[1] as Dictionary).get("key", "?")) == "citypoultry" and String((groups_b87[2] as Dictionary).get("key", "?")) == "perch0" and String((groups_b87[3] as Dictionary).get("key", "?")) == "pea215" and String((groups_b87[4] as Dictionary).get("key", "?")) == "W0,0:0" and (live_map_b87["V11"] as Array).size() == 1 and (live_map_b87["V11"] as Array)[0] == farm_group_b87 and (live_map_b87["K"] as Array)[0] == perch_group_b87 and (live_map_b87["W0,0:0"] as Array)[0] == wild_group_b87, "fauna manage apply appends the same group dictionaries to the groups list and live map in spawn order")
 var stray_group_b87: Dictionary = {"kind": "poultry", "key": "v44poultry", "members": [ground_member_b83.duplicate()]}
 var spawn_stray_b87: Dictionary = game._fauna_spawn_group_v85(stray_group_b87, live_b87, parent_b87)
 groups_b87.append(stray_group_b87)
 live_map_b87["V44"] = [stray_group_b87]
 var stray_members_b87: Array = stray_group_b87.get("members", [])
 var vis_stray_b87: Node = (stray_members_b87[0] as Dictionary).get("visual", null) as Node if stray_members_b87.size() == 1 else null
 var manage_b_b87: Dictionary = game._fauna_manage_plan_v72(Vector2(0.0, 0.0), villages_b72, Vector2(0.0, 10000.0), ["V11", "V44", "C", "K", "P", "W0,0:0"], true, false, true, true, wild_empty_b87)
 var counts_before_b_b87: Array = [parent_b87.get_child_count(), live_b87.size(), groups_b87.size(), live_map_b87.size()]
 var apply_b_b87: Dictionary = game._fauna_manage_apply_v87(manage_b_b87, {}, live_map_b87, live_b87, groups_b87, parent_b87)
 expect(not spawn_stray_b87.is_empty() and counts_before_b_b87 == [7, 7, 6, 6] and manage_b_b87.get("remove", []) == ["V44", "C", "K", "P", "W0,0:0"] and not apply_b_b87.is_empty() and (apply_b_b87.get("spawned", [1]) as Array).is_empty() and apply_b_b87.get("removed", []) == ["V44", "C", "K", "P", "W0,0:0"] and int(apply_b_b87.get("removed_members", -1)) == 5 and int(apply_b_b87.get("spawned_members", -1)) == 0, "fauna manage apply removes every unwanted live key in live order through kill-group wiring")
 expect(live_map_b87.size() == 1 and live_map_b87.has("V11") and not live_map_b87.has("V44") and not live_map_b87.has("C") and not live_map_b87.has("K") and not live_map_b87.has("P") and not live_map_b87.has("W0,0:0") and groups_b87.size() == 1 and groups_b87[0] == farm_group_b87 and live_b87.size() == 2 and parent_b87.get_child_count() == 2, "fauna manage apply erases removed keys from the live map groups list live list and parent leaving only the wanted farm")
 expect(vis_farm0_b87 != null and is_instance_valid(vis_farm0_b87) and vis_farm0_b87.get_parent() == parent_b87 and vis_farm1_b87 != null and is_instance_valid(vis_farm1_b87) and vis_farm1_b87.get_parent() == parent_b87 and not is_instance_valid(vis_stray_b87) and not is_instance_valid(vis_city_b87) and not is_instance_valid(vis_perch_b87) and not is_instance_valid(vis_peacock_b87) and not is_instance_valid(vis_deer_b87), "fauna manage apply frees only the removed groups visuals while the wanted farm visuals stay parented")
 var plan_v11_b87: Dictionary = {"want": ["V11"], "spawn_farms": ["V11"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var plan_v22_b87: Dictionary = {"want": ["V22"], "spawn_farms": ["V22"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var fresh_v11_group_b87: Dictionary = {"kind": "poultry", "key": "fresh11", "members": [ground_member_b83.duplicate()]}
 var fresh_v22_group_b87: Dictionary = {"kind": "poultry", "key": "fresh22", "members": [ground_member_b83.duplicate()]}
 expect(game._fauna_manage_apply_v87(plan_v11_b87, {"V11": [fresh_v11_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_v22_b87, {}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and live_map_b87.size() == 1 and live_b87.size() == 2 and groups_b87.size() == 1 and parent_b87.get_child_count() == 2, "fauna manage apply rejects a spawn key already live and a missing spawn groups entry changing nothing")
 var plan_rm_b87: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": ["ZZ"]}
 var fresh_v33_group_b87: Dictionary = {"kind": "poultry", "key": "fresh33", "members": [ground_member_b83.duplicate()]}
 expect(game._fauna_manage_apply_v87(plan_v22_b87, {"V22": [fresh_v22_group_b87], "V33": [fresh_v33_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_rm_b87, {}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and live_map_b87.size() == 1 and live_b87.size() == 2 and groups_b87.size() == 1 and parent_b87.get_child_count() == 2, "fauna manage apply rejects an extra spawn groups entry and a remove key that is not live changing nothing")
 var plan_badflag_b87: Dictionary = {"want": ["C"], "spawn_farms": [], "spawn_city": "yes", "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var plan_dupwant_b87: Dictionary = {"want": ["V11", "V11"], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var plan_unwanted_b87: Dictionary = {"want": ["V11"], "spawn_farms": ["V22"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 expect(game._fauna_manage_apply_v87({}, {}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_badflag_b87, {}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_dupwant_b87, {}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_unwanted_b87, {"V22": [fresh_v22_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and live_map_b87.size() == 1 and live_b87.size() == 2 and parent_b87.get_child_count() == 2, "fauna manage apply rejects a malformed plan non-bool flag duplicate want and unwanted spawn key changing nothing")
 var badface_b87: Dictionary = ground_member_b83.duplicate()
 badface_b87.erase("face")
 var badface_group_b87: Dictionary = {"kind": "poultry", "key": "badface87", "members": [badface_b87]}
 expect(game._fauna_manage_apply_v87(plan_v22_b87, {"V22": [badface_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and live_map_b87.size() == 1 and live_b87.size() == 2 and groups_b87.size() == 1 and parent_b87.get_child_count() == 2 and not (badface_group_b87.get("members", []) as Array)[0].has("visual"), "fauna manage apply rejects a spawn descriptor missing face before creating any node")
 var wolf_group_b87: Dictionary = {"kind": "wolf", "key": "wolf87", "members": [{"k": "wolf", "x": 0.0, "z": 0.0, "y": 0.0, "face": 0.0}]}
 var fresh_v22_group2_b87: Dictionary = {"kind": "poultry", "key": "fresh22b", "members": [ground_member_b83.duplicate()]}
 expect(game._fauna_manage_apply_v87(plan_v22_b87, {"V22": [wolf_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_v22_b87, {"V22": [fresh_v22_group2_b87]}, live_map_b87, live_b87, groups_b87, null).is_empty() and live_map_b87.size() == 1 and live_b87.size() == 2 and groups_b87.size() == 1 and parent_b87.get_child_count() == 2, "fauna manage apply keeps wolf kinds in the deferred pen and rejects a null parent changing nothing")
 var both_group_b87: Dictionary = {"kind": "perch", "key": "both87", "members": [], "member": {}}
 var dup_group_b87: Dictionary = {"kind": "poultry", "key": "dup87", "members": [ground_member_b83.duplicate()]}
 var plan_two_b87: Dictionary = {"want": ["V22", "V23"], "spawn_farms": ["V22", "V23"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 expect(game._fauna_manage_apply_v87(plan_v22_b87, {"V22": [both_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_v22_b87, {"V22": "nope"}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and game._fauna_manage_apply_v87(plan_two_b87, {"V22": [dup_group_b87], "V23": [dup_group_b87]}, live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and live_map_b87.size() == 1 and live_b87.size() == 2 and parent_b87.get_child_count() == 2, "fauna manage apply rejects a both-slots group a non-array spawn entry and the same spawn group under two keys changing nothing")
 var unreg_group_b87: Dictionary = {"kind": "poultry", "key": "unreg87", "members": [ground_member_b83.duplicate()]}
 var bad_live_map_b87: Dictionary = {"X9": [unreg_group_b87]}
 var plan_x9_b87: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": ["X9"]}
 var int_live_map_b87: Dictionary = {7: []}
 var plan_empty_b87: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 expect(game._fauna_manage_apply_v87(plan_x9_b87, {}, bad_live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and bad_live_map_b87.size() == 1 and game._fauna_manage_apply_v87(plan_empty_b87, {}, int_live_map_b87, live_b87, groups_b87, parent_b87).is_empty() and int_live_map_b87.size() == 1 and live_map_b87.size() == 1 and live_b87.size() == 2 and parent_b87.get_child_count() == 2, "fauna manage apply rejects an unregistered removal group and a non-string live map key changing nothing")
 # Batch 88 (FAUNA tick manage timing): the batch-76 prologue
 # spT decision composed with the batch-87 live manage() apply
 # (part-002:1524): manage() runs only when sp_t expires, timers
 # stay caller-owned through the returned *_after values, and a
 # non-due tick never consults the manage inputs. Temporary
 # parent only; no production caller and no switch change.
 var parent_b88 := Node3D.new()
 var live_b88: Array = []
 var groups_b88: Array = []
 var live_map_b88: Dictionary = {}
 var plan_spawn_b88: Dictionary = {"want": ["V22"], "spawn_farms": ["V22"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var plan_empty_b88: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var plan_remove_b88: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": ["V22"]}
 var group_g1_b88: Dictionary = {"kind": "poultry", "key": "tick22", "members": [ground_member_b83.duplicate()]}
 var member_g1_b88: Dictionary = (group_g1_b88.get("members", []) as Array)[0]
 var spawn_g1_b88: Dictionary = {"V22": [group_g1_b88]}
 var notdue_b88: Dictionary = game._fauna_manage_tick_v88(true, true, true, 2000.0, false, 0.5, 0.5, 0.1, false, plan_spawn_b88, spawn_g1_b88, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(not notdue_b88.is_empty() and String(notdue_b88.get("phase", "?")) == "run" and notdue_b88.get("manage_ran", true) == false and is_equal_approx(float(notdue_b88.get("sp_t_after", -9.0)), 0.4) and is_equal_approx(float(notdue_b88.get("vis_t_after", -9.0)), 0.4) and (notdue_b88.get("spawned", [1]) as Array).is_empty() and int(notdue_b88.get("spawned_groups", -1)) == 0 and int(notdue_b88.get("spawned_members", -1)) == 0 and live_map_b88.is_empty() and live_b88.is_empty() and groups_b88.is_empty() and parent_b88.get_child_count() == 0 and not member_g1_b88.has("visual"), "fauna manage tick not-due run tick returns timers and spawns nothing leaving the decided group pristine")
 var waitload_b88: Dictionary = game._fauna_manage_tick_v88(false, false, true, 0.0, false, 0.0, 0.3, 0.1, false, plan_spawn_b88, spawn_g1_b88, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(not waitload_b88.is_empty() and String(waitload_b88.get("phase", "?")) == "wait_load" and waitload_b88.get("started_after", true) == false and waitload_b88.get("manage_ran", true) == false and is_equal_approx(float(waitload_b88.get("sp_t_after", -9.0)), 0.0) and is_equal_approx(float(waitload_b88.get("vis_t_after", -9.0)), 0.3) and live_map_b88.is_empty() and live_b88.is_empty() and parent_b88.get_child_count() == 0 and not member_g1_b88.has("visual"), "fauna manage tick wait-load tick starts nothing runs no manage and keeps timers unchanged")
 var waitlazy_b88: Dictionary = game._fauna_manage_tick_v88(true, true, true, 100.0, false, 0.0, 0.3, 0.1, false, plan_spawn_b88, spawn_g1_b88, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(not waitlazy_b88.is_empty() and String(waitlazy_b88.get("phase", "?")) == "wait_lazy" and waitlazy_b88.get("started_after", false) == true and waitlazy_b88.get("manage_ran", true) == false and is_equal_approx(float(waitlazy_b88.get("sp_t_after", -9.0)), 0.0) and live_map_b88.is_empty() and live_b88.is_empty() and parent_b88.get_child_count() == 0, "fauna manage tick lazy-window tick runs no manage even at zero sp_t and keeps timers unchanged")
 var startnow_b88: Dictionary = game._fauna_manage_tick_v88(false, true, true, 0.0, false, 0.0, 0.3, 0.1, false, plan_spawn_b88, spawn_g1_b88, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(not startnow_b88.is_empty() and String(startnow_b88.get("phase", "?")) == "start_now" and startnow_b88.get("started_after", false) == true and startnow_b88.get("manage_ran", true) == false and is_equal_approx(float(startnow_b88.get("sp_t_after", -9.0)), 0.0) and live_map_b88.is_empty() and live_b88.is_empty() and parent_b88.get_child_count() == 0, "fauna manage tick start tick reports started and runs no manage with timers unchanged")
 var due_spawn_b88: Dictionary = game._fauna_manage_tick_v88(true, true, true, 2000.0, false, 0.05, 0.1, 0.2, true, plan_spawn_b88, spawn_g1_b88, live_map_b88, live_b88, groups_b88, parent_b88)
 var members_g1_after_b88: Array = group_g1_b88.get("members", [])
 var vis_g1_b88: Node = (members_g1_after_b88[0] as Dictionary).get("visual", null) as Node if members_g1_after_b88.size() == 1 else null
 expect(not due_spawn_b88.is_empty() and String(due_spawn_b88.get("phase", "?")) == "run" and due_spawn_b88.get("manage_ran", false) == true and is_equal_approx(float(due_spawn_b88.get("sp_t_after", -9.0)), 1.0) and is_equal_approx(float(due_spawn_b88.get("vis_t_after", -9.0)), 0.25) and due_spawn_b88.get("vis_due", false) == true and due_spawn_b88.get("wolf_tick", false) == true and due_spawn_b88.get("wq_after", false) == true and due_spawn_b88.get("need_wolf_reskin", false) == true and due_spawn_b88.get("spawned", []) == ["V22"] and int(due_spawn_b88.get("spawned_groups", -1)) == 1 and int(due_spawn_b88.get("spawned_members", -1)) == 1 and int(due_spawn_b88.get("removed_members", -1)) == 0 and live_map_b88.has("V22") and live_b88.size() == 1 and groups_b88.size() == 1 and parent_b88.get_child_count() == 1 and vis_g1_b88 != null and vis_g1_b88.get_parent() == parent_b88 and members_g1_after_b88.size() == 1 and (members_g1_after_b88[0] as Dictionary).get("registered", false) == true and String((members_g1_after_b88[0] as Dictionary).get("group_key", "?")) == "tick22", "fauna manage tick due tick resets sp_t to one runs manage and spawns the farm with prologue fields threaded through")
 var notdue_bad_b88: Dictionary = game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.5, 0.5, 0.1, false, {}, {}, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(not notdue_bad_b88.is_empty() and notdue_bad_b88.get("manage_ran", true) == false and (notdue_bad_b88.get("spawned", [1]) as Array).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and groups_b88.size() == 1 and parent_b88.get_child_count() == 1, "fauna manage tick not-due tick never consults an invalid manage plan and leaves the live containers untouched")
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, {}, {}, live_map_b88, live_b88, groups_b88, parent_b88).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and groups_b88.size() == 1 and parent_b88.get_child_count() == 1, "fauna manage tick due tick with a malformed plan propagates empty and changes nothing")
 var group_g2_b88: Dictionary = {"kind": "poultry", "key": "tick22b", "members": [ground_member_b83.duplicate()]}
 var member_g2_b88: Dictionary = (group_g2_b88.get("members", []) as Array)[0]
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, plan_spawn_b88, {}, live_map_b88, live_b88, groups_b88, parent_b88).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and parent_b88.get_child_count() == 1, "fauna manage tick due tick with a missing spawn groups entry propagates empty and changes nothing")
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, plan_spawn_b88, {"V22": [group_g2_b88]}, live_map_b88, live_b88, groups_b88, null).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and parent_b88.get_child_count() == 1 and not member_g2_b88.has("visual"), "fauna manage tick due tick with a null parent propagates empty creates no node and changes nothing")
 var wolf_group_b88: Dictionary = {"kind": "wolf", "key": "wolf88", "members": [{"k": "wolf", "x": 0.0, "z": 0.0, "y": 0.0, "face": 0.0}]}
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, plan_spawn_b88, {"V22": [wolf_group_b88]}, live_map_b88, live_b88, groups_b88, parent_b88).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and parent_b88.get_child_count() == 1, "fauna manage tick due tick keeps wolf kinds in the deferred pen and changes nothing")
 var group_g3_b88: Dictionary = {"kind": "poultry", "key": "tick33", "members": [ground_member_b83.duplicate()]}
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, plan_spawn_b88, {"V22": [group_g2_b88], "V33": [group_g3_b88]}, live_map_b88, live_b88, groups_b88, parent_b88).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and parent_b88.get_child_count() == 1 and not member_g2_b88.has("visual"), "fauna manage tick due tick with an extra spawn groups entry propagates empty and changes nothing")
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, -0.1, false, plan_spawn_b88, {"V22": [group_g2_b88]}, live_map_b88, live_b88, groups_b88, parent_b88).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and parent_b88.get_child_count() == 1 and not member_g2_b88.has("visual"), "fauna manage tick with a negative dt propagates the prologue empty and changes nothing")
 expect(game._fauna_manage_tick_v88(true, true, true, 2000.0, true, INF, 0.5, 0.1, false, plan_spawn_b88, {"V22": [group_g2_b88]}, live_map_b88, live_b88, groups_b88, parent_b88).is_empty() and live_map_b88.size() == 1 and live_b88.size() == 1 and parent_b88.get_child_count() == 1 and not member_g2_b88.has("visual"), "fauna manage tick with an infinite sp_t propagates the prologue empty and changes nothing")
 var counts_before_remove_b88: Array = [parent_b88.get_child_count(), live_b88.size(), groups_b88.size(), live_map_b88.size()]
 var due_remove_b88: Dictionary = game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.1, 0.5, 0.1, false, plan_remove_b88, {}, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(counts_before_remove_b88 == [1, 1, 1, 1] and not due_remove_b88.is_empty() and due_remove_b88.get("manage_ran", false) == true and is_equal_approx(float(due_remove_b88.get("sp_t_after", -9.0)), 1.0) and due_remove_b88.get("removed", []) == ["V22"] and int(due_remove_b88.get("removed_members", -1)) == 1 and (due_remove_b88.get("spawned", [1]) as Array).is_empty() and live_map_b88.is_empty() and live_b88.is_empty() and groups_b88.is_empty() and parent_b88.get_child_count() == 0 and not is_instance_valid(vis_g1_b88), "fauna manage tick exact-zero sp_t boundary is due runs manage and removes the unwanted key freeing its visual")
 var due_empty_b88: Dictionary = game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, plan_empty_b88, {}, live_map_b88, live_b88, groups_b88, parent_b88)
 expect(not due_empty_b88.is_empty() and due_empty_b88.get("manage_ran", false) == true and (due_empty_b88.get("spawned", [1]) as Array).is_empty() and (due_empty_b88.get("removed", [1]) as Array).is_empty() and int(due_empty_b88.get("spawned_groups", -1)) == 0 and int(due_empty_b88.get("spawned_members", -1)) == 0 and int(due_empty_b88.get("removed_members", -1)) == 0 and live_map_b88.is_empty() and live_b88.is_empty() and parent_b88.get_child_count() == 0, "fauna manage tick due tick with an empty plan runs manage validly and changes nothing")
 parent_b88.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna manage tick adds no nodes under the game and leaves switches unchanged")
 parent_b87.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna manage apply adds no nodes under the game and leaves switches unchanged")
 # Batch 89 (FAUNA tick visT recomputation): the batch-76/88
 # vis_due decision composed with the batch-74 nearest-MAXV plan
 # applied live over the caller-owned live list (part-002:1528):
 # d/vis are written onto each live member record in place only
 # when due; a non-due tick consults no inputs; {} from the plan
 # propagates with nothing written. No node visibility/frustum/
 # shadow/mixer write, no production caller, no switch change.
 var live_b89: Array = []
 for i89 in range(16):
  live_b89.append({"k": "chicken", "x": float(i89 + 1) * 9.0, "z": 0.0, "d": -1.0, "vis": true})
 live_b89.append({"k": "chicken", "x": 500.0, "z": 0.0, "d": -1.0, "vis": true})
 var groups_b89: Array = [{}, {}]
 var wolves_b89: Array = [{"v14": true}, {"v14": false}, {}]
 var due_b89: Dictionary = game._fauna_vis_apply_v89(live_b89, groups_b89, wolves_b89, Vector2(0, 0), 0.5, true)
 var stats_b89: Dictionary = due_b89.get("stats", {})
 var order_b89: Array = due_b89.get("order", [])
 expect(not due_b89.is_empty() and due_b89.get("vis_recomputed", false) == true and int(due_b89.get("changed", -1)) == 17 and int(due_b89.get("near", -1)) == 16 and int(due_b89.get("maxv", -1)) == 14 and int(stats_b89.get("n", -1)) == 17 and int(stats_b89.get("near", -1)) == 16 and int(stats_b89.get("groups", -1)) == 2 and int(stats_b89.get("wolves", -1)) == 3 and int(stats_b89.get("wolves_v14", -1)) == 1 and order_b89.size() == 16 and int(order_b89[0]) == 0 and int(order_b89[15]) == 15 and is_equal_approx(float((live_b89[0] as Dictionary).get("d", -9.0)), 9.0) and (live_b89[0] as Dictionary).get("vis", false) == true and is_equal_approx(float((live_b89[13] as Dictionary).get("d", -9.0)), 126.0) and (live_b89[13] as Dictionary).get("vis", false) == true and is_equal_approx(float((live_b89[14] as Dictionary).get("d", -9.0)), 135.0) and (live_b89[14] as Dictionary).get("vis", true) == false and is_equal_approx(float((live_b89[15] as Dictionary).get("d", -9.0)), 144.0) and (live_b89[15] as Dictionary).get("vis", true) == false and is_equal_approx(float((live_b89[16] as Dictionary).get("d", -9.0)), 500.0) and (live_b89[16] as Dictionary).get("vis", true) == false, "fauna vis apply due tick writes nearest-14 d and vis onto the live members with stats and capped far members invisible")
 var first_b89: Dictionary = live_b89[0]
 first_b89["d"] = -99.0
 first_b89["vis"] = false
 live_b89[0] = first_b89
 var notdue_b89: Dictionary = game._fauna_vis_apply_v89(live_b89, groups_b89, ["bad"], Vector2(999, 999), -1.0, false)
 expect(not notdue_b89.is_empty() and notdue_b89.get("vis_recomputed", true) == false and int(notdue_b89.get("changed", -1)) == 0 and (notdue_b89.get("d", [1]) as Array).is_empty() and (notdue_b89.get("vis", [1]) as Array).is_empty() and (notdue_b89.get("stats", null) is Dictionary) and (notdue_b89.get("stats", {}) as Dictionary).is_empty() and is_equal_approx(float(first_b89.get("d", 0.0)), -99.0) and first_b89.get("vis", true) == false and is_equal_approx(float((live_b89[0] as Dictionary).get("d", 0.0)), -99.0), "fauna vis apply not-due tick consults no inputs and leaves every live member untouched")
 var due24_b89: Dictionary = game._fauna_vis_apply_v89(live_b89, groups_b89, wolves_b89, Vector2(0, 0), 1.0, true)
 expect(not due24_b89.is_empty() and int(due24_b89.get("maxv", -1)) == 24 and int(due24_b89.get("near", -1)) == 16 and (live_b89[14] as Dictionary).get("vis", false) == true and (live_b89[15] as Dictionary).get("vis", false) == true and (live_b89[16] as Dictionary).get("vis", true) == false and is_equal_approx(float((live_b89[0] as Dictionary).get("d", -9.0)), 9.0), "fauna vis apply due tick at pop at least 0.6 raises the cap to 24 and makes every near member visible")
 var empty_b89: Dictionary = game._fauna_vis_apply_v89([], groups_b89, wolves_b89, Vector2(0, 0), 0.5, true)
 var empty_stats_b89: Dictionary = empty_b89.get("stats", {})
 expect(not empty_b89.is_empty() and empty_b89.get("vis_recomputed", false) == true and int(empty_b89.get("changed", -1)) == 0 and int(empty_b89.get("near", -1)) == 0 and int(empty_b89.get("maxv", -1)) == 14 and int(empty_stats_b89.get("n", -1)) == 0 and int(empty_stats_b89.get("groups", -1)) == 2 and int(empty_stats_b89.get("wolves_v14", -1)) == 1, "fauna vis apply due tick over an empty live list recomputes validly with zero counts")
 var sentinel_b89: Dictionary = {"k": "chicken", "x": 9.0, "z": 0.0, "d": -77.0, "vis": false}
 expect(game._fauna_vis_apply_v89([sentinel_b89, {"z": 1.0, "d": -5.0, "vis": true}], groups_b89, wolves_b89, Vector2(0, 0), 0.5, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with a member missing x propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89, {"x": INF, "z": 0.0, "d": -5.0, "vis": true}], groups_b89, wolves_b89, Vector2(0, 0), 0.5, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with an infinite member x propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89, "bad"], groups_b89, wolves_b89, Vector2(0, 0), 0.5, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with a non-dictionary member propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89], groups_b89, wolves_b89, Vector2(INF, 0), 0.5, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with an infinite player position propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89], groups_b89, wolves_b89, Vector2(0, 0), -1.0, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with a negative pop propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89], groups_b89, wolves_b89, Vector2(0, 0), INF, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with an infinite pop propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89], groups_b89, ["bad"], Vector2(0, 0), 0.5, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with a non-dictionary wolf propagates empty and writes nothing")
 expect(game._fauna_vis_apply_v89([sentinel_b89], groups_b89, [{"v14": "yes"}], Vector2(0, 0), 0.5, true).is_empty() and is_equal_approx(float(sentinel_b89.get("d", 0.0)), -77.0) and sentinel_b89.get("vis", true) == false, "fauna vis apply due tick with a non-bool wolf v14 flag propagates empty and writes nothing")
 var boundary_b89: Array = [{"k": "chicken", "x": 150.0, "z": 0.0, "d": -1.0, "vis": true}]
 var boundary_out_b89: Dictionary = game._fauna_vis_apply_v89(boundary_b89, [], [], Vector2(0, 0), 1.0, true)
 expect(not boundary_out_b89.is_empty() and int(boundary_out_b89.get("changed", -1)) == 1 and int(boundary_out_b89.get("near", -1)) == 0 and is_equal_approx(float((boundary_b89[0] as Dictionary).get("d", -9.0)), 150.0) and (boundary_b89[0] as Dictionary).get("vis", true) == false, "fauna vis apply due tick at exactly 150 m is outside the hide radius and writes invisible")
 var ties_b89: Array = [{"k": "chicken", "x": -10.0, "z": 0.0, "d": -1.0, "vis": false}, {"k": "chicken", "x": 10.0, "z": 0.0, "d": -1.0, "vis": false}, {"k": "chicken", "x": 0.0, "z": -10.0, "d": -1.0, "vis": false}]
 var ties_out_b89: Dictionary = game._fauna_vis_apply_v89(ties_b89, [], [], Vector2(0, 0), 0.5, true)
 expect(not ties_out_b89.is_empty() and ties_out_b89.get("order", []) == [0, 1, 2] and (ties_b89[0] as Dictionary).get("vis", false) == true and (ties_b89[1] as Dictionary).get("vis", false) == true and (ties_b89[2] as Dictionary).get("vis", false) == true, "fauna vis apply due tick keeps input order for equal distances and marks all three visible")
 var parent_b89 := Node3D.new()
 var live89_b89: Array = []
 var groups89_b89: Array = []
 var live_map89_b89: Dictionary = {}
 var member_a_b89: Dictionary = ground_member_b83.duplicate()
 member_a_b89["x"] = 3.0
 member_a_b89["z"] = 4.0
 var member_b_b89: Dictionary = ground_member_b83.duplicate()
 member_b_b89["x"] = 30.0
 member_b_b89["z"] = 40.0
 var group89_b89: Dictionary = {"kind": "poultry", "key": "vis89", "members": [member_a_b89, member_b_b89]}
 var plan89_b89: Dictionary = {"want": ["V89"], "spawn_farms": ["V89"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var spawned89_b89: Dictionary = game._fauna_manage_tick_v88(true, true, true, 2000.0, true, 0.0, 0.5, 0.1, false, plan89_b89, {"V89": [group89_b89]}, live_map89_b89, live89_b89, groups89_b89, parent_b89)
 var vis_applied89_b89: Dictionary = game._fauna_vis_apply_v89(live89_b89, groups89_b89, [], Vector2(0, 0), 1.0, true)
 var visual_a89_b89: Node3D = (live89_b89[0] as Dictionary).get("visual", null) as Node3D if live89_b89.size() == 2 else null
 var visual_b89_b89: Node3D = (live89_b89[1] as Dictionary).get("visual", null) as Node3D if live89_b89.size() == 2 else null
 expect(not spawned89_b89.is_empty() and spawned89_b89.get("manage_ran", false) == true and not vis_applied89_b89.is_empty() and int(vis_applied89_b89.get("changed", -1)) == 2 and live89_b89.size() == 2 and is_equal_approx(float((live89_b89[0] as Dictionary).get("d", -9.0)), 5.0) and (live89_b89[0] as Dictionary).get("vis", false) == true and is_equal_approx(float((live89_b89[1] as Dictionary).get("d", -9.0)), 50.0) and (live89_b89[1] as Dictionary).get("vis", false) == true and (live89_b89[0] as Dictionary).get("registered", false) == true and visual_a89_b89 != null and visual_a89_b89.get_parent() == parent_b89 and visual_a89_b89.visible == false and visual_b89_b89 != null and visual_b89_b89.visible == false, "fauna vis apply due tick over spawned registered members writes d and vis on the records without touching node visibility")
 parent_b89.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna vis apply adds no nodes under the game and leaves switches unchanged")
  # Batch 90 (FAUNA tick member application): the batch-81
 # wiring plan applied live on one spawned member node
 # (part-002:1533-1538): position/rotation/visibility,
 # cast_shadow on every mesh, perch clip start with the
 # source play fallback, and AnimationPlayer advance when
 # the render plan updates the mixer. Hunt skips with no
 # writes; invalid live shapes give {} with no writes.
 # No production caller and no switch change.
 var parent_b90 := Node3D.new()
 var group_b90: Dictionary = {"kind": "poultry", "key": "tick90", "members": [ground_member_b83.duplicate()]}
 var live_b90: Array = []
 var spawned_b90: Dictionary = game._fauna_spawn_group_v85(group_b90, live_b90, parent_b90)
 var member_b90: Dictionary = live_b90[0] if live_b90.size() == 1 else {}
 var visual_b90: Node3D = member_b90.get("visual", null) as Node3D
 var anim_b90: AnimationPlayer = member_b90.get("anim", null) as AnimationPlayer
 member_b90["vis"] = true
 var anim_pos_b90: float = anim_b90.current_animation_position if anim_b90 != null else -9.0
 var think_b90: Dictionary = member_b90.duplicate()
 think_b90["x"] = 16.0
 think_b90["z"] = 26.0
 think_b90["face"] = 1.25
 think_b90["vis"] = true
 var applied_b90: Dictionary = game._fauna_tick_member_apply_v90(member_b90, think_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(4.0, 5.0), true, true, 0)
 var applied_member_b90: Dictionary = applied_b90.get("member", {})
 var meshes_b90: Array = visual_b90.find_children("*", "MeshInstance3D", true, false) if visual_b90 != null else []
 var shadow_on_b90: bool = meshes_b90.size() > 0
 for mesh_b90_v in meshes_b90:
  if (mesh_b90_v as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
   shadow_on_b90 = false
 expect(not spawned_b90.is_empty() and not applied_b90.is_empty() and applied_b90.get("applied", false) == true and String(applied_b90.get("route", "")) == "think" and applied_b90.get("on", false) == true and applied_b90.get("cast_shadow", false) == true and shadow_on_b90 and int(applied_b90.get("shadow_meshes", -1)) == meshes_b90.size() and applied_b90.get("mixer_update", false) == true and applied_b90.get("mixer_advanced", false) == true and is_equal_approx(float(applied_b90.get("mixer_dt", -9.0)), 0.1) and is_equal_approx(float(applied_b90.get("acc_next", -9.0)), 0.0) and visual_b90 != null and is_equal_approx(visual_b90.position.x, 12.0) and is_equal_approx(visual_b90.position.y, 7.0) and is_equal_approx(visual_b90.position.z, 21.0) and is_equal_approx(visual_b90.rotation.y, 1.25) and visual_b90.visible == true and anim_b90 != null and anim_b90.current_animation_position > anim_pos_b90 and is_equal_approx(float(applied_member_b90.get("x", -9.0)), 16.0) and is_equal_approx(float(applied_member_b90.get("z", -9.0)), 26.0) and is_equal_approx(float(applied_member_b90.get("y", -9.0)), 7.0) and is_equal_approx(float(applied_member_b90.get("face", -9.0)), 1.25) and is_equal_approx(float(applied_member_b90.get("acc", -9.0)), 0.0) and applied_member_b90.get("visual", null) == visual_b90 and is_equal_approx(float(member_b90.get("x", -9.0)), 10.0), "fauna tick member apply near think writes transform visibility shadow and mixer advance onto the spawned node with the input record untouched")
 var member2_b90: Dictionary = applied_member_b90.duplicate()
 member2_b90["vis"] = false
 member2_b90["acc"] = 0.55
 live_b90[0] = member2_b90
 var applied2_b90: Dictionary = game._fauna_tick_member_apply_v90(member2_b90, {}, 0.1, 500.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 9.0, Vector2(0.0, 0.0), true, true, 0)
 var applied2_member_b90: Dictionary = applied2_b90.get("member", {})
 var shadow_off_b90: bool = meshes_b90.size() > 0
 for mesh2_b90_v in meshes_b90:
  if (mesh2_b90_v as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
   shadow_off_b90 = false
 expect(not applied2_b90.is_empty() and String(applied2_b90.get("route", "")) == "none" and is_equal_approx(float(applied2_b90.get("y", -9.0)), 9.0) and is_equal_approx(float(applied2_b90.get("acc_next", -9.0)), 0.6) and applied2_b90.get("on", true) == false and applied2_b90.get("cast_shadow", true) == false and shadow_off_b90 and applied2_b90.get("mixer_update", true) == false and applied2_b90.get("mixer_advanced", true) == false and visual_b90 != null and is_equal_approx(visual_b90.position.x, 16.0) and is_equal_approx(visual_b90.position.y, 9.0) and is_equal_approx(visual_b90.position.z, 26.0) and visual_b90.visible == false and is_equal_approx(float(applied2_member_b90.get("y", -9.0)), 9.0) and is_equal_approx(float(applied2_member_b90.get("acc", -9.0)), 0.6) and is_equal_approx(float((live_b90[0] as Dictionary).get("acc", -9.0)), 0.55), "fauna tick member apply far none tick still writes transform hides the node drops shadow and clamps acc on the returned copy only")
 var member3_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual3_b90: Node3D = member3_b90.get("visual", null) as Node3D
 member3_b90["vis"] = true
 var think3_b90: Dictionary = member3_b90.duplicate()
 think3_b90["x"] = 12.0
 think3_b90["face"] = 0.5
 think3_b90["vis"] = true
 var applied3_b90: Dictionary = game._fauna_tick_member_apply_v90(member3_b90, think3_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 3.0, Vector2(0.0, 0.0), false, false, 0)
 var meshes3_b90: Array = visual3_b90.find_children("*", "MeshInstance3D", true, false) if visual3_b90 != null else []
 var shadow_off3_b90: bool = meshes3_b90.size() > 0
 for mesh3_b90_v in meshes3_b90:
  if (mesh3_b90_v as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
   shadow_off3_b90 = false
 expect(not applied3_b90.is_empty() and String(applied3_b90.get("route", "")) == "think" and applied3_b90.get("on", true) == false and applied3_b90.get("cast_shadow", true) == false and shadow_off3_b90 and applied3_b90.get("mixer_update", true) == false and is_equal_approx(float(applied3_b90.get("acc_next", -9.0)), 0.1) and String(applied3_b90.get("played_clip", "?")) == "" and visual3_b90 != null and is_equal_approx(visual3_b90.position.x, 12.0) and is_equal_approx(visual3_b90.position.y, 3.0) and is_equal_approx(visual3_b90.rotation.y, 0.5) and visual3_b90.visible == false, "fauna tick member apply frustum off and shadow off writes the think transform but hides the node with shadows off and no clip start")
 var member4_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual4_b90: Node3D = member4_b90.get("visual", null) as Node3D
 member4_b90["vis"] = true
 var hx4_b90: float = float(member4_b90.get("hx", 0.0))
 var frame_even_b90: int = 0 if int(hx4_b90 * 7.0) % 2 == 0 else 1
 var think4_b90: Dictionary = member4_b90.duplicate()
 var applied4_b90: Dictionary = game._fauna_tick_member_apply_v90(member4_b90, think4_b90, 0.1, 50.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 5.0, Vector2(0.0, 0.0), true, true, frame_even_b90)
 expect(not applied4_b90.is_empty() and applied4_b90.get("on", false) == true and applied4_b90.get("mixer_update", false) == true and applied4_b90.get("mixer_advanced", false) == true and is_equal_approx(float(applied4_b90.get("mixer_dt", -9.0)), 0.1) and is_equal_approx(float(applied4_b90.get("acc_next", -9.0)), 0.0) and visual4_b90 != null and visual4_b90.visible == true, "fauna tick member apply on-frame parity at 50 m advances the mixer and resets acc")
 var member5_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual5_b90: Node3D = member5_b90.get("visual", null) as Node3D
 member5_b90["vis"] = true
 var think5_b90: Dictionary = member5_b90.duplicate()
 var applied5_b90: Dictionary = game._fauna_tick_member_apply_v90(member5_b90, think5_b90, 0.1, 50.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 5.0, Vector2(0.0, 0.0), true, true, frame_even_b90 + 1)
 expect(not applied5_b90.is_empty() and applied5_b90.get("on", false) == true and applied5_b90.get("mixer_update", true) == false and applied5_b90.get("mixer_advanced", true) == false and is_equal_approx(float(applied5_b90.get("acc_next", -9.0)), 0.1) and visual5_b90 != null and visual5_b90.visible == true, "fauna tick member apply off-frame parity at 50 m keeps the node visible but accumulates acc without advancing the mixer")
 var perch_base_b90: Dictionary = one_member_b82.duplicate()
 perch_base_b90["t"] = 5.0
 perch_base_b90["state"] = "graze"
 perch_base_b90["hop"] = 0.0
 perch_base_b90["hy"] = 0.0
 perch_base_b90["extra"] = ""
 perch_base_b90["extra_t"] = 0.0
 perch_base_b90["vis"] = true
 var member6_b90: Dictionary = game._fauna_instantiate_v83(perch_base_b90, parent_b90)
 var visual6_b90: Node3D = member6_b90.get("visual", null) as Node3D
 var anim6_b90: AnimationPlayer = member6_b90.get("anim", null) as AnimationPlayer
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var applied6_b90: Dictionary = game._fauna_tick_member_apply_v90(member6_b90, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 99.0, Vector2(0.0, 0.0), true, true, 0)
 var applied6_member_b90: Dictionary = applied6_b90.get("member", {})
 expect(not applied6_b90.is_empty() and String(applied6_b90.get("route", "")) == "perch" and applied6_b90.get("perch_runs", false) == true and String(applied6_b90.get("clip", "?")) == "Peck" and is_equal_approx(float(applied6_b90.get("fade", -9.0)), 0.3) and is_equal_approx(float(applied6_b90.get("y", -9.0)), 8.01) and int(rand_state_b73["i"]) == 0 and visual6_b90 != null and is_equal_approx(visual6_b90.position.x, float(perch_base_b90["x"])) and is_equal_approx(visual6_b90.position.y, 8.01) and is_equal_approx(visual6_b90.position.z, float(perch_base_b90["z"])) and visual6_b90.visible == true and is_equal_approx(float(applied6_member_b90.get("t", -9.0)), 4.9) and is_equal_approx(float(member6_b90.get("t", -9.0)), 5.0), "fauna tick member apply near perch writes the perch transform and carries the perch plan member back with the input record untouched")
 expect(anim6_b90 != null and String(applied6_b90.get("played_clip", "")) != "" and anim6_b90.current_animation == String(applied6_b90.get("played_clip", "?")) and applied6_b90.get("mixer_advanced", false) == true, "fauna tick member apply perch route starts the decided clip with the source play fallback and advances the mixer")
 var member8_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual8_b90: Node3D = member8_b90.get("visual", null) as Node3D
 member8_b90["hunt"] = true
 member8_b90["acc"] = 0.25
 if visual8_b90 != null:
  visual8_b90.position = Vector3(-3.0, -4.0, -5.0)
  visual8_b90.visible = true
 var applied8_b90: Dictionary = game._fauna_tick_member_apply_v90(member8_b90, {}, 1.0, 1.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, INF, Vector2(INF, 0.0), true, true, 0)
 var applied8_member_b90: Dictionary = applied8_b90.get("member", {})
 expect(not applied8_b90.is_empty() and applied8_b90.get("applied", true) == false and applied8_b90.get("skipped_hunt", false) == true and String(applied8_b90.get("route", "")) == "hunt_skip" and applied8_b90.get("mixer_advanced", true) == false and is_equal_approx(float(applied8_b90.get("acc_next", -9.0)), 0.25) and visual8_b90 != null and is_equal_approx(visual8_b90.position.x, -3.0) and is_equal_approx(visual8_b90.position.y, -4.0) and is_equal_approx(visual8_b90.position.z, -5.0) and visual8_b90.visible == true and is_equal_approx(float(applied8_member_b90.get("acc", -9.0)), 0.25), "fauna tick member apply hunt animal short-circuits exactly as continue with node and record untouched and no ground or org validation")
 var children_before90: int = parent_b90.get_child_count()
 expect(game._fauna_tick_member_apply_v90(ground_member_b83, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and parent_b90.get_child_count() == children_before90, "fauna tick member apply member that was never instantiated gives empty and adds nothing")
 var orphan_b90 := Node3D.new()
 orphan_b90.position = Vector3(1.0, 2.0, 3.0)
 var member10_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var member10dup_b90: Dictionary = member10_b90.duplicate()
 member10dup_b90["visual"] = orphan_b90
 member10dup_b90["vis"] = true
 var think10_b90: Dictionary = member10dup_b90.duplicate()
 expect(game._fauna_tick_member_apply_v90(member10dup_b90, think10_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and is_equal_approx(orphan_b90.position.x, 1.0) and is_equal_approx(orphan_b90.position.y, 2.0) and is_equal_approx(orphan_b90.position.z, 3.0), "fauna tick member apply visual without a parent gives empty and writes nothing")
 orphan_b90.free()
 var member11_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual11_b90: Node3D = member11_b90.get("visual", null) as Node3D
 var pos11_b90: Vector3 = visual11_b90.position if visual11_b90 != null else Vector3.ZERO
 var dup11_b90: Dictionary = member11_b90.duplicate()
 dup11_b90["anim"] = "bad"
 dup11_b90["vis"] = true
 var think11_b90: Dictionary = dup11_b90.duplicate()
 expect(game._fauna_tick_member_apply_v90(dup11_b90, think11_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and visual11_b90 != null and is_equal_approx(visual11_b90.position.x, pos11_b90.x) and is_equal_approx(visual11_b90.position.y, pos11_b90.y) and is_equal_approx(visual11_b90.position.z, pos11_b90.z), "fauna tick member apply non-AnimationPlayer anim gives empty and leaves the node untouched")
 var member12_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual12_b90: Node3D = member12_b90.get("visual", null) as Node3D
 var pos12_b90: Vector3 = visual12_b90.position if visual12_b90 != null else Vector3.ZERO
 var dup12_b90: Dictionary = member12_b90.duplicate()
 dup12_b90["acc"] = -1.0
 dup12_b90["vis"] = true
 var think12_b90: Dictionary = dup12_b90.duplicate()
 expect(game._fauna_tick_member_apply_v90(dup12_b90, think12_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and visual12_b90 != null and is_equal_approx(visual12_b90.position.x, pos12_b90.x) and is_equal_approx(visual12_b90.position.y, pos12_b90.y), "fauna tick member apply negative acc gives empty and leaves the node untouched")
 var member13_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual13_b90: Node3D = member13_b90.get("visual", null) as Node3D
 var pos13_b90: Vector3 = visual13_b90.position if visual13_b90 != null else Vector3.ZERO
 var dup13_b90: Dictionary = member13_b90.duplicate()
 dup13_b90.erase("hx")
 dup13_b90["vis"] = true
 var think13_b90: Dictionary = dup13_b90.duplicate()
 expect(game._fauna_tick_member_apply_v90(dup13_b90, think13_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and visual13_b90 != null and is_equal_approx(visual13_b90.position.x, pos13_b90.x) and is_equal_approx(visual13_b90.position.y, pos13_b90.y), "fauna tick member apply missing hx gives empty and leaves the node untouched")
 var member14_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual14_b90: Node3D = member14_b90.get("visual", null) as Node3D
 var pos14_b90: Vector3 = visual14_b90.position if visual14_b90 != null else Vector3.ZERO
 var dup14_b90: Dictionary = member14_b90.duplicate()
 dup14_b90["anim"] = null
 dup14_b90["vis"] = true
 var think14_b90: Dictionary = dup14_b90.duplicate()
 expect(game._fauna_tick_member_apply_v90(dup14_b90, think14_b90, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and visual14_b90 != null and is_equal_approx(visual14_b90.position.x, pos14_b90.x) and is_equal_approx(visual14_b90.position.y, pos14_b90.y) and visual14_b90.visible == false, "fauna tick member apply mixer due with a null anim gives empty and leaves the node untouched")
 var member15_b90: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b90)
 var visual15_b90: Node3D = member15_b90.get("visual", null) as Node3D
 var pos15_b90: Vector3 = visual15_b90.position if visual15_b90 != null else Vector3.ZERO
 var dup15_b90: Dictionary = member15_b90.duplicate()
 dup15_b90["vis"] = true
 expect(game._fauna_tick_member_apply_v90(dup15_b90, {}, 0.1, 10.0, Vector2(100.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0).is_empty() and visual15_b90 != null and is_equal_approx(visual15_b90.position.x, pos15_b90.x) and is_equal_approx(visual15_b90.position.y, pos15_b90.y), "fauna tick member apply think route with an empty think copy gives empty and leaves the node untouched")
 parent_b90.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick member apply adds no nodes under the game and leaves switches unchanged")
 # Batch 91 (FAUNA tick whole loop): the visT recomputation
 # (batch-89) run first when due, then each live member driven
 # through batch-90 in list order with dist from the record d,
 # caller-aligned think copies/heights/frustum answers, applied
 # copies written back into the live list, and hunt members
 # short-circuited with their ground/frustum/d inputs never
 # consulted (part-002:1528/1533-1538). Aligned/input failures
 # give {} before any node write; a mid-loop failure stops the
 # loop like the source catch. No production caller and no
 # switch change.
 var parent_b91 := Node3D.new()
 var live_b91: Array = []
 var group_b91: Dictionary = {"kind": "poultry", "key": "tick91", "members": [ground_member_b83.duplicate()]}
 var spawn_chicken_b91: Dictionary = game._fauna_spawn_group_v85(group_b91, live_b91, parent_b91)
 var perch_base_b91: Dictionary = one_member_b82.duplicate()
 perch_base_b91["t"] = 5.0
 perch_base_b91["state"] = "graze"
 perch_base_b91["hop"] = 0.0
 perch_base_b91["hy"] = 0.0
 perch_base_b91["extra"] = ""
 perch_base_b91["extra_t"] = 0.0
 var perch_group_b91: Dictionary = {"kind": "perch", "key": "perch91", "member": perch_base_b91.duplicate()}
 var spawn_perch_b91: Dictionary = game._fauna_spawn_group_v85(perch_group_b91, live_b91, parent_b91)
 var hunt_inst_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 hunt_inst_b91["hunt"] = true
 hunt_inst_b91["acc"] = 0.25
 var hunt_group_b91: Dictionary = {"kind": "hunt", "key": "hunt91", "members": []}
 var hunt_reg_b91: Dictionary = game._fauna_register_instantiated_v84(hunt_inst_b91, live_b91, hunt_group_b91)
 var chicken_b91: Dictionary = live_b91[0] if live_b91.size() == 3 else {}
 var crow_b91: Dictionary = live_b91[1] if live_b91.size() == 3 else {}
 var hunt_b91: Dictionary = live_b91[2] if live_b91.size() == 3 else {}
 var chicken_visual_b91: Node3D = chicken_b91.get("visual", null) as Node3D
 var chicken_anim_b91: AnimationPlayer = chicken_b91.get("anim", null) as AnimationPlayer
 var crow_visual_b91: Node3D = crow_b91.get("visual", null) as Node3D
 var crow_anim_b91: AnimationPlayer = crow_b91.get("anim", null) as AnimationPlayer
 var hunt_visual_b91: Node3D = hunt_b91.get("visual", null) as Node3D
 var chicken_anim_pos_b91: float = chicken_anim_b91.current_animation_position if chicken_anim_b91 != null else -9.0
 if hunt_visual_b91 != null:
  hunt_visual_b91.position = Vector3(-3.0, -4.0, -5.0)
  hunt_visual_b91.visible = true
 var think_chicken_b91: Dictionary = chicken_b91.duplicate()
 think_chicken_b91["x"] = 16.0
 think_chicken_b91["z"] = 26.0
 think_chicken_b91["face"] = 1.25
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var loop_b91: Dictionary = game._fauna_tick_loop_apply_v91(live_b91, [think_chicken_b91, {}, {}], [7.0, 99.0, INF], [true, true, true], [], [], Vector2(10.0, 20.0), 0.5, true, 0.1, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0)
 var rand_after_main_b91: int = int(rand_state_b73["i"])
 var results_b91: Array = loop_b91.get("results", [])
 var result0_b91: Dictionary = results_b91[0] if results_b91.size() == 3 else {}
 var result1_b91: Dictionary = results_b91[1] if results_b91.size() == 3 else {}
 var result2_b91: Dictionary = results_b91[2] if results_b91.size() == 3 else {}
 var vis_b91: Dictionary = loop_b91.get("vis", {})
 var vis_stats_b91: Dictionary = vis_b91.get("stats", {})
 var chicken_after_b91: Dictionary = live_b91[0] if live_b91.size() == 3 else {}
 var crow_after_b91: Dictionary = live_b91[1] if live_b91.size() == 3 else {}
 var hunt_after_b91: Dictionary = live_b91[2] if live_b91.size() == 3 else {}
 var chicken_meshes_b91: Array = chicken_visual_b91.find_children("*", "MeshInstance3D", true, false) if chicken_visual_b91 != null else []
 var chicken_shadow_b91: bool = chicken_meshes_b91.size() > 0
 for mesh_b91_v in chicken_meshes_b91:
  if (mesh_b91_v as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
   chicken_shadow_b91 = false
 expect(not spawn_chicken_b91.is_empty() and not spawn_perch_b91.is_empty() and not hunt_reg_b91.is_empty() and not loop_b91.is_empty() and loop_b91.get("applied", false) == true and int(loop_b91.get("count", -1)) == 3 and int(loop_b91.get("applied_count", -1)) == 3 and int(loop_b91.get("hunt_skipped", -1)) == 1 and loop_b91.get("vis_recomputed", false) == true and int(vis_b91.get("near", -1)) == 3 and int(vis_stats_b91.get("n", -1)) == 3 and int(vis_stats_b91.get("near", -1)) == 3 and String(result0_b91.get("route", "?")) == "think" and String(result1_b91.get("route", "?")) == "perch" and String(result2_b91.get("route", "?")) == "hunt_skip" and chicken_shadow_b91 and result0_b91.get("mixer_advanced", false) == true and result1_b91.get("mixer_advanced", false) == true and String(result1_b91.get("played_clip", "")) != "" and chicken_visual_b91 != null and is_equal_approx(chicken_visual_b91.position.x, 12.0) and is_equal_approx(chicken_visual_b91.position.y, 7.0) and is_equal_approx(chicken_visual_b91.position.z, 21.0) and is_equal_approx(chicken_visual_b91.rotation.y, 1.25) and chicken_visual_b91.visible == true and chicken_anim_b91 != null and chicken_anim_b91.current_animation_position > chicken_anim_pos_b91 and is_equal_approx(float(chicken_after_b91.get("x", -9.0)), 16.0) and is_equal_approx(float(chicken_after_b91.get("acc", -9.0)), 0.0) and crow_visual_b91 != null and is_equal_approx(crow_visual_b91.position.y, 8.01) and crow_visual_b91.visible == true and crow_anim_b91 != null and crow_anim_b91.current_animation == String(result1_b91.get("played_clip", "?")) and is_equal_approx(float(crow_after_b91.get("t", -9.0)), 4.9) and hunt_visual_b91 != null and is_equal_approx(hunt_visual_b91.position.x, -3.0) and is_equal_approx(hunt_visual_b91.position.y, -4.0) and is_equal_approx(hunt_visual_b91.position.z, -5.0) and hunt_visual_b91.visible == true and is_equal_approx(float(hunt_after_b91.get("acc", -9.0)), 0.25), "fauna tick loop vis due drives think perch and hunt members in order writing nodes and applied copies back with hunt untouched")
 expect(is_equal_approx(float(crow_after_b91.get("d", -9.0)), Vector2(float(perch_base_b91["x"]), float(perch_base_b91["z"])).distance_to(Vector2(10.0, 20.0))) and crow_after_b91.get("vis", false) == true and chicken_after_b91.get("vis", false) == true, "fauna tick loop vis recomputation writes d and vis on the live records before the member loop")
 expect(rand_after_main_b91 == 0, "fauna tick loop think perch and hunt members consume no random draws in this tick composition")
 var stale_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var stale_visual_b91: Node3D = stale_b91.get("visual", null) as Node3D
 stale_b91["d"] = 500.0
 stale_b91["vis"] = false
 stale_b91["acc"] = 0.55
 var stale_live_b91: Array = [stale_b91]
 var stale_out_b91: Dictionary = game._fauna_tick_loop_apply_v91(stale_live_b91, [{}], [9.0], [true], [], ["bad"], Vector2(100.0, 0.0), -1.0, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0)
 var stale_results_b91: Array = stale_out_b91.get("results", [])
 var stale_result_b91: Dictionary = stale_results_b91[0] if stale_results_b91.size() == 1 else {}
 var stale_after_b91: Dictionary = stale_live_b91[0] if stale_live_b91.size() == 1 else {}
 var stale_meshes_b91: Array = stale_visual_b91.find_children("*", "MeshInstance3D", true, false) if stale_visual_b91 != null else []
 var stale_shadow_off_b91: bool = stale_meshes_b91.size() > 0
 for smesh_b91_v in stale_meshes_b91:
  if (smesh_b91_v as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
   stale_shadow_off_b91 = false
 expect(not stale_out_b91.is_empty() and stale_out_b91.get("applied", false) == true and int(stale_out_b91.get("count", -1)) == 1 and stale_out_b91.get("vis_recomputed", true) == false and String(stale_result_b91.get("route", "?")) == "none" and stale_shadow_off_b91 and stale_visual_b91 != null and is_equal_approx(stale_visual_b91.position.x, 10.0) and is_equal_approx(stale_visual_b91.position.y, 9.0) and is_equal_approx(stale_visual_b91.position.z, 20.0) and stale_visual_b91.visible == false and is_equal_approx(float(stale_after_b91.get("acc", -9.0)), 0.6), "fauna tick loop not-due tick ignores pop and wolves uses the stale record d and clamps acc on the written-back copy")
 var empty_out_b91: Dictionary = game._fauna_tick_loop_apply_v91([], [], [], [], [], [], Vector2(0.0, 0.0), 0.5, true, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0)
 expect(not empty_out_b91.is_empty() and empty_out_b91.get("applied", false) == true and int(empty_out_b91.get("count", -1)) == 0 and empty_out_b91.get("vis_recomputed", false) == true, "fauna tick loop due tick over an empty live list is a valid zero count tick")
 var mis_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var mis_visual_b91: Node3D = mis_b91.get("visual", null) as Node3D
 var mis_pos_b91: Vector3 = mis_visual_b91.position if mis_visual_b91 != null else Vector3.ZERO
 mis_b91["d"] = 10.0
 mis_b91["vis"] = true
 expect(game._fauna_tick_loop_apply_v91([mis_b91], [], [7.0], [true], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and mis_visual_b91 != null and is_equal_approx(mis_visual_b91.position.x, mis_pos_b91.x) and is_equal_approx(mis_visual_b91.position.y, mis_pos_b91.y) and is_equal_approx(mis_visual_b91.position.z, mis_pos_b91.z), "fauna tick loop misaligned think copies give empty before any node write")
 var ginf_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var ginf_visual_b91: Node3D = ginf_b91.get("visual", null) as Node3D
 var ginf_pos_b91: Vector3 = ginf_visual_b91.position if ginf_visual_b91 != null else Vector3.ZERO
 ginf_b91["d"] = 10.0
 ginf_b91["vis"] = true
 var ginf_think_b91: Dictionary = ginf_b91.duplicate()
 expect(game._fauna_tick_loop_apply_v91([ginf_b91], [ginf_think_b91], [INF], [true], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and ginf_visual_b91 != null and is_equal_approx(ginf_visual_b91.position.x, ginf_pos_b91.x) and is_equal_approx(ginf_visual_b91.position.y, ginf_pos_b91.y), "fauna tick loop infinite ground height for a non-hunt member gives empty before any node write")
 var badfr_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var badfr_visual_b91: Node3D = badfr_b91.get("visual", null) as Node3D
 var badfr_pos_b91: Vector3 = badfr_visual_b91.position if badfr_visual_b91 != null else Vector3.ZERO
 badfr_b91["d"] = 10.0
 badfr_b91["vis"] = true
 var badfr_think_b91: Dictionary = badfr_b91.duplicate()
 expect(game._fauna_tick_loop_apply_v91([badfr_b91], [badfr_think_b91], [7.0], ["bad"], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and badfr_visual_b91 != null and is_equal_approx(badfr_visual_b91.position.x, badfr_pos_b91.x) and is_equal_approx(badfr_visual_b91.position.y, badfr_pos_b91.y), "fauna tick loop non-bool frustum answer for a non-hunt member gives empty before any node write")
 var nod_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var nod_visual_b91: Node3D = nod_b91.get("visual", null) as Node3D
 var nod_pos_b91: Vector3 = nod_visual_b91.position if nod_visual_b91 != null else Vector3.ZERO
 nod_b91["vis"] = true
 if nod_b91.has("d"):
  nod_b91.erase("d")
 var nod_think_b91: Dictionary = nod_b91.duplicate()
 expect(not nod_b91.has("d") and game._fauna_tick_loop_apply_v91([nod_b91], [nod_think_b91], [7.0], [true], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and nod_visual_b91 != null and is_equal_approx(nod_visual_b91.position.x, nod_pos_b91.x) and is_equal_approx(nod_visual_b91.position.y, nod_pos_b91.y), "fauna tick loop missing record d on a not-due tick gives empty before any node write")
 var negdt_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var negdt_visual_b91: Node3D = negdt_b91.get("visual", null) as Node3D
 var negdt_pos_b91: Vector3 = negdt_visual_b91.position if negdt_visual_b91 != null else Vector3.ZERO
 negdt_b91["d"] = 10.0
 negdt_b91["vis"] = true
 expect(game._fauna_tick_loop_apply_v91([negdt_b91], [{}], [7.0], [true], [], [], Vector2(0.0, 0.0), 0.5, false, -1.0, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and negdt_visual_b91 != null and is_equal_approx(negdt_visual_b91.position.x, negdt_pos_b91.x) and is_equal_approx(negdt_visual_b91.position.y, negdt_pos_b91.y), "fauna tick loop negative dt gives empty before any node write")
 var mid1_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var mid1_visual_b91: Node3D = mid1_b91.get("visual", null) as Node3D
 mid1_b91["d"] = 10.0
 mid1_b91["vis"] = true
 var mid_think_b91: Dictionary = mid1_b91.duplicate()
 mid_think_b91["x"] = 12.0
 var mid_bad_b91: Dictionary = ground_member_b83.duplicate()
 mid_bad_b91["d"] = 10.0
 mid_bad_b91["vis"] = true
 var mid3_b91: Dictionary = game._fauna_instantiate_v83(perch_base_b91, parent_b91)
 var mid3_visual_b91: Node3D = mid3_b91.get("visual", null) as Node3D
 mid3_b91["d"] = 10.0
 mid3_b91["vis"] = true
 if mid3_visual_b91 != null:
  mid3_visual_b91.position = Vector3(-7.0, -8.0, -9.0)
  mid3_visual_b91.visible = true
 var mid_live_b91: Array = [mid1_b91, mid_bad_b91, mid3_b91]
 var mid_out_b91: Dictionary = game._fauna_tick_loop_apply_v91(mid_live_b91, [mid_think_b91, {}, {}], [7.0, 7.0, 7.0], [true, true, true], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0)
 var mid_results_b91: Array = mid_out_b91.get("results", [])
 expect(not mid_out_b91.is_empty() and mid_out_b91.get("applied", true) == false and int(mid_out_b91.get("failed_index", -1)) == 1 and int(mid_out_b91.get("applied_count", -1)) == 1 and int(mid_out_b91.get("count", -1)) == 3 and mid_results_b91.size() == 1 and mid1_visual_b91 != null and is_equal_approx(mid1_visual_b91.position.x, 12.0) and is_equal_approx(mid1_visual_b91.position.y, 7.0) and is_equal_approx(mid1_visual_b91.position.z, 20.0) and mid3_visual_b91 != null and is_equal_approx(mid3_visual_b91.position.x, -7.0) and is_equal_approx(mid3_visual_b91.position.y, -8.0) and is_equal_approx(mid3_visual_b91.position.z, -9.0) and mid3_visual_b91.visible == true, "fauna tick loop member that was never instantiated stops the loop at its index with earlier members written and later members untouched")
 var first_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var first_visual_b91: Node3D = first_b91.get("visual", null) as Node3D
 var first_pos_b91: Vector3 = first_visual_b91.position if first_visual_b91 != null else Vector3.ZERO
 first_b91["d"] = 10.0
 first_b91["vis"] = true
 var first_out_b91: Dictionary = game._fauna_tick_loop_apply_v91([first_b91], [{}], [7.0], [true], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0)
 expect(not first_out_b91.is_empty() and first_out_b91.get("applied", true) == false and int(first_out_b91.get("failed_index", -1)) == 0 and int(first_out_b91.get("applied_count", -1)) == 0 and (first_out_b91.get("results", [1]) as Array).is_empty() and first_visual_b91 != null and is_equal_approx(first_visual_b91.position.x, first_pos_b91.x) and is_equal_approx(first_visual_b91.position.y, first_pos_b91.y), "fauna tick loop think route with an empty think copy stops at index zero with no writes")
 var hunt_only_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var hunt_only_visual_b91: Node3D = hunt_only_b91.get("visual", null) as Node3D
 hunt_only_b91["hunt"] = true
 hunt_only_b91["acc"] = 0.25
 if hunt_only_visual_b91 != null:
  hunt_only_visual_b91.position = Vector3(-3.0, -4.0, -5.0)
  hunt_only_visual_b91.visible = true
 var hunt_only_live_b91: Array = [hunt_only_b91]
 var hunt_only_out_b91: Dictionary = game._fauna_tick_loop_apply_v91(hunt_only_live_b91, [{}], [INF], ["bad"], [], [], Vector2(0.0, 0.0), 0.5, false, 1.0, rand_b73, false, false, {}, Vector2(INF, 0.0), true, 0)
 var hunt_only_results_b91: Array = hunt_only_out_b91.get("results", [])
 var hunt_only_result_b91: Dictionary = hunt_only_results_b91[0] if hunt_only_results_b91.size() == 1 else {}
 var hunt_only_after_b91: Dictionary = hunt_only_live_b91[0] if hunt_only_live_b91.size() == 1 else {}
 expect(not hunt_only_out_b91.is_empty() and hunt_only_out_b91.get("applied", false) == true and int(hunt_only_out_b91.get("count", -1)) == 1 and int(hunt_only_out_b91.get("hunt_skipped", -1)) == 1 and String(hunt_only_result_b91.get("route", "?")) == "hunt_skip" and hunt_only_visual_b91 != null and is_equal_approx(hunt_only_visual_b91.position.x, -3.0) and is_equal_approx(hunt_only_visual_b91.position.y, -4.0) and is_equal_approx(hunt_only_visual_b91.position.z, -5.0) and hunt_only_visual_b91.visible == true and is_equal_approx(float(hunt_only_after_b91.get("acc", -9.0)), 0.25), "fauna tick loop hunt-only tick never consults ground frustum or d inputs and leaves the node untouched")
 var badthink_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var badthink_visual_b91: Node3D = badthink_b91.get("visual", null) as Node3D
 var badthink_pos_b91: Vector3 = badthink_visual_b91.position if badthink_visual_b91 != null else Vector3.ZERO
 badthink_b91["d"] = 10.0
 badthink_b91["vis"] = true
 expect(game._fauna_tick_loop_apply_v91([badthink_b91], ["bad"], [7.0], [true], [], [], Vector2(0.0, 0.0), 0.5, false, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and badthink_visual_b91 != null and is_equal_approx(badthink_visual_b91.position.x, badthink_pos_b91.x) and is_equal_approx(badthink_visual_b91.position.y, badthink_pos_b91.y), "fauna tick loop non-dictionary think copy gives empty before any node write")
 var badwolf_b91: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b91)
 var badwolf_visual_b91: Node3D = badwolf_b91.get("visual", null) as Node3D
 var badwolf_pos_b91: Vector3 = badwolf_visual_b91.position if badwolf_visual_b91 != null else Vector3.ZERO
 badwolf_b91["d"] = 777.0
 badwolf_b91["vis"] = false
 var badwolf_think_b91: Dictionary = badwolf_b91.duplicate()
 expect(game._fauna_tick_loop_apply_v91([badwolf_b91], [badwolf_think_b91], [7.0], [true], [], ["bad"], Vector2(0.0, 0.0), 0.5, true, 0.1, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and is_equal_approx(float(badwolf_b91.get("d", -9.0)), 777.0) and badwolf_visual_b91 != null and is_equal_approx(badwolf_visual_b91.position.x, badwolf_pos_b91.x) and is_equal_approx(badwolf_visual_b91.position.y, badwolf_pos_b91.y), "fauna tick loop due tick with a non-dictionary wolf gives empty with no vis writes and no node writes")
 parent_b91.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick loop adds no nodes under the game and leaves switches unchanged")
 # Batch 92 (FAUNA tick composed): the batch-88 prologue/manage
 # timing threaded into the batch-91 whole loop (part-002:
 # 1521-1538): wait phases never run the loop, run ticks run
 # manage when due before the loop over the post-manage list,
 # fN advances on run ticks, vis_due threads into the loop,
 # and loop pre-loop failures keep the manage fields. Temporary
 # parent only; no production caller, no switch change.
 var parent_b92 := Node3D.new()
 var live_b92: Array = []
 var groups_b92: Array = []
 var live_map_b92: Dictionary = {}
 var group_a_b92: Dictionary = {"kind": "poultry", "key": "tick92a", "members": [ground_member_b83.duplicate()]}
 var spawn_a_b92: Dictionary = game._fauna_spawn_group_v85(group_a_b92, live_b92, parent_b92)
 var perch_base_b92: Dictionary = one_member_b82.duplicate()
 perch_base_b92["t"] = 5.0
 perch_base_b92["state"] = "graze"
 perch_base_b92["hop"] = 0.0
 perch_base_b92["hy"] = 0.0
 perch_base_b92["extra"] = ""
 perch_base_b92["extra_t"] = 0.0
 var perch_group_b92: Dictionary = {"kind": "perch", "key": "perch92", "member": perch_base_b92.duplicate()}
 var spawn_perch_b92: Dictionary = game._fauna_spawn_group_v85(perch_group_b92, live_b92, parent_b92)
 var hunt_inst_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 hunt_inst_b92["hunt"] = true
 hunt_inst_b92["acc"] = 0.25
 var hunt_group_b92: Dictionary = {"kind": "hunt", "key": "hunt92", "members": []}
 var hunt_reg_b92: Dictionary = game._fauna_register_instantiated_v84(hunt_inst_b92, live_b92, hunt_group_b92)
 var chicken_b92: Dictionary = live_b92[0] if live_b92.size() == 3 else {}
 var crow_b92: Dictionary = live_b92[1] if live_b92.size() == 3 else {}
 var hunt_b92: Dictionary = live_b92[2] if live_b92.size() == 3 else {}
 var chicken_visual_b92: Node3D = chicken_b92.get("visual", null) as Node3D
 var chicken_anim_b92: AnimationPlayer = chicken_b92.get("anim", null) as AnimationPlayer
 var crow_visual_b92: Node3D = crow_b92.get("visual", null) as Node3D
 var crow_anim_b92: AnimationPlayer = crow_b92.get("anim", null) as AnimationPlayer
 var hunt_visual_b92: Node3D = hunt_b92.get("visual", null) as Node3D
 var chicken_anim_pos_b92: float = chicken_anim_b92.current_animation_position if chicken_anim_b92 != null else -9.0
 if hunt_visual_b92 != null:
  hunt_visual_b92.position = Vector3(-3.0, -4.0, -5.0)
  hunt_visual_b92.visible = true
 var think_chicken_b92: Dictionary = chicken_b92.duplicate()
 think_chicken_b92["x"] = 16.0
 think_chicken_b92["z"] = 26.0
 think_chicken_b92["face"] = 1.25
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var run_a_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.5, 0.05, 0.1, false, {}, {}, live_map_b92, live_b92, groups_b92, parent_b92, [think_chicken_b92, {}, {}], [7.0, 99.0, INF], [true, true, true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0)
 var rand_after_a_b92: int = int(rand_state_b73["i"])
 var results_a_b92: Array = run_a_b92.get("results", [])
 var result_a0_b92: Dictionary = results_a_b92[0] if results_a_b92.size() == 3 else {}
 var result_a1_b92: Dictionary = results_a_b92[1] if results_a_b92.size() == 3 else {}
 var result_a2_b92: Dictionary = results_a_b92[2] if results_a_b92.size() == 3 else {}
 var vis_a_b92: Dictionary = run_a_b92.get("vis", {})
 var vis_stats_a_b92: Dictionary = vis_a_b92.get("stats", {})
 var chicken_after_b92: Dictionary = live_b92[0] if live_b92.size() == 3 else {}
 var crow_after_b92: Dictionary = live_b92[1] if live_b92.size() == 3 else {}
 var hunt_after_b92: Dictionary = live_b92[2] if live_b92.size() == 3 else {}
 expect(not spawn_a_b92.is_empty() and not spawn_perch_b92.is_empty() and not hunt_reg_b92.is_empty() and not run_a_b92.is_empty() and String(run_a_b92.get("phase", "?")) == "run" and run_a_b92.get("loop_ran", false) == true and run_a_b92.get("applied", false) == true and run_a_b92.get("manage_ran", true) == false and int(run_a_b92.get("count", -1)) == 3 and int(run_a_b92.get("applied_count", -1)) == 3 and int(run_a_b92.get("hunt_skipped", -1)) == 1 and run_a_b92.get("vis_recomputed", false) == true and int(run_a_b92.get("frame_n_after", -1)) == 1 and is_equal_approx(float(run_a_b92.get("sp_t_after", -9.0)), 0.4) and is_equal_approx(float(run_a_b92.get("vis_t_after", -9.0)), 0.25) and int(vis_stats_a_b92.get("n", -1)) == 3 and int(vis_stats_a_b92.get("near", -1)) == 3 and String(result_a0_b92.get("route", "?")) == "think" and String(result_a1_b92.get("route", "?")) == "perch" and String(result_a2_b92.get("route", "?")) == "hunt_skip" and chicken_visual_b92 != null and is_equal_approx(chicken_visual_b92.position.x, 12.0) and is_equal_approx(chicken_visual_b92.position.y, 7.0) and is_equal_approx(chicken_visual_b92.position.z, 21.0) and is_equal_approx(chicken_visual_b92.rotation.y, 1.25) and chicken_visual_b92.visible == true and chicken_anim_b92 != null and chicken_anim_b92.current_animation_position > chicken_anim_pos_b92 and is_equal_approx(float(chicken_after_b92.get("x", -9.0)), 16.0) and crow_visual_b92 != null and is_equal_approx(crow_visual_b92.position.y, 8.01) and crow_visual_b92.visible == true and crow_anim_b92 != null and crow_anim_b92.current_animation == String(result_a1_b92.get("played_clip", "?")) and hunt_visual_b92 != null and is_equal_approx(hunt_visual_b92.position.x, -3.0) and is_equal_approx(hunt_visual_b92.position.y, -4.0) and is_equal_approx(hunt_visual_b92.position.z, -5.0) and hunt_visual_b92.visible == true and is_equal_approx(float(hunt_after_b92.get("acc", -9.0)), 0.25), "fauna tick composed run tick with vis due threads timers frame and vis_due into the whole loop driving think perch and hunt members")
 expect(rand_after_a_b92 == 0, "fauna tick composed run tick consumes no random draws in the think perch hunt composition")
 var stale_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var stale_visual_b92: Node3D = stale_b92.get("visual", null) as Node3D
 stale_b92["d"] = 500.0
 stale_b92["vis"] = false
 stale_b92["acc"] = 0.55
 var stale_live_b92: Array = [stale_b92]
 var stale_out_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.5, 0.5, 0.1, false, {}, {}, {}, stale_live_b92, [], parent_b92, [{}], [9.0], [true], ["bad"], Vector2(100.0, 0.0), -1.0, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 5)
 var stale_results_b92: Array = stale_out_b92.get("results", [])
 var stale_result_b92: Dictionary = stale_results_b92[0] if stale_results_b92.size() == 1 else {}
 var stale_after_b92: Dictionary = stale_live_b92[0] if stale_live_b92.size() == 1 else {}
 expect(not stale_out_b92.is_empty() and String(stale_out_b92.get("phase", "?")) == "run" and stale_out_b92.get("loop_ran", false) == true and stale_out_b92.get("applied", false) == true and stale_out_b92.get("vis_recomputed", true) == false and int(stale_out_b92.get("frame_n_after", -1)) == 6 and is_equal_approx(float(stale_out_b92.get("sp_t_after", -9.0)), 0.4) and is_equal_approx(float(stale_out_b92.get("vis_t_after", -9.0)), 0.4) and String(stale_result_b92.get("route", "?")) == "none" and stale_visual_b92 != null and is_equal_approx(stale_visual_b92.position.x, 10.0) and is_equal_approx(stale_visual_b92.position.y, 9.0) and is_equal_approx(stale_visual_b92.position.z, 20.0) and stale_visual_b92.visible == false and is_equal_approx(float(stale_after_b92.get("acc", -9.0)), 0.6), "fauna tick composed not-due vis tick uses the stale record d ignores pop and wolves and advances frame and timers")
 var waitload_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var waitload_visual_b92: Node3D = waitload_b92.get("visual", null) as Node3D
 if waitload_visual_b92 != null:
  waitload_visual_b92.position = Vector3(-1.0, -2.0, -3.0)
  waitload_visual_b92.visible = true
 var waitload_live_b92: Array = [waitload_b92]
 var waitload_out_b92: Dictionary = game._fauna_tick_composed_v92(false, false, true, 0.0, false, 0.0, 0.3, 0.1, false, {}, {}, {}, waitload_live_b92, [], parent_b92, [{}], [7.0], [true], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 7)
 expect(not waitload_out_b92.is_empty() and String(waitload_out_b92.get("phase", "?")) == "wait_load" and waitload_out_b92.get("loop_ran", true) == false and waitload_out_b92.get("loop_failed", true) == false and waitload_out_b92.get("applied", true) == false and int(waitload_out_b92.get("count", -1)) == 1 and int(waitload_out_b92.get("applied_count", -1)) == 0 and int(waitload_out_b92.get("frame_n_after", -1)) == 7 and is_equal_approx(float(waitload_out_b92.get("sp_t_after", -9.0)), 0.0) and is_equal_approx(float(waitload_out_b92.get("vis_t_after", -9.0)), 0.3) and (waitload_out_b92.get("results", [1]) as Array).is_empty() and waitload_visual_b92 != null and is_equal_approx(waitload_visual_b92.position.x, -1.0) and is_equal_approx(waitload_visual_b92.position.y, -2.0) and is_equal_approx(waitload_visual_b92.position.z, -3.0) and waitload_visual_b92.visible == true, "fauna tick composed wait-load tick never runs the loop keeps the frame and timers and leaves the node untouched")
 var waitlazy_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var waitlazy_visual_b92: Node3D = waitlazy_b92.get("visual", null) as Node3D
 if waitlazy_visual_b92 != null:
  waitlazy_visual_b92.position = Vector3(-1.0, -2.0, -3.0)
  waitlazy_visual_b92.visible = true
 var waitlazy_live_b92: Array = [waitlazy_b92]
 var waitlazy_out_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 100.0, false, 0.0, 0.3, 0.1, false, {}, {}, {}, waitlazy_live_b92, [], parent_b92, [{}], [7.0], [true], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 3)
 expect(not waitlazy_out_b92.is_empty() and String(waitlazy_out_b92.get("phase", "?")) == "wait_lazy" and waitlazy_out_b92.get("loop_ran", true) == false and int(waitlazy_out_b92.get("frame_n_after", -1)) == 3 and is_equal_approx(float(waitlazy_out_b92.get("sp_t_after", -9.0)), 0.0) and is_equal_approx(float(waitlazy_out_b92.get("vis_t_after", -9.0)), 0.3) and waitlazy_visual_b92 != null and is_equal_approx(waitlazy_visual_b92.position.x, -1.0) and is_equal_approx(waitlazy_visual_b92.position.y, -2.0) and is_equal_approx(waitlazy_visual_b92.position.z, -3.0), "fauna tick composed lazy-window tick never runs the loop even at zero sp_t and leaves timers frame and node untouched")
 var startnow_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var startnow_visual_b92: Node3D = startnow_b92.get("visual", null) as Node3D
 if startnow_visual_b92 != null:
  startnow_visual_b92.position = Vector3(-1.0, -2.0, -3.0)
  startnow_visual_b92.visible = true
 var startnow_live_b92: Array = [startnow_b92]
 var startnow_out_b92: Dictionary = game._fauna_tick_composed_v92(false, true, true, 0.0, false, 0.0, 0.3, 0.1, false, {}, {}, {}, startnow_live_b92, [], parent_b92, [{}], [7.0], [true], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 9)
 expect(not startnow_out_b92.is_empty() and String(startnow_out_b92.get("phase", "?")) == "start_now" and startnow_out_b92.get("started_after", false) == true and startnow_out_b92.get("loop_ran", true) == false and int(startnow_out_b92.get("frame_n_after", -1)) == 9 and is_equal_approx(float(startnow_out_b92.get("sp_t_after", -9.0)), 0.0) and is_equal_approx(float(startnow_out_b92.get("vis_t_after", -9.0)), 0.3) and startnow_visual_b92 != null and is_equal_approx(startnow_visual_b92.position.x, -1.0) and is_equal_approx(startnow_visual_b92.position.y, -2.0) and is_equal_approx(startnow_visual_b92.position.z, -3.0), "fauna tick composed start tick reports started never runs the loop and leaves timers frame and node untouched")
 var live_map_f_b92: Dictionary = {}
 var live_f_b92: Array = []
 var groups_f_b92: Array = []
 var plan_f_b92: Dictionary = {"want": ["V22"], "spawn_farms": ["V22"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_f_b92: Dictionary = {"kind": "poultry", "key": "tick92f", "members": [ground_member_b83.duplicate()]}
 var think_f_b92: Dictionary = ground_member_b83.duplicate()
 think_f_b92["x"] = 16.0
 think_f_b92["z"] = 26.0
 think_f_b92["face"] = 1.25
 var run_f_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_f_b92, {"V22": [group_f_b92]}, live_map_f_b92, live_f_b92, groups_f_b92, parent_b92, [think_f_b92], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0)
 var spawned_f_b92: Dictionary = live_f_b92[0] if live_f_b92.size() == 1 else {}
 var spawned_visual_f_b92: Node3D = spawned_f_b92.get("visual", null) as Node3D
 expect(not run_f_b92.is_empty() and String(run_f_b92.get("phase", "?")) == "run" and run_f_b92.get("manage_ran", false) == true and run_f_b92.get("spawned", []) == ["V22"] and int(run_f_b92.get("spawned_groups", -1)) == 1 and int(run_f_b92.get("spawned_members", -1)) == 1 and run_f_b92.get("live_keys", []) == ["V22"] and run_f_b92.get("loop_ran", false) == true and run_f_b92.get("applied", false) == true and int(run_f_b92.get("count", -1)) == 1 and run_f_b92.get("vis_recomputed", false) == true and int(run_f_b92.get("frame_n_after", -1)) == 1 and is_equal_approx(float(run_f_b92.get("sp_t_after", -9.0)), 1.0) and is_equal_approx(float(run_f_b92.get("vis_t_after", -9.0)), 0.25) and live_map_f_b92.size() == 1 and live_f_b92.size() == 1 and groups_f_b92.size() == 1 and spawned_visual_f_b92 != null and spawned_visual_f_b92.get_parent() == parent_b92 and is_equal_approx(spawned_visual_f_b92.position.x, 12.0) and is_equal_approx(spawned_visual_f_b92.position.y, 7.0) and is_equal_approx(spawned_visual_f_b92.position.z, 21.0) and spawned_visual_f_b92.visible == true, "fauna tick composed due manage tick spawns through batch-87 then drives the spawned chicken through the loop over the post-manage list")
 var live_map_g_b92: Dictionary = {}
 var live_g_b92: Array = []
 var groups_g_b92: Array = []
 var plan_g_b92: Dictionary = {"want": ["V23"], "spawn_farms": ["V23"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_g_b92: Dictionary = {"kind": "poultry", "key": "tick92g", "members": [ground_member_b83.duplicate()]}
 var think_g_b92: Dictionary = ground_member_b83.duplicate()
 think_g_b92["x"] = 16.0
 think_g_b92["z"] = 26.0
 think_g_b92["face"] = 1.25
 var run_g_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_g_b92, {"V23": [group_g_b92]}, live_map_g_b92, live_g_b92, groups_g_b92, parent_b92, [think_g_b92], [INF], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0)
 var spawned_g_b92: Dictionary = live_g_b92[0] if live_g_b92.size() == 1 else {}
 var spawned_visual_g_b92: Node3D = spawned_g_b92.get("visual", null) as Node3D
 expect(not run_g_b92.is_empty() and run_g_b92.get("manage_ran", false) == true and run_g_b92.get("spawned", []) == ["V23"] and run_g_b92.get("loop_ran", true) == false and run_g_b92.get("loop_failed", false) == true and run_g_b92.get("applied", true) == false and int(run_g_b92.get("count", -1)) == 1 and int(run_g_b92.get("frame_n_after", -1)) == 1 and live_map_g_b92.size() == 1 and live_g_b92.size() == 1 and groups_g_b92.size() == 1 and spawned_visual_g_b92 != null and spawned_visual_g_b92.get_parent() == parent_b92 and is_equal_approx(spawned_visual_g_b92.position.x, 10.0) and is_equal_approx(spawned_visual_g_b92.position.y, 5.0) and is_equal_approx(spawned_visual_g_b92.position.z, 20.0) and spawned_visual_g_b92.visible == false, "fauna tick composed due manage tick keeps the spawn when the loop precheck fails and writes no loop node")
 var live_map_h_b92: Dictionary = {}
 var live_h_b92: Array = []
 var groups_h_b92: Array = []
 var plan_h_b92: Dictionary = {"want": ["V24"], "spawn_farms": ["V24"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_h_b92: Dictionary = {"kind": "poultry", "key": "tick92h", "members": [ground_member_b83.duplicate()]}
 var member_h_b92: Dictionary = (group_h_b92.get("members", []) as Array)[0] if (group_h_b92.get("members", []) as Array).size() == 1 else {}
 var children_h_b92: int = parent_b92.get_child_count()
 expect(game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.5, -0.1, false, plan_h_b92, {"V24": [group_h_b92]}, live_map_h_b92, live_h_b92, groups_h_b92, parent_b92, [], [], [], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and live_map_h_b92.is_empty() and live_h_b92.is_empty() and groups_h_b92.is_empty() and parent_b92.get_child_count() == children_h_b92 and not member_h_b92.has("visual"), "fauna tick composed negative dt propagates the prologue empty before any manage spawn")
 var live_map_i_b92: Dictionary = {}
 var live_i_b92: Array = []
 var groups_i_b92: Array = []
 var plan_i_b92: Dictionary = {"want": ["V25"], "spawn_farms": ["V25"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_i_b92: Dictionary = {"kind": "poultry", "key": "tick92i", "members": [ground_member_b83.duplicate()]}
 var member_i_b92: Dictionary = (group_i_b92.get("members", []) as Array)[0] if (group_i_b92.get("members", []) as Array).size() == 1 else {}
 var children_i_b92: int = parent_b92.get_child_count()
 expect(game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_i_b92, {"V25": [group_i_b92]}, live_map_i_b92, live_i_b92, groups_i_b92, parent_b92, [], [], [], [], Vector2(INF, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0).is_empty() and live_map_i_b92.is_empty() and live_i_b92.is_empty() and groups_i_b92.is_empty() and parent_b92.get_child_count() == children_i_b92 and not member_i_b92.has("visual"), "fauna tick composed infinite player position gives empty before any manage spawn")
 var empty_out_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.5, 0.05, 0.1, false, {}, {}, {}, [], [], parent_b92, [], [], [], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 2)
 expect(not empty_out_b92.is_empty() and String(empty_out_b92.get("phase", "?")) == "run" and empty_out_b92.get("loop_ran", false) == true and empty_out_b92.get("applied", false) == true and int(empty_out_b92.get("count", -1)) == 0 and empty_out_b92.get("vis_recomputed", false) == true and int(empty_out_b92.get("frame_n_after", -1)) == 3 and is_equal_approx(float(empty_out_b92.get("sp_t_after", -9.0)), 0.4) and is_equal_approx(float(empty_out_b92.get("vis_t_after", -9.0)), 0.25), "fauna tick composed run tick over an empty live list is a valid zero count loop with timers and frame advanced")
 var hunt_only_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var hunt_only_visual_b92: Node3D = hunt_only_b92.get("visual", null) as Node3D
 hunt_only_b92["hunt"] = true
 hunt_only_b92["acc"] = 0.25
 if hunt_only_visual_b92 != null:
  hunt_only_visual_b92.position = Vector3(-3.0, -4.0, -5.0)
  hunt_only_visual_b92.visible = true
 var hunt_live_b92: Array = [hunt_only_b92]
 var hunt_out_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.1, false, {}, {}, {}, hunt_live_b92, [], parent_b92, [{}], [INF], ["bad"], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(INF, 0.0), true, 0)
 var hunt_results_b92: Array = hunt_out_b92.get("results", [])
 var hunt_result_b92: Dictionary = hunt_results_b92[0] if hunt_results_b92.size() == 1 else {}
 var hunt_only_after_b92: Dictionary = hunt_live_b92[0] if hunt_live_b92.size() == 1 else {}
 expect(not hunt_out_b92.is_empty() and hunt_out_b92.get("loop_ran", false) == true and hunt_out_b92.get("applied", false) == true and int(hunt_out_b92.get("hunt_skipped", -1)) == 1 and String(hunt_result_b92.get("route", "?")) == "hunt_skip" and int(hunt_out_b92.get("frame_n_after", -1)) == 1 and is_equal_approx(float(hunt_out_b92.get("sp_t_after", -9.0)), 1.9) and is_equal_approx(float(hunt_out_b92.get("vis_t_after", -9.0)), 1.9) and hunt_only_visual_b92 != null and is_equal_approx(hunt_only_visual_b92.position.x, -3.0) and is_equal_approx(hunt_only_visual_b92.position.y, -4.0) and is_equal_approx(hunt_only_visual_b92.position.z, -5.0) and hunt_only_visual_b92.visible == true and is_equal_approx(float(hunt_only_after_b92.get("acc", -9.0)), 0.25), "fauna tick composed hunt-only tick never consults ground frustum org or d inputs and leaves the node untouched")
 var mis_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var mis_visual_b92: Node3D = mis_b92.get("visual", null) as Node3D
 var mis_pos_b92: Vector3 = mis_visual_b92.position if mis_visual_b92 != null else Vector3.ZERO
 mis_b92["d"] = 10.0
 mis_b92["vis"] = true
 var mis_live_b92: Array = [mis_b92]
 var mis_out_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.5, 0.5, 0.1, false, {}, {}, {}, mis_live_b92, [], parent_b92, [], [7.0], [true], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 4)
 expect(not mis_out_b92.is_empty() and String(mis_out_b92.get("phase", "?")) == "run" and mis_out_b92.get("manage_ran", true) == false and mis_out_b92.get("loop_ran", true) == false and mis_out_b92.get("loop_failed", false) == true and mis_out_b92.get("applied", true) == false and int(mis_out_b92.get("count", -1)) == 1 and int(mis_out_b92.get("applied_count", -1)) == 0 and int(mis_out_b92.get("frame_n_after", -1)) == 5 and is_equal_approx(float(mis_out_b92.get("sp_t_after", -9.0)), 0.4) and mis_visual_b92 != null and is_equal_approx(mis_visual_b92.position.x, mis_pos_b92.x) and is_equal_approx(mis_visual_b92.position.y, mis_pos_b92.y) and is_equal_approx(mis_visual_b92.position.z, mis_pos_b92.z), "fauna tick composed misaligned loop inputs return a failure dictionary keeping prologue fields with no node write")
 var mid1_b92: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b92)
 var mid1_visual_b92: Node3D = mid1_b92.get("visual", null) as Node3D
 mid1_b92["d"] = 10.0
 mid1_b92["vis"] = true
 var mid_think_b92: Dictionary = mid1_b92.duplicate()
 mid_think_b92["x"] = 12.0
 var mid_bad_b92: Dictionary = ground_member_b83.duplicate()
 mid_bad_b92["d"] = 10.0
 mid_bad_b92["vis"] = true
 var mid_live_b92: Array = [mid1_b92, mid_bad_b92]
 var mid_out_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.1, false, {}, {}, {}, mid_live_b92, [], parent_b92, [mid_think_b92, {}], [7.0, 7.0], [true, true], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0)
 var mid_results_b92: Array = mid_out_b92.get("results", [])
 expect(not mid_out_b92.is_empty() and mid_out_b92.get("loop_ran", false) == true and mid_out_b92.get("loop_failed", false) == true and mid_out_b92.get("applied", true) == false and int(mid_out_b92.get("failed_index", -1)) == 1 and int(mid_out_b92.get("applied_count", -1)) == 1 and int(mid_out_b92.get("count", -1)) == 2 and mid_results_b92.size() == 1 and int(mid_out_b92.get("frame_n_after", -1)) == 1 and mid1_visual_b92 != null and is_equal_approx(mid1_visual_b92.position.x, 12.0) and is_equal_approx(mid1_visual_b92.position.y, 7.0) and is_equal_approx(mid1_visual_b92.position.z, 20.0), "fauna tick composed mid-loop member failure passes failed index and earlier results through with the first member written")
 var wolf_flag_b92: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, false, 0.5, 0.5, 0.1, true, {}, {}, {}, [], [], parent_b92, [], [], [], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0)
 expect(not wolf_flag_b92.is_empty() and String(wolf_flag_b92.get("phase", "?")) == "run" and wolf_flag_b92.get("wolf_tick", false) == true and wolf_flag_b92.get("need_wolf_reskin", false) == true and wolf_flag_b92.get("wq_after", false) == true and wolf_flag_b92.get("frame_advance", false) == true and wolf_flag_b92.get("loop_ran", false) == true and wolf_flag_b92.get("applied", false) == true and int(wolf_flag_b92.get("count", -1)) == 0, "fauna tick composed run tick threads the wolf_tick gate reskin need and frame advance decisions to the caller without executing wolfTick")
 parent_b92.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick composed adds no nodes under the game and leaves switches unchanged")
 # Batch 93 (FAUNA think in loop): batch-73 think() execution inside
 # the batch-91 loop with think-route clip starting through batch-90
 # (part-002:1488-1516, 1534, 1336), only when execute_think is set;
 # legacy caller-copy behavior is unchanged when it is not. Temporary
 # parent only; no production caller, no switch change.
 var parent_b93 := Node3D.new()
 var desc_a_b93: Dictionary = ground_member_b83.duplicate()
 desc_a_b93["t"] = 1.0
 desc_a_b93["face"] = 0.0
 var group_a_b93: Dictionary = {"kind": "poultry", "key": "tick93a", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_a_b93]}
 var live_a_b93: Array = []
 var spawn_a_b93: Dictionary = game._fauna_spawn_group_v85(group_a_b93, live_a_b93, parent_b93)
 var live0_a_b93: Dictionary = live_a_b93[0] if live_a_b93.size() == 1 else {}
 live0_a_b93["d"] = 2.0
 live0_a_b93["vis"] = true
 var visual_a_b93: Node3D = live0_a_b93.get("visual", null) as Node3D
 var anim_a_b93: AnimationPlayer = live0_a_b93.get("anim", null) as AnimationPlayer
 var clips_a_b93: Array = live0_a_b93.get("clips", []) as Array
 var expected_a_b93: String = "Walk" if clips_a_b93.has("Walk") else ("Idle" if clips_a_b93.has("Idle") else (String(clips_a_b93[0]) if not clips_a_b93.is_empty() else ""))
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var out_a_b93: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, live_a_b93, [group_a_b93], parent_b93, [{}], [7.0], [true], [], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var draws_a_b93: int = int(rand_state_b73["i"])
 var results_a_b93: Array = out_a_b93.get("results", [])
 var result_a_b93: Dictionary = results_a_b93[0] if results_a_b93.size() == 1 else {}
 var after_a_b93: Dictionary = live_a_b93[0] if live_a_b93.size() == 1 else {}
 var members_a_b93: Array = group_a_b93.get("members", []) as Array
 var gmember_a_b93: Dictionary = members_a_b93[0] if members_a_b93.size() == 1 else {}
 expect(not spawn_a_b93.is_empty() and out_a_b93.get("applied", false) == true and out_a_b93.get("loop_ran", false) == true and int(out_a_b93.get("think_count", -1)) == 1 and String(result_a_b93.get("route", "?")) == "think" and result_a_b93.get("think_executed", false) == true and String(result_a_b93.get("think_clip", "?")) == "Walk" and is_equal_approx(float(result_a_b93.get("think_fade", -9.0)), 0.35) and is_equal_approx(float(result_a_b93.get("think_ts", -9.0)), 0.96) and result_a_b93.get("via_step", false) == true and result_a_b93.get("think_moved", true) == false and draws_a_b93 == 0 and String(after_a_b93.get("state", "?")) == "shy" and is_equal_approx(float(after_a_b93.get("tx", -9.0)), 15.0) and is_equal_approx(float(after_a_b93.get("t", -9.0)), 1.1) and is_equal_approx(float(after_a_b93.get("face", -9.0)), PI / 2.0), "fauna tick composed execute_think runs batch-73 think inside the loop deciding shy walk with Walk clip fade and timeScale and no rand draws")
 expect(visual_a_b93 != null and anim_a_b93 != null and String(result_a_b93.get("played_clip", "?")) == expected_a_b93 and anim_a_b93.current_animation == expected_a_b93 and is_equal_approx(anim_a_b93.speed_scale, 0.96) and is_equal_approx(visual_a_b93.position.x, 10.0) and is_equal_approx(visual_a_b93.position.y, 7.0) and is_equal_approx(visual_a_b93.position.z, 20.0) and is_equal_approx(visual_a_b93.rotation.y, PI / 2.0) and visual_a_b93.visible == true and String(gmember_a_b93.get("state", "?")) == "shy" and is_equal_approx(float(gmember_a_b93.get("tx", -9.0)), 15.0), "fauna tick composed execute_think starts the think clip with its timeScale writes the node and syncs the group member")
 var desc_b0_b93: Dictionary = game._fauna_member_v71("deer", 0.0, 0.0, 0.0, 0.0, height_b83)
 desc_b0_b93["t"] = 1.0
 desc_b0_b93["face"] = 0.0
 var desc_b1_b93: Dictionary = game._fauna_member_v71("deer", 2.0, 0.0, 0.0, 0.0, height_b83)
 desc_b1_b93["t"] = 1.0
 desc_b1_b93["face"] = 0.0
 var group_b_b93: Dictionary = {"kind": "wild", "key": "tick93flee", "x": 0.0, "z": 0.0, "rad": 10.0, "flee": true, "members": [desc_b0_b93, desc_b1_b93]}
 var live_b_b93: Array = []
 var spawn_b_b93: Dictionary = game._fauna_spawn_group_v85(group_b_b93, live_b_b93, parent_b93)
 var liveb0_b93: Dictionary = live_b_b93[0] if live_b_b93.size() == 2 else {}
 var liveb1_b93: Dictionary = live_b_b93[1] if live_b_b93.size() == 2 else {}
 liveb0_b93["d"] = 5.0
 liveb0_b93["vis"] = true
 liveb1_b93["d"] = 3.0
 liveb1_b93["vis"] = true
 var visual_b0_b93: Node3D = liveb0_b93.get("visual", null) as Node3D
 var anim_b0_b93: AnimationPlayer = liveb0_b93.get("anim", null) as AnimationPlayer
 var clips_b0_b93: Array = liveb0_b93.get("clips", []) as Array
 var expected_b0_b93: String = "Run" if clips_b0_b93.has("Run") else ("Idle" if clips_b0_b93.has("Idle") else (String(clips_b0_b93[0]) if not clips_b0_b93.is_empty() else ""))
 var visual_b1_b93: Node3D = liveb1_b93.get("visual", null) as Node3D
 var anim_b1_b93: AnimationPlayer = liveb1_b93.get("anim", null) as AnimationPlayer
 var clips_b1_b93: Array = liveb1_b93.get("clips", []) as Array
 var expected_b1_b93: String = "Run" if clips_b1_b93.has("Run") else ("Idle" if clips_b1_b93.has("Idle") else (String(clips_b1_b93[0]) if not clips_b1_b93.is_empty() else ""))
 rand_state_b73["vals"] = [0.1, 0.2, 0.3, 0.4]
 rand_state_b73["i"] = 0
 var out_b_b93: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, live_b_b93, [group_b_b93], parent_b93, [{}, {}], [7.0, 7.0], [true, true], [], Vector2(5.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var draws_b_b93: int = int(rand_state_b73["i"])
 var results_b_b93: Array = out_b_b93.get("results", [])
 var result_b0_b93: Dictionary = results_b_b93[0] if results_b_b93.size() == 2 else {}
 var result_b1_b93: Dictionary = results_b_b93[1] if results_b_b93.size() == 2 else {}
 var after_b0_b93: Dictionary = live_b_b93[0] if live_b_b93.size() == 2 else {}
 var after_b1_b93: Dictionary = live_b_b93[1] if live_b_b93.size() == 2 else {}
 var members_b_b93: Array = group_b_b93.get("members", []) as Array
 var gmember_b0_b93: Dictionary = members_b_b93[0] if members_b_b93.size() == 2 else {}
 var gmember_b1_b93: Dictionary = members_b_b93[1] if members_b_b93.size() == 2 else {}
 expect(not spawn_b_b93.is_empty() and out_b_b93.get("applied", false) == true and int(out_b_b93.get("think_count", -1)) == 2 and draws_b_b93 == 4 and String(result_b0_b93.get("think_clip", "?")) == "Run" and String(result_b1_b93.get("think_clip", "?")) == "Run" and result_b0_b93.get("via_step", false) == true and result_b1_b93.get("via_step", false) == true and result_b0_b93.get("think_moved", true) == false and result_b1_b93.get("think_moved", false) == true and is_equal_approx(float(after_b0_b93.get("fleeT", -9.0)), 4.3) and is_equal_approx(float(after_b0_b93.get("thx", -9.0)), 5.0) and is_equal_approx(float(after_b1_b93.get("fleeT", -9.0)), 3.9) and is_equal_approx(float(gmember_b0_b93.get("fleeT", -9.0)), 4.3) and is_equal_approx(float(gmember_b0_b93.get("thx", -9.0)), 5.0) and is_equal_approx(float(gmember_b1_b93.get("fleeT", -9.0)), 3.9), "fauna tick composed execute_think flee deer pair stamps group flee timers in source draw order with four draws and only the second member moving")
 expect(visual_b0_b93 != null and visual_b1_b93 != null and anim_b0_b93 != null and anim_b1_b93 != null and String(result_b0_b93.get("played_clip", "?")) == expected_b0_b93 and String(result_b1_b93.get("played_clip", "?")) == expected_b1_b93 and anim_b0_b93.current_animation == expected_b0_b93 and anim_b1_b93.current_animation == expected_b1_b93 and is_equal_approx(anim_b0_b93.speed_scale, 1.84 / 3.6) and is_equal_approx(anim_b1_b93.speed_scale, 1.84 / 3.6) and is_equal_approx(visual_b0_b93.position.x, 0.0) and is_equal_approx(visual_b0_b93.position.y, 7.0) and is_equal_approx(visual_b0_b93.position.z, 0.0) and is_equal_approx(visual_b1_b93.position.x, float(after_b1_b93.get("x", -9.0))) and is_equal_approx(visual_b1_b93.position.z, float(after_b1_b93.get("z", -9.0))) and float(after_b1_b93.get("x", -9.0)) > 1.8 and 2.0 > float(after_b1_b93.get("x", -9.0)), "fauna tick composed execute_think flee pair starts Run clips at the flee timeScale and writes the moved member node from the think step")
 var desc_c_b93: Dictionary = ground_member_b83.duplicate()
 desc_c_b93["t"] = 0.1
 desc_c_b93["face"] = 0.0
 var group_c_b93: Dictionary = {"kind": "poultry", "key": "tick93graze", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_c_b93]}
 var live_c_b93: Array = []
 var spawn_c_b93: Dictionary = game._fauna_spawn_group_v85(group_c_b93, live_c_b93, parent_b93)
 var live0_c_b93: Dictionary = live_c_b93[0] if live_c_b93.size() == 1 else {}
 live0_c_b93["d"] = 90.0
 live0_c_b93["vis"] = true
 var visual_c_b93: Node3D = live0_c_b93.get("visual", null) as Node3D
 var anim_c_b93: AnimationPlayer = live0_c_b93.get("anim", null) as AnimationPlayer
 var clips_c_b93: Array = live0_c_b93.get("clips", []) as Array
 var expected_c_b93: String = "Peck" if clips_c_b93.has("Peck") else ("Idle" if clips_c_b93.has("Idle") else (String(clips_c_b93[0]) if not clips_c_b93.is_empty() else ""))
 rand_state_b73["vals"] = [0.4, 0.5]
 rand_state_b73["i"] = 0
 var out_c_b93: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.1, false, {}, {}, {}, live_c_b93, [group_c_b93], parent_b93, [{}], [7.0], [true], [], Vector2(100.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var draws_c_b93: int = int(rand_state_b73["i"])
 var results_c_b93: Array = out_c_b93.get("results", [])
 var result_c_b93: Dictionary = results_c_b93[0] if results_c_b93.size() == 1 else {}
 var after_c_b93: Dictionary = live_c_b93[0] if live_c_b93.size() == 1 else {}
 var members_c_b93: Array = group_c_b93.get("members", []) as Array
 var gmember_c_b93: Dictionary = members_c_b93[0] if members_c_b93.size() == 1 else {}
 expect(not spawn_c_b93.is_empty() and out_c_b93.get("applied", false) == true and int(out_c_b93.get("think_count", -1)) == 1 and String(result_c_b93.get("route", "?")) == "think" and result_c_b93.get("think_executed", false) == true and String(result_c_b93.get("think_clip", "?")) == "Peck" and is_equal_approx(float(result_c_b93.get("think_fade", -9.0)), 0.7) and is_equal_approx(float(result_c_b93.get("think_ts", -9.0)), 1.0) and result_c_b93.get("via_step", true) == false and result_c_b93.get("think_moved", true) == false and draws_c_b93 == 2 and String(after_c_b93.get("state", "?")) == "graze" and is_equal_approx(float(after_c_b93.get("t", -9.0)), 8.5) and String(gmember_c_b93.get("state", "?")) == "graze" and is_equal_approx(float(gmember_c_b93.get("t", -9.0)), 8.5) and String(result_c_b93.get("played_clip", "?")) == expected_c_b93 and anim_c_b93 != null and anim_c_b93.current_animation == expected_c_b93 and is_equal_approx(anim_c_b93.speed_scale, 1.0) and visual_c_b93 != null and is_equal_approx(visual_c_b93.position.x, 10.0) and is_equal_approx(visual_c_b93.position.y, 7.0) and is_equal_approx(visual_c_b93.position.z, 20.0) and is_equal_approx(visual_c_b93.rotation.y, 0.0) and is_equal_approx(float(after_c_b93.get("x", -9.0)), 10.0) and is_equal_approx(float(after_c_b93.get("z", -9.0)), 20.0), "fauna tick composed execute_think expired idle timer decides graze Peck in place with unit timeScale and group sync")
 var perchdesc_d_b93: Dictionary = one_member_b82.duplicate()
 perchdesc_d_b93["t"] = 5.0
 perchdesc_d_b93["state"] = "graze"
 perchdesc_d_b93["hop"] = 0.0
 perchdesc_d_b93["hy"] = 0.0
 perchdesc_d_b93["extra"] = ""
 perchdesc_d_b93["extra_t"] = 0.0
 var perchgroup_d_b93: Dictionary = {"kind": "perch", "key": "perch93", "member": perchdesc_d_b93}
 var live_d_b93: Array = []
 var spawn_perch_d_b93: Dictionary = game._fauna_spawn_group_v85(perchgroup_d_b93, live_d_b93, parent_b93)
 var huntinst_d_b93: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b93)
 huntinst_d_b93["hunt"] = true
 huntinst_d_b93["acc"] = 0.25
 var huntgroup_d_b93: Dictionary = {"kind": "hunt", "key": "hunt93", "members": []}
 var huntreg_d_b93: Dictionary = game._fauna_register_instantiated_v84(huntinst_d_b93, live_d_b93, huntgroup_d_b93)
 var desc_far_d_b93: Dictionary = ground_member_b83.duplicate()
 desc_far_d_b93["t"] = 1.0
 desc_far_d_b93["face"] = 0.0
 var fargroup_d_b93: Dictionary = {"kind": "poultry", "key": "tick93far", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_far_d_b93]}
 var spawn_far_d_b93: Dictionary = game._fauna_spawn_group_v85(fargroup_d_b93, live_d_b93, parent_b93)
 var crowlive_d_b93: Dictionary = live_d_b93[0] if live_d_b93.size() == 3 else {}
 crowlive_d_b93["d"] = 10.0
 crowlive_d_b93["vis"] = true
 var huntlive_d_b93: Dictionary = live_d_b93[1] if live_d_b93.size() == 3 else {}
 var farlive_d_b93: Dictionary = live_d_b93[2] if live_d_b93.size() == 3 else {}
 farlive_d_b93["d"] = 500.0
 farlive_d_b93["vis"] = false
 var crowvisual_d_b93: Node3D = crowlive_d_b93.get("visual", null) as Node3D
 var crowanim_d_b93: AnimationPlayer = crowlive_d_b93.get("anim", null) as AnimationPlayer
 var huntvisual_d_b93: Node3D = huntlive_d_b93.get("visual", null) as Node3D
 if huntvisual_d_b93 != null:
  huntvisual_d_b93.position = Vector3(-3.0, -4.0, -5.0)
  huntvisual_d_b93.visible = true
 var farvisual_d_b93: Node3D = farlive_d_b93.get("visual", null) as Node3D
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var out_d_b93: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.1, false, {}, {}, {}, live_d_b93, [], parent_b93, [{}, {}, {}], [7.0, 99.0, 7.0], [true, true, true], [], Vector2(100.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var draws_d_b93: int = int(rand_state_b73["i"])
 var results_d_b93: Array = out_d_b93.get("results", [])
 var result_d0_b93: Dictionary = results_d_b93[0] if results_d_b93.size() == 3 else {}
 var result_d1_b93: Dictionary = results_d_b93[1] if results_d_b93.size() == 3 else {}
 var result_d2_b93: Dictionary = results_d_b93[2] if results_d_b93.size() == 3 else {}
 var huntafter_d_b93: Dictionary = live_d_b93[1] if live_d_b93.size() == 3 else {}
 var farafter_d_b93: Dictionary = live_d_b93[2] if live_d_b93.size() == 3 else {}
 expect(not spawn_perch_d_b93.is_empty() and not huntreg_d_b93.is_empty() and not spawn_far_d_b93.is_empty() and out_d_b93.get("applied", false) == true and int(out_d_b93.get("think_count", -1)) == 0 and draws_d_b93 == 0 and String(result_d0_b93.get("route", "?")) == "perch" and String(result_d1_b93.get("route", "?")) == "hunt_skip" and String(result_d2_b93.get("route", "?")) == "none" and result_d0_b93.get("think_executed", true) == false and result_d1_b93.get("think_executed", true) == false and result_d2_b93.get("think_executed", true) == false, "fauna tick composed execute_think with perch hunt and far members runs no think and draws no rand")
 expect(crowvisual_d_b93 != null and crowanim_d_b93 != null and String(result_d0_b93.get("played_clip", "")) != "" and crowanim_d_b93.current_animation == String(result_d0_b93.get("played_clip", "?")) and huntvisual_d_b93 != null and is_equal_approx(huntvisual_d_b93.position.x, -3.0) and is_equal_approx(huntvisual_d_b93.position.y, -4.0) and is_equal_approx(huntvisual_d_b93.position.z, -5.0) and huntvisual_d_b93.visible == true and is_equal_approx(float(huntafter_d_b93.get("acc", -9.0)), 0.25), "fauna tick composed execute_think trio still starts the perch clip and leaves the hunt node untouched")
 expect(String(result_d2_b93.get("think_clip", "x")) == "" and String(result_d2_b93.get("played_clip", "x")) == "" and is_equal_approx(float(farafter_d_b93.get("d", -9.0)), 500.0) and farvisual_d_b93 != null and farvisual_d_b93.visible == false and is_equal_approx(farvisual_d_b93.position.y, 7.0) and is_equal_approx(farvisual_d_b93.position.x, 10.0) and is_equal_approx(farvisual_d_b93.position.z, 20.0), "fauna tick composed execute_think far member routes none with no think clip starts hidden at ground height and keeps its distance")
 var desc_e_b93: Dictionary = ground_member_b83.duplicate()
 desc_e_b93["t"] = 1.0
 desc_e_b93["face"] = 0.0
 var group_e_b93: Dictionary = {"kind": "poultry", "key": "tick93inv", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_e_b93]}
 var live_e_b93: Array = []
 var spawn_e_b93: Dictionary = game._fauna_spawn_group_v85(group_e_b93, live_e_b93, parent_b93)
 var live0_e_b93: Dictionary = live_e_b93[0] if live_e_b93.size() == 1 else {}
 live0_e_b93["d"] = 2.0
 live0_e_b93["vis"] = true
 var visual_e_b93: Node3D = live0_e_b93.get("visual", null) as Node3D
 var pos_e_b93: Vector3 = visual_e_b93.position if visual_e_b93 != null else Vector3.ZERO
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var bad_a_b93: Dictionary = game._fauna_tick_loop_apply_v91(live_e_b93, [{}], [7.0], [true], [group_e_b93], [], Vector2(8.0, 20.0), 0.5, false, 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, Callable(), dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var bad_b_b93: Dictionary = game._fauna_tick_loop_apply_v91(live_e_b93, [{}], [7.0], [true], [group_e_b93], [], Vector2(8.0, 20.0), 0.5, false, 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, INF, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var bad_c_b93: Dictionary = game._fauna_tick_loop_apply_v91(live_e_b93, [{}], [7.0], [true], [group_e_b93], ["bad"], Vector2(8.0, 20.0), 0.5, false, 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var draws_e1_b93: int = int(rand_state_b73["i"])
 expect(not spawn_e_b93.is_empty() and bad_a_b93.is_empty() and bad_b_b93.is_empty() and bad_c_b93.is_empty() and draws_e1_b93 == 0 and visual_e_b93 != null and is_equal_approx(visual_e_b93.position.x, pos_e_b93.x) and is_equal_approx(visual_e_b93.position.y, pos_e_b93.y) and is_equal_approx(visual_e_b93.position.z, pos_e_b93.z), "fauna tick loop execute_think with invalid ok callable player speed or wolf gives empty before any node write or rand draw")
 var bad_d_b93: Dictionary = game._fauna_tick_loop_apply_v91(live_e_b93, [{}], [7.0], [true], [], [], Vector2(8.0, 20.0), 0.5, false, 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var bad_e_b93: Dictionary = game._fauna_tick_loop_apply_v91(live_e_b93, [{}], [7.0], [true], [group_e_b93, group_e_b93.duplicate()], [], Vector2(8.0, 20.0), 0.5, false, 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var bad_f_b93: Dictionary = game._fauna_tick_loop_apply_v91(live_e_b93, [{}], [7.0], [true], [group_e_b93], [], Vector2(8.0, 20.0), 0.5, false, 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), -1.0, vil_far_b73, true)
 var draws_e2_b93: int = int(rand_state_b73["i"])
 expect(bad_d_b93.is_empty() and bad_e_b93.is_empty() and bad_f_b93.is_empty() and draws_e2_b93 == 0 and visual_e_b93 != null and is_equal_approx(visual_e_b93.position.x, pos_e_b93.x) and is_equal_approx(visual_e_b93.position.y, pos_e_b93.y) and is_equal_approx(visual_e_b93.position.z, pos_e_b93.z), "fauna tick loop execute_think with missing or duplicate group or negative city wall gives empty before any node write or rand draw")
 var desc_f0_b93: Dictionary = ground_member_b83.duplicate()
 desc_f0_b93["t"] = 0.1
 desc_f0_b93["face"] = 0.0
 var desc_f1_b93: Dictionary = game._fauna_member_v71("chicken", 12.0, 20.0, 10.0, 20.0, height_b83)
 desc_f1_b93["t"] = 0.1
 desc_f1_b93["face"] = 0.0
 var group_f_b93: Dictionary = {"kind": "poultry", "key": "tick93mid", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_f0_b93, desc_f1_b93]}
 var live_f_b93: Array = []
 var spawn_f_b93: Dictionary = game._fauna_spawn_group_v85(group_f_b93, live_f_b93, parent_b93)
 var livef0_b93: Dictionary = live_f_b93[0] if live_f_b93.size() == 2 else {}
 var livef1_b93: Dictionary = live_f_b93[1] if live_f_b93.size() == 2 else {}
 livef0_b93["d"] = 90.0
 livef0_b93["vis"] = true
 livef1_b93["d"] = 88.0
 livef1_b93["vis"] = true
 var visual_f0_b93: Node3D = livef0_b93.get("visual", null) as Node3D
 var visual_f1_b93: Node3D = livef1_b93.get("visual", null) as Node3D
 var pos_f1_b93: Vector3 = visual_f1_b93.position if visual_f1_b93 != null else Vector3.ZERO
 rand_state_b73["vals"] = [0.4, 0.5, 2.0, 0.5]
 rand_state_b73["i"] = 0
 var out_f_b93: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.1, false, {}, {}, {}, live_f_b93, [group_f_b93], parent_b93, [{}, {}], [7.0, 7.0], [true, true], [], Vector2(100.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true)
 var draws_f_b93: int = int(rand_state_b73["i"])
 var results_f_b93: Array = out_f_b93.get("results", [])
 var result_f0_b93: Dictionary = results_f_b93[0] if results_f_b93.size() == 1 else {}
 var after_f0_b93: Dictionary = live_f_b93[0] if live_f_b93.size() == 2 else {}
 var after_f1_b93: Dictionary = live_f_b93[1] if live_f_b93.size() == 2 else {}
 var members_f_b93: Array = group_f_b93.get("members", []) as Array
 var gmember_f_b93: Dictionary = members_f_b93[1] if members_f_b93.size() == 2 else {}
 expect(not spawn_f_b93.is_empty() and not out_f_b93.is_empty() and out_f_b93.get("loop_ran", false) == true and out_f_b93.get("loop_failed", false) == true and out_f_b93.get("applied", true) == false and int(out_f_b93.get("failed_index", -1)) == 1 and int(out_f_b93.get("applied_count", -1)) == 1 and int(out_f_b93.get("think_count", -1)) == 1 and results_f_b93.size() == 1 and result_f0_b93.get("think_executed", false) == true and String(result_f0_b93.get("think_clip", "?")) == "Peck" and draws_f_b93 == 3, "fauna tick composed execute_think mid-loop invalid rand stops at the second member with one think counted and three draws")
 expect(String(after_f0_b93.get("state", "?")) == "graze" and visual_f0_b93 != null and is_equal_approx(visual_f0_b93.position.x, 10.0) and is_equal_approx(visual_f0_b93.position.y, 7.0) and is_equal_approx(visual_f0_b93.position.z, 20.0) and String(after_f1_b93.get("state", "?")) == "idle" and String(gmember_f_b93.get("state", "?")) == "idle" and visual_f1_b93 != null and is_equal_approx(visual_f1_b93.position.x, pos_f1_b93.x) and is_equal_approx(visual_f1_b93.position.y, pos_f1_b93.y) and is_equal_approx(visual_f1_b93.position.z, pos_f1_b93.z), "fauna tick composed execute_think mid-loop stop keeps the first member graze write and leaves the second member record group and node untouched")
 var inst_g_b93: Dictionary = game._fauna_instantiate_v83(ground_member_b83, parent_b93)
 var visual_g_b93: Node3D = inst_g_b93.get("visual", null) as Node3D
 var pos_g_b93: Vector3 = visual_g_b93.position if visual_g_b93 != null else Vector3.ZERO
 inst_g_b93["d"] = 10.0
 inst_g_b93["vis"] = true
 var think_g_b93: Dictionary = inst_g_b93.duplicate()
 var out_g_b93: Dictionary = game._fauna_tick_member_apply_v90(inst_g_b93, think_g_b93, 0.1, 10.0, Vector2(0.0, 0.0), rand_b73, false, false, {}, 7.0, Vector2(0.0, 0.0), true, true, 0, "Walk", 0.35, -1.0)
 expect(out_g_b93.is_empty() and visual_g_b93 != null and is_equal_approx(visual_g_b93.position.x, pos_g_b93.x) and is_equal_approx(visual_g_b93.position.y, pos_g_b93.y) and is_equal_approx(visual_g_b93.position.z, pos_g_b93.z), "fauna tick member apply rejects a non-positive think timeScale before any node write")
 var desc_h_b93: Dictionary = ground_member_b83.duplicate()
 var group_h_b93: Dictionary = {"kind": "poultry", "key": "tick93leg", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_h_b93]}
 var live_h_b93: Array = []
 var spawn_h_b93: Dictionary = game._fauna_spawn_group_v85(group_h_b93, live_h_b93, parent_b93)
 var live0_h_b93: Dictionary = live_h_b93[0] if live_h_b93.size() == 1 else {}
 live0_h_b93["d"] = 2.0
 live0_h_b93["vis"] = true
 var think_h_b93: Dictionary = live0_h_b93.duplicate()
 think_h_b93["x"] = 16.0
 think_h_b93["z"] = 26.0
 think_h_b93["face"] = 1.25
 var visual_h_b93: Node3D = live0_h_b93.get("visual", null) as Node3D
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var out_h_b93: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, live_h_b93, [], parent_b93, [think_h_b93], [7.0], [true], [], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, INF, Callable(), Callable(), Vector2(INF, 0.0), -1.0, Callable(), false)
 var draws_h_b93: int = int(rand_state_b73["i"])
 var results_h_b93: Array = out_h_b93.get("results", [])
 var result_h_b93: Dictionary = results_h_b93[0] if results_h_b93.size() == 1 else {}
 expect(not spawn_h_b93.is_empty() and out_h_b93.get("applied", false) == true and int(out_h_b93.get("think_count", -1)) == 0 and out_h_b93.get("execute_think", true) == false and String(result_h_b93.get("route", "?")) == "think" and result_h_b93.get("think_executed", true) == false and String(result_h_b93.get("played_clip", "x")) == "" and visual_h_b93 != null and is_equal_approx(visual_h_b93.position.x, 16.0) and is_equal_approx(visual_h_b93.position.y, 7.0) and is_equal_approx(visual_h_b93.position.z, 26.0) and is_equal_approx(visual_h_b93.rotation.y, 1.25) and draws_h_b93 == 0, "fauna tick composed legacy mode never consults think inputs and drives the caller think copy exactly as batches 91 and 92")
 var out_i_b93: Dictionary = game._fauna_tick_composed_v92(false, false, false, 0.0, false, 0.0, 0.0, 0.1, false, {}, {}, {}, [], [], parent_b93, [], [], [], [], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 3, INF, Callable(), Callable(), Vector2(INF, 0.0), -1.0, Callable(), true)
 expect(not out_i_b93.is_empty() and String(out_i_b93.get("phase", "?")) == "wait_load" and out_i_b93.get("loop_ran", true) == false and int(out_i_b93.get("think_count", -1)) == 0 and out_i_b93.get("execute_think", false) == true and int(out_i_b93.get("frame_n_after", -1)) == 3, "fauna tick composed wait phase never validates or runs think even when execute_think is set with invalid think inputs")
 parent_b93.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick composed execute_think adds no nodes under the game and leaves switches unchanged")
 # Batch 94 (FAUNA wolfTick apply): source wolfTick() execution
 # (part-002:1422-1427) through the batch-77 pure plan inside the
 # composed tick between manage and the loop, only when
 # execute_wolf_tick is set and the wolf_tick gate is true; px/pz/
 # vs/tl sync in place, first-child tilt and current-clip timeScale
 # apply on live nodes. Temporary parent only; no production caller.
 var parent_b94 := Node3D.new()
 var wvis_a_b94 := Node3D.new()
 parent_b94.add_child(wvis_a_b94)
 var wchild_a_b94 := Node3D.new()
 wvis_a_b94.add_child(wchild_a_b94)
 wchild_a_b94.rotation.z = 0.33
 wchild_a_b94.position.y = 0.44
 var wanim_a_b94 := AnimationPlayer.new()
 var wlib_a_b94 := AnimationLibrary.new()
 for cn_a_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_a_b94 := Animation.new()
  wa_a_b94.length = 1.0
  wlib_a_b94.add_animation(cn_a_b94, wa_a_b94)
 wanim_a_b94.add_animation_library("", wlib_a_b94)
 wvis_a_b94.add_child(wanim_a_b94)
 wanim_a_b94.play("Walk")
 var wolf_a_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "visual": wvis_a_b94, "anim": wanim_a_b94, "clips": ["Walk", "Gallop", "Attack"]}
 var out_a_b94: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, true, {}, {}, {}, [], [], parent_b94, [], [], [], [wolf_a_b94], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false)
 var wdecs_a_b94: Array = out_a_b94.get("wolf_decisions", [])
 var wdec_a_b94: Dictionary = wdecs_a_b94[0] if wdecs_a_b94.size() == 1 else {}
 expect(out_a_b94.get("applied", false) == true and out_a_b94.get("loop_ran", false) == true and out_a_b94.get("wolf_tick_ran", false) == true and int(out_a_b94.get("wolf_processed", -1)) == 1 and int(out_a_b94.get("wolf_count", -1)) == 1 and out_a_b94.get("wolf_failed", true) == false and out_a_b94.get("execute_wolf_tick", false) == true and is_equal_approx(float(wolf_a_b94.get("px", -9.0)), 3.0) and is_equal_approx(float(wolf_a_b94.get("pz", -9.0)), 4.0) and is_equal_approx(float(wolf_a_b94.get("vs", -9.0)), 9.0) and is_equal_approx(float(wolf_a_b94.get("tl", -9.0)), 0.0) and is_equal_approx(float(wdec_a_b94.get("walk_ts", -9.0)), 1.5), "fauna tick composed execute_wolf_tick runs batch-77 wolfTick in source order syncing px pz vs in place")
 expect(wanim_a_b94.current_animation == "Walk" and is_equal_approx(wanim_a_b94.speed_scale, 1.5) and is_equal_approx(wchild_a_b94.rotation.z, 0.0) and is_equal_approx(wchild_a_b94.position.y, 0.0), "fauna wolfTick apply sets current Walk timeScale and writes first-child death tilt on the live visual")
 var desc_b_b94: Dictionary = ground_member_b83.duplicate()
 var group_b_b94: Dictionary = {"kind": "poultry", "key": "tick94w", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_b_b94]}
 var live_b_b94: Array = []
 var spawn_b_b94: Dictionary = game._fauna_spawn_group_v85(group_b_b94, live_b_b94, parent_b94)
 var live0_b_b94: Dictionary = live_b_b94[0] if live_b_b94.size() == 1 else {}
 live0_b_b94["d"] = 2.0
 live0_b_b94["vis"] = true
 var think_b_b94: Dictionary = live0_b_b94.duplicate()
 think_b_b94["x"] = 16.0
 think_b_b94["z"] = 26.0
 think_b_b94["face"] = 1.25
 var visual_b_b94: Node3D = live0_b_b94.get("visual", null) as Node3D
 var wvis_b_b94 := Node3D.new()
 parent_b94.add_child(wvis_b_b94)
 var wchild_b_b94 := Node3D.new()
 wvis_b_b94.add_child(wchild_b_b94)
 var wanim_b_b94 := AnimationPlayer.new()
 var wlib_b_b94 := AnimationLibrary.new()
 for cn_b_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_b_b94 := Animation.new()
  wa_b_b94.length = 1.0
  wlib_b_b94.add_animation(cn_b_b94, wa_b_b94)
 wanim_b_b94.add_animation_library("", wlib_b_b94)
 wvis_b_b94.add_child(wanim_b_b94)
 wanim_b_b94.play("Gallop")
 var wolf_b_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "visual": wvis_b_b94, "anim": wanim_b_b94, "clips": ["Walk", "Gallop", "Attack"]}
 var out_b_b94: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, true, {}, {}, {}, live_b_b94, [group_b_b94], parent_b94, [think_b_b94], [7.0], [true], [wolf_b_b94], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, true)
 expect(not spawn_b_b94.is_empty() and out_b_b94.get("applied", false) == true and out_b_b94.get("wolf_tick_ran", false) == true and int(out_b_b94.get("wolf_processed", -1)) == 1 and int(out_b_b94.get("think_count", -1)) == 0 and visual_b_b94 != null and is_equal_approx(visual_b_b94.position.x, 16.0) and is_equal_approx(visual_b_b94.position.y, 7.0) and is_equal_approx(visual_b_b94.position.z, 26.0) and is_equal_approx(float(wolf_b_b94.get("vs", -9.0)), 9.0), "fauna tick composed w36 wolfTick and the live loop apply in the same tick")
 expect(wanim_b_b94.current_animation == "Gallop" and is_equal_approx(wanim_b_b94.speed_scale, 1.125), "fauna wolfTick w36 apply sets the current Gallop timeScale from the w36 table")
 var wvis_c_b94 := Node3D.new()
 parent_b94.add_child(wvis_c_b94)
 var wchild_c_b94 := Node3D.new()
 wvis_c_b94.add_child(wchild_c_b94)
 var wanim_c_b94 := AnimationPlayer.new()
 var wlib_c_b94 := AnimationLibrary.new()
 for cn_c_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_c_b94 := Animation.new()
  wa_c_b94.length = 1.0
  wlib_c_b94.add_animation(cn_c_b94, wa_c_b94)
 wanim_c_b94.add_animation_library("", wlib_c_b94)
 wvis_c_b94.add_child(wanim_c_b94)
 wanim_c_b94.play("Walk")
 var wolf_c_b94: Dictionary = {"x": 5.0, "z": 5.0, "px": 5.0, "pz": 5.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": true, "visual": wvis_c_b94, "anim": wanim_c_b94, "clips": ["Walk", "Gallop", "Attack"]}
 var out_c_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_c_b94], 0.1, false)
 expect(out_c_b94.get("applied", false) == true and int(out_c_b94.get("processed", -1)) == 1 and is_equal_approx(float(wolf_c_b94.get("tl", -9.0)), 0.5) and is_equal_approx(wchild_c_b94.rotation.z, 0.725) and is_equal_approx(wchild_c_b94.position.y, 0.05) and is_equal_approx(wanim_c_b94.speed_scale, 0.45), "fauna wolfTick apply eases a dead wolf corpse tilt onto the first child with the vanilla walk floor")
 var wvis_d_b94 := Node3D.new()
 parent_b94.add_child(wvis_d_b94)
 var wchild_d_b94 := Node3D.new()
 wvis_d_b94.add_child(wchild_d_b94)
 var wolf_d_b94: Dictionary = {"x": 5.0, "z": 5.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.8, "v14": true, "g_visible": true, "has_child": true, "dead": true, "has_walk": true, "has_gallop": true, "has_attack": true, "visual": wvis_d_b94}
 var out_d_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_d_b94], 0.0, false)
 expect(out_d_b94.get("applied", false) == true and int(out_d_b94.get("processed", -1)) == 1 and is_equal_approx(float(wolf_d_b94.get("px", -9.0)), 5.0) and is_equal_approx(float(wolf_d_b94.get("vs", -9.0)), 2.0) and is_equal_approx(float(wolf_d_b94.get("tl", -9.0)), 0.8) and is_equal_approx(wchild_d_b94.rotation.z, 1.16) and is_equal_approx(wchild_d_b94.position.y, 0.08), "fauna wolfTick apply at zero dt keeps vs and tl records px and still writes the tilt")
 var wvis_e_b94 := Node3D.new()
 parent_b94.add_child(wvis_e_b94)
 var wchild_e_b94 := Node3D.new()
 wvis_e_b94.add_child(wchild_e_b94)
 wchild_e_b94.rotation.z = 0.33
 wchild_e_b94.position.y = 0.44
 var wanim_e_b94 := AnimationPlayer.new()
 var wlib_e_b94 := AnimationLibrary.new()
 for cn_e_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_e_b94 := Animation.new()
  wa_e_b94.length = 1.0
  wlib_e_b94.add_animation(cn_e_b94, wa_e_b94)
 wanim_e_b94.add_animation_library("", wlib_e_b94)
 wvis_e_b94.add_child(wanim_e_b94)
 wanim_e_b94.play("Walk")
 wanim_e_b94.speed_scale = 3.3
 var wolf_e0_b94: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": false, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "visual": wvis_e_b94, "anim": wanim_e_b94}
 var wolf_e1_b94: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": true, "g_visible": false, "has_child": true, "dead": false, "has_walk": true, "visual": wvis_e_b94, "anim": wanim_e_b94}
 var wolf_e2_b94: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": true, "g_visible": true, "has_child": false, "dead": false, "has_walk": true, "visual": wvis_e_b94, "anim": wanim_e_b94}
 var out_e_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_e0_b94, wolf_e1_b94, wolf_e2_b94], 0.1, false)
 expect(out_e_b94.get("applied", false) == true and int(out_e_b94.get("count", -1)) == 3 and int(out_e_b94.get("processed", -1)) == 0 and (out_e_b94.get("decisions", [1]) as Array).is_empty() and is_equal_approx(float(wolf_e0_b94.get("px", -9.0)), 0.0) and is_equal_approx(float(wolf_e1_b94.get("vs", -9.0)), 2.0) and is_equal_approx(float(wolf_e2_b94.get("tl", -9.0)), 0.25) and is_equal_approx(wchild_e_b94.rotation.z, 0.33) and is_equal_approx(wanim_e_b94.speed_scale, 3.3), "fauna wolfTick apply skips non-v14 invisible and childless wolves leaving records and nodes untouched")
 var wvis_f_b94 := Node3D.new()
 parent_b94.add_child(wvis_f_b94)
 var wchild_f_b94 := Node3D.new()
 wvis_f_b94.add_child(wchild_f_b94)
 wchild_f_b94.rotation.z = 0.33
 var wanim_f_b94 := AnimationPlayer.new()
 var wlib_f_b94 := AnimationLibrary.new()
 for cn_f_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_f_b94 := Animation.new()
  wa_f_b94.length = 1.0
  wlib_f_b94.add_animation(cn_f_b94, wa_f_b94)
 wanim_f_b94.add_animation_library("", wlib_f_b94)
 wvis_f_b94.add_child(wanim_f_b94)
 wanim_f_b94.play("Walk")
 wanim_f_b94.speed_scale = 3.3
 var wolf_f_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "visual": wvis_f_b94, "anim": wanim_f_b94, "clips": ["Walk", "Gallop", "Attack"]}
 var out_f_b94: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, [], [], parent_b94, [], [], [], [wolf_f_b94], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false)
 expect(out_f_b94.get("applied", false) == true and out_f_b94.get("wolf_tick_ran", true) == false and int(out_f_b94.get("wolf_processed", -1)) == 0 and out_f_b94.get("execute_wolf_tick", false) == true and is_equal_approx(float(wolf_f_b94.get("px", -9.0)), 0.0) and is_equal_approx(float(wolf_f_b94.get("vs", -9.0)), 0.0) and is_equal_approx(wanim_f_b94.speed_scale, 3.3) and is_equal_approx(wchild_f_b94.rotation.z, 0.33), "fauna tick composed gate off never consults wolves even when execute_wolf_tick is set")
 var out_g_b94: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, true, {}, {}, {}, [], [], parent_b94, [], [], [], ["bad"], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false)
 expect(not out_g_b94.is_empty() and out_g_b94.get("applied", false) == true and out_g_b94.get("wolf_tick_ran", true) == false and int(out_g_b94.get("wolf_processed", -1)) == 0 and out_g_b94.get("execute_wolf_tick", true) == false, "fauna tick composed legacy mode never consults wolves and ignores an invalid wolf record")
 var out_h_b94: Dictionary = game._fauna_tick_composed_v92(false, false, false, 0.0, false, 0.0, 0.0, 0.1, false, {}, {}, {}, [], [], parent_b94, [], [], [], ["bad"], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 3, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false)
 expect(not out_h_b94.is_empty() and String(out_h_b94.get("phase", "?")) == "wait_load" and out_h_b94.get("wolf_tick_ran", true) == false and int(out_h_b94.get("wolf_processed", -1)) == 0 and out_h_b94.get("execute_wolf_tick", false) == true and int(out_h_b94.get("frame_n_after", -1)) == 3, "fauna tick composed wait phase never validates or runs wolfTick even when execute_wolf_tick is set")
 var wolf_s_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "visual": wvis_f_b94, "anim": wanim_f_b94, "clips": ["Walk"]}
 var bad1_b94: Dictionary = wolf_s_b94.duplicate(true)
 bad1_b94.erase("x")
 var bad3_b94: Dictionary = wolf_s_b94.duplicate(true)
 bad3_b94["v14"] = 1
 var bad4_b94: Dictionary = wolf_s_b94.duplicate(true)
 bad4_b94["vs"] = INF
 expect(game._fauna_wolf_tick_apply_v94([bad1_b94], 0.1, false).is_empty() and game._fauna_wolf_tick_apply_v94(["wolf"], 0.1, false).is_empty() and game._fauna_wolf_tick_apply_v94([bad3_b94], 0.1, false).is_empty() and game._fauna_wolf_tick_apply_v94([bad4_b94], 0.1, false).is_empty() and is_equal_approx(float(wolf_s_b94.get("px", -9.0)), 0.0) and is_equal_approx(wchild_f_b94.rotation.z, 0.33) and is_equal_approx(wanim_f_b94.speed_scale, 3.3), "fauna wolfTick apply invalid shapes give empty before any record or node write")
 var wolf_j_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true}
 var out_j_b94: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.1, true, {}, {}, {}, [], [], parent_b94, [], [], [], [wolf_j_b94, {"z": 1.0}], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false)
 expect(not out_j_b94.is_empty() and String(out_j_b94.get("phase", "?")) == "run" and out_j_b94.get("wolf_failed", false) == true and out_j_b94.get("wolf_tick_ran", true) == false and out_j_b94.get("loop_ran", true) == false and out_j_b94.get("applied", true) == false and int(out_j_b94.get("frame_n_after", -1)) == 1 and is_equal_approx(float(wolf_j_b94.get("px", -9.0)), 0.0), "fauna tick composed invalid wolf gives the wolf failure result with no wolf or loop write and the advanced frame kept")
 var wvis_k_b94 := Node3D.new()
 parent_b94.add_child(wvis_k_b94)
 var wchild_k_b94 := Node3D.new()
 wvis_k_b94.add_child(wchild_k_b94)
 var wanim_k_b94 := AnimationPlayer.new()
 var wlib_k_b94 := AnimationLibrary.new()
 for cn_k_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_k_b94 := Animation.new()
  wa_k_b94.length = 1.0
  wlib_k_b94.add_animation(cn_k_b94, wa_k_b94)
 wanim_k_b94.add_animation_library("", wlib_k_b94)
 wvis_k_b94.add_child(wanim_k_b94)
 wanim_k_b94.play("Walk")
 wanim_k_b94.speed_scale = 3.3
 var wolf_k_b94: Dictionary = {"x": 2.0, "z": 2.0, "px": 2.0, "pz": 2.0, "vs": 1.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "visual": wvis_k_b94, "anim": wanim_k_b94, "clips": []}
 var out_k_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_k_b94], 0.1, true)
 var wdecs_k_b94: Array = out_k_b94.get("decisions", [])
 var wdec_k_b94: Dictionary = wdecs_k_b94[0] if wdecs_k_b94.size() == 1 else {}
 expect(out_k_b94.get("applied", false) == true and int(out_k_b94.get("processed", -1)) == 1 and is_equal_approx(float(wdec_k_b94.get("walk_ts", -9.0)), -1.0) and is_equal_approx(float(wdec_k_b94.get("gallop_ts", -9.0)), -1.0) and is_equal_approx(float(wdec_k_b94.get("attack_ts", -9.0)), -1.0) and is_equal_approx(wanim_k_b94.speed_scale, 3.3) and is_equal_approx(float(wolf_k_b94.get("vs", -9.0)), 0.4), "fauna wolfTick apply with no clips reports minus one timeScales leaves speed_scale and still syncs vs")
 var wvis_l_b94 := Node3D.new()
 parent_b94.add_child(wvis_l_b94)
 var wanim_l_b94 := AnimationPlayer.new()
 var wlib_l_b94 := AnimationLibrary.new()
 for cn_l_b94 in ["Walk", "Gallop", "Attack", "Idle"]:
  var wa_l_b94 := Animation.new()
  wa_l_b94.length = 1.0
  wlib_l_b94.add_animation(cn_l_b94, wa_l_b94)
 wanim_l_b94.add_animation_library("", wlib_l_b94)
 wvis_l_b94.add_child(wanim_l_b94)
 wanim_l_b94.play("Walk")
 var wolf_l_b94: Dictionary = {"x": 7.0, "z": 9.0, "vs": 3.2, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "visual": wvis_l_b94, "anim": wanim_l_b94, "clips": ["Walk", "Gallop", "Attack"]}
 var out_l_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_l_b94], 0.1, false)
 expect(out_l_b94.get("applied", false) == true and int(out_l_b94.get("processed", -1)) == 1 and is_equal_approx(float(wolf_l_b94.get("px", -9.0)), 7.0) and is_equal_approx(float(wolf_l_b94.get("pz", -9.0)), 9.0) and is_equal_approx(float(wolf_l_b94.get("vs", -9.0)), 1.28) and is_equal_approx(wanim_l_b94.speed_scale, 0.45), "fauna wolfTick apply missing px pz falls back to x z for zero speed and applies the vanilla walk floor")
 var wolf_m0_b94: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "pz": 0.0, "vs": 2.0, "tl": 0.25, "v14": false, "g_visible": true, "has_child": true}
 var wolf_m1_b94: Dictionary = {"x": 2.0, "z": 2.0, "px": 2.0, "pz": 2.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var wolf_m2_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var out_m_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_m0_b94, wolf_m1_b94, wolf_m2_b94], 0.1, false)
 var wdecs_m_b94: Array = out_m_b94.get("decisions", [])
 var wdec_m1_b94: Dictionary = wdecs_m_b94[0] if wdecs_m_b94.size() == 2 else {}
 var wdec_m2_b94: Dictionary = wdecs_m_b94[1] if wdecs_m_b94.size() == 2 else {}
 expect(int(out_m_b94.get("count", -1)) == 3 and int(out_m_b94.get("processed", -1)) == 2 and wdecs_m_b94.size() == 2 and int(wdec_m1_b94.get("index", -1)) == 1 and int(wdec_m2_b94.get("index", -1)) == 2 and is_equal_approx(float(wdec_m1_b94.get("walk_ts", -9.0)), 0.45) and is_equal_approx(float(wdec_m1_b94.get("gallop_ts", -9.0)), 0.9) and is_equal_approx(float(wdec_m2_b94.get("vs", -9.0)), 5.4) and is_equal_approx(float(wdec_m2_b94.get("walk_ts", -9.0)), 1.5) and is_equal_approx(float(wdec_m2_b94.get("gallop_ts", -9.0)), 1.6875) and is_equal_approx(float(wolf_m0_b94.get("px", -9.0)), 0.0), "fauna wolfTick apply multi input keeps decisions in input order with the skipped index omitted unchanged")
 var wolf_n_b94: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": false, "has_walk": true, "has_gallop": true, "has_attack": true}
 var out_n_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_n_b94], 0.5, false)
 expect(out_n_b94.get("applied", false) == true and int(out_n_b94.get("processed", -1)) == 1 and is_equal_approx(float(wolf_n_b94.get("px", -9.0)), 3.0) and is_equal_approx(float(wolf_n_b94.get("pz", -9.0)), 4.0) and is_equal_approx(float(wolf_n_b94.get("vs", -9.0)), 9.0), "fauna wolfTick apply pure record without visual or anim syncs fields only")
 var wvis_o_b94 := Node3D.new()
 parent_b94.add_child(wvis_o_b94)
 var wchild_o_b94 := Node3D.new()
 wvis_o_b94.add_child(wchild_o_b94)
 var wolf_o_b94: Dictionary = {"x": 5.0, "z": 5.0, "px": 5.0, "pz": 5.0, "vs": 0.0, "tl": 0.0, "v14": true, "g_visible": true, "has_child": true, "dead": true, "has_walk": true, "has_gallop": true, "has_attack": true, "visual": wvis_o_b94, "anim": null}
 var out_o_b94: Dictionary = game._fauna_wolf_tick_apply_v94([wolf_o_b94], 0.1, false)
 expect(out_o_b94.get("applied", false) == true and int(out_o_b94.get("processed", -1)) == 1 and is_equal_approx(float(wolf_o_b94.get("tl", -9.0)), 0.5) and is_equal_approx(wchild_o_b94.rotation.z, 0.725) and is_equal_approx(wchild_o_b94.position.y, 0.05), "fauna wolfTick apply visual without anim writes the tilt and syncs tl with no clip write")
 parent_b94.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna wolfTick apply adds no nodes under the game and leaves switches unchanged")
  # Batch 95 (FAUNA reskinWolves apply): source
 # reskinWolves(T) execution (part-002:1418-1421) over
 # caller wolf records through a caller-supplied loaded
 # wolf template, before manage inside the composed tick
 # (source :1523 before :1524), flipping the same-tick
 # wolfTick gate exactly as F.wolfOk flips before :1525.
 # Temporary parent only; no production caller.
 var parent_b95 := Node3D.new()
 var wolf_tpl_b95: PackedScene = ResourceLoader.load("res://assets/wolf/wolf-grey-lite.glb", "PackedScene") as PackedScene
 var wold_a_b95 := Node3D.new()
 parent_b95.add_child(wold_a_b95)
 wold_a_b95.position = Vector3(1.0, 2.0, 3.0)
 wold_a_b95.rotation.y = 0.7
 wold_a_b95.visible = true
 var wolf_a_b95: Dictionary = {"x": 1.0, "z": 3.0, "px": 99.0, "pz": 98.0, "vs": 1.0, "tl": 0.0, "v14": false, "visual": wold_a_b95, "anim": null, "clips": ["Old"]}
 var wold_b_b95 := Node3D.new()
 parent_b95.add_child(wold_b_b95)
 wold_b_b95.position = Vector3(5.0, 6.0, 7.0)
 var wolf_b_b95: Dictionary = {"x": 5.0, "z": 7.0, "px": 55.0, "pz": 56.0, "vs": 2.0, "tl": 0.0, "v14": true, "visual": wold_b_b95, "anim": null, "clips": ["Stay"]}
 var out_a_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_a_b95, wolf_b_b95], false, wolf_tpl_b95, parent_b95)
 var fresh_a_b95: Node3D = wolf_a_b95.get("visual", null) as Node3D
 var anim_a_b95: AnimationPlayer = wolf_a_b95.get("anim", null) as AnimationPlayer
 var clips_a_b95: Array = wolf_a_b95.get("clips", []) as Array
 var exp_clips_a_b95: int = anim_a_b95.get_animation_list().size() if anim_a_b95 != null else 0
 var decs_a_b95: Array = out_a_b95.get("decisions", [])
 var dec_a_b95: Dictionary = decs_a_b95[0] if decs_a_b95.size() == 1 else {}
 expect(wolf_tpl_b95 != null and out_a_b95.get("applied", false) == true and out_a_b95.get("wolf_ok_after", false) == true and int(out_a_b95.get("count", -1)) == 2 and int(out_a_b95.get("reskinned_count", -1)) == 1 and decs_a_b95.size() == 1 and int(dec_a_b95.get("index", -1)) == 0 and bool(wolf_a_b95.get("v14", false)) == true and wolf_a_b95.get("cur", "x") == null and fresh_a_b95 != null and not is_instance_valid(wold_a_b95) and fresh_a_b95.get_parent() == parent_b95 and is_equal_approx(fresh_a_b95.position.x, 1.0) and is_equal_approx(fresh_a_b95.position.y, 2.0) and is_equal_approx(fresh_a_b95.position.z, 3.0) and is_equal_approx(fresh_a_b95.rotation.y, 0.7) and fresh_a_b95.visible == true and is_equal_approx(float(wolf_a_b95.get("px", -9.0)), 99.0) and wolf_a_b95.get("g_visible", null) == true and bool(wolf_a_b95.get("has_child", false)) == (fresh_a_b95.get_child_count() > 0) and anim_a_b95 == game._find_animation(fresh_a_b95) and clips_a_b95.size() == exp_clips_a_b95 and (anim_a_b95 == null or anim_a_b95.current_animation == "") and wolf_b_b95.get("visual", null) == wold_b_b95 and (wolf_b_b95.get("clips", []) as Array) == ["Stay"], "fauna reskinWolves apply swaps a non-v14 wolf copying position rotation.y and visible with anim clips bound and cur null while an already-v14 wolf stays untouched")
 var wold_c_b95 := Node3D.new()
 parent_b95.add_child(wold_c_b95)
 wold_c_b95.position = Vector3(4.0, 5.0, 6.0)
 wold_c_b95.rotation.y = 1.1
 wold_c_b95.visible = false
 var wolf_c_b95: Dictionary = {"x": 4.0, "z": 6.0, "px": 42.0, "v14": false, "visual": wold_c_b95}
 var out_c_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_c_b95], false, wolf_tpl_b95, parent_b95)
 var fresh_c_b95: Node3D = wolf_c_b95.get("visual", null) as Node3D
 expect(out_c_b95.get("applied", false) == true and int(out_c_b95.get("reskinned_count", -1)) == 1 and fresh_c_b95 != null and fresh_c_b95.visible == false and wolf_c_b95.get("g_visible", null) == false and is_equal_approx(fresh_c_b95.position.z, 6.0) and is_equal_approx(fresh_c_b95.rotation.y, 1.1) and is_equal_approx(float(wolf_c_b95.get("px", -9.0)), 42.0) and not is_instance_valid(wold_c_b95), "fauna reskinWolves apply copies invisible state onto the fresh node and keeps px untouched")
 var out_d_b95: Dictionary = game._fauna_reskin_wolves_v95([], false, wolf_tpl_b95, parent_b95)
 expect(out_d_b95.get("applied", false) == true and out_d_b95.get("wolf_ok_after", false) == true and int(out_d_b95.get("count", -1)) == 0 and int(out_d_b95.get("reskinned_count", -1)) == 0 and (out_d_b95.get("decisions", [1]) as Array).is_empty(), "fauna reskinWolves apply on an empty list still flips the wolf gate with zero reskinned")
 var wold_e_b95 := Node3D.new()
 parent_b95.add_child(wold_e_b95)
 var wolf_e_b95: Dictionary = {"x": 1.0, "z": 1.0, "px": 3.0, "v14": false, "visual": wold_e_b95, "clips": ["Keep"]}
 var out_e_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_e_b95], true, wolf_tpl_b95, parent_b95)
 expect(out_e_b95.get("applied", true) == false and out_e_b95.get("wolf_ok_after", false) == true and int(out_e_b95.get("reskinned_count", -1)) == 0 and wolf_e_b95.get("visual", null) == wold_e_b95 and bool(wolf_e_b95.get("v14", false)) == false and (wolf_e_b95.get("clips", []) as Array) == ["Keep"], "fauna reskinWolves apply with wolf_ok already true is a no-op leaving the record untouched")
 var wold_f_b95 := Node3D.new()
 parent_b95.add_child(wold_f_b95)
 var wolf_f_b95: Dictionary = {"x": 1.0, "z": 1.0, "px": 3.0, "v14": false, "visual": wold_f_b95}
 var out_f_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_f_b95], false, null, parent_b95)
 expect(out_f_b95.get("applied", true) == false and out_f_b95.get("wolf_ok_after", true) == false and int(out_f_b95.get("reskinned_count", -1)) == 0 and wolf_f_b95.get("visual", null) == wold_f_b95 and bool(wolf_f_b95.get("v14", false)) == false, "fauna reskinWolves apply with a null template is a no-op keeping the gate false")
 var wold_s_b95 := Node3D.new()
 parent_b95.add_child(wold_s_b95)
 var wolf_s_b95: Dictionary = {"x": 1.0, "z": 3.0, "px": 0.0, "v14": false, "visual": wold_s_b95, "clips": ["Keep"]}
 var badvis_b95: Dictionary = wolf_s_b95.duplicate()
 badvis_b95["visual"] = 5
 var badnovis_b95: Dictionary = {"x": 1.0, "z": 1.0, "v14": false}
 var badanim_b95: Dictionary = wolf_s_b95.duplicate()
 badanim_b95["anim"] = 5
 var badclips_b95: Dictionary = wolf_s_b95.duplicate()
 badclips_b95["clips"] = 5
 expect(game._fauna_reskin_wolves_v95(["wolf"], false, wolf_tpl_b95, parent_b95).is_empty() and game._fauna_reskin_wolves_v95([badvis_b95], false, wolf_tpl_b95, parent_b95).is_empty() and game._fauna_reskin_wolves_v95([badnovis_b95], false, wolf_tpl_b95, parent_b95).is_empty() and game._fauna_reskin_wolves_v95([badanim_b95], false, wolf_tpl_b95, parent_b95).is_empty() and game._fauna_reskin_wolves_v95([badclips_b95], false, wolf_tpl_b95, parent_b95).is_empty() and game._fauna_reskin_wolves_v95([wolf_s_b95], false, "bad", parent_b95).is_empty() and wolf_s_b95.get("visual", null) == wold_s_b95 and is_instance_valid(wold_s_b95) and bool(wolf_s_b95.get("v14", false)) == false, "fauna reskinWolves apply invalid shapes give empty before any record or node write")
 var worphan_b95 := Node3D.new()
 var wolf_orphan_b95: Dictionary = {"x": 1.0, "z": 1.0, "v14": false, "visual": worphan_b95}
 var wold_dup_b95 := Node3D.new()
 parent_b95.add_child(wold_dup_b95)
 var wolf_dup1_b95: Dictionary = {"x": 1.0, "z": 1.0, "v14": false, "visual": wold_dup_b95}
 var wolf_dup2_b95: Dictionary = wolf_dup1_b95.duplicate()
 var out_orphan_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_orphan_b95], false, wolf_tpl_b95, null)
 var out_dup_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_dup1_b95, wolf_dup2_b95], false, wolf_tpl_b95, parent_b95)
 var orphan_empty_b95: bool = out_orphan_b95.is_empty()
 worphan_b95.free()
 expect(orphan_empty_b95 and out_dup_b95.is_empty() and wolf_dup1_b95.get("visual", null) == wold_dup_b95 and bool(wolf_dup1_b95.get("v14", false)) == false and is_instance_valid(wold_dup_b95), "fauna reskinWolves apply rejects an orphan candidate with no parent and a duplicated candidate visual before any swap")
 var wold_j_b95 := Node3D.new()
 parent_b95.add_child(wold_j_b95)
 wold_j_b95.position = Vector3(8.0, 9.0, 10.0)
 wold_j_b95.rotation.y = 0.3
 wold_j_b95.visible = true
 var wolf_j_b95: Dictionary = {"px": 77.0, "v14": false, "visual": wold_j_b95}
 var out_j_b95: Dictionary = game._fauna_reskin_wolves_v95([wolf_j_b95], false, wolf_tpl_b95, parent_b95)
 var fresh_j_b95: Node3D = wolf_j_b95.get("visual", null) as Node3D
 expect(out_j_b95.get("applied", false) == true and int(out_j_b95.get("reskinned_count", -1)) == 1 and bool(wolf_j_b95.get("v14", false)) == true and is_equal_approx(float(wolf_j_b95.get("px", -9.0)), 77.0) and fresh_j_b95 != null and is_equal_approx(fresh_j_b95.position.z, 10.0) and is_equal_approx(fresh_j_b95.rotation.y, 0.3) and not is_instance_valid(wold_j_b95), "fauna reskinWolves apply reskins a candidate without x z from its old visual transform keeping px")
 var wold_k_b95 := Node3D.new()
 parent_b95.add_child(wold_k_b95)
 wold_k_b95.position = Vector3(3.0, 0.0, 4.0)
 wold_k_b95.visible = true
 var wolf_k_b95: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": false, "dead": false, "visual": wold_k_b95}
 var out_k_b95: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, false, 2.0, 2.0, 0.5, false, {}, {}, {}, [], [], parent_b95, [], [], [], [wolf_k_b95], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false, true, wolf_tpl_b95)
 var fresh_k_b95: Node3D = wolf_k_b95.get("visual", null) as Node3D
 expect(out_k_b95.get("applied", false) == true and out_k_b95.get("loop_ran", false) == true and out_k_b95.get("wolf_reskin_ran", false) == true and int(out_k_b95.get("wolf_reskinned", -1)) == 1 and out_k_b95.get("wolf_ok_after", false) == true and out_k_b95.get("reskin_failed", true) == false and out_k_b95.get("execute_wolf_reskin", false) == true and out_k_b95.get("wolf_tick_ran", false) == true and int(out_k_b95.get("wolf_processed", -1)) == 1 and bool(wolf_k_b95.get("v14", false)) == true and is_equal_approx(float(wolf_k_b95.get("px", -9.0)), 3.0) and is_equal_approx(float(wolf_k_b95.get("pz", -9.0)), 4.0) and is_equal_approx(float(wolf_k_b95.get("vs", -9.0)), 9.0) and fresh_k_b95 != null and fresh_k_b95.get_parent() == parent_b95 and int(out_k_b95.get("frame_n_after", -1)) == 1, "fauna tick composed reskin before manage flips the same-tick wolfTick gate and syncs px pz vs on the fresh wolf")
 var out_l_b95: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, false, 2.0, 2.0, 0.5, false, {}, {}, {}, [], [], parent_b95, [], [], [], ["bad"], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, false, false, false, "bad")
 expect(not out_l_b95.is_empty() and out_l_b95.get("applied", false) == true and out_l_b95.get("loop_ran", false) == true and out_l_b95.get("wolf_reskin_ran", true) == false and int(out_l_b95.get("wolf_reskinned", -1)) == 0 and out_l_b95.get("wolf_ok_after", true) == false and out_l_b95.get("reskin_failed", true) == false and out_l_b95.get("execute_wolf_reskin", true) == false, "fauna tick composed legacy mode never consults wolves or template and ignores invalid reskin inputs")
 var out_m_b95: Dictionary = game._fauna_tick_composed_v92(false, false, false, 0.0, false, 0.0, 0.0, 0.1, false, {}, {}, {}, [], [], parent_b95, [], [], [], ["bad"], Vector2(0.0, 0.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 3, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false, true, "bad")
 expect(not out_m_b95.is_empty() and String(out_m_b95.get("phase", "?")) == "wait_load" and out_m_b95.get("wolf_reskin_ran", true) == false and out_m_b95.get("wolf_ok_after", true) == false and out_m_b95.get("reskin_failed", true) == false and int(out_m_b95.get("frame_n_after", -1)) == 3, "fauna tick composed wait phase never validates or runs reskinWolves even when execute_wolf_reskin is set")
 var out_n_b95: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, [], [], parent_b95, [], [], [], ["bad"], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, false, false, true, "bad")
 expect(not out_n_b95.is_empty() and out_n_b95.get("applied", false) == true and out_n_b95.get("loop_ran", false) == true and out_n_b95.get("wolf_reskin_ran", true) == false and out_n_b95.get("wolf_ok_after", true) == false and out_n_b95.get("reskin_failed", true) == false, "fauna tick composed with the reskin need already done never consults wolves or template on a run tick")
 var wolf_bad_o_b95: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "v14": false, "visual": 5}
 var out_o_b95: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, false, 2.0, 2.0, 0.5, false, {}, {}, {}, [], [], parent_b95, [], [], [], [wolf_bad_o_b95], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 2, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false, true, wolf_tpl_b95)
 expect(not out_o_b95.is_empty() and out_o_b95.get("reskin_failed", false) == true and out_o_b95.get("wolf_reskin_ran", true) == false and int(out_o_b95.get("wolf_reskinned", -1)) == 0 and out_o_b95.get("wolf_ok_after", true) == false and out_o_b95.get("loop_ran", true) == false and out_o_b95.get("applied", true) == false and out_o_b95.get("manage_ran", true) == false and out_o_b95.get("wolf_tick_ran", true) == false and int(out_o_b95.get("frame_n_after", -1)) == 2 and out_o_b95.get("execute_wolf_reskin", false) == true, "fauna tick composed reskin failure returns a failure dictionary with the frame unadvanced and no manage or wolf effect")
 var wold_p_b95 := Node3D.new()
 parent_b95.add_child(wold_p_b95)
 var wolf_p_b95: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "v14": false, "visual": wold_p_b95}
 var wolf_q_b95: Dictionary = {"x": 2.0, "z": 2.0, "v14": false, "visual": 5}
 var out_p_b95: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, false, 2.0, 2.0, 0.5, false, {}, {}, {}, [], [], parent_b95, [], [], [], [wolf_p_b95, wolf_q_b95], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, false, false, true, wolf_tpl_b95)
 expect(out_p_b95.get("reskin_failed", false) == true and wolf_p_b95.get("visual", null) == wold_p_b95 and bool(wolf_p_b95.get("v14", false)) == false and is_instance_valid(wold_p_b95), "fauna tick composed reskin pre-validates the whole wolf list leaving a valid first wolf untouched when a later wolf is invalid")
 var wold_r_b95 := Node3D.new()
 parent_b95.add_child(wold_r_b95)
 var wolf_r_b95: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": false, "dead": false, "visual": wold_r_b95, "clips": []}
 var out_r_b95: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, false, 2.0, 2.0, 0.5, true, {}, {}, {}, [], [], parent_b95, [], [], [], [wolf_r_b95], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, ok_t_b73, dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, false, true, false, true, wolf_tpl_b95)
 expect(out_r_b95.get("applied", false) == true and out_r_b95.get("wolf_reskin_ran", true) == false and int(out_r_b95.get("wolf_reskinned", -1)) == 0 and out_r_b95.get("wolf_ok_after", false) == true and out_r_b95.get("wolf_tick_ran", false) == true and int(out_r_b95.get("wolf_processed", -1)) == 0 and wolf_r_b95.get("visual", null) == wold_r_b95 and bool(wolf_r_b95.get("v14", false)) == false and is_equal_approx(float(wolf_r_b95.get("px", -9.0)), 0.0), "fauna tick composed with wolf_ok already true reskins nothing while wolfTick still runs and skips the non-v14 wolf")
 parent_b95.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna reskinWolves apply adds no nodes under the game and leaves switches unchanged")
 # Batch 96 (FAUNA tick state threading): the batch-92
 # composed tick driven through one caller-owned state
 # dictionary by _fauna_tick_state_apply_v96, threading the
 # returned *_after started/wq/spT/visT/wolfOk/frame values
 # back into the same dictionary between ticks exactly as
 # source F retains them. Temporary parent only; the caller
 # still computes manage plans, lane arrays and the template.
 var parent_b96 := Node3D.new()
 var state_tpl_b96: Dictionary = {"started": false, "load_done": false, "models_ready": false, "elapsed_ms": 0.0, "wq_done": false, "sp_t": 0.25, "vis_t": 0.2, "dt": 0.1, "wolf_ok": false, "manage_plan": {}, "spawn_groups": {}, "live_map": {}, "live_list": [], "groups": [], "parent": parent_b96, "think_members": [], "ground_ys": [], "frustum_ons": [], "wolves": [], "player_pos": Vector2(0.0, 0.0), "pop": 0.5, "rand_at": rand_b73, "has_fly": false, "has_flap": false, "clip_durations": {}, "org": Vector2(0.0, 0.0), "shadow_on": true, "frame_n": 7, "note_b96": "keep"}
 var st1_b96: Dictionary = state_tpl_b96.duplicate()
 st1_b96["wolves"] = ["bad"]
 st1_b96["execute_wolf_reskin"] = true
 st1_b96["execute_wolf_tick"] = true
 st1_b96["wolf_template"] = "bad"
 var out1_b96: Dictionary = game._fauna_tick_state_apply_v96(st1_b96)
 expect(not out1_b96.is_empty() and String(out1_b96.get("phase", "?")) == "wait_load" and bool(out1_b96.get("state_threaded", false)) == true and out1_b96.get("loop_ran", true) == false and out1_b96.get("wolf_reskin_ran", true) == false and bool(st1_b96.get("started", true)) == false and bool(st1_b96.get("wq_done", true)) == false and is_equal_approx(float(st1_b96.get("sp_t", -9.0)), 0.25) and is_equal_approx(float(st1_b96.get("vis_t", -9.0)), 0.2) and bool(st1_b96.get("wolf_ok", true)) == false and int(st1_b96.get("frame_n", -1)) == 7 and String(st1_b96.get("note_b96", "")) == "keep", "fauna tick state wait_load threads unchanged timers and frame preserving the unknown extra key and never consulting wolves or template")
 var st2_b96: Dictionary = state_tpl_b96.duplicate()
 st2_b96["load_done"] = true
 st2_b96["models_ready"] = true
 var out2_b96: Dictionary = game._fauna_tick_state_apply_v96(st2_b96)
 expect(not out2_b96.is_empty() and String(out2_b96.get("phase", "?")) == "start_now" and bool(st2_b96.get("started", false)) == true and int(st2_b96.get("frame_n", -1)) == 7 and is_equal_approx(float(st2_b96.get("sp_t", -9.0)), 0.25), "fauna tick state start_now flips started in the state dictionary with timers and frame unchanged")
 var st3_b96: Dictionary = state_tpl_b96.duplicate()
 st3_b96["started"] = true
 st3_b96["load_done"] = true
 st3_b96["models_ready"] = true
 st3_b96["elapsed_ms"] = 1000.0
 st3_b96["sp_t"] = 0.1
 st3_b96["frame_n"] = 4
 var out3_b96: Dictionary = game._fauna_tick_state_apply_v96(st3_b96)
 expect(not out3_b96.is_empty() and String(out3_b96.get("phase", "?")) == "wait_lazy" and bool(st3_b96.get("started", false)) == true and is_equal_approx(float(st3_b96.get("sp_t", -9.0)), 0.1) and int(st3_b96.get("frame_n", -1)) == 4 and out3_b96.get("loop_ran", true) == false, "fauna tick state wait_lazy keeps started and the undue sp timer and frame in the state dictionary")
 var wold_b96 := Node3D.new()
 parent_b96.add_child(wold_b96)
 wold_b96.position = Vector3(3.0, 0.0, 4.0)
 wold_b96.visible = true
 var wolf_b96: Dictionary = {"x": 3.0, "z": 4.0, "px": 0.0, "pz": 0.0, "vs": 0.0, "tl": 0.0, "v14": false, "dead": false, "visual": wold_b96, "clips": []}
 var st4_b96: Dictionary = state_tpl_b96.duplicate()
 st4_b96["started"] = true
 st4_b96["load_done"] = true
 st4_b96["models_ready"] = true
 st4_b96["elapsed_ms"] = 2000.0
 st4_b96["sp_t"] = 2.0
 st4_b96["vis_t"] = 2.0
 st4_b96["dt"] = 0.5
 st4_b96["frame_n"] = 0
 st4_b96["wolves"] = [wolf_b96]
 st4_b96["player_pos"] = Vector2(8.0, 20.0)
 st4_b96["execute_wolf_reskin"] = true
 st4_b96["wolf_template"] = wolf_tpl_b95
 st4_b96["execute_wolf_tick"] = true
 var out4_b96: Dictionary = game._fauna_tick_state_apply_v96(st4_b96)
 var fresh_b96: Node3D = wolf_b96.get("visual", null) as Node3D
 expect(not out4_b96.is_empty() and bool(out4_b96.get("state_threaded", false)) == true and out4_b96.get("applied", false) == true and out4_b96.get("wolf_reskin_ran", false) == true and int(out4_b96.get("wolf_reskinned", -1)) == 1 and out4_b96.get("wolf_tick_ran", false) == true and int(out4_b96.get("wolf_processed", -1)) == 1 and bool(st4_b96.get("wq_done", false)) == true and bool(st4_b96.get("wolf_ok", false)) == true and is_equal_approx(float(st4_b96.get("sp_t", -9.0)), 1.5) and is_equal_approx(float(st4_b96.get("vis_t", -9.0)), 1.5) and int(st4_b96.get("frame_n", -1)) == 1 and bool(wolf_b96.get("v14", false)) == true and is_equal_approx(float(wolf_b96.get("px", -9.0)), 3.0) and is_equal_approx(float(wolf_b96.get("pz", -9.0)), 4.0) and is_equal_approx(float(wolf_b96.get("vs", -9.0)), 9.0) and fresh_b96 != null and fresh_b96.get_parent() == parent_b96, "fauna tick state run reskins before manage and runs wolfTick the same tick threading wq wolfOk timers and frame into the state")
 st4_b96["execute_wolf_tick"] = false
 var out5_b96: Dictionary = game._fauna_tick_state_apply_v96(st4_b96)
 expect(not out5_b96.is_empty() and out5_b96.get("loop_ran", false) == true and out5_b96.get("wolf_reskin_ran", true) == false and int(st4_b96.get("frame_n", -1)) == 2 and is_equal_approx(float(st4_b96.get("sp_t", -9.0)), 1.0) and is_equal_approx(float(st4_b96.get("vis_t", -9.0)), 1.0) and bool(st4_b96.get("wq_done", false)) == true and bool(st4_b96.get("wolf_ok", false)) == true, "fauna tick state second sequential tick consumes the threaded state without rerunning reskin")
 var st6_b96: Dictionary = state_tpl_b96.duplicate()
 st6_b96["started"] = true
 st6_b96["load_done"] = true
 st6_b96["models_ready"] = true
 st6_b96["elapsed_ms"] = 2000.0
 st6_b96["wq_done"] = true
 st6_b96["sp_t"] = 0.1
 st6_b96["vis_t"] = 0.1
 st6_b96["dt"] = 0.5
 st6_b96["frame_n"] = 10
 st6_b96["manage_plan"] = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var out6_b96: Dictionary = game._fauna_tick_state_apply_v96(st6_b96)
 expect(not out6_b96.is_empty() and bool(out6_b96.get("manage_ran", false)) == true and bool(out6_b96.get("vis_due", false)) == true and out6_b96.get("loop_ran", false) == true and is_equal_approx(float(st6_b96.get("sp_t", -9.0)), 1.0) and is_equal_approx(float(st6_b96.get("vis_t", -9.0)), 0.25) and int(st6_b96.get("frame_n", -1)) == 11, "fauna tick state manage due and vis due reset both timers threaded back into the state")
 var st7_b96: Dictionary = state_tpl_b96.duplicate()
 st7_b96["started"] = true
 st7_b96["load_done"] = true
 st7_b96["models_ready"] = true
 st7_b96["elapsed_ms"] = 2000.0
 st7_b96["wq_done"] = true
 st7_b96["sp_t"] = 0.1
 st7_b96["vis_t"] = 0.1
 st7_b96["dt"] = 0.5
 st7_b96["frame_n"] = 10
 var out7_b96: Dictionary = game._fauna_tick_state_apply_v96(st7_b96)
 expect(out7_b96.is_empty() and is_equal_approx(float(st7_b96.get("sp_t", -9.0)), 0.1) and int(st7_b96.get("frame_n", -1)) == 10 and String(st7_b96.get("note_b96", "")) == "keep", "fauna tick state composed empty from an invalid manage plan propagates empty threading nothing into the state")
 var wolf_bad_b96: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "v14": false, "visual": 5}
 var st8_b96: Dictionary = state_tpl_b96.duplicate()
 st8_b96["started"] = true
 st8_b96["load_done"] = true
 st8_b96["models_ready"] = true
 st8_b96["elapsed_ms"] = 2000.0
 st8_b96["sp_t"] = 2.0
 st8_b96["vis_t"] = 2.0
 st8_b96["dt"] = 0.5
 st8_b96["frame_n"] = 2
 st8_b96["wolves"] = [wolf_bad_b96]
 st8_b96["execute_wolf_reskin"] = true
 st8_b96["wolf_template"] = wolf_tpl_b95
 st8_b96["execute_wolf_tick"] = true
 var out8_b96: Dictionary = game._fauna_tick_state_apply_v96(st8_b96)
 expect(not out8_b96.is_empty() and out8_b96.get("reskin_failed", false) == true and bool(out8_b96.get("state_threaded", false)) == true and bool(st8_b96.get("wq_done", false)) == true and bool(st8_b96.get("wolf_ok", true)) == false and is_equal_approx(float(st8_b96.get("sp_t", -9.0)), 2.0) and int(st8_b96.get("frame_n", -1)) == 2, "fauna tick state reskin failure threads wq done with timers and frame unadvanced")
 var st9_b96: Dictionary = state_tpl_b96.duplicate()
 st9_b96["started"] = true
 st9_b96["load_done"] = true
 st9_b96["models_ready"] = true
 st9_b96["elapsed_ms"] = 2000.0
 st9_b96["wq_done"] = true
 st9_b96["wolf_ok"] = true
 st9_b96["sp_t"] = 2.0
 st9_b96["vis_t"] = 2.0
 st9_b96["dt"] = 0.5
 st9_b96["frame_n"] = 3
 st9_b96["wolves"] = ["bad"]
 st9_b96["execute_wolf_tick"] = true
 var out9_b96: Dictionary = game._fauna_tick_state_apply_v96(st9_b96)
 expect(not out9_b96.is_empty() and out9_b96.get("wolf_failed", false) == true and bool(out9_b96.get("state_threaded", false)) == true and int(st9_b96.get("frame_n", -1)) == 4 and is_equal_approx(float(st9_b96.get("sp_t", -9.0)), 1.5) and bool(st9_b96.get("wolf_ok", false)) == true, "fauna tick state wolf failure threads the advanced frame and decremented sp timer")
 var st10_b96: Dictionary = state_tpl_b96.duplicate()
 st10_b96["started"] = true
 st10_b96["load_done"] = true
 st10_b96["models_ready"] = true
 st10_b96["elapsed_ms"] = 2000.0
 st10_b96["wq_done"] = true
 st10_b96["sp_t"] = 2.0
 st10_b96["vis_t"] = 2.0
 st10_b96["dt"] = 0.5
 st10_b96["frame_n"] = 5
 st10_b96["think_members"] = [{}]
 var out10_b96: Dictionary = game._fauna_tick_state_apply_v96(st10_b96)
 expect(not out10_b96.is_empty() and out10_b96.get("loop_failed", false) == true and out10_b96.get("loop_ran", true) == false and bool(out10_b96.get("state_threaded", false)) == true and int(st10_b96.get("frame_n", -1)) == 6 and is_equal_approx(float(st10_b96.get("sp_t", -9.0)), 1.5), "fauna tick state loop pre-failure threads the advanced frame and timers back into the state")
 var st11_b96: Dictionary = state_tpl_b96.duplicate()
 st11_b96["started"] = true
 st11_b96["load_done"] = true
 st11_b96["models_ready"] = true
 st11_b96["elapsed_ms"] = 2000.0
 st11_b96["sp_t"] = 2.0
 st11_b96["vis_t"] = 2.0
 st11_b96["dt"] = 0.5
 st11_b96["frame_n"] = 0
 st11_b96["wolves"] = ["bad"]
 var out11_b96: Dictionary = game._fauna_tick_state_apply_v96(st11_b96)
 expect(not out11_b96.is_empty() and out11_b96.get("applied", false) == true and out11_b96.get("loop_ran", false) == true and out11_b96.get("wolf_reskin_ran", true) == false and bool(st11_b96.get("wolf_ok", true)) == false and int(st11_b96.get("frame_n", -1)) == 1, "fauna tick state legacy mode with optional keys omitted never consults bad wolves or template")
 var inv1_b96: Dictionary = state_tpl_b96.duplicate()
 inv1_b96.erase("dt")
 var inv2_b96: Dictionary = state_tpl_b96.duplicate()
 inv2_b96["started"] = "yes"
 var inv3_b96: Dictionary = state_tpl_b96.duplicate()
 inv3_b96["elapsed_ms"] = -1.0
 var inv4_b96: Dictionary = state_tpl_b96.duplicate()
 inv4_b96["dt"] = INF
 var inv5_b96: Dictionary = state_tpl_b96.duplicate()
 inv5_b96["player_pos"] = Vector2(INF, 0.0)
 var inv6_b96: Dictionary = state_tpl_b96.duplicate()
 inv6_b96["rand_at"] = Callable()
 var inv7_b96: Dictionary = state_tpl_b96.duplicate()
 inv7_b96["pop"] = -1.0
 var inv8_b96: Dictionary = state_tpl_b96.duplicate()
 inv8_b96["parent"] = 5
 var inv9_b96: Dictionary = state_tpl_b96.duplicate()
 inv9_b96["player_speed"] = -1.0
 var inv10_b96: Dictionary = state_tpl_b96.duplicate()
 inv10_b96["execute_think"] = "yes"
 expect(game._fauna_tick_state_apply_v96(inv1_b96).is_empty() and game._fauna_tick_state_apply_v96(inv2_b96).is_empty() and game._fauna_tick_state_apply_v96(inv3_b96).is_empty() and game._fauna_tick_state_apply_v96(inv4_b96).is_empty() and game._fauna_tick_state_apply_v96(inv5_b96).is_empty() and game._fauna_tick_state_apply_v96(inv6_b96).is_empty() and game._fauna_tick_state_apply_v96(inv7_b96).is_empty() and game._fauna_tick_state_apply_v96(inv8_b96).is_empty() and game._fauna_tick_state_apply_v96(inv9_b96).is_empty() and game._fauna_tick_state_apply_v96(inv10_b96).is_empty() and not inv1_b96.has("dt") and String(inv2_b96.get("started", "")) == "yes" and int(inv5_b96.get("frame_n", -1)) == 7 and String(inv8_b96.get("note_b96", "")) == "keep", "fauna tick state invalid shapes give empty leaving every state dictionary untouched")
 var invf1_b96: Dictionary = state_tpl_b96.duplicate()
 invf1_b96["frame_n"] = -1
 var invf2_b96: Dictionary = state_tpl_b96.duplicate()
 invf2_b96["frame_n"] = 1.5
 expect(game._fauna_tick_state_apply_v96(invf1_b96).is_empty() and game._fauna_tick_state_apply_v96(invf2_b96).is_empty() and int(invf1_b96.get("frame_n", 0)) == -1 and is_equal_approx(float(invf2_b96.get("frame_n", -9.0)), 1.5) and String(invf2_b96.get("note_b96", "")) == "keep", "fauna tick state negative or float frame numbers give empty leaving the state untouched")
 var wold14_b96 := Node3D.new()
 parent_b96.add_child(wold14_b96)
 var wolf14_b96: Dictionary = {"x": 1.0, "z": 1.0, "px": 0.0, "v14": false, "visual": wold14_b96}
 var st14_b96: Dictionary = state_tpl_b96.duplicate()
 st14_b96["started"] = true
 st14_b96["load_done"] = true
 st14_b96["models_ready"] = true
 st14_b96["elapsed_ms"] = 2000.0
 st14_b96["wq_done"] = true
 st14_b96["wolf_ok"] = true
 st14_b96["sp_t"] = 2.0
 st14_b96["vis_t"] = 2.0
 st14_b96["dt"] = 0.5
 st14_b96["frame_n"] = 0
 st14_b96["wolves"] = [wolf14_b96]
 st14_b96["execute_wolf_reskin"] = true
 st14_b96["wolf_template"] = wolf_tpl_b95
 st14_b96["execute_wolf_tick"] = true
 var out14_b96: Dictionary = game._fauna_tick_state_apply_v96(st14_b96)
 expect(not out14_b96.is_empty() and out14_b96.get("wolf_reskin_ran", true) == false and int(out14_b96.get("wolf_processed", -1)) == 0 and bool(st14_b96.get("wolf_ok", false)) == true and int(st14_b96.get("frame_n", -1)) == 1 and wolf14_b96.get("visual", null) == wold14_b96 and bool(wolf14_b96.get("v14", false)) == false, "fauna tick state with wq done and wolfOk already true reskins nothing while wolfTick runs and skips the non-v14 wolf")
 var st15_b96: Dictionary = state_tpl_b96.duplicate()
 st15_b96["started"] = true
 st15_b96["load_done"] = true
 st15_b96["models_ready"] = true
 st15_b96["elapsed_ms"] = 2000.0
 st15_b96["wq_done"] = true
 st15_b96["sp_t"] = 2.0
 st15_b96["vis_t"] = 2.0
 st15_b96["dt"] = 0.5
 st15_b96["frame_n"] = 0
 st15_b96["execute_think"] = true
 var out15_b96: Dictionary = game._fauna_tick_state_apply_v96(st15_b96)
 expect(not out15_b96.is_empty() and out15_b96.get("applied", false) == true and out15_b96.get("loop_ran", false) == true and out15_b96.get("execute_think", false) == true and int(out15_b96.get("think_count", -1)) == 0 and int(st15_b96.get("frame_n", -1)) == 1, "fauna tick state execute_think with no candidate never consults the default invalid think inputs")
 # Batch 97 (FAUNA production live-loop entry): one tick of
 # batch-96 state built from real _physics_process
 # surroundings by _fauna_live_tick_v97 - player world
 # position/speed, source origin, real terrain heights and
 # camera frustum lanes, production _build_wolves_v28 records
 # and the supplied wolf template - behind the default-off
 # enable_fauna_live_loop_v97 guard. Persistent state and
 # containers live on the game instance; the batch-72 manage
 # plan recomputes only from caller villages plus wild_at.
 var parent_b97 := Node3D.new()
 var org_b97: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var player_world_b97 := Vector2(game.player.position.x, game.player.position.z) + org_b97
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b97}
 var containers_b97: Dictionary = game._fauna_live_containers_v97
 expect(game.enable_fauna_live_loop_v97 == false and game._fauna_live_tick_v97(-1.0, {}).is_empty() and game._fauna_live_tick_v97(INF, {}).is_empty() and (game._fauna_live_state_v97 as Dictionary).is_empty(), "fauna live tick is off by default and invalid dt gives empty leaving persistent state untouched")
 var out1_b97: Dictionary = game._fauna_live_tick_v97(0.016, {})
 expect(not out1_b97.is_empty() and bool(out1_b97.get("live_tick_v97", false)) and String(out1_b97.get("phase", "?")) == "start_now" and bool((game._fauna_live_state_v97 as Dictionary).get("started", false)) and bool((game._fauna_live_state_v97 as Dictionary).get("load_done", false)) and bool((game._fauna_live_state_v97 as Dictionary).get("models_ready", false)), "fauna live tick first entry starts now threading started into persistent state with load and models ready")
 var wbody_b97 := Node3D.new()
 parent_b97.add_child(wbody_b97)
 wbody_b97.position = Vector3(5.0, 1.0, 6.0)
 var wvisual_b97 := Node3D.new()
 wbody_b97.add_child(wvisual_b97)
 var prod_wolf_b97: Dictionary = {"body": wbody_b97, "visual": wvisual_b97, "model": "wolf-grey-lite", "kind": "wolves", "yaw": 0.5, "scale": 1.0}
 containers_b97["prod_wolves"] = [prod_wolf_b97]
 containers_b97["wolf_template"] = wolf_tpl_b95
 var out2_b97: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var state2_b97: Dictionary = game._fauna_live_state_v97
 var wolves2_b97: Array = state2_b97.get("wolves", [])
 var wolf2_b97: Dictionary = wolves2_b97[0] if wolves2_b97.size() == 1 else {}
 var fresh2_b97: Node3D = wolf2_b97.get("visual", null) as Node3D
 expect(not out2_b97.is_empty() and String(out2_b97.get("phase", "?")) == "run" and out2_b97.get("wolf_reskin_ran", false) == true and int(out2_b97.get("wolf_reskinned", -1)) == 1 and out2_b97.get("wolf_tick_ran", false) == true and int(out2_b97.get("wolf_processed", -1)) == 1 and bool(state2_b97.get("wq_done", false)) and bool(state2_b97.get("wolf_ok", false)) and int(state2_b97.get("frame_n", -1)) == 1 and bool(wolf2_b97.get("v14", false)) and is_equal_approx(float(wolf2_b97.get("x", -9.0)), 5.0 + org_b97.x) and is_equal_approx(float(wolf2_b97.get("z", -9.0)), 6.0 + org_b97.y) and is_equal_approx(float(wolf2_b97.get("px", -9.0)), 5.0 + org_b97.x) and fresh2_b97 != null and fresh2_b97.get_parent() == parent_b97 and not is_instance_valid(wvisual_b97), "fauna live tick run adapts production wolf body to world coordinates reskins through the supplied template and runs wolfTick the same tick")
 var out3_b97: Dictionary = game._fauna_live_tick_v97(0.1, {})
 var state3_b97: Dictionary = game._fauna_live_state_v97
 expect(not out3_b97.is_empty() and out3_b97.get("wolf_reskin_ran", true) == false and out3_b97.get("wolf_tick_ran", false) == true and int(state3_b97.get("frame_n", -1)) == 2 and bool(state3_b97.get("wq_done", false)) and int((state3_b97.get("wolves", []) as Array).size()) == 1, "fauna live tick second run reuses the threaded wolf record and persistent visual without rerunning reskin")
 expect((state3_b97.get("player_pos", Vector2.ZERO) as Vector2).distance_to(player_world_b97) < 0.001 and is_equal_approx(float(state3_b97.get("player_speed", -9.0)), Vector2(game.player.velocity.x, game.player.velocity.z).length()) and (state3_b97.get("org", Vector2.ZERO) as Vector2).distance_to(org_b97) < 0.001 and (state3_b97.get("city_pos", Vector2.ZERO) as Vector2).distance_to(org_b97) < 0.001, "fauna live tick refreshes player world position and speed and the source origin from the production player each tick")

 var lane_member_b97: Dictionary = {"k": "chicken", "x": org_b97.x + 10.0, "z": org_b97.y + 20.0, "y": 3.0, "sz": 1.0, "vis": true, "face": 0.5}
 var lane_hunt_b97: Dictionary = {"k": "deer", "hunt": true}
 var lanes_b97: Dictionary = game._fauna_live_lanes_v97([lane_member_b97, lane_hunt_b97], org_b97)
 var ground_exp_b97: float = game._terrain_height(10.0, 20.0)
 expect(not lanes_b97.is_empty() and (lanes_b97.get("ground_ys", []) as Array).size() == 2 and is_equal_approx(float((lanes_b97["ground_ys"] as Array)[0]), ground_exp_b97) and is_equal_approx(float((lanes_b97["ground_ys"] as Array)[1]), 0.0) and typeof((lanes_b97["frustum_ons"] as Array)[0]) == TYPE_BOOL and (lanes_b97["frustum_ons"] as Array)[1] == true and (lanes_b97["think_members"] as Array).size() == 2 and is_equal_approx(float(((lanes_b97["think_members"] as Array)[0] as Dictionary).get("x", -9.0)), org_b97.x + 10.0), "fauna live lanes sample real terrain height and real camera frustum answers with hunt lanes inert placeholders and think copies aligned")
 expect(game._fauna_live_lanes_v97([{"k": "chicken"}], org_b97).is_empty() and game._fauna_live_lanes_v97([lane_member_b97], Vector2(INF, 0.0)).is_empty() and game._fauna_live_lanes_v97(["bad"], org_b97).is_empty(), "fauna live lanes invalid member or origin shapes give empty")
 var wild_none_b97 := func(i: int, j: int) -> Array:
  return []
 containers_b97["villages"] = [{"x": player_world_b97.x + 10.0, "z": player_world_b97.y + 5.0, "seed": 777}]
 containers_b97["wild_at"] = wild_none_b97
 var out4_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var plan4_b97: Dictionary = containers_b97.get("manage_plan", {})
 expect(not out4_b97.is_empty() and out4_b97.get("live_tick_v97", false) == true and (plan4_b97.get("want", []) as Array).has("V777") and (plan4_b97.get("spawn_farms", []) as Array).has("V777"), "fauna live tick recomputes the batch-72 manage plan from caller villages and wild cells storing it in the containers")
 containers_b97["villages"] = [{"x": player_world_b97.x + 10000.0, "z": player_world_b97.y, "seed": 777}]
 var out5_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var plan5_b97: Dictionary = containers_b97.get("manage_plan", {})
 expect(not out5_b97.is_empty() and not (plan5_b97.get("want", []) as Array).has("V777") and not (plan5_b97.get("spawn_farms", []) as Array).has("V777"), "fauna live tick far village falls out of the recomputed want and spawn farms")
 containers_b97["live_list"] = [{"k": "crow", "hunt": true, "clips": ["Fly", "Flap"]}]
 var out6_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state6_b97: Dictionary = game._fauna_live_state_v97
 containers_b97["live_list"] = []
 expect(not out6_b97.is_empty() and bool(state6_b97.get("has_fly", false)) and bool(state6_b97.get("has_flap", false)), "fauna live tick derives has_fly and has_flap from member clips")

 var think_before_b97: bool = bool((game._fauna_live_state_v97 as Dictionary).get("execute_think", true))
 containers_b97["ok_at"] = ok_t_b73
 containers_b97["dry_at"] = dry_t_b70
 containers_b97["vil_at"] = vil_far_b73
 var out7_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(think_before_b97 == true and not out7_b97.is_empty() and bool((game._fauna_live_state_v97 as Dictionary).get("execute_think", false)) and bool((game._fauna_live_state_v97 as Dictionary).get("use_group_ok", true)) == false and (game._fauna_live_state_v97 as Dictionary).get("ok_at", null) == ok_t_b73, "fauna live tick production dry and village pair already completes per-group and caller containers then supply the single trio exactly")
 var frame_before_b97: int = int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -1))
 containers_b97["live_list"] = "bad"
 var inv1_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97["live_list"] = []
 containers_b97["live_map"] = "bad"
 var inv2_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97["live_map"] = {}
 containers_b97["parent"] = 5
 var inv3_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97["parent"] = parent_b97
 containers_b97["city_live"] = "yes"
 var inv4_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97.erase("city_live")
 expect(inv1_b97.is_empty() and inv2_b97.is_empty() and inv3_b97.is_empty() and inv4_b97.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_b97, "fauna live tick invalid container shapes give empty leaving persistent timers and frame untouched")
 containers_b97["prod_wolves"] = [{"body": wbody_b97, "visual": 5}]
 var invw_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97["prod_wolves"] = [{"visual": wvisual_b97}]
 var invw2_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97["prod_wolves"] = [prod_wolf_b97]
 expect(invw_b97.is_empty() and invw2_b97.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_b97, "fauna live tick invalid production wolf records give empty leaving persistent state untouched")
 containers_b97["live_list"] = [{"k": "chicken"}]
 var invm_b97: Dictionary = game._fauna_live_tick_v97(0.01, {})
 containers_b97["live_list"] = []
 expect(invm_b97.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_b97, "fauna live tick invalid live member shapes give empty leaving persistent state untouched")
 var adapted_b97: Dictionary = game._fauna_wolf_records_v97([prod_wolf_b97], (game._fauna_live_state_v97 as Dictionary).get("wolves", []), org_b97)
 var adapted_wolf_b97: Dictionary = (adapted_b97.get("wolves", []) as Array)[0] if (adapted_b97.get("wolves", []) as Array).size() == 1 else {}
 expect(game._fauna_wolf_records_v97([prod_wolf_b97], [], org_b97).is_empty() and not adapted_b97.is_empty() and bool(adapted_wolf_b97.get("v14", false)) and adapted_wolf_b97.get("visual", null) == fresh2_b97, "fauna wolf record adapter needs previous records after a reskin freed the production visual and then reuses the persistent fresh visual")
 parent_b97.free()
 expect(game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna live tick remains off by default with every production switch unchanged")
 parent_b96.free()
 expect(game.get_child_count() == children_before_b70 and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna tick state adds no nodes under the game and leaves switches unchanged")

 # Batch 98 (FAUNA production villages/field adapters): the
 # batch-97 live tick now fills farm/city/wild spawn_groups
 # into its containers from production adapters (read-only
 # villages/roads lists, tile dry/solid/height, retained-fields
 # region/coast, empty-camp-list camp) behind the same
 # default-off enable_fauna_live_loop_v97 guard. The ungated
 # fauna lists reader lifts no switch.
 var children_before_b98: int = game.get_child_count()
 var org_b98 := Vector2.ZERO
 var dry_t_b98 := func(x: float, z: float) -> bool:
  return true
 var solid_f_b98 := func(x: float, z: float) -> bool:
  return false
 var height_5_b98 := func(x: float, z: float) -> float:
  return 5.0
 var vil_far_b98 := func(x: float, z: float) -> float:
  return 500.0
 var coast_100_b98 := func(x: float, z: float) -> float:
  return 100.0
 var roads_far_b98: Array = [[0.0, 100000.0, 100000.0, 100000.0]]
 var villages_b98: Array = [{"x": 0.0, "z": 0.0, "seed": 777, "city": false}]
 var wild_deer_b98 := func(i: int, j: int) -> Array:
  return [{"type": "deer", "x": 1000.0, "z": 1000.0, "n": 3}]
 var wild_wolf_b98 := func(i: int, j: int) -> Array:
  return [{"type": "wolf", "x": 1000.0, "z": 1000.0, "n": 2}]
 expect(is_equal_approx(game._fauna_road_dist_v98(3.0, 4.0, [[0.0, 0.0, 10.0, 0.0]]), 4.0) and game._fauna_road_dist_v98(0.0, 0.0, roads_far_b98) > 1000.0 and is_equal_approx(game._fauna_road_dist_v98(0.0, 0.0, [[1.0]]), -1.0) and is_equal_approx(game._fauna_road_dist_v98(0.0, 0.0, []), -1.0), "fauna road distance is the minimum point-to-segment distance with -1 fail-closed sentinels")
 expect(is_equal_approx(game._fauna_village_dist_v98(3.0, 4.0, villages_b98), 5.0) and is_equal_approx(game._fauna_village_dist_v98(0.0, 0.0, [{"x": 0.0}]), -1.0) and is_equal_approx(game._fauna_village_dist_v98(0.0, 0.0, []), -1.0), "fauna village distance is the minimum village distance with -1 fail-closed sentinels")
 var lists_b98: Dictionary = game._fauna_world_lists_v98()
 expect((lists_b98.get("villages", []) as Array).size() == 19 and (lists_b98.get("roads", []) as Array).size() == 19 and ((lists_b98.get("villages", []) as Array)[0] as Dictionary).has("seed") and game._fauna_world_lists_v98("res://data/no_such_file_b98.json").is_empty() and game.enable_bandit_camps == false, "fauna world lists reader returns the 19 production villages and roads ungated without lifting the bandit switch")
 expect(typeof(game._fauna_dry_at_v98(org_b97.x, org_b97.y)) == TYPE_BOOL and is_equal_approx(game._fauna_height_at_v98(org_b97.x + 10.0, org_b97.y + 20.0), game._terrain_height(10.0, 20.0)) and typeof(game._fauna_solid_at_v98(org_b97.x, org_b97.y)) == TYPE_BOOL and game._fauna_region_w_at_v98(org_b97.x, org_b97.y) is Array and typeof(game._fauna_coast_at_v98(org_b97.x, org_b97.y)) == TYPE_FLOAT and game._fauna_camp_at_v98(org_b97.x, org_b97.y) == false, "fauna production field adapters convert source world to tile local with documented unavailable shapes")
 var farm_plan_b98: Dictionary = {"want": ["V777"], "spawn_farms": ["V777"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var farm_out_b98: Dictionary = game._fauna_spawn_groups_v98(farm_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98)
 var farm_groups_b98: Array = farm_out_b98.get("V777", [])
 var farm_member0_b98: Dictionary = {}
 if farm_groups_b98.size() > 0 and (((farm_groups_b98[0] as Dictionary).get("members", []) as Array).size() > 0):
  farm_member0_b98 = ((farm_groups_b98[0] as Dictionary)["members"] as Array)[0]
 expect(farm_groups_b98.size() >= 1 and not farm_member0_b98.is_empty() and is_equal_approx(float(farm_member0_b98.get("y", -9.0)), 5.0) and String(farm_member0_b98.get("kb", "")) != "" and farm_member0_b98.has("k") and farm_member0_b98.has("face"), "fauna spawn groups farm key composes farmFor groups into inst descriptors at the injected height")
 var city_plan_b98: Dictionary = {"want": ["C"], "spawn_farms": [], "spawn_city": true, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var city_out_b98: Dictionary = game._fauna_spawn_groups_v98(city_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98)
 var city_groups_b98: Array = city_out_b98.get("C", [])
 expect(city_groups_b98.size() >= 1 and (city_groups_b98[0] as Dictionary).get("members", []).size() >= 1, "fauna spawn groups city key composes cityFarm groups")
 var wild_plan_b98: Dictionary = {"want": ["W0,0:0"], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": ["W0,0:0"], "remove": []}
 var wild_out_b98: Dictionary = game._fauna_spawn_groups_v98(wild_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98)
 var wild_groups_b98: Array = wild_out_b98.get("W0,0:0", [])
 var wild_members_b98: Array = (wild_groups_b98[0] as Dictionary).get("members", []) if wild_groups_b98.size() == 1 else []
 expect(wild_groups_b98.size() == 1 and wild_members_b98.size() == 3 and String((wild_members_b98[0] as Dictionary).get("k", "")) == "deer", "fauna spawn groups wild deer key composes spawnWild members")
 expect(game._fauna_spawn_groups_v98(wild_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_wolf_b98).is_empty(), "fauna spawn groups wolf wild key stays HUNT36-deferred empty")
 var bad_key_plan_b98: Dictionary = {"want": ["V999"], "spawn_farms": ["V999"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var dup_villages_b98: Array = [{"x": 0.0, "z": 0.0, "seed": 777}, {"x": 5.0, "z": 5.0, "seed": 777}]
 var crows_plan_b98: Dictionary = {"want": ["K"], "spawn_farms": [], "spawn_city": false, "spawn_crows": true, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var bad_wild_plan_b98: Dictionary = {"want": ["W0,0"], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": ["W0,0"], "remove": []}
 expect(game._fauna_spawn_groups_v98(bad_key_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty() and game._fauna_spawn_groups_v98(farm_plan_b98, dup_villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty() and game._fauna_spawn_groups_v98(crows_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty() and game._fauna_spawn_groups_v98(bad_wild_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty() and game._fauna_spawn_groups_v98(farm_plan_b98, villages_b98, roads_far_b98, Vector2(INF, 0.0), Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty(), "fauna spawn groups unknown duplicate crows malformed wild and non-finite origin shapes give empty")
 var dry_bad_b98 := func(x: float, z: float):
  return "bad"
 var height_inf_b98 := func(x: float, z: float) -> float:
  return INF
 expect(game._fauna_spawn_groups_v98(farm_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_bad_b98, solid_f_b98, height_5_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty() and game._fauna_spawn_groups_v98(farm_plan_b98, villages_b98, roads_far_b98, org_b98, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_inf_b98, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty(), "fauna spawn groups invalid dry or height predicate results give empty")
 var apply_parent_b98 := Node3D.new()
 var live_map_b98: Dictionary = {}
 var live_list_b98: Array = []
 var groups_b98: Array = []
 var applied_b98: Dictionary = game._fauna_manage_apply_v87(farm_plan_b98, farm_out_b98, live_map_b98, live_list_b98, groups_b98, apply_parent_b98)
 expect(not applied_b98.is_empty() and live_map_b98.has("V777") and live_list_b98.size() >= 1 and int(applied_b98.get("spawned_members", 0)) == live_list_b98.size(), "fauna spawn groups farm output spawns through the batch-87 manage apply into the live containers")
 apply_parent_b98.free()
 var parent_b98 := Node3D.new()
 var saved_player_pos_b98: Vector3 = game.player.position
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 var pw_b98 := Vector2(game.player.position.x, game.player.position.z) + org_b97
 var far_road_b98: Array = [[pw_b98.x + 50000.0, pw_b98.y + 50000.0, pw_b98.x + 60000.0, pw_b98.y + 50000.0]]
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b98, "prod_wolves": [], "villages": [{"x": pw_b98.x + 10.0, "z": pw_b98.y + 5.0, "seed": 777, "city": false}], "roads": far_road_b98, "manage_plan": {"want": ["V777"], "spawn_farms": ["V777"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers_b98: Dictionary = game._fauna_live_containers_v97
 var live1_b98: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg1_b98: Dictionary = containers_b98.get("spawn_groups", {})
 expect(not live1_b98.is_empty() and sg1_b98.has("V777") and sg1_b98["V777"] is Array, "fauna live tick fills the farm spawn groups into the containers from caller-seeded production lists")
 var live2_b98: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg2_b98: Dictionary = containers_b98.get("spawn_groups", {})
 expect(not live2_b98.is_empty() and sg2_b98.has("V777"), "fauna live tick retains the filled spawn groups on the next tick")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b98, "prod_wolves": [], "villages": [{"x": pw_b98.x + 10.0, "z": pw_b98.y + 5.0, "seed": 555, "city": false}], "roads": far_road_b98, "manage_plan": {"want": ["V999"], "spawn_farms": ["V999"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers2_b98: Dictionary = game._fauna_live_containers_v97
 var live3_b98: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg3_b98: Dictionary = containers2_b98.get("spawn_groups", {})
 var plan3_b98: Dictionary = containers2_b98.get("manage_plan", {})
 expect(not live3_b98.is_empty() and sg3_b98.has("V555") and not sg3_b98.has("V999") and (plan3_b98.get("spawn_farms", []) as Array).has("V555"), "fauna live tick production recompute fills only resolvable farm keys and never invents spawn groups for unknown keys")
 game.player.position = saved_player_pos_b98
 parent_b98.free()
 expect(game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna production adapters remain off by default with every production switch unchanged")
 expect(game.get_child_count() == children_before_b98, "fauna production adapters add no nodes under the game")
 # Batch 99 (FAUNA live-loop seeding): the persistent
 # production entry seeds its freshly created empty
 # containers once from the production villages/roads file
 # through _fauna_live_seed_v99, so the batch-98 production
 # recompute runs from seeded lists with no caller seeding
 # villages. Caller wild_at strictness and the batch-98
 # file-loaded retention semantics stay intact behind the
 # same default-off enable_fauna_live_loop_v97 guard.
 var children_before_b99: int = game.get_child_count()
 var parent_b99 := Node3D.new()
 var seed_c99: Dictionary = {"parent": parent_b99}
 expect(game._fauna_live_seed_v99(seed_c99) == true and (seed_c99.get("villages", []) as Array).size() == 19 and (seed_c99.get("roads", []) as Array).size() == 19 and bool(seed_c99.get("fauna_lists_seeded_v99", false)) and game.enable_bandit_camps == false, "fauna live seeding stores the 19 production villages and roads once flagging them seeded without lifting the bandit switch")
 var seed_village0_b99: Dictionary = (seed_c99["villages"] as Array)[0]
 var seed_road0_b99: Array = (seed_c99["roads"] as Array)[0]
 expect(seed_village0_b99.has("x") and seed_village0_b99.has("z") and seed_village0_b99.has("seed") and seed_village0_b99.get("city", null) is bool and seed_road0_b99.size() >= 2 and seed_road0_b99.size() % 2 == 0, "fauna live seeding stores well shaped production village and road entries")
 var seed_bad99: Dictionary = {"world_lists_path": "res://data/no_such_lists_b99.json", "parent": parent_b99}
 expect(game._fauna_live_seed_v99(seed_bad99) == false and not seed_bad99.has("villages") and not seed_bad99.has("roads") and not seed_bad99.has("fauna_lists_seeded_v99"), "fauna live seeding with a missing lists file gives false leaving the containers untouched")
 var seed_keep99: Dictionary = {"villages": [{"x": 1.0, "z": 2.0, "seed": 424242}], "parent": parent_b99}
 expect(game._fauna_live_seed_v99(seed_keep99) == false and (seed_keep99["villages"] as Array).size() == 1 and not seed_keep99.has("roads") and not seed_keep99.has("fauna_lists_seeded_v99"), "fauna live seeding never overwrites caller supplied villages")
 var seed_roads99: Dictionary = {"roads": [[0.0, 0.0, 1.0, 1.0]], "parent": parent_b99}
 expect(game._fauna_live_seed_v99(seed_roads99) == false and not seed_roads99.has("villages") and (seed_roads99["roads"] as Array).size() == 1, "fauna live seeding with caller roads present gives false leaving the containers untouched")
 var saved_player_pos_b99: Vector3 = game.player.position
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 var seed_tick1_b99: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var seeded_containers_b99: Dictionary = game._fauna_live_containers_v97
 expect(not seed_tick1_b99.is_empty() and (seeded_containers_b99.get("villages", []) as Array).size() == 19 and (seeded_containers_b99.get("roads", []) as Array).size() == 19 and bool(seeded_containers_b99.get("fauna_lists_seeded_v99", false)), "fauna live tick from empty persistent containers seeds the production lists on the first production entry")
 expect(not bool(seeded_containers_b99.get("world_lists_loaded_v98", false)), "fauna live tick seeded lists do not set the batch-98 file-loaded retention flag")
 var seed_tick2_b99: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(not seed_tick2_b99.is_empty() and (seeded_containers_b99.get("villages", []) as Array).size() == 19 and bool(seeded_containers_b99.get("fauna_lists_seeded_v99", false)), "fauna live tick retains the seeded lists on the next tick without reseeding")
 seeded_containers_b99["parent"] = parent_b99
 seeded_containers_b99["prod_wolves"] = []
 (game._fauna_live_state_v97 as Dictionary)["wolves"] = []
 seeded_containers_b99.erase("wild_at")
 var wild_none_b99 := func(i: int, j: int) -> Array:
  return []
 seeded_containers_b99["wild_at"] = wild_none_b99
 var first_village_b99: Dictionary = (seeded_containers_b99["villages"] as Array)[0]
 var village_key_b99 := "V" + str(int(first_village_b99["seed"]))
 game.player.position = Vector3(float(first_village_b99["x"]) - org_b97.x, 0.0, float(first_village_b99["z"]) - org_b97.y)
 var seed_tick3_b99: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var seeded_plan_b99: Dictionary = seeded_containers_b99.get("manage_plan", {})
 expect(not seed_tick3_b99.is_empty() and (seeded_plan_b99.get("want", []) as Array).has(village_key_b99) and (seeded_plan_b99.get("spawn_farms", []) as Array).has(village_key_b99), "fauna live tick recomputes the manage plan from the seeded production villages with no caller villages supplied")
 var seeded_sg_b99: Dictionary = seeded_containers_b99.get("spawn_groups", {})
 expect(seeded_sg_b99.has(village_key_b99) and seeded_sg_b99[village_key_b99] is Array, "fauna live tick fills spawn groups for the seeded village farm key")
 seeded_containers_b99["villages"] = [{"x": float(first_village_b99["x"]), "z": float(first_village_b99["z"]), "seed": 424242, "city": false}]
 seeded_containers_b99["wild_at"] = wild_none_b99
 var strict_tick_b99: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var strict_plan_b99: Dictionary = seeded_containers_b99.get("manage_plan", {})
 expect(not strict_tick_b99.is_empty() and (strict_plan_b99.get("spawn_farms", []) as Array).has("V424242"), "fauna live tick caller wild_at still recomputes strictly from the containers villages ahead of the seeded production path")
 var strict_sg_b99: Dictionary = seeded_containers_b99.get("spawn_groups", {})
 expect(strict_sg_b99.has("V424242") and strict_sg_b99["V424242"] is Array, "fauna live tick fills spawn groups under the caller wild_at strict path")
 var wild_null_b99 := func(i: int, j: int):
  return null
 seeded_containers_b99["wild_at"] = wild_null_b99
 var frame_before_b99: int = int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -1))
 var strict_fail_b99: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(strict_fail_b99.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_b99, "fauna live tick caller wild_at returning null still gives empty leaving the persistent frame untouched")
 seeded_containers_b99.erase("wild_at")
 expect(game._fauna_live_seed_v99(seeded_containers_b99) == false and (seeded_containers_b99["villages"] as Array).size() == 1 and int((seeded_containers_b99["villages"] as Array)[0]["seed"]) == 424242, "fauna live seeding after caller replacement leaves the caller lists untouched")
 game.player.position = saved_player_pos_b99
 parent_b99.free()
 expect(game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna live seeding remains off by default with every production switch unchanged")
 expect(game.get_child_count() == children_before_b99, "fauna live seeding adds no nodes under the game")
 # Batch 100 (FAUNA production wild separation): a
 # successful batch-98 production recompute stores its
 # wild callable only under wild_at_production_v100,
 # never under the caller wild_at key, so the next tick
 # near a real village re-runs the production branch and
 # falls back to the persistent plan instead of aborting
 # through the strict caller path. A caller supplied
 # wild_at keeps its exact strict semantics. Behind the
 # same default-off enable_fauna_live_loop_v97 guard.
 var children_before_b100: int = game.get_child_count()
 var parent_b100 := Node3D.new()
 var saved_player_pos_b100: Vector3 = game.player.position
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 var prod_tick1_b100: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var prod_containers_b100: Dictionary = game._fauna_live_containers_v97
 expect(not prod_tick1_b100.is_empty() and (prod_containers_b100.get("villages", []) as Array).size() == 19 and bool(prod_containers_b100.get("fauna_lists_seeded_v99", false)), "fauna live tick production separation far tick seeds and completes with no caller wild supplied")
 expect(not prod_containers_b100.has("wild_at"), "fauna live tick production recompute never stores its wild callable under the caller wild_at key")
 var prod_wild_b100: Variant = prod_containers_b100.get("wild_at_production_v100", null)
 expect(prod_wild_b100 is Callable and (prod_wild_b100 as Callable).is_valid(), "fauna live tick stores the production wild callable under the separate production key")
 expect(not bool(prod_containers_b100.get("world_lists_loaded_v98", false)), "fauna live tick separated production storage keeps the seeded lists retention semantics unchanged")
 prod_containers_b100["parent"] = parent_b100
 prod_containers_b100["prod_wolves"] = []
 prod_containers_b100["wolf_template"] = wolf_tpl_b95
 (game._fauna_live_state_v97 as Dictionary)["wolves"] = []
 var first_village_b100: Dictionary = (prod_containers_b100["villages"] as Array)[0]
 var village_key_b100 := "V" + str(int(first_village_b100["seed"]))
 game.player.position = Vector3(float(first_village_b100["x"]) - org_b97.x, 0.0, float(first_village_b100["z"]) - org_b97.y)
 var prod_plan_before_b100: Dictionary = prod_containers_b100.get("manage_plan", {})
 var prod_tick2_b100: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(not prod_tick2_b100.is_empty() and bool(prod_tick2_b100.get("live_tick_v97", false)), "fauna live tick near a real village does not abort through a stored production wild callable read as caller")
 expect(not prod_containers_b100.has("wild_at"), "fauna live tick near village fallback still leaves the caller wild_at key absent")
 var prod_wild2_b100: Variant = prod_containers_b100.get("wild_at_production_v100", null)
 expect(prod_wild2_b100 is Callable and (prod_wild2_b100 as Callable).is_valid(), "fauna live tick near village fallback retains a valid separated production wild callable")
 expect(prod_containers_b100.get("manage_plan", {}) != prod_plan_before_b100 and ((prod_containers_b100.get("manage_plan", {}) as Dictionary).get("spawn_farms", []) as Array).has(village_key_b100), "fauna live tick production wild recompute near the village succeeds through the ensured retained fields instead of falling back (batch 101 supersedes this batch-100 fallback expectation)")
 var frame_before_run_b100: int = int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -1))
 var prod_tick3_b100: Dictionary = game._fauna_live_tick_v97(2.0, {})
 expect(not prod_tick3_b100.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_run_b100 + 1, "fauna live tick separated production path advances the frame on a run tick near the village")
 var wild_none_b100 := func(i: int, j: int) -> Array:
  return []
 prod_containers_b100["wild_at"] = wild_none_b100
 var caller_tick_b100: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var caller_plan_b100: Dictionary = prod_containers_b100.get("manage_plan", {})
 expect(not caller_tick_b100.is_empty() and (caller_plan_b100.get("want", []) as Array).has(village_key_b100), "fauna live tick caller wild_at still recomputes strictly from seeded villages ahead of the separated production path (want kept; spawn_farms drops the village once the ensured-fields fill spawns it live, batch 101)")
 var caller_sg_b100: Dictionary = prod_containers_b100.get("spawn_groups", {})
 expect(caller_sg_b100.has(village_key_b100) and caller_sg_b100[village_key_b100] is Array, "fauna live tick fills spawn groups for the seeded village under the caller wild path with separation in place")
 var caller_wild_after_b100: Variant = prod_containers_b100.get("wild_at", null)
 var prod_wild_after_b100: Variant = prod_containers_b100.get("wild_at_production_v100", null)
 expect(caller_wild_after_b100 is Callable and (caller_wild_after_b100 as Callable).is_valid() and prod_wild_after_b100 is Callable and (prod_wild_after_b100 as Callable).is_valid(), "fauna live tick caller and separated production wild callables coexist under distinct keys")
 var wild_null_b100 := func(i: int, j: int):
  return null
 prod_containers_b100["wild_at"] = wild_null_b100
 var frame_before_strict_b100: int = int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -1))
 var strict_fail_b100: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(strict_fail_b100.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_strict_b100, "fauna live tick caller wild_at returning null still gives empty leaving the persistent frame untouched after separation")
 prod_containers_b100.erase("wild_at")
 var prod_tick4_b100: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var retained_plan_b100: Dictionary = prod_containers_b100.get("manage_plan", {})
 expect(not prod_tick4_b100.is_empty() and (retained_plan_b100.get("want", []) as Array).has(village_key_b100), "fauna live tick after erasing the caller wild recomputes through the separated production path with ensured retained fields (batch 101; want kept once the village is live)")
 var prod_wild4_b100: Variant = prod_containers_b100.get("wild_at_production_v100", null)
 expect(not prod_containers_b100.has("wild_at") and prod_wild4_b100 is Callable and (prod_wild4_b100 as Callable).is_valid(), "fauna live tick erased caller key stays absent while the separated production callable remains valid")
 game.player.position = saved_player_pos_b100
 parent_b100.free()
 expect(game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and game.get_child_count() == children_before_b100, "fauna live separation remains off by default with every production switch unchanged and no nodes added")
 # Batch 101 (FAUNA retained-fields availability): the
 # production wild path lazily ensures the retained
 # chunk-detail fields instance (mirroring _build_terrain)
 # before its manage recompute and production spawn fill,
 # so the seeded recompute near a real village succeeds
 # instead of falling back while region_w returns [].
 # Caller wild_at strict semantics are unchanged. Behind
 # the same default-off enable_fauna_live_loop_v97 guard.
 var children_before_b101: int = game.get_child_count()
 var parent_b101 := Node3D.new()
 var saved_player_pos_b101: Vector3 = game.player.position
 var saved_detail_b101: Variant = game._source_chunk_detail_v84
 game._source_chunk_detail_v84 = null
 expect(game._fauna_live_fields_v98() == null and game._fauna_region_w_at_v98(0.0, 0.0).is_empty(), "fauna retained fields absent before the production tick gives null fields and empty region without inventing data")
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 var fields_tick1_b101: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var fields_containers_b101: Dictionary = game._fauna_live_containers_v97
 expect(not fields_tick1_b101.is_empty() and (fields_containers_b101.get("villages", []) as Array).size() == 19 and bool(fields_containers_b101.get("fauna_lists_seeded_v99", false)), "fauna live tick far tick still seeds and completes while ensuring retained fields")
 expect(not bool(fields_containers_b101.get("world_lists_loaded_v98", false)) and not fields_containers_b101.has("wild_at"), "fauna live tick ensured-fields far tick keeps seeded retention semantics and never the caller wild key")
 var ensured_detail_b101: Variant = game._source_chunk_detail_v84
 expect(ensured_detail_b101 != null and game._fauna_live_fields_v98() != null and bool(game._fauna_live_fields_v98().get("ready")), "fauna production path lazily creates and retains a ready retained fields instance when none was retained")
 var fields_wild1_b101: Variant = fields_containers_b101.get("wild_at_production_v100", null)
 expect(fields_wild1_b101 is Callable and (fields_wild1_b101 as Callable).is_valid(), "fauna live tick far tick stores the separated production wild callable with retained fields ensured")
 fields_containers_b101["parent"] = parent_b101
 fields_containers_b101["prod_wolves"] = []
 fields_containers_b101["wolf_template"] = wolf_tpl_b95
 (game._fauna_live_state_v97 as Dictionary)["wolves"] = []
 var first_village_b101: Dictionary = (fields_containers_b101["villages"] as Array)[0]
 var village_key_b101 := "V" + str(int(first_village_b101["seed"]))
 game.player.position = Vector3(float(first_village_b101["x"]) - org_b97.x, 0.0, float(first_village_b101["z"]) - org_b97.y)
 var fields_plan_before_b101: Dictionary = fields_containers_b101.get("manage_plan", {})
 var fields_tick2_b101: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var fields_plan_b101: Dictionary = fields_containers_b101.get("manage_plan", {})
 expect(not fields_tick2_b101.is_empty() and bool(fields_tick2_b101.get("live_tick_v97", false)), "fauna live tick near a real village completes through the production path with retained fields ensured")
 expect(fields_plan_b101 != fields_plan_before_b101 and (fields_plan_b101.get("want", []) as Array).has(village_key_b101) and (fields_plan_b101.get("spawn_farms", []) as Array).has(village_key_b101), "fauna live tick production recompute near a real village succeeds instead of falling back to the retained persistent plan")
 expect(not fields_containers_b101.has("wild_at"), "fauna live tick ensured-fields recompute still never stores under the caller wild_at key")
 var fields_wild_b101: Variant = fields_containers_b101.get("wild_at_production_v100", null)
 expect(fields_wild_b101 is Callable and (fields_wild_b101 as Callable).is_valid(), "fauna live tick ensured-fields recompute stores the separated production wild callable")
 expect(game._source_chunk_detail_v84 == ensured_detail_b101, "fauna retained fields instance is the same retained instance across production ticks with no recreation")
 var fields_sg_b101: Dictionary = fields_containers_b101.get("spawn_groups", {})
 expect(fields_sg_b101.has(village_key_b101) and fields_sg_b101[village_key_b101] is Array, "fauna live tick production spawn fill fills the seeded village farm key through the ensured fields")
 var village_pt_b101 := Vector2(float(first_village_b101["x"]), float(first_village_b101["z"]))
 var fields_obj_b101: Variant = game._fauna_live_fields_v98()
 var region_b101: Array = game._fauna_region_w_at_v98(village_pt_b101.x, village_pt_b101.y)
 var region_direct_b101: Array = fields_obj_b101.region_w(village_pt_b101.x, village_pt_b101.y)
 expect(region_b101.size() >= 2 and region_b101 == region_direct_b101 and is_finite(float(region_b101[1])) and is_finite(game._fauna_coast_at_v98(village_pt_b101.x, village_pt_b101.y)), "fauna region and coast adapters delegate to the ensured retained fields at the real village exactly as direct fields calls")
 var fields_tick3_b101: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(not fields_tick3_b101.is_empty() and not fields_containers_b101.has("wild_at"), "fauna live tick second near-village production tick still recomputes without a caller wild key")
 var wild_null_b101 := func(i: int, j: int):
  return null
 fields_containers_b101["wild_at"] = wild_null_b101
 var frame_before_b101: int = int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -1))
 var fields_strict_b101: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(fields_strict_b101.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_b101, "fauna live tick caller wild_at returning null still gives empty leaving the persistent frame untouched with retained fields ensured")
 fields_containers_b101.erase("wild_at")
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 var fields_tick4_b101: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var fields_far_plan_b101: Dictionary = fields_containers_b101.get("manage_plan", {})
 expect(not fields_tick4_b101.is_empty() and not (fields_far_plan_b101.get("want", []) as Array).has(village_key_b101) and not (fields_far_plan_b101.get("spawn_farms", []) as Array).has(village_key_b101), "fauna live tick production recompute is live rather than retained fallback as the far player drops the village from want and spawn farms")
 game.player.position = saved_player_pos_b101
 game._source_chunk_detail_v84 = saved_detail_b101
 parent_b101.free()
 expect(game._source_chunk_detail_v84 == saved_detail_b101 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and game.get_child_count() == children_before_b101, "fauna retained-fields ensure restores the prior retained instance leaving every switch off and no nodes added")
 # Batch 102 (FAUNA retained-fields sample gate): the
 # production ensure now consults the same
 # source_world_sample_v71 gate _build_terrain checks
 # before creating SourceChunkDetailV84, so a non-ok
 # sample creates and retains nothing while an
 # already-ready retained instance short-circuits.
 var children_before_b102: int = game.get_child_count()
 var saved_player_pos_b102: Vector3 = game.player.position
 var saved_detail_b102: Variant = game._source_chunk_detail_v84
 var saved_origin_b102: Vector2 = game._source_origin_v84
 game._source_chunk_detail_v84 = null
 expect(game._fauna_live_fields_v98() == null and game._fauna_region_w_at_v98(saved_origin_b102.x, saved_origin_b102.y).is_empty(), "fauna retained-fields gate absent fields give null and empty region before ensure")
 var sample_ok_b102: Dictionary = game._source_world_adapter_v71.source_world_sample_v71(saved_origin_b102.x, saved_origin_b102.y, true)
 expect(bool(sample_ok_b102.get("ok", false)), "fauna retained-fields gate source sample at the current origin returns ok before ensure creates")
 var ensured_gate_b102: bool = game._fauna_ensure_live_fields_v101()
 var gated_detail_b102: Variant = game._source_chunk_detail_v84
 expect(ensured_gate_b102 and gated_detail_b102 != null and game._fauna_live_fields_v98() != null and bool(game._fauna_live_fields_v98().get("ready")), "fauna retained-fields gate ok sample lazily creates and retains a ready fields instance")
 expect(game._fauna_ensure_live_fields_v101() and game._source_chunk_detail_v84 == gated_detail_b102, "fauna retained-fields gate ready instance short-circuits the second ensure with no recreation")
 game._source_origin_v84 = Vector2(INF, 0.0)
 expect(game._fauna_ensure_live_fields_v101() and game._source_chunk_detail_v84 == gated_detail_b102, "fauna retained-fields gate ready instance still short-circuits when the origin is invalid")
 var sample_bad_b102: Dictionary = game._source_world_adapter_v71.source_world_sample_v71(INF, 0.0, true)
 expect(not bool(sample_bad_b102.get("ok", false)) and String(sample_bad_b102.get("error", "")) == "invalid coordinates", "fauna retained-fields gate direct sample with invalid coordinates returns not ok")
 game._source_chunk_detail_v84 = null
 var ensured_bad_b102: bool = game._fauna_ensure_live_fields_v101()
 expect(ensured_bad_b102 and game._source_chunk_detail_v84 != null and game._fauna_live_fields_v98() != null, "fauna retained-fields gate batch-112 terrain-city origin ignores the INF stream origin and retains a ready instance")
 game._source_origin_v84 = Vector2(NAN, 0.0)
 expect(game._fauna_ensure_live_fields_v101() and game._source_chunk_detail_v84 != null, "fauna retained-fields gate batch-112 NaN stream origin still short-circuits on the ready instance")
 game._source_origin_v84 = Vector2(INF, 0.0)
 expect(game._fauna_ensure_live_fields_v101() and game._source_chunk_detail_v84 != null, "fauna retained-fields gate batch-112 INF stream origin still short-circuits on the ready instance")
 game._source_origin_v84 = saved_origin_b102
 var ensured_recover_b102: bool = game._fauna_ensure_live_fields_v101()
 var recovered_detail_b102: Variant = game._source_chunk_detail_v84
 expect(ensured_recover_b102 and recovered_detail_b102 != null and recovered_detail_b102 != gated_detail_b102 and bool(game._fauna_live_fields_v98().get("ready")), "fauna retained-fields gate restored origin recovers by creating a new ready retained instance")
 var fields_obj_b102: Variant = game._fauna_live_fields_v98()
 var region_b102: Array = game._fauna_region_w_at_v98(saved_origin_b102.x, saved_origin_b102.y)
 var region_direct_b102: Array = fields_obj_b102.region_w(saved_origin_b102.x, saved_origin_b102.y)
 expect(region_b102.size() == 6 and region_b102 == region_direct_b102 and is_finite(game._fauna_coast_at_v98(saved_origin_b102.x, saved_origin_b102.y)), "fauna retained-fields gate region and coast adapters delegate to the recovered fields exactly as direct calls")
 expect(game._fauna_ensure_live_fields_v101() and game._source_chunk_detail_v84 == recovered_detail_b102, "fauna retained-fields gate recovered instance short-circuits the next ensure with no recreation")
 var sample_ok2_b102: Dictionary = game._source_world_adapter_v71.source_world_sample_v71(saved_origin_b102.x, saved_origin_b102.y, true)
 expect(bool(sample_ok2_b102.get("ok", false)), "fauna retained-fields gate source sample still returns ok after recovery")
 game._source_chunk_detail_v84 = null
 var ensured_again_b102: bool = game._fauna_ensure_live_fields_v101()
 expect(ensured_again_b102 and game._source_chunk_detail_v84 != null and game._source_chunk_detail_v84 != recovered_detail_b102 and bool(game._fauna_live_fields_v98().get("ready")), "fauna retained-fields gate failed attempts do not poison later ensures once the gate is ok")
 game.player.position = saved_player_pos_b102
 game._source_origin_v84 = saved_origin_b102
 game._source_chunk_detail_v84 = saved_detail_b102
 expect(game._source_chunk_detail_v84 == saved_detail_b102 and game._source_origin_v84 == saved_origin_b102 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false and game.get_child_count() == children_before_b102, "fauna retained-fields gate restores the prior retained instance and origin leaving every switch off and no nodes added")

 # Batch 103 (FAUNA crows-K spawn groups): the batch-98
 # spawn-groups computation now fills the K key in source
 # order after C through the batch-82 crows plan, and the
 # live tick fills/spawns it from production city solids
 # (placed migrated houses) or a caller city_solids array.
 # P keys stay deferred and fail closed.
 var children_before_b103: int = game.get_child_count()
 var org_b103 := Vector2.ZERO
 var height0_b103 := func(x: float, z: float) -> float:
  return 0.0
 var height_inf_b103 := func(x: float, z: float) -> float:
  return INF
 var ray_null_b103 := func(x: float, z: float) -> Variant:
  return null
 var ray_high_b103 := func(x: float, z: float) -> float:
  return 20.0
 var ray_bad_b103 := func(x: float, z: float) -> String:
  return "roof"
 var solids_b103: Array = [{"x": 0.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}]
 var k_plan_b103: Dictionary = {"want": ["K"], "spawn_farms": [], "spawn_city": false, "spawn_crows": true, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var adapted_b103: Dictionary = game._fauna_city_solids_v103(org_b103)
 var houses_b103: Array = game.migrated_houses
 var house0_ok_b103: bool = adapted_b103.get("solids", []).size() == houses_b103.size() and houses_b103.size() > 0
 var first_house_b103: Dictionary = houses_b103[0] if house0_ok_b103 else {}
 var first_solid_b103: Dictionary = (adapted_b103.get("solids", []) as Array)[0] if house0_ok_b103 else {}
 var first_pos_b103: Vector3 = first_house_b103.get("position", Vector3.ZERO)
 expect(house0_ok_b103 and is_equal_approx(float(first_solid_b103.get("x", -9.0)), first_pos_b103.x + org_b103.x) and is_equal_approx(float(first_solid_b103.get("z", -9.0)), first_pos_b103.z + org_b103.y) and is_equal_approx(float(first_solid_b103.get("top", -9.0)), float(first_house_b103.get("top", -9.0))) and is_equal_approx(float(first_solid_b103.get("hw", -9.0)), float(first_house_b103.get("half_width", -9.0))) and game._fauna_city_solids_v103(Vector2(INF, 0.0)).is_empty(), "fauna city solids adapter converts every placed migrated house to source records and fails closed on a non-finite origin")
 var k_out_b103: Dictionary = game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, true, ray_null_b103)
 var k_groups_b103: Array = k_out_b103.get("K", [])
 var k_g0_b103: Dictionary = k_groups_b103[0] if k_groups_b103.size() == 1 else {}
 var k_member_b103: Dictionary = k_g0_b103.get("member", {})
 var k_expect_x_b103: float = (game._hash_v59(0, 0, 43) - 0.5) * 4.0 * 0.5
 var k_expect_z_b103: float = (game._hash_v59(0, 0, 47) - 0.5) * 4.0 * 0.5
 expect(k_groups_b103.size() == 1 and String(k_g0_b103.get("kind", "?")) == "perch" and String(k_g0_b103.get("key", "?")) == "perch0" and String(k_g0_b103.get("crow_kind", "?")) == "crow" and is_equal_approx(float(k_g0_b103.get("perch", -9.0)), 8.01) and is_equal_approx(float(k_g0_b103.get("x", -9.0)), k_expect_x_b103) and is_equal_approx(float(k_g0_b103.get("z", -9.0)), k_expect_z_b103) and String(k_member_b103.get("k", "?")) == "crow" and k_member_b103.get("has_perch", false) == true and is_equal_approx(float(k_member_b103.get("perch_y", -9.0)), 8.01) and is_equal_approx(float(k_member_b103.get("face", -9.0)), game._hash_v59(int(k_expect_x_b103), int(k_expect_z_b103), 51) * 6.283), "fauna spawn groups crows key composes batch-82 perch groups at the injected height")
 var direct82_b103: Dictionary = game._fauna_crows_plan_v82(solids_b103, true, org_b103, 150.0, height0_b103, ray_null_b103)
 expect(not k_out_b103.is_empty() and k_groups_b103 == direct82_b103.get("groups", []), "fauna spawn groups crows output equals the direct batch-82 crows plan groups exactly")
 var k_ray_b103: Dictionary = game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, true, ray_high_b103)
 var k_ray_groups_b103: Array = k_ray_b103.get("K", [])
 expect(k_ray_groups_b103.size() == 1 and is_equal_approx(float((k_ray_groups_b103[0] as Dictionary).get("perch", -9.0)), 20.01), "fauna spawn groups crows ray twin above the find filter refines the perch height")
 expect(game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, false, ray_null_b103).is_empty() and game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty(), "fauna spawn groups crows key without a solids pool stays fail-closed empty including the legacy signature")
 var k_empty_b103: Dictionary = game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, [], true, ray_null_b103)
 expect(k_empty_b103.has("K") and (k_empty_b103["K"] as Array).is_empty(), "fauna spawn groups crows empty solids pool is the valid empty K entry")
 expect(game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, true, ray_bad_b103).is_empty(), "fauna spawn groups crows non-numeric ray twin gives empty")
 expect(game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, [{"x": "bad", "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}], true, ray_null_b103).is_empty(), "fauna spawn groups crows malformed solid record gives empty")
 var kp_plan_b103: Dictionary = {"want": ["K", "P"], "spawn_farms": [], "spawn_city": false, "spawn_crows": true, "spawn_peacocks": true, "spawn_wild": [], "remove": []}
 expect(game._fauna_spawn_groups_v98(kp_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, true, ray_null_b103).is_empty(), "fauna spawn groups crows plus peacocks plan stays fail-closed while P is deferred")
 expect(game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height_inf_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, true, ray_null_b103).is_empty(), "fauna spawn groups crows invalid height result gives empty")
 var k_far_b103: Dictionary = game._fauna_spawn_groups_v98(k_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, [{"x": 141.0, "z": 0.0, "top": 8.0, "hw": 4.0, "hd": 4.0}, {"x": 0.0, "z": 0.0, "top": 3.0, "hw": 4.0, "hd": 4.0}], true, ray_null_b103)
 expect(k_far_b103.has("K") and (k_far_b103["K"] as Array).is_empty(), "fauna spawn groups crows far and low solids are filtered by the batch-82 gates into a valid empty K entry")
 var parent_b103 := Node3D.new()
 var saved_player_pos_b103: Vector3 = game.player.position
 game.player.position = Vector3(0.0, 0.0, 0.0)
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b103, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "city_live": true, "manage_plan": {"want": ["K"], "spawn_farms": [], "spawn_city": false, "spawn_crows": true, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers_b103: Dictionary = game._fauna_live_containers_v97
 var ktick1_b103: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var ksg_fill_b103: Dictionary = containers_b103.get("spawn_groups", {})
 var ktick2_b103: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var ksg_b103: Dictionary = containers_b103.get("spawn_groups", {})
 var klive_b103: Array = containers_b103.get("live_list", [])
 var kfirst_b103: Dictionary = klive_b103[0] if klive_b103.size() >= 1 else {}
 var kgroups_live_b103: Array = (containers_b103.get("live_map", {}) as Dictionary).get("K", [])
 expect(not ktick1_b103.is_empty() and not ktick2_b103.is_empty() and ksg_fill_b103.has("K") and (ksg_fill_b103["K"] as Array).size() >= 1 and ksg_b103.has("K") and kgroups_live_b103.size() >= 1 and klive_b103.size() >= 1 and (String(kfirst_b103.get("k", "")) == "crow" or String(kfirst_b103.get("k", "")) == "raven") and kfirst_b103.get("has_perch", false) == true and is_finite(float(kfirst_b103.get("perch_y", NAN))) and parent_b103.get_child_count() >= 1, "fauna live tick fills and spawns the crows K groups from production city solids with crows_ok derived on the run tick")
 var klive_count_b103: int = klive_b103.size()
 var ktick2b_b103: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var ksg2_b103: Dictionary = containers_b103.get("spawn_groups", {})
 var klive2_b103: Array = containers_b103.get("live_list", [])
 expect(not ktick2b_b103.is_empty() and ksg2_b103.has("K") and (containers_b103.get("live_map", {}) as Dictionary).has("K") and klive2_b103.size() == klive_count_b103 and klive_count_b103 >= 1, "fauna live tick retains the spawned crows K groups and live members on the next tick")
 var wild_empty_b103 := func(i: int, j: int) -> Array:
  return []
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b103, "prod_wolves": [], "city_live": true, "villages": [{"x": 10000.0, "z": 10000.0, "seed": 777, "city": false}], "roads": far_road_b98, "wild_at": wild_empty_b103, "manage_plan": {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers2_b103: Dictionary = game._fauna_live_containers_v97
 var ktick3_b103: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var plan3_b103: Dictionary = containers2_b103.get("manage_plan", {})
 var ksg3_b103: Dictionary = containers2_b103.get("spawn_groups", {})
 expect(not ktick3_b103.is_empty() and bool(plan3_b103.get("spawn_crows", false)) and (plan3_b103.get("want", []) as Array).has("K") and ksg3_b103.has("K") and ksg3_b103.has("C"), "fauna live tick derives crows_ok from production solids so the strict recompute wants and fills K beside C")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b103, "prod_wolves": [], "city_solids": "yes"}
 var bad1_b103: Dictionary = game._fauna_live_tick_v97(0.01, {})
 game._fauna_live_containers_v97 = {"parent": parent_b103, "prod_wolves": [], "crows_ray_at": "yes"}
 var bad2_b103: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(bad1_b103.is_empty() and bad2_b103.is_empty(), "fauna live tick malformed city solids or crows ray containers give empty")
 game.player.position = saved_player_pos_b103
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b103.free()
 expect(game.get_child_count() == children_before_b103 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna crows-K spawn groups leave every switch off and add no nodes under the game")
 # Batch 104 (FAUNA peacocks-P spawn groups): the batch-98
 # spawn-groups computation now fills the P key in source
 # order after K through the batch-104 peacocks plan, and
 # the live tick fills/spawns it from the production hill
 # centre or a caller peacock_hill with peacocks_ok derived
 # from city_live. The batch-59 tile peacock builder stays
 # untouched; the legacy spawn-groups signature stays
 # fail-closed for P with no hill supplied.
 var children_before_b104: int = game.get_child_count()
 var hill_b104 := Vector2(0.0, -78.0)
 var solid14_f_b104 := func(x: float, z: float) -> bool:
  return false
 var solid_t_b104 := func(x: float, z: float) -> bool:
  return true
 var dry_f_b104 := func(x: float, z: float) -> bool:
  return false
 var dry_bad_b104 := func(x: float, z: float) -> String:
  return "yes"
 var solid_bad_b104 := func(x: float, z: float) -> String:
  return "yes"
 var th215_b104: float = 215.0 * PI / 180.0
 var c215_t0_b104 := Vector2(hill_b104.x + 49.0 * cos(th215_b104), hill_b104.y - 49.0 * sin(th215_b104))
 var c215_t1_b104 := Vector2(hill_b104.x + 51.5 * cos(th215_b104), hill_b104.y - 51.5 * sin(th215_b104))
 var th322_b104: float = 322.0 * PI / 180.0
 var c322_t0_b104 := Vector2(hill_b104.x + 49.0 * cos(th322_b104), hill_b104.y - 49.0 * sin(th322_b104))
 var direct_b104: Dictionary = game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_t_b98, solid14_f_b104, solid_f_b98)
 var dgroups_b104: Array = direct_b104.get("groups", [])
 var dg0_b104: Dictionary = dgroups_b104[0] if dgroups_b104.size() == 2 else {}
 var dg1_b104: Dictionary = dgroups_b104[1] if dgroups_b104.size() == 2 else {}
 var dm0_b104: Dictionary = (dg0_b104.get("members", []) as Array)[0] if (dg0_b104.get("members", []) as Array).size() == 1 else {}
 expect(dgroups_b104.size() == 2 and String(dg0_b104.get("key", "?")) == "pea215" and String(dg1_b104.get("key", "?")) == "pea322" and String(dg0_b104.get("kind", "?")) == "peacock" and bool(dg0_b104.get("k2", false)) == true and is_equal_approx(float(dg0_b104.get("rad", -9.0)), 3.5) and is_equal_approx(float(dg0_b104.get("x", -9.0)), c215_t0_b104.x) and is_equal_approx(float(dg0_b104.get("z", -9.0)), c215_t0_b104.y) and is_equal_approx(float(dg1_b104.get("x", -9.0)), c322_t0_b104.x) and is_equal_approx(float(dg1_b104.get("z", -9.0)), c322_t0_b104.y) and String(dm0_b104.get("kind", "?")) == "peacock" and Vector2(float(dm0_b104.get("x", 0.0)), float(dm0_b104.get("z", 0.0))).distance_to(c215_t0_b104) < 3.5, "fauna peacocks plan finds the first spiral centres for pea215 and pea322 at radius 3.5 with one peacock member inside the group radius")
 var p_plan_b104: Dictionary = {"want": ["P"], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": true, "spawn_wild": [], "remove": []}
 var p_out_b104: Dictionary = game._fauna_spawn_groups_v98(p_plan_b104, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, [], false, Callable(), hill_b104, true, solid14_f_b104)
 var p_groups_b104: Array = p_out_b104.get("P", [])
 var pg0_b104: Dictionary = p_groups_b104[0] if p_groups_b104.size() == 2 else {}
 var pm0_b104: Dictionary = (pg0_b104.get("members", []) as Array)[0] if (pg0_b104.get("members", []) as Array).size() == 1 else {}
 var p_expect_b104: Array = game._farm_group_members_v71({"groups": dgroups_b104}, height0_b103).get("groups", [])
 var p_stripped_b104: Array = []
 for pg_b104 in p_groups_b104:
  var pg_copy_b104: Dictionary = (pg_b104 as Dictionary).duplicate()
  pg_copy_b104.erase("ok_at")
  p_stripped_b104.append(pg_copy_b104)
 var p_expect_stripped_b104: Array = []
 for pe_b104 in p_expect_b104:
  var pe_copy_b104: Dictionary = (pe_b104 as Dictionary).duplicate()
  pe_copy_b104.erase("ok_at")
  p_expect_stripped_b104.append(pe_copy_b104)
 var pg0_ok_b104: Variant = pg0_b104.get("ok_at", null)
 expect(p_groups_b104.size() == 2 and p_stripped_b104 == p_expect_stripped_b104 and pg0_ok_b104 is Callable and (pg0_ok_b104 as Callable).is_valid() and String(pm0_b104.get("k", "?")) == "peacock" and String(pm0_b104.get("kb", "?")) == "peacock" and is_equal_approx(float(pm0_b104.get("sz", -9.0)), 0.9) and String(pm0_b104.get("graze", "?")) == "Peck" and is_equal_approx(float(pm0_b104.get("y", -9.0)), 0.0), "fauna spawn groups peacocks key composes the direct batch-104 groups into peacock inst descriptors exactly apart from retained ok_at identity")
 var solid14_adv_b104 := func(x: float, z: float) -> bool:
  return is_equal_approx(x, c215_t0_b104.x) and is_equal_approx(z, c215_t0_b104.y)
 var adv_b104: Dictionary = game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_t_b98, solid14_adv_b104, solid_f_b98)
 var adv_groups_b104: Array = adv_b104.get("groups", [])
 var adv0_b104: Dictionary = adv_groups_b104[0] if adv_groups_b104.size() == 2 else {}
 expect(adv_groups_b104.size() == 2 and is_equal_approx(float(adv0_b104.get("x", -9.0)), c215_t1_b104.x) and is_equal_approx(float(adv0_b104.get("z", -9.0)), c215_t1_b104.y), "fauna peacocks plan solid14 rejection of the first candidate advances the pea215 centre to the next spiral candidate")
 var gate_b104: Dictionary = game._fauna_peacocks_plan_v104(hill_b104, true, c215_t0_b104.x, dry_t_b98, solid14_f_b104, solid_f_b98)
 var gate_groups_b104: Array = gate_b104.get("groups", [])
 var gate0_b104: Dictionary = gate_groups_b104[0] if gate_groups_b104.size() >= 1 else {}
 expect(gate_groups_b104.size() >= 1 and not (is_equal_approx(float(gate0_b104.get("x", -999.0)), c215_t0_b104.x) and is_equal_approx(float(gate0_b104.get("z", -999.0)), c215_t0_b104.y)) and absf(float(gate0_b104.get("x", 999.0)) - c215_t0_b104.x) >= 11.0, "fauna peacocks plan city-x gate skips candidates within 11 m of the city x and takes a later centre")
 var dry_empty_b104: Dictionary = game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_f_b104, solid14_f_b104, solid_f_b98)
 var dry_empty_out_b104: Dictionary = game._fauna_spawn_groups_v98(p_plan_b104, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_f_b104, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, [], false, Callable(), hill_b104, true, solid14_f_b104)
 expect(not dry_empty_b104.is_empty() and (dry_empty_b104.get("groups", [1]) as Array).is_empty() and dry_empty_out_b104.has("P") and (dry_empty_out_b104["P"] as Array).is_empty(), "fauna peacocks all-dry-rejected centres give the valid empty direct plan and spawn-groups P entry")
 expect(game._fauna_peacocks_plan_v104(hill_b104, false, 0.0, dry_t_b98, solid14_f_b104, solid_f_b98).is_empty() and game._fauna_spawn_groups_v98(p_plan_b104, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98).is_empty() and game._fauna_spawn_groups_v98(p_plan_b104, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, [], false, Callable(), hill_b104, false, solid14_f_b104).is_empty(), "fauna peacocks without a hill stays fail-closed including the legacy spawn-groups signature")
 expect(game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_bad_b104, solid14_f_b104, solid_f_b98).is_empty() and game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_t_b98, dry_bad_b104, solid_f_b98).is_empty() and game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_t_b98, solid14_f_b104, solid_bad_b104).is_empty(), "fauna peacocks invalid dry solid14 or solid predicate results give empty")
 expect(game._fauna_peacocks_plan_v104(Vector2(INF, 0.0), true, 0.0, dry_t_b98, solid14_f_b104, solid_f_b98).is_empty() and game._fauna_peacocks_plan_v104(hill_b104, true, NAN, dry_t_b98, solid14_f_b104, solid_f_b98).is_empty(), "fauna peacocks non-finite hill or city x gives empty")
 var fill_solid_b104: Dictionary = game._fauna_peacocks_plan_v104(hill_b104, true, 0.0, dry_t_b98, solid14_f_b104, solid_t_b104)
 var fill_groups_b104: Array = fill_solid_b104.get("groups", [])
 var fill0_b104: Dictionary = fill_groups_b104[0] if fill_groups_b104.size() == 2 else {}
 expect(fill_groups_b104.size() == 2 and String(fill0_b104.get("key", "?")) == "pea215" and (fill0_b104.get("members", [1]) as Array).is_empty(), "fauna peacocks fill-solid rejection everywhere keeps both groups with empty members exactly as the source push after fill")
 var kp_out_b104: Dictionary = game._fauna_spawn_groups_v98(kp_plan_b103, villages_b98, roads_far_b98, org_b103, Vector2.ZERO, 60.0, 600.0, 150.0, 1.0, dry_t_b98, solid_f_b98, height0_b103, vil_far_b98, coast_100_b98, wild_deer_b98, solids_b103, true, ray_null_b103, hill_b104, true, solid14_f_b104)
 expect(kp_out_b104.has("K") and (kp_out_b104["K"] as Array).size() == 1 and kp_out_b104.has("P") and (kp_out_b104["P"] as Array).size() == 2, "fauna spawn groups crows plus peacocks plan now fills both K and P in source order")
 expect(game._fauna_solid14_at_v104(INF, 0.0) == false and game._fauna_solid14_at_v104(0.0, NAN) == false, "fauna solid14 production adapter rejects non-finite points fail-closed")
 var parent_b104 := Node3D.new()
 var saved_player_pos_b104: Vector3 = game.player.position
 game.player.position = Vector3(0.0, 0.0, 0.0)
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b104, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "city_live": true, "peacock_hill": hill_b104, "peacock_solid14_at": solid14_f_b104, "manage_plan": {"want": ["P"], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": true, "spawn_wild": [], "remove": []}}
 var containers_b104: Dictionary = game._fauna_live_containers_v97
 var ptick1_b104: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var psg_fill_b104: Dictionary = containers_b104.get("spawn_groups", {})
 var ptick2_b104: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var psg_b104: Dictionary = containers_b104.get("spawn_groups", {})
 var plive_b104: Array = containers_b104.get("live_list", [])
 var pfirst_b104: Dictionary = plive_b104[0] if plive_b104.size() >= 1 else {}
 var pgroups_live_b104: Array = (containers_b104.get("live_map", {}) as Dictionary).get("P", [])
 expect(not ptick1_b104.is_empty() and not ptick2_b104.is_empty() and psg_fill_b104.has("P") and (psg_fill_b104["P"] as Array).size() >= 1 and psg_b104.has("P") and pgroups_live_b104.size() >= 1 and plive_b104.size() >= 1 and String(pfirst_b104.get("k", "")) == "peacock" and parent_b104.get_child_count() >= 1, "fauna live tick fills and spawns the peacocks P groups from the caller hill with peacocks_ok derived on the run tick")
 var plive_count_b104: int = plive_b104.size()
 var ptick2b_b104: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var plive2_b104: Array = containers_b104.get("live_list", [])
 expect(not ptick2b_b104.is_empty() and (containers_b104.get("spawn_groups", {}) as Dictionary).has("P") and (containers_b104.get("live_map", {}) as Dictionary).has("P") and plive2_b104.size() == plive_count_b104 and plive_count_b104 >= 1, "fauna live tick retains the spawned peacocks P groups and live members on the next tick")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b104, "prod_wolves": [], "city_live": true, "villages": [{"x": 10000.0, "z": 10000.0, "seed": 777, "city": false}], "roads": far_road_b98, "wild_at": wild_empty_b103, "manage_plan": {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers2_b104: Dictionary = game._fauna_live_containers_v97
 var ptick3_b104: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var plan3_b104: Dictionary = containers2_b104.get("manage_plan", {})
 var psg3_b104: Dictionary = containers2_b104.get("spawn_groups", {})
 expect(not ptick3_b104.is_empty() and bool(plan3_b104.get("spawn_peacocks", false)) and (plan3_b104.get("want", []) as Array).has("P") and psg3_b104.has("P") and psg3_b104.has("K") and psg3_b104.has("C"), "fauna live tick derives peacocks_ok from the production hill so the strict recompute wants and fills P beside K and C")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b104, "prod_wolves": [], "peacock_hill": "yes"}
 var pbad1_b104: Dictionary = game._fauna_live_tick_v97(0.01, {})
 game._fauna_live_containers_v97 = {"parent": parent_b104, "prod_wolves": [], "peacock_has_hill": "yes"}
 var pbad2_b104: Dictionary = game._fauna_live_tick_v97(0.01, {})
 game._fauna_live_containers_v97 = {"parent": parent_b104, "prod_wolves": [], "peacock_solid14_at": "yes"}
 var pbad3_b104: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(pbad1_b104.is_empty() and pbad2_b104.is_empty() and pbad3_b104.is_empty(), "fauna live tick malformed peacock hill has-hill or solid14 containers give empty")
 game.player.position = saved_player_pos_b104
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b104.free()
 expect(game.get_child_count() == children_before_b104 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna peacocks-P spawn groups leave every switch off and add no nodes under the game")
 # Batch 105 (FAUNA production think dry/village pair): the
 # live tick now supplies the production dry_at adapter and
 # a fresh production village-distance vil_at when the
 # containers do not supply valid ones, so a caller ok_at
 # alone completes the batch-93 think trio. A single ok_at is never
 # invented; batch 106 retains the per-group closures on
 # the group records and completes per-group instead when
 # no single ok_at is supplied (expects updated there).
 var children_before_b105: int = game.get_child_count()
 var parent_b105 := Node3D.new()
 var org_b105: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_player_pos_b105: Vector3 = game.player.position
 var saved_player_vel_b105: Vector3 = game.player.velocity
 var empty_plan_b105: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var villages_b105: Array = [{"x": 10000.0, "z": 10000.0, "seed": 777, "city": false}]
 game.player.position = Vector3.ZERO
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate()}
 var containers_b105: Dictionary = game._fauna_live_containers_v97
 var tick1_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick2_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state_b105: Dictionary = game._fauna_live_state_v97
 var dry_state_b105: Variant = state_b105.get("dry_at", null)
 var vil_state_b105: Variant = state_b105.get("vil_at", null)
 var dry_call_b105: Variant = null
 var vil_dist_b105 := -9.0
 if dry_state_b105 is Callable and (dry_state_b105 as Callable).is_valid():
  dry_call_b105 = (dry_state_b105 as Callable).call(org_b105.x, org_b105.y)
 if vil_state_b105 is Callable and (vil_state_b105 as Callable).is_valid():
  vil_dist_b105 = float((vil_state_b105 as Callable).call(10003.0, 10004.0))
 expect(not tick1_b105.is_empty() and not tick2_b105.is_empty() and dry_state_b105 is Callable and (dry_state_b105 as Callable).is_valid() and dry_state_b105 == Callable(game, "_fauna_dry_at_v98") and typeof(dry_call_b105) == TYPE_BOOL and dry_call_b105 == game._fauna_dry_at_v98(org_b105.x, org_b105.y) and vil_state_b105 is Callable and (vil_state_b105 as Callable).is_valid() and is_equal_approx(vil_dist_b105, 5.0) and is_equal_approx(game._fauna_village_dist_v98(10003.0, 10004.0, villages_b105), 5.0), "fauna live tick supplies the production dry adapter and a production village lambda computing the retained-list distance when containers supply neither")
 var ok_state_b105: Variant = state_b105.get("ok_at", null)
 expect(bool(state_b105.get("execute_think", false)) and bool(state_b105.get("use_group_ok", false)) and not (ok_state_b105 is Callable and (ok_state_b105 as Callable).is_valid()), "fauna live tick never invents a single ok_at so with only the production dry and village pair it completes per-group")
 expect(game._fauna_dry_at_v98(INF, 0.0) == false and (dry_state_b105 as Callable).call(INF, 0.0) == false, "fauna live tick production dry callable rejects non-finite points fail-closed")
 containers_b105["villages"] = [{"x": 10003.0, "z": 10004.0, "seed": 778, "city": false}]
 var tick3_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state3_b105: Dictionary = game._fauna_live_state_v97
 var vil3_b105: Variant = state3_b105.get("vil_at", null)
 var vil3_dist_b105 := -9.0
 if vil3_b105 is Callable and (vil3_b105 as Callable).is_valid():
  vil3_dist_b105 = float((vil3_b105 as Callable).call(10003.0, 10004.0))
 expect(not tick3_b105.is_empty() and is_equal_approx(vil3_dist_b105, 0.0), "fauna live tick rebuilds the production village lambda fresh from the current villages each tick")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "ok_at": ok_t_b73, "dry_at": dry_t_b98}
 var tick4_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick5_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state5_b105: Dictionary = game._fauna_live_state_v97
 expect(not tick4_b105.is_empty() and not tick5_b105.is_empty() and bool(state5_b105.get("execute_think", false)) and state5_b105.get("dry_at", null) == dry_t_b98 and state5_b105.get("ok_at", null) == ok_t_b73 and state5_b105.get("vil_at", null) is Callable and (state5_b105.get("vil_at", null) as Callable).is_valid() and (state5_b105.get("vil_at", null) as Callable) != dry_t_b98, "fauna live tick caller ok alone completes the trio with caller dry winning and production village supplied")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "ok_at": ok_t_b73, "dry_at": "yes", "vil_at": vil_far_b98}
 var tick6_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick7_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state7b_b105: Dictionary = game._fauna_live_state_v97
 expect(not tick6_b105.is_empty() and not tick7_b105.is_empty() and bool(state7b_b105.get("execute_think", false)) and state7b_b105.get("dry_at", null) == Callable(game, "_fauna_dry_at_v98") and state7b_b105.get("vil_at", null) == vil_far_b98, "fauna live tick malformed caller dry is replaced by the production adapter while caller village wins")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "ok_at": ok_t_b73, "dry_at": dry_t_b98, "vil_at": "yes"}
 var tick8_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick9_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state9_b105: Dictionary = game._fauna_live_state_v97
 var vil9_b105: Variant = state9_b105.get("vil_at", null)
 var vil9_dist_b105 := -9.0
 if vil9_b105 is Callable and (vil9_b105 as Callable).is_valid():
  vil9_dist_b105 = float((vil9_b105 as Callable).call(10003.0, 10004.0))
 expect(not tick8_b105.is_empty() and not tick9_b105.is_empty() and bool(state9_b105.get("execute_think", false)) and state9_b105.get("dry_at", null) == dry_t_b98 and is_equal_approx(vil9_dist_b105, 5.0), "fauna live tick malformed caller village is replaced by the production lambda while caller dry wins")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "ok_at": "yes", "dry_at": dry_t_b98, "vil_at": vil_far_b98}
 var tick10_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick11_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state11_b105: Dictionary = game._fauna_live_state_v97
 var ok11_b105: Variant = state11_b105.get("ok_at", null)
 expect(not tick10_b105.is_empty() and not tick11_b105.is_empty() and bool(state11_b105.get("execute_think", false)) and bool(state11_b105.get("use_group_ok", false)) and not (ok11_b105 is Callable and (ok11_b105 as Callable).is_valid()) and state11_b105.get("vil_at", null) == vil_far_b98, "fauna live tick malformed caller ok is never replaced so no single ok_at exists and the tick completes per-group")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "ok_at": ok_t_b73, "dry_at": dry_t_b98, "vil_at": vil_far_b98}
 var tick12_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick13_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state13_b105: Dictionary = game._fauna_live_state_v97
 expect(not tick12_b105.is_empty() and not tick13_b105.is_empty() and bool(state13_b105.get("execute_think", false)) and state13_b105.get("ok_at", null) == ok_t_b73 and state13_b105.get("dry_at", null) == dry_t_b98 and state13_b105.get("vil_at", null) == vil_far_b98, "fauna live tick caller trio still wins every callable identity exactly as before")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "manage_plan": empty_plan_b105.duplicate(), "ok_at": ok_t_b73, "world_lists_path": "res://data/no_such_b105.json"}
 var tick14_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick15_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state15_b105: Dictionary = game._fauna_live_state_v97
 var vil15_b105: Variant = state15_b105.get("vil_at", null)
 expect(not tick14_b105.is_empty() and not tick15_b105.is_empty() and bool(state15_b105.get("execute_think", true)) == false and not (vil15_b105 is Callable and (vil15_b105 as Callable).is_valid()) and state15_b105.get("dry_at", null) == Callable(game, "_fauna_dry_at_v98"), "fauna live tick without loaded lists supplies no production village so execute_think stays false despite caller ok")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": [{"x": 1.0}], "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "ok_at": ok_t_b73, "dry_at": dry_t_b98}
 var tick16_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick17_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var state17_b105: Dictionary = game._fauna_live_state_v97
 var vil17_b105: Variant = state17_b105.get("vil_at", null)
 var vil17_dist_b105 := -9.0
 if vil17_b105 is Callable and (vil17_b105 as Callable).is_valid():
  vil17_dist_b105 = float((vil17_b105 as Callable).call(0.0, 0.0))
 expect(not tick16_b105.is_empty() and not tick17_b105.is_empty() and bool(state17_b105.get("execute_think", false)) and is_equal_approx(vil17_dist_b105, -1.0), "fauna live tick production village lambda fails closed with the minus-one sentinel on a malformed village row")
 var desc_e_b105: Dictionary = game._fauna_member_v71("chicken", org_b105.x + 10.0, org_b105.y + 20.0, org_b105.x + 10.0, org_b105.y + 20.0, height_b83)
 desc_e_b105["t"] = 1.0
 desc_e_b105["face"] = 0.0
 var group_e_b105: Dictionary = {"kind": "poultry", "key": "tick105", "x": org_b105.x + 10.0, "z": org_b105.y + 20.0, "rad": 5.5, "flee": false, "members": [desc_e_b105]}
 var live_e_b105: Array = []
 var spawn_e_b105: Dictionary = game._fauna_spawn_group_v85(group_e_b105, live_e_b105, parent_b105)
 var live0_e_b105: Dictionary = live_e_b105[0] if live_e_b105.size() == 1 else {}
 live0_e_b105["d"] = 2.0
 live0_e_b105["vis"] = true
 var visual_e_b105: Node3D = live0_e_b105.get("visual", null) as Node3D
 var anim_e_b105: AnimationPlayer = live0_e_b105.get("anim", null) as AnimationPlayer
 var clips_e_b105: Array = live0_e_b105.get("clips", []) as Array
 var expected_e_b105: String = "Walk" if clips_e_b105.has("Walk") else ("Idle" if clips_e_b105.has("Idle") else (String(clips_e_b105[0]) if not clips_e_b105.is_empty() else ""))
 game.player.position = Vector3(8.0, 0.0, 20.0)
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b105, "prod_wolves": [], "live_list": live_e_b105, "groups": [group_e_b105], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "ok_at": ok_t_b73}
 var tick18_b105: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick19_b105: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var state19_b105: Dictionary = game._fauna_live_state_v97
 var results19_b105: Array = tick19_b105.get("results", []) as Array
 var result19_b105: Dictionary = results19_b105[0] if results19_b105.size() == 1 else {}
 var after19_b105: Dictionary = live_e_b105[0] if live_e_b105.size() == 1 else {}
 var members19_b105: Array = group_e_b105.get("members", []) as Array
 var gmember19_b105: Dictionary = members19_b105[0] if members19_b105.size() == 1 else {}
 expect(not spawn_e_b105.is_empty() and not tick18_b105.is_empty() and not tick19_b105.is_empty() and bool(state19_b105.get("execute_think", false)) and int(tick19_b105.get("think_count", -1)) == 1 and String(result19_b105.get("route", "?")) == "think" and result19_b105.get("think_executed", false) == true and String(result19_b105.get("think_clip", "?")) == "Walk" and result19_b105.get("via_step", false) == true, "fauna live tick with caller ok and production dry and village executes batch-73 think shy walk inside the live loop")
 expect(String(after19_b105.get("state", "?")) == "shy" and is_equal_approx(float(after19_b105.get("tx", -9.0)), org_b105.x + 15.0) and is_equal_approx(float(after19_b105.get("t", -9.0)), -0.4), "fauna live tick production-completed think writes the shy state target and timer back to the live member")
 expect(String(gmember19_b105.get("state", "?")) == "shy" and is_equal_approx(float(gmember19_b105.get("tx", -9.0)), org_b105.x + 15.0), "fauna live tick production-completed think syncs the shy decision into the group member")
 expect(visual_e_b105 != null and anim_e_b105 != null and String(result19_b105.get("played_clip", "?")) == expected_e_b105 and String(result19_b105.get("think_clip", "?")) == "Walk" and bool(result19_b105.get("mixer_advanced", false)), "fauna live tick production-completed think starts the walk clip through played_clip and the same two-second tick mixer advance finishes it")
 game.player.position = saved_player_pos_b105
 game.player.velocity = saved_player_vel_b105
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b105.free()
 expect(game.get_child_count() == children_before_b105 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna production think dry and village pair leaves every switch off and adds no nodes under the game")
 # Batch 106 (FAUNA per-group ok retention): the batch-70/71
 # farm/city/wild/peacock group records now retain their
 # source ok closure under ok_at, the batch-91 loop supplies
 # each candidate member its own group callable under
 # use_group_ok, and the live tick completes per-group when
 # no valid single ok_at is supplied but the production
 # dry/village pair is complete. Crows perch groups carry
 # no ok_at (perch routing never thinks) and wolf groups
 # stay HUNT36-deferred. Temporary parents only; switches off.
 var children_before_b106: int = game.get_child_count()
 var parent_b106 := Node3D.new()
 var org_b106: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_player_pos_b106: Vector3 = game.player.position
 var saved_player_vel_b106: Vector3 = game.player.velocity
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 var farm_group0_b106: Dictionary = farm_groups_b70[0] if farm_groups_b70.size() == 2 else {}
 var farm_ok_b106: Variant = farm_group0_b106.get("ok_at", null)
 expect(farm_ok_b106 is Callable and (farm_ok_b106 as Callable).is_valid() and (farm_ok_b106 as Callable).call(float(farm_group0_b106["x"]), float(farm_group0_b106["z"])) == true and (farm_ok_b106 as Callable).call(float(village_b70["x"]), float(village_b70["z"])) == false and (farm_ok_b106 as Callable).call(float(farm_group0_b106["x"]) + float(farm_group0_b106["rad"]) + 10.0, float(farm_group0_b106["z"])) == false, "fauna farmFor group retains its ok closure true at its centre and false at the village and outside its radius")
 var farm_member0_b106: Dictionary = farm_member_groups_b71[0] if farm_member_groups_b71.size() == 2 else {}
 var farm_member_ok_b106: Variant = farm_member0_b106.get("ok_at", null)
 expect(farm_member_ok_b106 is Callable and (farm_member_ok_b106 as Callable).is_valid() and (farm_member_ok_b106 as Callable).call(float(farm_member0_b106["x"]), float(farm_member0_b106["z"])) == true and (farm_member_ok_b106 as Callable).call(float(village_b70["x"]), float(village_b70["z"])) == false, "fauna farm group members compose propagates the retained farm ok closure with the same centre and village answers")
 var city_group0_b106: Dictionary = city_groups_b70[0] if city_groups_b70.size() == 3 else {}
 var city_ok_b106: Variant = city_group0_b106.get("ok_at", null)
 expect(city_ok_b106 is Callable and (city_ok_b106 as Callable).is_valid() and (city_ok_b106 as Callable).call(float(city_group0_b106["x"]), float(city_group0_b106["z"])) == true and (city_ok_b106 as Callable).call(0.0, 0.0) == false, "fauna cityFarm group retains its ok closure true at its centre and false at the city centre")
 var city_member0_b106: Dictionary = city_members_b71.get("groups", [])[0] if (city_members_b71.get("groups", []) as Array).size() == 3 else {}
 var city_member_ok_b106: Variant = city_member0_b106.get("ok_at", null)
 expect(city_member_ok_b106 is Callable and (city_member_ok_b106 as Callable).is_valid() and (city_member_ok_b106 as Callable).call(float(city_member0_b106["x"]), float(city_member0_b106["z"])) == true and (city_member_ok_b106 as Callable).call(0.0, 0.0) == false, "fauna city group members compose propagates the retained city ok closure with the same centre and city answers")
 var wild_ok_b106: Variant = deer_fill_b71.get("ok_at", null)
 expect(wild_ok_b106 is Callable and (wild_ok_b106 as Callable).is_valid() and (wild_ok_b106 as Callable).call(float(deer_pos_b70["x"]), float(deer_pos_b70["z"])) == true and (wild_ok_b106 as Callable).call(wild_far_b71.x, wild_far_b71.y) == false, "fauna wild fill retains the wildOk closure true at the deer centre and false at the city centre")
 var wild_spawn0_b106: Dictionary = wild_groups_b98[0] if wild_groups_b98.size() == 1 else {}
 var wild_spawn_ok_b106: Variant = wild_spawn0_b106.get("ok_at", null)
 expect(wild_spawn_ok_b106 is Callable and (wild_spawn_ok_b106 as Callable).is_valid() and (wild_spawn_ok_b106 as Callable).call(1000.0, 1000.0) == true and (wild_spawn_ok_b106 as Callable).call(0.0, 0.0) == false, "fauna spawn groups wild wrap propagates the retained wildOk closure through the batch-71 compose")
 var pea_direct0_b106: Dictionary = dgroups_b104[0] if dgroups_b104.size() == 2 else {}
 var pea_direct_ok_b106: Variant = pea_direct0_b106.get("ok_at", null)
 expect(pea_direct_ok_b106 is Callable and (pea_direct_ok_b106 as Callable).is_valid() and (pea_direct_ok_b106 as Callable).call(c215_t0_b104.x, c215_t0_b104.y) == true and (pea_direct_ok_b106 as Callable).call(hill_b104.x, hill_b104.y) == false, "fauna peacocks plan group retains its ok closure true at the pea215 centre and false at the hill centre")
 var pea_spawn0_b106: Dictionary = p_groups_b104[0] if p_groups_b104.size() == 2 else {}
 var pea_spawn_ok_b106: Variant = pea_spawn0_b106.get("ok_at", null)
 expect(pea_spawn_ok_b106 is Callable and (pea_spawn_ok_b106 as Callable).is_valid() and (pea_spawn_ok_b106 as Callable).call(c215_t0_b104.x, c215_t0_b104.y) == true and (pea_spawn_ok_b106 as Callable).call(hill_b104.x, hill_b104.y) == false, "fauna spawn groups peacocks key propagates the retained peacock ok closure through the batch-71 compose")
 var farm_spawn0_b106: Dictionary = farm_groups_b98[0] if farm_groups_b98.size() > 0 else {}
 var farm_spawn_ok_b106: Variant = farm_spawn0_b106.get("ok_at", null)
 expect(farm_spawn_ok_b106 is Callable and (farm_spawn_ok_b106 as Callable).is_valid() and (farm_spawn_ok_b106 as Callable).call(float(farm_spawn0_b106["x"]), float(farm_spawn0_b106["z"])) == true and (farm_spawn_ok_b106 as Callable).call(0.0, 0.0) == false, "fauna spawn groups farm key propagates the retained farm ok closure true at its centre and false at its village")
 var city_spawn0_b106: Dictionary = city_groups_b98[0] if city_groups_b98.size() > 0 else {}
 var city_spawn_ok_b106: Variant = city_spawn0_b106.get("ok_at", null)
 expect(city_spawn_ok_b106 is Callable and (city_spawn_ok_b106 as Callable).is_valid() and (city_spawn_ok_b106 as Callable).call(float(city_spawn0_b106["x"]), float(city_spawn0_b106["z"])) == true and (city_spawn_ok_b106 as Callable).call(0.0, 0.0) == false, "fauna spawn groups city key propagates the retained city ok closure true at its centre and false at the city centre")
 var bad_member0_b106: Variant = (farm_group0_b106.get("members", []) as Array)[0] if (farm_group0_b106.get("members", []) as Array).size() > 0 else {}
 var bad_group_b106: Dictionary = {"kind": "cattle", "key": "bad106", "x": float(farm_group0_b106.get("x", 0.0)), "z": float(farm_group0_b106.get("z", 0.0)), "rad": float(farm_group0_b106.get("rad", 5.0)), "k2": true, "ok_at": "yes", "members": [bad_member0_b106]}
 expect(game._farm_group_members_v71({"groups": [bad_group_b106]}, height_b71).is_empty(), "fauna farm group members compose rejects a present but invalid retained ok_at fail-closed")
 var centre_ok_b106 := func(x: float, z: float) -> bool: return Vector2(x, z).distance_to(Vector2(10.0, 20.0)) < 8.5
 var desc_s_b106: Dictionary = ground_member_b83.duplicate()
 desc_s_b106["t"] = 1.0
 desc_s_b106["face"] = PI / 2.0
 var group_s_b106: Dictionary = {"kind": "poultry", "key": "tick106a", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_s_b106], "ok_at": centre_ok_b106}
 var live_s_b106: Array = []
 var spawn_s_b106: Dictionary = game._fauna_spawn_group_v85(group_s_b106, live_s_b106, parent_b106)
 var live0_s_b106: Dictionary = live_s_b106[0] if live_s_b106.size() == 1 else {}
 live0_s_b106["d"] = 2.0
 live0_s_b106["vis"] = true
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var out_s_b106: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, live_s_b106, [group_s_b106], parent_b106, [{}], [7.0], [true], [], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, Callable(), dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true, false, false, false, null, true)
 var draws_s_b106: int = int(rand_state_b73["i"])
 var results_s_b106: Array = out_s_b106.get("results", [])
 var result_s_b106: Dictionary = results_s_b106[0] if results_s_b106.size() == 1 else {}
 var after_s_b106: Dictionary = live_s_b106[0] if live_s_b106.size() == 1 else {}
 expect(not spawn_s_b106.is_empty() and out_s_b106.get("applied", false) == true and bool(out_s_b106.get("use_group_ok", false)) and int(out_s_b106.get("think_count", -1)) == 1 and String(result_s_b106.get("route", "?")) == "think" and result_s_b106.get("think_executed", false) == true and result_s_b106.get("via_step", false) == true and result_s_b106.get("think_moved", false) == true and draws_s_b106 == 0 and String(after_s_b106.get("state", "?")) == "shy" and is_equal_approx(float(after_s_b106.get("tx", -9.0)), 15.0) and is_equal_approx(float(after_s_b106.get("t", -9.0)), 1.1), "fauna tick composed per-group ok supplies the retained group callable with no single ok_at and thinks the shy walk")
 var desc_a2_b106: Dictionary = ground_member_b83.duplicate()
 desc_a2_b106["t"] = 1.0
 desc_a2_b106["face"] = PI / 2.0
 var group_a2_b106: Dictionary = {"kind": "poultry", "key": "tick106true", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_a2_b106], "ok_at": centre_ok_b106}
 var desc_b2_b106: Dictionary = ground_member_b83.duplicate()
 desc_b2_b106["t"] = 1.0
 desc_b2_b106["face"] = PI / 2.0
 var group_b2_b106: Dictionary = {"kind": "poultry", "key": "tick106false", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_b2_b106], "ok_at": ok_f_b73}
 var live_tw_b106: Array = []
 var spawn_a2_b106: Dictionary = game._fauna_spawn_group_v85(group_a2_b106, live_tw_b106, parent_b106)
 var spawn_b2_b106: Dictionary = game._fauna_spawn_group_v85(group_b2_b106, live_tw_b106, parent_b106)
 var live_a2_b106: Dictionary = live_tw_b106[0] if live_tw_b106.size() == 2 else {}
 live_a2_b106["d"] = 2.0
 live_a2_b106["vis"] = true
 var live_b2_b106: Dictionary = live_tw_b106[1] if live_tw_b106.size() == 2 else {}
 live_b2_b106["d"] = 2.0
 live_b2_b106["vis"] = true
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var out_tw_b106: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, live_tw_b106, [group_a2_b106, group_b2_b106], parent_b106, [{}, {}], [7.0, 7.0], [true, true], [], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, Callable(), dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true, false, false, false, null, true)
 var draws_tw_b106: int = int(rand_state_b73["i"])
 var results_tw_b106: Array = out_tw_b106.get("results", [])
 var result_a2_b106: Dictionary = results_tw_b106[0] if results_tw_b106.size() == 2 else {}
 var result_b2_b106: Dictionary = results_tw_b106[1] if results_tw_b106.size() == 2 else {}
 var after_a2_b106: Dictionary = live_tw_b106[0] if live_tw_b106.size() == 2 else {}
 var after_b2_b106: Dictionary = live_tw_b106[1] if live_tw_b106.size() == 2 else {}
 var members_b2_b106: Array = group_b2_b106.get("members", []) as Array
 var gmember_b2_b106: Dictionary = members_b2_b106[0] if members_b2_b106.size() == 1 else {}
 expect(not spawn_a2_b106.is_empty() and not spawn_b2_b106.is_empty() and out_tw_b106.get("applied", false) == true and int(out_tw_b106.get("think_count", -1)) == 2 and draws_tw_b106 == 1 and result_a2_b106.get("think_moved", false) == true and String(after_a2_b106.get("state", "?")) == "shy" and is_equal_approx(float(after_a2_b106.get("t", -9.0)), 1.1) and result_b2_b106.get("think_moved", true) == false and String(after_b2_b106.get("state", "?")) == "idle" and is_equal_approx(float(after_b2_b106.get("t", -9.0)), 2.0) and String(gmember_b2_b106.get("state", "?")) == "idle", "fauna tick composed per-group ok differentiates members by their own group callable true shy moves and false blocks to idle")
 var desc_m_b106: Dictionary = ground_member_b83.duplicate()
 desc_m_b106["t"] = 1.0
 desc_m_b106["face"] = PI / 2.0
 var group_m_b106: Dictionary = {"kind": "poultry", "key": "tick106missing", "x": 10.0, "z": 20.0, "rad": 5.5, "flee": false, "members": [desc_m_b106]}
 var live_m_b106: Array = []
 var spawn_m_b106: Dictionary = game._fauna_spawn_group_v85(group_m_b106, live_m_b106, parent_b106)
 var live0_m_b106: Dictionary = live_m_b106[0] if live_m_b106.size() == 1 else {}
 live0_m_b106["d"] = 2.0
 live0_m_b106["vis"] = true
 rand_state_b73["vals"] = [0.5]
 rand_state_b73["i"] = 0
 var out_m_b106: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 2.0, 2.0, 0.5, false, {}, {}, {}, live_m_b106, [group_m_b106], parent_b106, [{}], [7.0], [true], [], Vector2(8.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(0.0, 0.0), true, 0, 0.0, Callable(), dry_t_b70, Vector2(0.0, 1000.0), 150.0, vil_far_b73, true, false, false, false, null, true)
 var draws_m_b106: int = int(rand_state_b73["i"])
 var after_m_b106: Dictionary = live_m_b106[0] if live_m_b106.size() == 1 else {}
 expect(not spawn_m_b106.is_empty() and not out_m_b106.is_empty() and out_m_b106.get("loop_failed", false) == true and out_m_b106.get("applied", true) == false and bool(out_m_b106.get("use_group_ok", false)) and draws_m_b106 == 0 and is_equal_approx(float(after_m_b106.get("t", -9.0)), 1.0) and String(after_m_b106.get("state", "?")) == "idle", "fauna tick composed per-group ok missing on a candidate group fails the loop before any write")
 var live_centre_ok_b106 := func(x: float, z: float) -> bool: return Vector2(x, z).distance_to(Vector2(org_b106.x + 10.0, org_b106.y + 20.0)) < 8.5
 var desc_l_b106: Dictionary = game._fauna_member_v71("chicken", org_b106.x + 10.0, org_b106.y + 20.0, org_b106.x + 10.0, org_b106.y + 20.0, height_b83)
 desc_l_b106["t"] = 1.0
 desc_l_b106["face"] = 0.0
 var group_l_b106: Dictionary = {"kind": "poultry", "key": "tick106live", "x": org_b106.x + 10.0, "z": org_b106.y + 20.0, "rad": 5.5, "flee": false, "members": [desc_l_b106], "ok_at": live_centre_ok_b106}
 var live_l_b106: Array = []
 var spawn_l_b106: Dictionary = game._fauna_spawn_group_v85(group_l_b106, live_l_b106, parent_b106)
 var live0_l_b106: Dictionary = live_l_b106[0] if live_l_b106.size() == 1 else {}
 live0_l_b106["d"] = 2.0
 live0_l_b106["vis"] = true
 game.player.position = Vector3(8.0, 0.0, 20.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b106, "prod_wolves": [], "live_list": live_l_b106, "groups": [group_l_b106], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 var tick18_b106: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick19_b106: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var state19_b106: Dictionary = game._fauna_live_state_v97
 var ok19_b106: Variant = state19_b106.get("ok_at", null)
 var results19_b106: Array = tick19_b106.get("results", []) as Array
 var result19_b106: Dictionary = results19_b106[0] if results19_b106.size() == 1 else {}
 var after19_b106: Dictionary = live_l_b106[0] if live_l_b106.size() == 1 else {}
 var members19_b106: Array = group_l_b106.get("members", []) as Array
 var gmember19_b106: Dictionary = members19_b106[0] if members19_b106.size() == 1 else {}
 expect(not spawn_l_b106.is_empty() and not tick18_b106.is_empty() and not tick19_b106.is_empty() and bool(state19_b106.get("execute_think", false)) and bool(state19_b106.get("use_group_ok", false)) and not (ok19_b106 is Callable and (ok19_b106 as Callable).is_valid()) and int(tick19_b106.get("think_count", -1)) == 1 and String(result19_b106.get("route", "?")) == "think" and result19_b106.get("think_executed", false) == true and String(after19_b106.get("state", "?")) == "shy" and is_equal_approx(float(after19_b106.get("tx", -9.0)), org_b106.x + 15.0) and is_equal_approx(float(after19_b106.get("t", -9.0)), -0.4) and String(gmember19_b106.get("state", "?")) == "shy" and is_equal_approx(float(gmember19_b106.get("tx", -9.0)), org_b106.x + 15.0), "fauna live tick with no single ok_at completes per-group from the production dry and village pair and thinks the shy walk through the retained group callable")
 game.player.position = saved_player_pos_b106
 game.player.velocity = saved_player_vel_b106
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b106.free()
 expect(game.get_child_count() == children_before_b106 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna per-group ok retention leaves every switch off and adds no nodes under the game")
 # Batch 107 (FAUNA end-to-end live spawn + per-group think):
 # one persistent-containers live scenario on the batch-98
 # production adapters: a preset manage plan spawns the village
 # farm and city groups through the live tick (production
 # road/solid/dry adapters captured inside the retained group
 # ok closures), batch-83 instantiation now stamps the source
 # inst() initial t=0.5 on spawned members so they pass the
 # batch-73 think validation, and (batch 108) the spawn tick
 # itself executes batch-73 think through each candidate's own
 # retained group ok_at after the post-manage lane rebuild; the
 # following aligned tick (manage not due, vis due) re-executes
 # it. Temporary parents
 # only; switches off.
 var children_before_b107: int = game.get_child_count()
 var parent_b107 := Node3D.new()
 var org_b107: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_player_pos_b107: Vector3 = game.player.position
 var saved_player_vel_b107: Vector3 = game.player.velocity
 game.player.position = Vector3(8.0, 0.0, 20.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b107, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": [{"x": 0.0, "z": 0.0, "seed": 777, "city": false}], "roads": far_road_b98, "world_lists_loaded_v98": true, "city_live": true, "manage_plan": {"want": ["V777", "C"], "spawn_farms": ["V777"], "spawn_city": true, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers_b107: Dictionary = game._fauna_live_containers_v97
 var tick1_b107: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg_b107: Dictionary = containers_b107.get("spawn_groups", {})
 var cgroups_b107: Array = sg_b107.get("C", [])
 var cmem_b107 := 0
 var ckeys_b107: Array = []
 for cg_v in cgroups_b107:
  var cg_b107: Dictionary = cg_v
  cmem_b107 += (cg_b107.get("members", []) as Array).size()
  ckeys_b107.append(String(cg_b107.get("key", "")))
 var ckey0_b107: String = String(ckeys_b107[0]) if ckeys_b107.size() > 0 else ""
 var ckey1_b107: String = String(ckeys_b107[1]) if ckeys_b107.size() > 1 else ""
 var ckey2_b107: String = String(ckeys_b107[2]) if ckeys_b107.size() > 2 else ""
 expect(not tick1_b107.is_empty() and String(tick1_b107.get("phase", "?")) == "start_now" and sg_b107.size() == 2 and sg_b107.has("V777") and sg_b107.has("C"), "fauna live tick production fill computes the V777 and C spawn groups on the start tick")
 expect(cgroups_b107.size() == 3 and cmem_b107 == 13 and ckey0_b107 == "citycattle" and ckey1_b107 == "citysheep" and ckey2_b107 == "citypoultry", "fauna live tick production city fill yields the three city groups with thirteen members")
 var fgroups_b107: Array = sg_b107.get("V777", [])
 var fmem_b107 := 0
 for fg_v in fgroups_b107:
  fmem_b107 += ((fg_v as Dictionary).get("members", []) as Array).size()
 expect(fgroups_b107.size() == 2 and fmem_b107 == 9, "fauna live tick production farm fill yields the two V777 groups with nine members")
 var farm0_b107: Dictionary = fgroups_b107[0] if fgroups_b107.size() > 0 else {}
 var farm_ok_b107: Variant = farm0_b107.get("ok_at", null)
 expect(farm_ok_b107 is Callable and (farm_ok_b107 as Callable).is_valid() and (farm_ok_b107 as Callable).call(float(farm0_b107["x"]), float(farm0_b107["z"])) == true and (farm_ok_b107 as Callable).call(org_b107.x, org_b107.y) == false, "fauna live tick production farm group retains its ok closure true at its centre and false at its village")
 var city0_b107: Dictionary = cgroups_b107[0] if cgroups_b107.size() > 0 else {}
 var city_ok_b107: Variant = city0_b107.get("ok_at", null)
 expect(city_ok_b107 is Callable and (city_ok_b107 as Callable).is_valid() and (city_ok_b107 as Callable).call(float(city0_b107["x"]), float(city0_b107["z"])) == true and (city_ok_b107 as Callable).call(org_b107.x, org_b107.y) == false, "fauna live tick production city group retains its ok closure true at its centre and false at the city centre")
 var tick2_b107: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var live_b107: Array = containers_b107.get("live_list", [])
 var live_map_b107: Dictionary = containers_b107.get("live_map", {})
 var live_groups_b107: Array = containers_b107.get("groups", [])
 expect(not tick2_b107.is_empty() and String(tick2_b107.get("phase", "?")) == "run" and bool(tick2_b107.get("manage_ran", false)) and int(tick2_b107.get("spawned_members", -1)) == 22 and live_b107.size() == 22 and live_map_b107.size() == 2 and live_map_b107.has("V777") and live_map_b107.has("C") and live_groups_b107.size() == 5, "fauna live tick manage spawns the production farm and city members into the live list map and groups")
 expect(tick2_b107.get("applied", false) == true and tick2_b107.get("loop_failed", true) == false and int(tick2_b107.get("think_count", -1)) > 0 and (tick2_b107.get("results", []) as Array).size() == 22, "fauna live tick spawn tick applies the loop with think on the same tick after the batch-108 post-manage lane rebuild")
 var t_ok_b107 := 0
 for tm_v in live_b107:
  var tm_b107: Dictionary = tm_v
  if tm_b107.has("t") and game._fauna_member_ok_v73(tm_b107):
   t_ok_b107 += 1
 expect(t_ok_b107 == 22, "fauna instantiate stamps t on every production spawned member so the batch-73 think validation still passes after same-tick think consumed the timers")
 var live0_b107: Dictionary = live_b107[0] if live_b107.size() > 0 else {}
 var vis0_b107: Variant = live0_b107.get("visual", null)
 expect(vis0_b107 is Node3D and (vis0_b107 as Node3D).get_parent() == parent_b107 and live0_b107.get("instantiated", false) == true, "fauna live tick spawned member visual is instantiated under the caller parent")
 var target_idx_b107 := -1
 var target_x_b107 := 0.0
 var target_z_b107 := 0.0
 var best_b107 := 1e18
 var pw_b107 := Vector2(org_b107.x + 8.0, org_b107.y + 20.0)
 for li_b107 in range(live_b107.size()):
  var lm_b107: Dictionary = live_b107[li_b107]
  if not String(lm_b107.get("group_key", "")).begins_with("city"):
   continue
  var dd_b107: float = Vector2(float(lm_b107["x"]), float(lm_b107["z"])).distance_to(pw_b107)
  if dd_b107 < best_b107:
   best_b107 = dd_b107
   target_idx_b107 = li_b107
   target_x_b107 = float(lm_b107["x"])
   target_z_b107 = float(lm_b107["z"])
 game.player.position = Vector3(target_x_b107 - org_b107.x - 2.0, 0.0, target_z_b107 - org_b107.y)
 containers_b107["manage_plan"] = {"want": ["V777", "C"], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var tick3_b107: Dictionary = game._fauna_live_tick_v97(0.3, {})
 var state_b107: Dictionary = game._fauna_live_state_v97
 var ok_b107: Variant = state_b107.get("ok_at", null)
 var results_b107: Array = tick3_b107.get("results", []) as Array
 expect(not tick3_b107.is_empty() and String(tick3_b107.get("phase", "?")) == "run" and tick3_b107.get("applied", false) == true and tick3_b107.get("loop_failed", true) == false and int(tick3_b107.get("think_count", -1)) > 0 and results_b107.size() == live_b107.size(), "fauna live tick aligned tick after the spawn tick applies the loop with per-group think executed")
 expect(bool(state_b107.get("execute_think", false)) and bool(state_b107.get("use_group_ok", false)) and not (ok_b107 is Callable and (ok_b107 as Callable).is_valid()), "fauna live tick completes think per-group from the production dry and village pair with no single ok_at")
 var result_t_b107: Dictionary = results_b107[target_idx_b107] if target_idx_b107 >= 0 and target_idx_b107 < results_b107.size() else {}
 var after_t_b107: Dictionary = live_b107[target_idx_b107] if target_idx_b107 >= 0 and target_idx_b107 < live_b107.size() else {}
 expect(target_idx_b107 >= 0 and String(result_t_b107.get("route", "?")) == "think" and result_t_b107.get("think_executed", false) == true and result_t_b107.get("via_step", false) == true and result_t_b107.get("applied", false) == true, "fauna live tick production spawned city member thinks through its retained group ok_at on the aligned tick")
 expect(String(after_t_b107.get("state", "?")) == "shy" and is_equal_approx(float(after_t_b107.get("tx", -9.0)), target_x_b107 + 5.0) and is_equal_approx(float(after_t_b107.get("tz", -9.0)), target_z_b107), "fauna live tick production spawned city member shy decision writes the away target onto the live member")
 var gmember_t_b107: Dictionary = {}
 for gg_v in live_groups_b107:
  var gg_b107: Dictionary = gg_v
  for gm_v in (gg_b107.get("members", []) as Array):
   var gm_b107: Dictionary = gm_v
   if gm_b107.get("visual", null) == after_t_b107.get("visual", null) and after_t_b107.get("visual", null) != null:
    gmember_t_b107 = gm_b107
 expect(String(gmember_t_b107.get("state", "?")) == "shy" and is_equal_approx(float(gmember_t_b107.get("tx", -9.0)), target_x_b107 + 5.0), "fauna live tick production spawned city member shy decision syncs into its group member")
 expect(String(result_t_b107.get("played_clip", "?")) == "Walk" and String(result_t_b107.get("think_clip", "?")) == "Walk", "fauna live tick production spawned city member think starts the walk clip")
 game.player.position = saved_player_pos_b107
 game.player.velocity = saved_player_vel_b107
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b107.free()
 expect(game.get_child_count() == children_before_b107 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna end-to-end live spawn leaves every switch off and adds no nodes under the game")
 # Batch 108 (FAUNA post-manage lane alignment): a second
 # persistent-containers live scenario, farm-only V888, proving
 # the batch-107 named tail is closed - on the tick where
 # manage() spawns the groups, the composed tick rebuilds the
 # think/ground/frustum lanes from the post-manage live list
 # (supplied by _fauna_live_tick_v97 through the bound
 # _fauna_live_lanes_rebuild_v108 callable threaded in the
 # state) so the loop and per-group think run that same tick
 # instead of failing closed until the next aligned tick; a
 # later manage tick that removes the group likewise rebuilds
 # from the emptied list and applies with zero results.
 # Temporary parents only; switches off.
 var children_before_b108: int = game.get_child_count()
 var parent_b108 := Node3D.new()
 var org_b108: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_player_pos_b108: Vector3 = game.player.position
 var saved_player_vel_b108: Vector3 = game.player.velocity
 var pw_b108 := Vector2(org_b108.x + 8.0, org_b108.y + 20.0)
 var far_road_b108: Array = [[pw_b108.x + 50000.0, pw_b108.y + 50000.0, pw_b108.x + 60000.0, pw_b108.y + 50000.0]]
 game.player.position = Vector3(8.0, 0.0, 20.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b108, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": [{"x": org_b108.x, "z": org_b108.y, "seed": 888, "city": false}], "roads": far_road_b108, "world_lists_loaded_v98": true, "city_live": true, "manage_plan": {"want": ["V888"], "spawn_farms": ["V888"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers_b108: Dictionary = game._fauna_live_containers_v97
 var tick1_b108: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg_b108: Dictionary = containers_b108.get("spawn_groups", {})
 var fgroups_b108: Array = sg_b108.get("V888", [])
 var fmem_b108 := 0
 var flat_b108: Array = []
 for fg_b108_v in fgroups_b108:
  var fg_b108: Dictionary = fg_b108_v
  var fmems_b108: Array = fg_b108.get("members", [])
  fmem_b108 += fmems_b108.size()
  for fm_b108_v in fmems_b108:
   flat_b108.append(fm_b108_v)
 var fkey0_b108: String = String((fgroups_b108[0] as Dictionary).get("key", "")) if fgroups_b108.size() > 0 else ""
 expect(not tick1_b108.is_empty() and String(tick1_b108.get("phase", "?")) == "start_now" and fgroups_b108.size() == 2 and fmem_b108 == 9 and fkey0_b108 == "v888cattle", "fauna live tick production farm fill computes the V888 cattle and sheep groups on the start tick")
 var first_desc_b108: Dictionary = flat_b108[0] if flat_b108.size() > 0 else {}
 var tx0_b108: float = float(first_desc_b108.get("x", org_b108.x))
 var tz0_b108: float = float(first_desc_b108.get("z", org_b108.y))
 game.player.position = Vector3(tx0_b108 - org_b108.x - 2.0, 0.0, tz0_b108 - org_b108.y)
 var tick2_b108: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var live_b108: Array = containers_b108.get("live_list", [])
 var live_map_b108: Dictionary = containers_b108.get("live_map", {})
 var live_groups_b108: Array = containers_b108.get("groups", [])
 expect(not tick2_b108.is_empty() and String(tick2_b108.get("phase", "?")) == "run" and bool(tick2_b108.get("manage_ran", false)) and int(tick2_b108.get("spawned_members", -1)) == 9 and live_b108.size() == 9 and live_groups_b108.size() == 2 and live_map_b108.has("V888"), "fauna live tick manage spawns the V888 farm members on the spawn tick")
 expect(tick2_b108.get("applied", false) == true and tick2_b108.get("loop_ran", false) == true and tick2_b108.get("loop_failed", true) == false, "fauna live tick loop applies on the spawn tick itself after the post-manage lane rebuild")
 var results_b108: Array = tick2_b108.get("results", []) as Array
 expect(results_b108.size() == 9 and int(tick2_b108.get("think_count", -1)) == 9 and int(tick2_b108.get("applied_count", -1)) == 9, "fauna live tick spawn tick thinks every spawned member through the rebuilt lanes")
 var target_idx_b108 := -1
 var target_x_b108 := 0.0
 var target_z_b108 := 0.0
 var best_b108 := 1e18
 var pworld_b108 := Vector2(tx0_b108 - 2.0, tz0_b108)
 for li_b108 in range(live_b108.size()):
  var lm_b108: Dictionary = live_b108[li_b108]
  if String(lm_b108.get("group_key", "")) != "v888cattle":
   continue
  var dd_b108: float = Vector2(float(lm_b108["x"]), float(lm_b108["z"])).distance_to(pworld_b108)
  if dd_b108 < best_b108:
   best_b108 = dd_b108
   target_idx_b108 = li_b108
   target_x_b108 = float(lm_b108["x"])
   target_z_b108 = float(lm_b108["z"])
 var result_t_b108: Dictionary = results_b108[target_idx_b108] if target_idx_b108 >= 0 and target_idx_b108 < results_b108.size() else {}
 var after_t_b108: Dictionary = live_b108[target_idx_b108] if target_idx_b108 >= 0 and target_idx_b108 < live_b108.size() else {}
 expect(target_idx_b108 >= 0 and String(result_t_b108.get("route", "?")) == "think" and result_t_b108.get("think_executed", false) == true and result_t_b108.get("via_step", false) == true and result_t_b108.get("applied", false) == true, "fauna live tick spawned cattle member thinks on the spawn tick through its retained group ok_at")
 expect(String(after_t_b108.get("state", "?")) == "shy" and absf(float(after_t_b108.get("tx", -9.0)) - (tx0_b108 + 5.0)) < 0.01 and absf(float(after_t_b108.get("tz", -9.0)) - tz0_b108) < 0.01, "fauna live tick spawned cattle member shy decision on the spawn tick writes the away target")
 expect(String(result_t_b108.get("played_clip", "?")) == "Walk" and String(result_t_b108.get("think_clip", "?")) == "Walk", "fauna live tick spawned cattle member think on the spawn tick starts the walk clip")
 var gmember_t_b108: Dictionary = {}
 for gg_b108_v in live_groups_b108:
  var gg_b108: Dictionary = gg_b108_v
  for gm_b108_v in (gg_b108.get("members", []) as Array):
   var gm_b108: Dictionary = gm_b108_v
   if gm_b108.get("visual", null) == after_t_b108.get("visual", null) and after_t_b108.get("visual", null) != null:
    gmember_t_b108 = gm_b108
 expect(String(gmember_t_b108.get("state", "?")) == "shy" and absf(float(gmember_t_b108.get("tx", -9.0)) - (tx0_b108 + 5.0)) < 0.01, "fauna live tick spawned cattle member shy decision on the spawn tick syncs into its group member")
 var ok_all_b108 := 0
 for tm_b108_v in live_b108:
  var tm_b108: Dictionary = tm_b108_v
  if game._fauna_member_ok_v73(tm_b108):
   ok_all_b108 += 1
 expect(ok_all_b108 == 9, "fauna live tick every member spawned and thought on the spawn tick still passes the batch-73 think validation")
 var vis_t_b108: Variant = after_t_b108.get("visual", null)
 expect(vis_t_b108 is Node3D and (vis_t_b108 as Node3D).get_parent() == parent_b108 and after_t_b108.get("instantiated", false) == true, "fauna live tick spawned cattle member visual is instantiated under the caller parent on the spawn tick")
 var rebuild_b108: Variant = (game._fauna_live_state_v97 as Dictionary).get("lanes_rebuild_at", null)
 expect(rebuild_b108 is Callable and (rebuild_b108 as Callable).is_valid(), "fauna live tick supplies the post-manage lane rebuild callable in its threaded state")
 var rebuilt_b108: Variant = (rebuild_b108 as Callable).call(live_b108) if rebuild_b108 is Callable and (rebuild_b108 as Callable).is_valid() else {}
 expect(rebuilt_b108 is Dictionary and ((rebuilt_b108 as Dictionary).get("think_members", []) as Array).size() == 9 and ((rebuilt_b108 as Dictionary).get("ground_ys", []) as Array).size() == 9 and ((rebuilt_b108 as Dictionary).get("frustum_ons", []) as Array).size() == 9, "fauna lane rebuild over the post-manage live list returns aligned think ground and frustum lanes")
 containers_b108["spawn_groups"] = {}
 containers_b108["manage_plan"] = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": ["V888"]}
 var tickr_b108: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var live_r_b108: Array = containers_b108.get("live_list", [])
 var live_map_r_b108: Dictionary = containers_b108.get("live_map", {})
 var live_groups_r_b108: Array = containers_b108.get("groups", [])
 expect(not tickr_b108.is_empty() and String(tickr_b108.get("phase", "?")) == "run" and bool(tickr_b108.get("manage_ran", false)) and int(tickr_b108.get("removed_members", -1)) == 9, "fauna live tick manage removes the V888 farm groups on the removal tick")
 expect(live_r_b108.size() == 0 and live_groups_r_b108.size() == 0 and live_map_r_b108.is_empty(), "fauna live tick removal tick empties the live list groups and live map")
 expect(tickr_b108.get("applied", false) == true and tickr_b108.get("loop_failed", true) == false and (tickr_b108.get("results", []) as Array).is_empty() and int(tickr_b108.get("think_count", -1)) == 0, "fauna live tick removal tick loop applies over the rebuilt empty lanes with no results")
 game.player.position = saved_player_pos_b108
 game.player.velocity = saved_player_vel_b108
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b108.free()
 expect(game.get_child_count() == children_before_b108 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna post-manage lane alignment leaves every switch off and adds no nodes under the game")

 # Batch 109 (FAUNA flyer-spawn lane-rebuild override): the
 # first named gap in the batch-108 Not-proven tail - the
 # has_fly/has_flap override path was wired identically to
 # the pre-manage scan but never separately exercised by a
 # flyer-spawn tick (the batch-108 cattle/sheep clips carry
 # no Fly/Flap). A production crows-K live scenario with a
 # deterministic zero rand proves it end to end: the
 # pre-manage live list is empty (pre-manage flags false),
 # manage() spawns 7 crow/raven perch members on tick2, and
 # the batch-108 rebuild derives has_fly/has_flap from that
 # post-manage list, so every spawned member hop-starts on
 # the spawn tick itself (the hop-start gate needs a fly
 # flag) and the next tick's hop arc plays Fly for all 7.
 # Derivation contrasts over copies of a real spawned
 # member pin the Fly-only, Flap-only and wolf-record scans.
 # Temporary parent only; switches off.
 var children_before_b109: int = game.get_child_count()
 var parent_b109 := Node3D.new()
 var org_b109: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_player_pos_b109: Vector3 = game.player.position
 var saved_player_vel_b109: Vector3 = game.player.velocity
 var rand_zero_b109 := func() -> float:
  return 0.0
 game.player.position = Vector3(0.0, 0.0, 0.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b109, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "city_live": true, "rand_at": rand_zero_b109, "manage_plan": {"want": ["K"], "spawn_farms": [], "spawn_city": false, "spawn_crows": true, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers_b109: Dictionary = game._fauna_live_containers_v97
 var tick1_b109: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg1_b109: Dictionary = containers_b109.get("spawn_groups", {})
 expect(not tick1_b109.is_empty() and String(tick1_b109.get("phase", "?")) == "start_now" and (sg1_b109.get("K", []) as Array).size() == 7, "fauna live tick production crows fill computes the 7 K perch groups on the start tick")
 var tick2_b109: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var live2_b109: Array = containers_b109.get("live_list", [])
 var live_map_b109: Dictionary = containers_b109.get("live_map", {})
 var live_groups_b109: Array = containers_b109.get("groups", [])
 expect(not tick2_b109.is_empty() and String(tick2_b109.get("phase", "?")) == "run" and bool(tick2_b109.get("manage_ran", false)) and int(tick2_b109.get("spawned_members", -1)) == 7 and live2_b109.size() == 7 and live_groups_b109.size() == 7 and live_map_b109.has("K") and parent_b109.get_child_count() == 7, "fauna live tick manage spawns the 7 K crow members on the flyer spawn tick")
 var results2_b109: Array = tick2_b109.get("results", [])
 expect(tick2_b109.get("applied", false) == true and tick2_b109.get("loop_ran", false) == true and tick2_b109.get("loop_failed", true) == false and results2_b109.size() == 7 and int(tick2_b109.get("applied_count", -1)) == 7, "fauna live tick flyer spawn tick loop applies over the rebuilt lanes with 7 results")
 var perch2_b109 := 0
 for r2_b109_v in results2_b109:
  var r2_b109: Dictionary = r2_b109_v
  if String(r2_b109.get("route", "?")) == "perch":
   perch2_b109 += 1
 expect(perch2_b109 == 7, "fauna live tick every spawned crow member routes perch on the spawn tick")
 var hop2_b109 := 0
 var clips2_b109 := 0
 for m2_b109_v in live2_b109:
  var m2_b109: Dictionary = m2_b109_v
  if is_equal_approx(float(m2_b109.get("hop", -9.0)), 2.4):
   hop2_b109 += 1
  var mclips_b109: Array = m2_b109.get("clips", [])
  if mclips_b109.has("Fly") and mclips_b109.has("Flap"):
   clips2_b109 += 1
 expect(hop2_b109 == 7, "fauna live tick every spawned crow hop-starts on the spawn tick through the post-manage fly flags")
 expect(clips2_b109 == 7, "fauna live tick every spawned crow member clips carry both Fly and Flap")
 var rebuild_b109: Variant = (game._fauna_live_state_v97 as Dictionary).get("lanes_rebuild_at", null)
 expect(rebuild_b109 is Callable and (rebuild_b109 as Callable).is_valid(), "fauna live tick flyer scenario supplies the post-manage lane rebuild callable in its threaded state")
 var rebuilt_b109: Variant = (rebuild_b109 as Callable).call(live2_b109) if rebuild_b109 is Callable and (rebuild_b109 as Callable).is_valid() else {}
 expect(rebuilt_b109 is Dictionary and (rebuilt_b109 as Dictionary).get("has_fly", null) == true and (rebuilt_b109 as Dictionary).get("has_flap", null) == true and ((rebuilt_b109 as Dictionary).get("think_members", []) as Array).size() == 7 and ((rebuilt_b109 as Dictionary).get("ground_ys", []) as Array).size() == 7 and ((rebuilt_b109 as Dictionary).get("frustum_ons", []) as Array).size() == 7, "fauna lane rebuild over the post-manage crow list derives fly and flap true with aligned lanes")
 var rebuilt_empty_b109: Variant = (rebuild_b109 as Callable).call([]) if rebuild_b109 is Callable and (rebuild_b109 as Callable).is_valid() else {}
 expect(rebuilt_empty_b109 is Dictionary and (rebuilt_empty_b109 as Dictionary).get("has_fly", null) == false and (rebuilt_empty_b109 as Dictionary).get("has_flap", null) == false and ((rebuilt_empty_b109 as Dictionary).get("think_members", [1]) as Array).is_empty(), "fauna lane rebuild over an empty list derives both fly flags false proving derivation from the post-manage list")
 var copy_fly_b109: Dictionary = (live2_b109[0] as Dictionary).duplicate(true) if live2_b109.size() > 0 else {}
 copy_fly_b109["clips"] = ["Fly"]
 var rb_fly_b109: Dictionary = game._fauna_live_lanes_rebuild_v108([copy_fly_b109], org_b109, [])
 expect(not copy_fly_b109.is_empty() and rb_fly_b109.get("has_fly", null) == true and rb_fly_b109.get("has_flap", null) == false, "fauna lane rebuild Fly-only clips derive fly true and flap false")
 var copy_flap_b109: Dictionary = (live2_b109[0] as Dictionary).duplicate(true) if live2_b109.size() > 0 else {}
 copy_flap_b109["clips"] = ["Flap"]
 var rb_flap_b109: Dictionary = game._fauna_live_lanes_rebuild_v108([copy_flap_b109], org_b109, [])
 expect(not copy_flap_b109.is_empty() and rb_flap_b109.get("has_fly", null) == false and rb_flap_b109.get("has_flap", null) == true, "fauna lane rebuild Flap-only clips derive fly false and flap true")
 var copy_idle_b109: Dictionary = (live2_b109[0] as Dictionary).duplicate(true) if live2_b109.size() > 0 else {}
 copy_idle_b109["clips"] = ["Idle"]
 var rb_wolf_b109: Dictionary = game._fauna_live_lanes_rebuild_v108([copy_idle_b109], org_b109, [{"clips": ["Fly"]}])
 expect(not copy_idle_b109.is_empty() and rb_wolf_b109.get("has_fly", null) == true and rb_wolf_b109.get("has_flap", null) == false, "fauna lane rebuild scans wolf records so a Fly wolf record derives fly true")
 var tick3_b109: Dictionary = game._fauna_live_tick_v97(0.3, {})
 var live3_b109: Array = containers_b109.get("live_list", [])
 var results3_b109: Array = tick3_b109.get("results", [])
 var fly3_b109 := 0
 var perch3_b109 := 0
 for r3_b109_v in results3_b109:
  var r3_b109: Dictionary = r3_b109_v
  if String(r3_b109.get("route", "?")) == "perch":
   perch3_b109 += 1
  if String(r3_b109.get("played_clip", "?")) == "Fly":
   fly3_b109 += 1
 expect(not tick3_b109.is_empty() and String(tick3_b109.get("phase", "?")) == "run" and bool(tick3_b109.get("manage_ran", true)) == false and tick3_b109.get("applied", false) == true and results3_b109.size() == 7 and perch3_b109 == 7 and fly3_b109 == 7, "fauna live tick crow hop arc on the next tick plays Fly for every member through the fly flag")
 var hop3_b109 := 0
 var hy3_b109 := 0
 var inst3_b109 := 0
 for m3_b109_v in live3_b109:
  var m3_b109: Dictionary = m3_b109_v
  if is_equal_approx(float(m3_b109.get("hop", -9.0)), 2.1):
   hop3_b109 += 1
  if float(m3_b109.get("hy", 0.0)) > 0.0:
   hy3_b109 += 1
  var vis3_b109: Variant = m3_b109.get("visual", null)
  if m3_b109.get("instantiated", false) == true and vis3_b109 is Node3D and (vis3_b109 as Node3D).get_parent() == parent_b109:
   inst3_b109 += 1
 expect(hop3_b109 == 7 and hy3_b109 == 7, "fauna live tick crow hop arc advances hop to 2.1 with a positive arc height on every member")
 expect(inst3_b109 == 7 and live3_b109.size() == 7, "fauna live tick every crow visual stays instantiated under the caller parent after the flyer ticks")
 game.player.position = saved_player_pos_b109
 game.player.velocity = saved_player_vel_b109
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b109.free()
 expect(game.get_child_count() == children_before_b109 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna flyer-spawn lane-rebuild override leaves every switch off and adds no nodes under the game")
 # Batch 110 (FAUNA malformed-rebuild fail-closed exercise):
 # the second named gap in the batch-108 Not-proven tail - the
 # rebuild fail-closed return was implemented but never directly
 # exercised, because the live lanes builder over a
 # manage-produced list cannot produce a malformed result. A
 # composed tick with a custom lanes_rebuild_at callable can:
 # every malformed return shape (empty dict, null, non-dict,
 # missing lane key, wrong lane type) fails the loop closed
 # with loop_failed and the manage spawn kept exactly like a
 # batch-91 pre-loop failure, well-typed wrong-size lanes fail
 # the same way through batch-91 alignment, and a valid aligned
 # rebuild is adopted even over an invalid caller lane (the
 # non-bool has_fly case is ignored, never fatal). The rebuild
 # runs only when manage actually ran; on an undue tick it is
 # never called and the aligned caller lanes drive the loop.
 # Exercise only, no code change expected; temporary parent
 # only; switches off.
 var children_before_b110: int = game.get_child_count()
 var parent_b110 := Node3D.new()
 var visuals_b110: Array = []
 var think_tpl_b110: Dictionary = ground_member_b83.duplicate()
 think_tpl_b110["x"] = 16.0
 think_tpl_b110["z"] = 26.0
 think_tpl_b110["face"] = 1.25
 var cnt_b110: Dictionary = {"n": 0, "sz": -1}
 var rb_empty_b110 := func(lst: Array):
  cnt_b110["n"] = int(cnt_b110["n"]) + 1
  cnt_b110["sz"] = lst.size()
  return {}
 var live_map_a_b110: Dictionary = {}
 var live_a_b110: Array = []
 var groups_a_b110: Array = []
 var plan_a_b110: Dictionary = {"want": ["B110a"], "spawn_farms": ["B110a"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_a_b110: Dictionary = {"kind": "poultry", "key": "tick110a", "members": [ground_member_b83.duplicate()]}
 var out_a_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_a_b110, {"B110a": [group_a_b110]}, live_map_a_b110, live_a_b110, groups_a_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_empty_b110)
 var spawned_a_b110: Dictionary = live_a_b110[0] if live_a_b110.size() == 1 else {}
 var vis_a_b110: Node3D = spawned_a_b110.get("visual", null) as Node3D
 if vis_a_b110 != null:
  visuals_b110.append(vis_a_b110)
 expect(int(cnt_b110.get("n", -1)) == 1 and int(cnt_b110.get("sz", -1)) == 1, "fauna tick composed empty rebuild is called once over the post-manage live list")
 expect(not out_a_b110.is_empty() and String(out_a_b110.get("phase", "?")) == "run" and out_a_b110.get("manage_ran", false) == true and out_a_b110.get("loop_ran", true) == false and out_a_b110.get("loop_failed", false) == true and out_a_b110.get("applied", true) == false and int(out_a_b110.get("count", -1)) == 1 and int(out_a_b110.get("applied_count", -1)) == 0 and int(out_a_b110.get("think_count", -1)) == 0 and (out_a_b110.get("results", [1]) as Array).is_empty() and (out_a_b110.get("vis", null) as Dictionary).is_empty() and out_a_b110.get("vis_recomputed", true) == false and int(out_a_b110.get("frame_n_after", -1)) == 1 and is_equal_approx(float(out_a_b110.get("sp_t_after", -9.0)), 1.0) and is_equal_approx(float(out_a_b110.get("vis_t_after", -9.0)), 0.25), "fauna tick composed empty rebuild fails the loop closed with timers and frame threaded")
 expect(out_a_b110.get("spawned", []) == ["B110a"] and live_map_a_b110.size() == 1 and live_a_b110.size() == 1 and groups_a_b110.size() == 1 and vis_a_b110 != null and vis_a_b110.get_parent() == parent_b110 and is_equal_approx(vis_a_b110.position.x, 10.0) and is_equal_approx(vis_a_b110.position.y, 5.0) and is_equal_approx(vis_a_b110.position.z, 20.0) and vis_a_b110.visible == false, "fauna tick composed empty rebuild keeps the manage spawn at its initial hidden transform")
 var rb_null_b110 := func(lst: Array):
  return null
 var live_map_b_b110: Dictionary = {}
 var live_b_b110: Array = []
 var groups_b_b110: Array = []
 var plan_b_b110: Dictionary = {"want": ["B110b"], "spawn_farms": ["B110b"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_b_b110: Dictionary = {"kind": "poultry", "key": "tick110b", "members": [ground_member_b83.duplicate()]}
 var out_b_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_b_b110, {"B110b": [group_b_b110]}, live_map_b_b110, live_b_b110, groups_b_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_null_b110)
 var spawned_b_b110: Dictionary = live_b_b110[0] if live_b_b110.size() == 1 else {}
 var vis_b_b110: Node3D = spawned_b_b110.get("visual", null) as Node3D
 if vis_b_b110 != null:
  visuals_b110.append(vis_b_b110)
 expect(out_b_b110.get("loop_failed", false) == true and out_b_b110.get("applied", true) == false and out_b_b110.get("spawned", []) == ["B110b"] and live_b_b110.size() == 1 and vis_b_b110 != null and is_equal_approx(vis_b_b110.position.y, 5.0) and vis_b_b110.visible == false, "fauna tick composed null rebuild fails the loop closed keeping the spawn untouched")
 var rb_text_b110 := func(lst: Array):
  return "bad"
 var live_map_c_b110: Dictionary = {}
 var live_c_b110: Array = []
 var groups_c_b110: Array = []
 var plan_c_b110: Dictionary = {"want": ["B110c"], "spawn_farms": ["B110c"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_c_b110: Dictionary = {"kind": "poultry", "key": "tick110c", "members": [ground_member_b83.duplicate()]}
 var out_c_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_c_b110, {"B110c": [group_c_b110]}, live_map_c_b110, live_c_b110, groups_c_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_text_b110)
 var spawned_c_b110: Dictionary = live_c_b110[0] if live_c_b110.size() == 1 else {}
 var vis_c_b110: Node3D = spawned_c_b110.get("visual", null) as Node3D
 if vis_c_b110 != null:
  visuals_b110.append(vis_c_b110)
 expect(out_c_b110.get("loop_failed", false) == true and out_c_b110.get("applied", true) == false and out_c_b110.get("spawned", []) == ["B110c"] and live_c_b110.size() == 1 and vis_c_b110 != null and vis_c_b110.visible == false, "fauna tick composed non-dictionary rebuild fails the loop closed keeping the spawn")
 var rb_missing_b110 := func(lst: Array):
  return {"think_members": [think_tpl_b110], "ground_ys": [7.0]}
 var live_map_d_b110: Dictionary = {}
 var live_d_b110: Array = []
 var groups_d_b110: Array = []
 var plan_d_b110: Dictionary = {"want": ["B110d"], "spawn_farms": ["B110d"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_d_b110: Dictionary = {"kind": "poultry", "key": "tick110d", "members": [ground_member_b83.duplicate()]}
 var out_d_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_d_b110, {"B110d": [group_d_b110]}, live_map_d_b110, live_d_b110, groups_d_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_missing_b110)
 var spawned_d_b110: Dictionary = live_d_b110[0] if live_d_b110.size() == 1 else {}
 var vis_d_b110: Node3D = spawned_d_b110.get("visual", null) as Node3D
 if vis_d_b110 != null:
  visuals_b110.append(vis_d_b110)
 expect(out_d_b110.get("loop_failed", false) == true and out_d_b110.get("applied", true) == false and out_d_b110.get("spawned", []) == ["B110d"] and live_d_b110.size() == 1 and vis_d_b110 != null and vis_d_b110.visible == false, "fauna tick composed rebuild missing a lane key fails the loop closed keeping the spawn")
 var rb_wrongtype_b110 := func(lst: Array):
  return {"think_members": 5, "ground_ys": [7.0], "frustum_ons": [true]}
 var live_map_e_b110: Dictionary = {}
 var live_e_b110: Array = []
 var groups_e_b110: Array = []
 var plan_e_b110: Dictionary = {"want": ["B110e"], "spawn_farms": ["B110e"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_e_b110: Dictionary = {"kind": "poultry", "key": "tick110e", "members": [ground_member_b83.duplicate()]}
 var out_e_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_e_b110, {"B110e": [group_e_b110]}, live_map_e_b110, live_e_b110, groups_e_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_wrongtype_b110)
 var spawned_e_b110: Dictionary = live_e_b110[0] if live_e_b110.size() == 1 else {}
 var vis_e_b110: Node3D = spawned_e_b110.get("visual", null) as Node3D
 if vis_e_b110 != null:
  visuals_b110.append(vis_e_b110)
 expect(out_e_b110.get("loop_failed", false) == true and out_e_b110.get("applied", true) == false and out_e_b110.get("spawned", []) == ["B110e"] and live_e_b110.size() == 1 and vis_e_b110 != null and vis_e_b110.visible == false, "fauna tick composed rebuild with a wrong lane type fails the loop closed keeping the spawn")
 var rb_wrongsize_b110 := func(lst: Array):
  return {"think_members": [], "ground_ys": [], "frustum_ons": []}
 var live_map_f_b110: Dictionary = {}
 var live_f_b110: Array = []
 var groups_f_b110: Array = []
 var plan_f_b110: Dictionary = {"want": ["B110f"], "spawn_farms": ["B110f"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_f_b110: Dictionary = {"kind": "poultry", "key": "tick110f", "members": [ground_member_b83.duplicate()]}
 var out_f_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_f_b110, {"B110f": [group_f_b110]}, live_map_f_b110, live_f_b110, groups_f_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_wrongsize_b110)
 var spawned_f_b110: Dictionary = live_f_b110[0] if live_f_b110.size() == 1 else {}
 var vis_f_b110: Node3D = spawned_f_b110.get("visual", null) as Node3D
 if vis_f_b110 != null:
  visuals_b110.append(vis_f_b110)
 expect(out_f_b110.get("loop_failed", false) == true and out_f_b110.get("applied", true) == false and out_f_b110.get("spawned", []) == ["B110f"] and live_f_b110.size() == 1 and vis_f_b110 != null and is_equal_approx(vis_f_b110.position.y, 5.0) and vis_f_b110.visible == false, "fauna tick composed rebuild with empty wrong-size lanes fails the loop closed through batch-91 alignment keeping the spawn")
 var rb_wrongsize2_b110 := func(lst: Array):
  return {"think_members": [think_tpl_b110, think_tpl_b110], "ground_ys": [7.0, 7.0], "frustum_ons": [true, true]}
 var live_map_g_b110: Dictionary = {}
 var live_g_b110: Array = []
 var groups_g_b110: Array = []
 var plan_g_b110: Dictionary = {"want": ["B110g"], "spawn_farms": ["B110g"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_g_b110: Dictionary = {"kind": "poultry", "key": "tick110g", "members": [ground_member_b83.duplicate()]}
 var out_g_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_g_b110, {"B110g": [group_g_b110]}, live_map_g_b110, live_g_b110, groups_g_b110, parent_b110, [think_tpl_b110.duplicate()], [7.0], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_wrongsize2_b110)
 var spawned_g_b110: Dictionary = live_g_b110[0] if live_g_b110.size() == 1 else {}
 var vis_g_b110: Node3D = spawned_g_b110.get("visual", null) as Node3D
 if vis_g_b110 != null:
  visuals_b110.append(vis_g_b110)
 expect(out_g_b110.get("loop_failed", false) == true and out_g_b110.get("applied", true) == false and out_g_b110.get("spawned", []) == ["B110g"] and live_g_b110.size() == 1 and vis_g_b110 != null and vis_g_b110.visible == false, "fauna tick composed rebuild with oversized lanes fails the loop closed through batch-91 alignment keeping the spawn")
 var rb_valid_b110 := func(lst: Array):
  return {"think_members": [think_tpl_b110], "ground_ys": [7.0], "frustum_ons": [true], "has_fly": "yes", "has_flap": true}
 var live_map_h_b110: Dictionary = {}
 var live_h_b110: Array = []
 var groups_h_b110: Array = []
 var plan_h_b110: Dictionary = {"want": ["B110h"], "spawn_farms": ["B110h"], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var group_h_b110: Dictionary = {"kind": "poultry", "key": "tick110h", "members": [ground_member_b83.duplicate()]}
 var out_h_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.0, 0.0, 0.1, false, plan_h_b110, {"B110h": [group_h_b110]}, live_map_h_b110, live_h_b110, groups_h_b110, parent_b110, [think_tpl_b110.duplicate()], [INF], [true], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_valid_b110)
 var spawned_h_b110: Dictionary = live_h_b110[0] if live_h_b110.size() == 1 else {}
 var vis_h_b110: Node3D = spawned_h_b110.get("visual", null) as Node3D
 if vis_h_b110 != null:
  visuals_b110.append(vis_h_b110)
 expect(not out_h_b110.is_empty() and out_h_b110.get("loop_ran", false) == true and out_h_b110.get("loop_failed", true) == false and out_h_b110.get("applied", false) == true and int(out_h_b110.get("applied_count", -1)) == 1 and (out_h_b110.get("results", []) as Array).size() == 1 and vis_h_b110 != null and is_equal_approx(vis_h_b110.position.x, 12.0) and is_equal_approx(vis_h_b110.position.y, 7.0) and is_equal_approx(vis_h_b110.position.z, 21.0) and vis_h_b110.visible == true, "fauna tick composed valid rebuild is adopted over an invalid caller ground lane and drives the spawned member")
 expect(out_h_b110.get("loop_failed", true) == false and out_h_b110.get("applied", false) == true and String(out_h_b110.get("phase", "?")) == "run" and int(out_h_b110.get("frame_n_after", -1)) == 1, "fauna tick composed valid rebuild ignores a non-bool has_fly instead of failing closed")
 var cnt2_b110: Dictionary = {"n": 0}
 var rb_notdue_b110 := func(lst: Array):
  cnt2_b110["n"] = int(cnt2_b110["n"]) + 1
  return {}
 var out_i_b110: Dictionary = game._fauna_tick_composed_v92(true, true, true, 2000.0, true, 0.5, 0.05, 0.1, false, {}, {}, {}, [], [], parent_b110, [], [], [], [], Vector2(10.0, 20.0), 0.5, rand_b73, false, false, {}, Vector2(4.0, 5.0), true, 0, 0.0, Callable(), Callable(), Vector2.ZERO, 0.0, Callable(), false, false, false, false, null, false, rb_notdue_b110)
 expect(int(cnt2_b110.get("n", -1)) == 0, "fauna tick composed rebuild is never called on a tick where manage did not run")
 expect(not out_i_b110.is_empty() and String(out_i_b110.get("phase", "?")) == "run" and out_i_b110.get("manage_ran", true) == false and out_i_b110.get("loop_ran", false) == true and out_i_b110.get("applied", false) == true and int(out_i_b110.get("count", -1)) == 0 and int(out_i_b110.get("frame_n_after", -1)) == 1 and is_equal_approx(float(out_i_b110.get("sp_t_after", -9.0)), 0.4) and is_equal_approx(float(out_i_b110.get("vis_t_after", -9.0)), 0.25), "fauna tick composed undue tick loop applies over the aligned caller lanes with timers and frame advanced")
 var state_b110: Dictionary = {"started": true, "load_done": true, "models_ready": true, "elapsed_ms": 2000.0, "wq_done": true, "sp_t": 0.0, "vis_t": 0.0, "dt": 0.1, "wolf_ok": false, "manage_plan": {}, "spawn_groups": {}, "live_map": {}, "live_list": [], "groups": [], "parent": parent_b110, "think_members": [], "ground_ys": [], "frustum_ons": [], "wolves": [], "player_pos": Vector2(10.0, 20.0), "pop": 0.5, "rand_at": rand_b73, "has_fly": false, "has_flap": false, "clip_durations": {}, "org": Vector2(4.0, 5.0), "shadow_on": true, "frame_n": 7, "note_b110": "keep", "lanes_rebuild_at": "bad"}
 expect(game._fauna_tick_state_apply_v96(state_b110).is_empty() and int(state_b110.get("frame_n", -1)) == 7 and is_equal_approx(float(state_b110.get("sp_t", -9.0)), 0.0) and String(state_b110.get("note_b110", "")) == "keep", "fauna tick state non-callable lanes_rebuild_at gives empty leaving the state untouched")
 var parented_b110 := 0
 for v_b110_v in visuals_b110:
  var v_b110: Node3D = v_b110_v as Node3D
  if v_b110 != null and v_b110.get_parent() == parent_b110:
   parented_b110 += 1
 expect(parent_b110.get_child_count() == 8 and visuals_b110.size() == 8 and parented_b110 == 8, "fauna tick composed every malformed and valid scenario spawn stays parented under the caller parent")
 parent_b110.free()
 expect(game.get_child_count() == children_before_b110 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna malformed-rebuild fail-closed exercise leaves every switch off and adds no nodes under the game")

 # Batch 111 (FAUNA played Flap arc, has_fly=false, in a live
 # tick): the second named gap in the batch-110 tail - the
 # hop arc's Flap branch (perch plan returns Fly only when
 # has_fly, else Flap) was never separately exercised inside
 # a live tick; batches 109 played Fly with both flags true.
 # Replaying the production crows-K scenario, after tick2
 # hop-starts all 7 members the Fly entry is stripped from
 # every live member clips array (prod_wolves is empty, so
 # no wolf record reintroduces it; the real AnimationPlayers
 # still carry Flap, which is what member apply consults for
 # playback). The live tick3 flag scan then derives
 # has_fly=false / has_flap=true from the live list itself,
 # and the hop arc plays Flap for every member. Temporary
 # parent only; switches off.
 var children_before_b111: int = game.get_child_count()
 var parent_b111 := Node3D.new()
 var org_b111: Vector2 = Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_player_pos_b111: Vector3 = game.player.position
 var saved_player_vel_b111: Vector3 = game.player.velocity
 var rand_zero_b111 := func() -> float:
  return 0.0
 game.player.position = Vector3(0.0, 0.0, 0.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b111, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "city_live": true, "rand_at": rand_zero_b111, "manage_plan": {"want": ["K"], "spawn_farms": [], "spawn_city": false, "spawn_crows": true, "spawn_peacocks": false, "spawn_wild": [], "remove": []}}
 var containers_b111: Dictionary = game._fauna_live_containers_v97
 var tick1_b111: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var sg1_b111: Dictionary = containers_b111.get("spawn_groups", {})
 expect(not tick1_b111.is_empty() and String(tick1_b111.get("phase", "?")) == "start_now" and (sg1_b111.get("K", []) as Array).size() == 7, "fauna live tick flap scenario start tick computes the 7 K perch groups")
 var tick2_b111: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var live2_b111: Array = containers_b111.get("live_list", [])
 var live_map_b111: Dictionary = containers_b111.get("live_map", {})
 var live_groups_b111: Array = containers_b111.get("groups", [])
 expect(not tick2_b111.is_empty() and String(tick2_b111.get("phase", "?")) == "run" and bool(tick2_b111.get("manage_ran", false)) and int(tick2_b111.get("spawned_members", -1)) == 7 and live2_b111.size() == 7 and live_groups_b111.size() == 7 and live_map_b111.has("K") and parent_b111.get_child_count() == 7, "fauna live tick flap scenario manage spawns the 7 K crow members on the spawn tick")
 var results2_b111: Array = tick2_b111.get("results", [])
 expect(tick2_b111.get("applied", false) == true and tick2_b111.get("loop_ran", false) == true and tick2_b111.get("loop_failed", true) == false and results2_b111.size() == 7 and int(tick2_b111.get("applied_count", -1)) == 7, "fauna live tick flap scenario spawn tick loop applies over the rebuilt lanes with 7 results")
 var perch2_b111 := 0
 for r2_b111_v in results2_b111:
  var r2_b111: Dictionary = r2_b111_v
  if String(r2_b111.get("route", "?")) == "perch":
   perch2_b111 += 1
 expect(perch2_b111 == 7, "fauna live tick flap scenario every spawned crow member routes perch on the spawn tick")
 var hop2_b111 := 0
 var clips2_b111 := 0
 for m2_b111_v in live2_b111:
  var m2_b111: Dictionary = m2_b111_v
  if is_equal_approx(float(m2_b111.get("hop", -9.0)), 2.4):
   hop2_b111 += 1
  var mclips_b111: Array = m2_b111.get("clips", [])
  if mclips_b111.has("Fly") and mclips_b111.has("Flap"):
   clips2_b111 += 1
 expect(hop2_b111 == 7, "fauna live tick flap scenario every spawned crow hop-starts on the spawn tick")
 expect(clips2_b111 == 7, "fauna live tick flap scenario every spawned crow member clips carry both Fly and Flap before the strip")
 for ms_b111_v in live2_b111:
  var ms_b111: Dictionary = ms_b111_v
  var kept_b111: Array = []
  for c_b111_v in (ms_b111.get("clips", []) as Array):
   if String(c_b111_v) != "Fly":
    kept_b111.append(c_b111_v)
  ms_b111["clips"] = kept_b111
 var nofly_b111 := 0
 var flap_b111 := 0
 for mn_b111_v in live2_b111:
  var mn_b111: Dictionary = mn_b111_v
  var nclips_b111: Array = mn_b111.get("clips", [])
  if not nclips_b111.has("Fly"):
   nofly_b111 += 1
  if nclips_b111.has("Flap"):
   flap_b111 += 1
 expect(nofly_b111 == 7 and flap_b111 == 7, "fauna live tick flap scenario stripping removes Fly from every live member clips while keeping Flap")
 var rebuild_b111: Variant = (game._fauna_live_state_v97 as Dictionary).get("lanes_rebuild_at", null)
 expect(rebuild_b111 is Callable and (rebuild_b111 as Callable).is_valid(), "fauna live tick flap scenario supplies the post-manage lane rebuild callable in its threaded state")
 var rebuilt_b111: Variant = (rebuild_b111 as Callable).call(live2_b111) if rebuild_b111 is Callable and (rebuild_b111 as Callable).is_valid() else {}
 expect(rebuilt_b111 is Dictionary and (rebuilt_b111 as Dictionary).get("has_fly", null) == false and (rebuilt_b111 as Dictionary).get("has_flap", null) == true and ((rebuilt_b111 as Dictionary).get("think_members", []) as Array).size() == 7 and ((rebuilt_b111 as Dictionary).get("ground_ys", []) as Array).size() == 7 and ((rebuilt_b111 as Dictionary).get("frustum_ons", []) as Array).size() == 7, "fauna lane rebuild over the stripped crow list derives fly false and flap true with aligned lanes")
 var copy_flyadd_b111: Dictionary = (live2_b111[0] as Dictionary).duplicate(true) if live2_b111.size() > 0 else {}
 copy_flyadd_b111["clips"] = ["Fly", "Flap"]
 var rb_flyadd_b111: Dictionary = game._fauna_live_lanes_rebuild_v108([copy_flyadd_b111], org_b111, [])
 expect(not copy_flyadd_b111.is_empty() and rb_flyadd_b111.get("has_fly", null) == true and rb_flyadd_b111.get("has_flap", null) == true, "fauna lane rebuild over a Fly restored copy derives fly true proving the strip caused the false derivation")
 var tick3_b111: Dictionary = game._fauna_live_tick_v97(0.3, {})
 var live3_b111: Array = containers_b111.get("live_list", [])
 var results3_b111: Array = tick3_b111.get("results", [])
 expect(not tick3_b111.is_empty() and String(tick3_b111.get("phase", "?")) == "run" and bool(tick3_b111.get("manage_ran", true)) == false and tick3_b111.get("applied", false) == true and tick3_b111.get("loop_failed", true) == false and results3_b111.size() == 7, "fauna live tick flap scenario next tick runs and applies with 7 results and no manage")
 var perch3_b111 := 0
 var flap3_b111 := 0
 for r3_b111_v in results3_b111:
  var r3_b111: Dictionary = r3_b111_v
  if String(r3_b111.get("route", "?")) == "perch":
   perch3_b111 += 1
  if String(r3_b111.get("played_clip", "?")) == "Flap":
   flap3_b111 += 1
 expect(perch3_b111 == 7 and flap3_b111 == 7, "fauna live tick crow hop arc with has_fly false plays Flap for every member through the perch route")
 expect((game._fauna_live_state_v97 as Dictionary).get("has_fly", null) == false and (game._fauna_live_state_v97 as Dictionary).get("has_flap", null) == true, "fauna live tick flap scenario threaded state derives has_fly false and has_flap true from the live list")
 var hop3_b111 := 0
 var hy3_b111 := 0
 var inst3_b111 := 0
 for m3_b111_v in live3_b111:
  var m3_b111: Dictionary = m3_b111_v
  if is_equal_approx(float(m3_b111.get("hop", -9.0)), 2.1):
   hop3_b111 += 1
  if float(m3_b111.get("hy", 0.0)) > 0.0:
   hy3_b111 += 1
  var vis3_b111: Variant = m3_b111.get("visual", null)
  if m3_b111.get("instantiated", false) == true and vis3_b111 is Node3D and (vis3_b111 as Node3D).get_parent() == parent_b111:
   inst3_b111 += 1
 expect(hop3_b111 == 7 and hy3_b111 == 7, "fauna live tick crow flap arc advances hop to 2.1 with a positive arc height on every member")
 expect(inst3_b111 == 7 and live3_b111.size() == 7, "fauna live tick every crow visual stays instantiated under the caller parent after the flap ticks")
 game.player.position = saved_player_pos_b111
 game.player.velocity = saved_player_vel_b111
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b111.free()
 expect(game.get_child_count() == children_before_b111 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna played flap arc exercise leaves every switch off and adds no nodes under the game")
 # Batch 112 (FAUNA city origin): the fauna live tick and its
 # production adapters now derive the source origin from
 # terrain_data.city via _fauna_source_origin_v112 (fail-closed,
 # ungated by the bandit switch) instead of _source_origin_v84,
 # which is Vector2.ZERO with the chunk stream off. The single
 # chicken think scenario from batch 105 is replayed at true
 # city-origin world coordinates (member city+(10,20), player
 # eight metres west in local space), plus adapter conversion
 # and missing-city fail-closed checks. Origin, city array,
 # detail, player and containers are restored; switches off.
 var children_before_b112: int = game.get_child_count()
 var parent_b112 := Node3D.new()
 var city_b112 := Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var saved_origin_b112: Vector2 = game._source_origin_v84
 var saved_city_arr_b112: Variant = game.terrain_data["city"]
 var saved_detail_b112: Variant = game._source_chunk_detail_v84
 var saved_player_pos_b112: Vector3 = game.player.position
 var saved_player_vel_b112: Vector3 = game.player.velocity
 expect(city_b112.distance_to(Vector2(28.0, -607.0)) < 0.001 and game._fauna_source_origin_v112() == city_b112 and game._source_origin_v84 == Vector2.ZERO and not game.enable_source_chunk_stream_v84 and game._bandit_source_origin() == null, "fauna batch-112 origin helper returns terrain city while the stream origin is zero and the bandit switch stays off")
 expect(game._fauna_dry_at_v98(city_b112.x + 10.0, city_b112.y + 20.0) == game._peacock_dry_v59(10.0, 20.0) and is_equal_approx(game._fauna_height_at_v98(city_b112.x + 10.0, city_b112.y + 20.0), game._terrain_height(10.0, 20.0)) and game._fauna_solid_at_v98(city_b112.x + 10.0, city_b112.y + 20.0) == game._peacock_solid_v59(Vector2(10.0, 20.0), 0.8) and game._fauna_solid14_at_v104(city_b112.x + 10.0, city_b112.y + 20.0) == game._peacock_solid_v59(Vector2(10.0, 20.0), 1.4), "fauna batch-112 production adapters convert city-origin world points to tile local exactly as direct local calls")
 expect(game._fauna_dry_at_v98(INF, 0.0) == false and game._fauna_solid14_at_v104(0.0, NAN) == false and is_nan(game._fauna_height_at_v98(INF, 0.0)), "fauna batch-112 production adapters reject non-finite points fail-closed")
 var desc_b112: Dictionary = game._fauna_member_v71("chicken", city_b112.x + 10.0, city_b112.y + 20.0, city_b112.x + 10.0, city_b112.y + 20.0, height_b83)
 desc_b112["t"] = 1.0
 desc_b112["face"] = 0.0
 var group_b112: Dictionary = {"kind": "poultry", "key": "tick112", "x": city_b112.x + 10.0, "z": city_b112.y + 20.0, "rad": 5.5, "flee": false, "members": [desc_b112]}
 var live_b112: Array = []
 var spawn_b112: Dictionary = game._fauna_spawn_group_v85(group_b112, live_b112, parent_b112)
 var live0_b112: Dictionary = live_b112[0] if live_b112.size() == 1 else {}
 live0_b112["d"] = 2.0
 live0_b112["vis"] = true
 var visual_b112: Node3D = live0_b112.get("visual", null) as Node3D
 var anim_b112: AnimationPlayer = live0_b112.get("anim", null) as AnimationPlayer
 var clips_b112: Array = live0_b112.get("clips", []) as Array
 var expected_b112: String = "Walk" if clips_b112.has("Walk") else ("Idle" if clips_b112.has("Idle") else (String(clips_b112[0]) if not clips_b112.is_empty() else ""))
 expect(not spawn_b112.is_empty() and live_b112.size() == 1 and visual_b112 != null and visual_b112.get_parent() == parent_b112 and anim_b112 != null, "fauna batch-112 city-origin chicken spawns one instantiated member under the caller parent")
 game.player.position = Vector3(8.0, 0.0, 20.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b112, "prod_wolves": [], "live_list": live_b112, "groups": [group_b112], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "ok_at": ok_t_b73}
 var tick18_b112: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var tick19_b112: Dictionary = game._fauna_live_tick_v97(2.0, {})
 var state19_b112: Dictionary = game._fauna_live_state_v97
 var results19_b112: Array = tick19_b112.get("results", []) as Array
 var result19_b112: Dictionary = results19_b112[0] if results19_b112.size() == 1 else {}
 var after19_b112: Dictionary = live_b112[0] if live_b112.size() == 1 else {}
 var members19_b112: Array = group_b112.get("members", []) as Array
 var gmember19_b112: Dictionary = members19_b112[0] if members19_b112.size() == 1 else {}
 expect(not tick18_b112.is_empty() and not tick19_b112.is_empty() and bool(state19_b112.get("execute_think", false)) and int(tick19_b112.get("think_count", -1)) == 1 and String(result19_b112.get("route", "?")) == "think" and result19_b112.get("think_executed", false) == true and String(result19_b112.get("think_clip", "?")) == "Walk" and result19_b112.get("via_step", false) == true, "fauna batch-112 live tick at city origin executes batch-73 think inside the live loop")
 expect(String(after19_b112.get("state", "?")) == "shy" and is_equal_approx(float(after19_b112.get("tx", -9.0)), city_b112.x + 15.0) and is_equal_approx(float(after19_b112.get("tz", -9.0)), city_b112.y + 20.0) and is_equal_approx(float(after19_b112.get("t", -9.0)), -0.4), "fauna batch-112 city-origin think writes the shy target in source coordinates onto the live member")
 expect(String(gmember19_b112.get("state", "?")) == "shy" and is_equal_approx(float(gmember19_b112.get("tx", -9.0)), city_b112.x + 15.0), "fauna batch-112 city-origin think syncs the shy decision into the group member")
 expect((state19_b112.get("city_pos", Vector2.ZERO) as Vector2).distance_to(city_b112) < 0.001, "fauna batch-112 live tick threads the terrain city as the city position")
 expect((state19_b112.get("org", Vector2.ZERO) as Vector2).distance_to(city_b112) < 0.001 and (state19_b112.get("player_pos", Vector2.ZERO) as Vector2).distance_to(city_b112 + Vector2(8.0, 20.0)) < 0.001, "fauna batch-112 live tick threads the terrain-city origin and the city-origin player world position")
 expect(String(result19_b112.get("played_clip", "?")) == expected_b112 and String(result19_b112.get("think_clip", "?")) == "Walk" and bool(result19_b112.get("mixer_advanced", false)), "fauna batch-112 city-origin think starts the walk clip and advances the mixer in the same tick")
 expect(visual_b112 != null and visual_b112.get_parent() == parent_b112 and is_equal_approx(visual_b112.position.x, 10.0) and is_equal_approx(visual_b112.position.z, 20.0), "fauna batch-112 city-origin apply writes the visual at tile-local position minus the city origin while the visual stays parented")
 game.terrain_data["city"] = []
 game._source_chunk_detail_v84 = null
 expect(game._fauna_source_origin_v112() == null and game._fauna_dry_at_v98(city_b112.x + 10.0, city_b112.y + 20.0) == false and game._fauna_solid_at_v98(city_b112.x + 10.0, city_b112.y + 20.0) == false and is_nan(game._fauna_height_at_v98(city_b112.x + 10.0, city_b112.y + 20.0)), "fauna batch-112 missing terrain city makes the origin helper null and every converting adapter fail closed")
 expect(not game._fauna_ensure_live_fields_v101() and game._source_chunk_detail_v84 == null, "fauna batch-112 missing terrain city makes ensure retain nothing")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b112, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "manage_plan": empty_plan_b105.duplicate()}
 expect(game._fauna_live_tick_v97(0.01, {}).is_empty() and game._source_chunk_detail_v84 == null, "fauna batch-112 missing terrain city makes the live tick return empty without creating fields")
 game.terrain_data["city"] = saved_city_arr_b112
 game._source_chunk_detail_v84 = saved_detail_b112
 game._source_origin_v84 = saved_origin_b112
 expect(game._fauna_source_origin_v112() == city_b112 and is_equal_approx(game._fauna_height_at_v98(city_b112.x + 10.0, city_b112.y + 20.0), game._terrain_height(10.0, 20.0)), "fauna batch-112 restored terrain city restores the origin helper and adapter conversion")
 game.player.position = saved_player_pos_b112
 game.player.velocity = saved_player_vel_b112
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b112.free()
 expect(game.get_child_count() == children_before_b112 and game._source_origin_v84 == saved_origin_b112 and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna batch-112 city-origin exercise restores the stream origin and leaves every switch off with no nodes added")



 # Batch 113 (FAUNA old-key production wild_at): a
 # production wild callable stored under the caller wild_at
 # key inside a reused containers dictionary (pre-batch-100
 # store) is reclassified by _fauna_is_production_wild_v113,
 # migrated under wild_at_production_v100 and never read as a
 # strict caller callable; a genuine caller wild_at keeps its
 # exact strict semantics. Behind the same default-off
 # enable_fauna_live_loop_v97 guard.
 var children_before_b113: int = game.get_child_count()
 var parent_b113 := Node3D.new()
 var saved_player_pos_b113: Vector3 = game.player.position
 var saved_player_vel_b113: Vector3 = game.player.velocity
 var saved_detail_b113: Variant = game._source_chunk_detail_v84
 var org_b113 := Vector2(float(game.terrain_data.city[0]), float(game.terrain_data.city[1]))
 var prod_direct_b113: Callable = game._fauna_live_wild_at_v98(org_b113, org_b113 + Vector2(0.0, 110.0), 600.0, 0.0, [], [])
 var caller_lambda_b113 := func(i: int, j: int) -> Array: return []
 var bound_b113: Callable = Callable(game, "_fauna_dry_at_v98")
 expect(game._fauna_is_production_wild_v113(prod_direct_b113, {}) and not game._fauna_is_production_wild_v113(caller_lambda_b113, {}) and not game._fauna_is_production_wild_v113(bound_b113, {}) and not game._fauna_is_production_wild_v113(null, {}) and not game._fauna_is_production_wild_v113("wild", {}), "fauna batch-113 production wild classifier recognizes the production lambda and the retained production reference while genuine caller lambda named bound null and text stay caller values")
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 var seed_tick_b113: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var containers_b113: Dictionary = game._fauna_live_containers_v97
 var stored_prod_b113: Variant = containers_b113.get("wild_at_production_v100", null)
 var seeded_villages_b113: Array = containers_b113.get("villages", [])
 var seeded_roads_b113: Array = containers_b113.get("roads", [])
 expect(not seed_tick_b113.is_empty() and seeded_villages_b113.size() == 19 and stored_prod_b113 is Callable and (stored_prod_b113 as Callable).is_valid() and not containers_b113.has("wild_at"), "fauna batch-113 seed tick stores the separated production wild callable with the seeded lists and no caller key")
 containers_b113["parent"] = parent_b113
 containers_b113["prod_wolves"] = []
 containers_b113["wolf_template"] = wolf_tpl_b95
 (game._fauna_live_state_v97 as Dictionary)["wolves"] = []
 containers_b113["wild_at"] = stored_prod_b113
 containers_b113["villages"] = [123]
 containers_b113["roads"] = []
 containers_b113["manage_plan"] = empty_plan_b105.duplicate()
 var same_ref_tick_b113: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(not same_ref_tick_b113.is_empty(), "fauna batch-113 same-reference production callable under the old key does not abort the tick through the strict caller path when the production recompute fails closed")
 var same_new_b113: Variant = containers_b113.get("wild_at_production_v100", null)
 expect(not containers_b113.has("wild_at") and same_new_b113 is Callable and (same_new_b113 as Callable).is_valid() and same_new_b113 == stored_prod_b113, "fauna batch-113 same-reference old key is erased keeping the identical separated production callable")
 var same_plan_b113: Dictionary = containers_b113.get("manage_plan", {})
 expect((same_plan_b113.get("want", []) as Array).is_empty() and (same_plan_b113.get("spawn_farms", []) as Array).is_empty(), "fauna batch-113 same-reference production recompute failure falls back to the retained persistent plan instead of propagating empty")
 containers_b113.erase("wild_at_production_v100")
 var legacy_b113: Callable = game._fauna_live_wild_at_v98(org_b113, org_b113 + Vector2(0.0, 110.0), 600.0, 0.0, seeded_villages_b113, seeded_roads_b113)
 containers_b113["wild_at"] = legacy_b113
 var legacy_tick_b113: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(not legacy_tick_b113.is_empty(), "fauna batch-113 legacy production lambda stored only under the old key does not abort the tick through the strict caller path")
 expect(not containers_b113.has("wild_at"), "fauna batch-113 legacy production lambda old key is erased on migration")
 var legacy_new_b113: Variant = containers_b113.get("wild_at_production_v100", null)
 expect(legacy_new_b113 is Callable and (legacy_new_b113 as Callable).is_valid() and legacy_new_b113 == legacy_b113, "fauna batch-113 legacy production lambda migrates under the separated production key with its identity kept")
 containers_b113["villages"] = seeded_villages_b113
 containers_b113["roads"] = seeded_roads_b113
 var first_village_b113: Dictionary = seeded_villages_b113[0] if seeded_villages_b113.size() == 19 else {}
 var village_key_b113 := "V" + str(int(first_village_b113.get("seed", -1)))
 game.player.position = Vector3(float(first_village_b113.get("x", 0.0)) - org_b113.x, 0.0, float(first_village_b113.get("z", 0.0)) - org_b113.y)
 var wild_null_b113 := func(i: int, j: int):
  return null
 containers_b113["wild_at"] = wild_null_b113
 var frame_before_b113: int = int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -1))
 var genuine_null_tick_b113: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(genuine_null_tick_b113.is_empty() and int((game._fauna_live_state_v97 as Dictionary).get("frame_n", -2)) == frame_before_b113, "fauna batch-113 genuine caller wild_at returning null still gives empty leaving the persistent frame untouched")
 expect(containers_b113.has("wild_at"), "fauna batch-113 genuine caller wild_at key is retained and never migrated as production")
 var wild_none_b113 := func(i: int, j: int) -> Array:
  return []
 containers_b113["wild_at"] = wild_none_b113
 var genuine_tick_b113: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var genuine_plan_b113: Dictionary = containers_b113.get("manage_plan", {})
 expect(not genuine_tick_b113.is_empty() and (genuine_plan_b113.get("want", []) as Array).has(village_key_b113), "fauna batch-113 genuine caller wild_at still recomputes strictly from the containers villages ahead of the production path")
 var genuine_sg_b113: Dictionary = containers_b113.get("spawn_groups", {})
 expect(genuine_sg_b113.has(village_key_b113) and genuine_sg_b113[village_key_b113] is Array and containers_b113.has("wild_at"), "fauna batch-113 genuine caller wild_at fills the village spawn groups and keeps its key")
 containers_b113.erase("wild_at")
 containers_b113.erase("wild_at_production_v100")
 containers_b113["spawn_groups"] = {}
 containers_b113["world_lists_loaded_v98"] = true
 var fill_plan_b113: Dictionary = empty_plan_b105.duplicate()
 fill_plan_b113["spawn_farms"] = [village_key_b113]
 containers_b113["manage_plan"] = fill_plan_b113
 var legacy2_b113: Callable = game._fauna_live_wild_at_v98(org_b113, org_b113 + Vector2(0.0, 110.0), 600.0, 0.0, seeded_villages_b113, seeded_roads_b113)
 containers_b113["wild_at"] = legacy2_b113
 game._source_chunk_detail_v84 = null
 game.player.position = Vector3(10000.0, 0.0, 10000.0)
 var fill_tick_b113: Dictionary = game._fauna_live_tick_v97(0.01, {})
 expect(not fill_tick_b113.is_empty(), "fauna batch-113 spawn fill with a legacy production callable under the old key completes the tick on the retained fallback plan")
 var fill_sg_b113: Dictionary = containers_b113.get("spawn_groups", {})
 expect(fill_sg_b113.has(village_key_b113) and fill_sg_b113[village_key_b113] is Array, "fauna batch-113 spawn fill fills the preset village farm key through the migrated production callable")
 var fill_new_b113: Variant = containers_b113.get("wild_at_production_v100", null)
 expect(not containers_b113.has("wild_at") and fill_new_b113 is Callable and (fill_new_b113 as Callable).is_valid() and fill_new_b113 == legacy2_b113 and game._source_chunk_detail_v84 != null and game._fauna_live_fields_v98() != null and bool(game._fauna_live_fields_v98().get("ready")), "fauna batch-113 spawn fill migrates the legacy callable and ensures the retained fields with no genuine caller wild_at")
 game.player.position = saved_player_pos_b113
 game.player.velocity = saved_player_vel_b113
 game._source_chunk_detail_v84 = saved_detail_b113
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b113.free()
 expect(game.get_child_count() == children_before_b113 and game._source_chunk_detail_v84 == saved_detail_b113 and game._fauna_live_containers_v97.is_empty() and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna batch-113 old-key exercise restores player detail and containers leaving every switch off with no nodes added")

 # Batch 114 (FAUNA camp adapter): _fauna_camp_at_v98 now
 # consults the retained bandit_camps list ungated (the
 # enable_bandit_camps switch stays OFF and is not consulted),
 # with source margins deer 120 / wolf 150 passed by
 # _wild_plan_v70 through _fauna_call_camp_v114 to the
 # production adapter only; legacy 2-arg camp callables keep
 # the batch-70 contract. Empty retained list gives exactly
 # the batch-98 false result.
 var children_before_b114: int = game.get_child_count()
 var prod_camp_b114: Callable = Callable(game, "_fauna_camp_at_v98")
 var legacy_false_b114 := func(x: float, z: float) -> bool: return false
 var legacy_true_b114 := func(x: float, z: float) -> bool: return true
 var legacy_bad_b114 := func(x: float, z: float): return "bad"
 expect(game.enable_bandit_camps == false and game.bandit_camps.is_empty() and game._fauna_camp_at_v98(1000.0, 2000.0) == false and game._fauna_camp_at_v98(1119.0, 2000.0, 150.0) == false and game._fauna_call_camp_v114(prod_camp_b114, 1000.0, 2000.0, 150.0) == false, "fauna batch-114 camp adapter with an empty retained list and the bandit switch off gives exactly the empty-list false result")
 var deer_x_b114: float = float(deer_pos_b70.get("x", 0.0))
 var deer_z_b114: float = float(deer_pos_b70.get("z", 0.0))
 game.bandit_camps.append(game._make_bandit_camp_record(deer_x_b114 + 130.0, deer_z_b114, Vector2(deer_x_b114 + 140.0, deer_z_b114)))
 var deer_wp_b114: Dictionary = game._wild_plan_v70(int(deer_cell_b70[0]), int(deer_cell_b70[1]), Vector2.ZERO, Vector2.ZERO, 600.0, 210.0, 5000.0, 5000.0, dry_t_b70, coast_big_b70, road_big_b70, vil_big_b70, region_nat_b70, prod_camp_b114)
 var deer_found_b114 := false
 for deer_ent_b114 in deer_wp_b114.get("plans", []):
  if String(deer_ent_b114.get("type", "")) == "deer" and is_equal_approx(float(deer_ent_b114.get("x", -9.0)), deer_x_b114) and is_equal_approx(float(deer_ent_b114.get("z", -9.0)), deer_z_b114):
   deer_found_b114 = true
 expect(not deer_pos_b70.is_empty() and deer_found_b114, "fauna batch-114 wildPlan deer candidate 130 m from a retained camp still passes through the production camp callable with the source deer margin 120")
 var wolf_pos_b114: Dictionary = {}
 var wolf_cell_b114: Array = []
 for ci_b114 in range(-4, 5):
  for cj_b114 in range(-4, 5):
   var wpw_b114: Dictionary = game._wild_plan_v70(ci_b114, cj_b114, Vector2.ZERO, Vector2.ZERO, 600.0, 210.0, 5000.0, 5000.0, dry_t_b70, coast_big_b70, road_big_b70, vil_big_b70, region_nat_b70, camp_no_b70)
   for went_b114 in wpw_b114.get("plans", []):
    if String(went_b114.get("type", "")) == "wolf" and wolf_pos_b114.is_empty():
     wolf_pos_b114 = went_b114
     wolf_cell_b114 = [ci_b114, cj_b114]
 var wolf_x_b114: float = float(wolf_pos_b114.get("x", 0.0))
 var wolf_z_b114: float = float(wolf_pos_b114.get("z", 0.0))
 game.bandit_camps.clear()
 game.bandit_camps.append(game._make_bandit_camp_record(wolf_x_b114 + 140.0, wolf_z_b114, Vector2(wolf_x_b114 + 150.0, wolf_z_b114)))
 var wolf_wp_b114: Dictionary = game._wild_plan_v70(int(wolf_cell_b114[0]), int(wolf_cell_b114[1]), Vector2.ZERO, Vector2.ZERO, 600.0, 210.0, 5000.0, 5000.0, dry_t_b70, coast_big_b70, road_big_b70, vil_big_b70, region_nat_b70, prod_camp_b114)
 var wolf_orig_b114 := false
 for wolf_ent_b114 in wolf_wp_b114.get("plans", []):
  if String(wolf_ent_b114.get("type", "")) == "wolf" and is_equal_approx(float(wolf_ent_b114.get("x", -9.0)), wolf_x_b114) and is_equal_approx(float(wolf_ent_b114.get("z", -9.0)), wolf_z_b114):
   wolf_orig_b114 = true
 expect(not wolf_pos_b114.is_empty() and not wolf_orig_b114, "fauna batch-114 wildPlan wolf candidate 140 m from a retained camp is excluded through the production camp callable with the source wolf margin 150")
 game.bandit_camps.clear()
 game.bandit_camps.append(game._make_bandit_camp_record(1000.0, 2000.0, Vector2(1010.0, 2010.0)))
 expect(game.enable_bandit_camps == false and game._fauna_camp_at_v98(1000.0, 2000.0) and game._fauna_camp_at_v98(1119.0, 2000.0), "fauna batch-114 camp adapter consults the retained camp list without consulting or lifting the bandit switch")
 expect(game._fauna_camp_at_v98(1119.0, 2000.0, 120.0) and not game._fauna_camp_at_v98(1120.0, 2000.0, 120.0) and not game._fauna_camp_at_v98(1121.0, 2000.0, 120.0), "fauna batch-114 camp adapter deer margin is strict with 119 m inside and 120 and 121 m outside")
 expect(game._fauna_camp_at_v98(1121.0, 2000.0, 150.0) and game._fauna_camp_at_v98(1149.0, 2000.0, 150.0) and not game._fauna_camp_at_v98(1150.0, 2000.0, 150.0) and not game._fauna_camp_at_v98(1151.0, 2000.0, 150.0), "fauna batch-114 camp adapter wolf margin is strict with 121 and 149 m inside and 150 and 151 m outside")
 expect(game._fauna_camp_at_v98(1084.0, 2084.0, 120.0) and not game._fauna_camp_at_v98(1100.0, 2100.0, 120.0) and game._fauna_camp_at_v98(1100.0, 2100.0, 150.0), "fauna batch-114 camp adapter uses euclidean distance with the diagonal inside 120 and outside 120 but inside 150")
 expect(not game._fauna_camp_at_v98(INF, 2000.0) and not game._fauna_camp_at_v98(1000.0, NAN) and not game._fauna_camp_at_v98(1000.0, 2000.0, INF) and not game._fauna_camp_at_v98(1000.0, 2000.0, NAN), "fauna batch-114 camp adapter gives false on non-finite point or margin exactly like the source catch")
 expect(not game._fauna_camp_at_v98(1000.0, 2000.0, 0.0) and not game._fauna_camp_at_v98(1000.0, 2000.0, -10.0), "fauna batch-114 camp adapter gives false at the camp centre for zero or negative margins")
 expect(not game._fauna_call_camp_v114(prod_camp_b114, 1130.0, 2000.0, 120.0) and game._fauna_call_camp_v114(prod_camp_b114, 1130.0, 2000.0, 150.0), "fauna batch-114 camp helper passes the source margin to the production adapter at 130 m")
 expect(game._fauna_call_camp_v114(legacy_false_b114, 1130.0, 2000.0, 150.0) == false and game._fauna_call_camp_v114(legacy_true_b114, 1130.0, 2000.0, 120.0) == true and game._fauna_call_camp_v114(Callable(), 1000.0, 2000.0, 120.0) == null and game._fauna_call_camp_v114(legacy_bad_b114, 1000.0, 2000.0, 120.0) == null, "fauna batch-114 camp helper keeps the legacy two-argument contract for other callables and fails closed on invalid or non-bool results")
 game.bandit_camps.append("text")
 game.bandit_camps.append({"x": "bad", "z": 2000.0})
 game.bandit_camps.append({"x": 1000.0})
 game.bandit_camps.append({"x": INF, "z": 2000.0})
 expect(game._fauna_camp_at_v98(1000.0, 2000.0), "fauna batch-114 camp adapter skips malformed retained records individually and still finds the valid camp")
 game.bandit_camps.append(game._make_bandit_camp_record(5000.0, 5000.0, Vector2(5010.0, 5010.0)))
 expect(game._fauna_camp_at_v98(5050.0, 5000.0, 120.0) and not game._fauna_camp_at_v98(3000.0, 3000.0, 150.0), "fauna batch-114 camp adapter finds any retained camp and gives false far from every retained camp")
 game.bandit_camps.append({"x": 3000, "z": 2000})
 expect(game._fauna_camp_at_v98(3050.0, 2000.0, 120.0), "fauna batch-114 camp adapter accepts integer camp coordinates in retained records")
 game.bandit_camps.clear()
 expect(not game._fauna_camp_at_v98(1000.0, 2000.0) and not game._fauna_camp_at_v98(1000.0, 2000.0, 150.0), "fauna batch-114 camp adapter returns to the empty-list false result after the retained camps are cleared")
 expect(game.get_child_count() == children_before_b114 and game.bandit_camps.is_empty() and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna batch-114 camp exercise restores the retained camp list leaving every switch off with no nodes added")

 # Batch 115 (FAUNA pop/city_wall_r production defaults):
 # _fauna_live_tick_v97 now supplies pop from preset_pop
 # (source S.pop; PRESETS.medium 0.7) and city_wall_r
 # 210.0 (source CITY_WR default, CITY_DR=60 pairing)
 # when the containers supply neither, instead of the
 # hard-coded 1.0/0.0. Containers-supplied values win
 # exactly; invalid supplied values still return {}
 # before any effect; a non-finite or negative
 # preset_pop falls back to 1.0. Downstream spawn-pop
 # factor and vis consumers are already proven in
 # batches 70/74; this block proves the supply/default
 # seam itself through the threaded persistent state.
 var children_before_b115: int = game.get_child_count()
 var parent_b115 := Node3D.new()
 var saved_preset_pop_b115: float = game.preset_pop
 var saved_player_pos_b115: Vector3 = game.player.position
 var saved_player_vel_b115: Vector3 = game.player.velocity
 game.player.velocity = Vector3.ZERO
 game._fauna_live_state_v97 = {}
 var cont1_b115: Dictionary = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 game._fauna_live_containers_v97 = cont1_b115
 var tick1_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop1_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 var wall1_b115: float = float(game._fauna_live_state_v97.get("city_wall_r", -9.0))
 expect(not tick1_b115.is_empty() and is_equal_approx(saved_preset_pop_b115, 0.7) and is_equal_approx(pop1_b115, 0.7) and is_equal_approx(wall1_b115, 210.0) and not cont1_b115.has("pop") and not cont1_b115.has("city_wall_r"), "fauna batch-115 live tick with neither containers key supplies preset_pop 0.7 and city wall 210 without writing the keys into the containers")
 game.preset_pop = 0.35
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 var tick2_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop2_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 expect(not tick2_b115.is_empty() and is_equal_approx(pop2_b115, 0.35), "fauna batch-115 lowered preset_pop 0.35 is supplied as the live tick pop instead of the old hard-coded 1.0")
 expect(is_equal_approx(game._fauna_pop_v70(pop2_b115), 0.6), "fauna batch-115 supplied preset_pop below the source 0.5 threshold feeds the spawn-pop factor 0.6")
 game.preset_pop = 0.7
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 var tick3_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop3_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 expect(not tick3_b115.is_empty() and is_equal_approx(pop3_b115, 0.7) and is_equal_approx(game._fauna_pop_v70(pop3_b115), 1.0), "fauna batch-115 restored preset_pop 0.7 is supplied and feeds the spawn-pop factor 1.0 at or above the source threshold")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "pop": 0.9}
 var tick4_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop4_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 var wall4_b115: float = float(game._fauna_live_state_v97.get("city_wall_r", -9.0))
 expect(not tick4_b115.is_empty() and is_equal_approx(pop4_b115, 0.9) and is_equal_approx(wall4_b115, 210.0), "fauna batch-115 containers-supplied pop 0.9 wins over preset_pop while the absent city_wall_r still defaults to 210")
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "city_wall_r": 150.0}
 var tick5_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop5_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 var wall5_b115: float = float(game._fauna_live_state_v97.get("city_wall_r", -9.0))
 expect(not tick5_b115.is_empty() and is_equal_approx(wall5_b115, 150.0) and is_equal_approx(pop5_b115, 0.7), "fauna batch-115 containers-supplied city_wall_r 150 wins over the 210 default while the absent pop still defaults to preset_pop")
 game.preset_pop = 0.0
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 var tick6_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop6_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 expect(not tick6_b115.is_empty() and is_equal_approx(pop6_b115, 0.0) and is_equal_approx(game._fauna_pop_v70(pop6_b115), 0.6), "fauna batch-115 preset_pop zero is a valid supplied pop and feeds the spawn-pop factor 0.6")
 game.preset_pop = -1.0
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 var tick7_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop7_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 expect(not tick7_b115.is_empty() and is_equal_approx(pop7_b115, 1.0), "fauna batch-115 negative preset_pop falls back to pop 1.0 instead of poisoning the tick")
 game.preset_pop = INF
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true}
 var tick8_b115: Dictionary = game._fauna_live_tick_v97(0.01, {})
 var pop8_b115: float = float(game._fauna_live_state_v97.get("pop", -9.0))
 expect(not tick8_b115.is_empty() and is_equal_approx(pop8_b115, 1.0), "fauna batch-115 infinite preset_pop falls back to pop 1.0 instead of poisoning the tick")
 game.preset_pop = saved_preset_pop_b115
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "pop": -1.0}
 expect(game._fauna_live_tick_v97(0.01, {}).is_empty(), "fauna batch-115 containers-supplied negative pop still returns empty before any effect")
 expect(is_equal_approx(float(game._fauna_live_state_v97.get("pop", -9.0)), 1.0), "fauna batch-115 invalid supplied pop leaves the threaded persistent state pop untouched")
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "pop": "bad"}
 expect(game._fauna_live_tick_v97(0.01, {}).is_empty(), "fauna batch-115 containers-supplied non-numeric pop still returns empty before any effect")
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "city_wall_r": -1.0}
 expect(game._fauna_live_tick_v97(0.01, {}).is_empty(), "fauna batch-115 containers-supplied negative city_wall_r still returns empty before any effect")
 expect(is_equal_approx(float(game._fauna_live_state_v97.get("city_wall_r", -9.0)), 210.0), "fauna batch-115 invalid supplied city_wall_r leaves the threaded persistent state wall untouched at the 210 default")
 game._fauna_live_containers_v97 = {"parent": parent_b115, "prod_wolves": [], "live_list": [], "groups": [], "live_map": {}, "villages": villages_b105, "roads": far_road_b98, "manage_plan": empty_plan_b105.duplicate(), "world_lists_loaded_v98": true, "city_wall_r": "bad"}
 expect(game._fauna_live_tick_v97(0.01, {}).is_empty(), "fauna batch-115 containers-supplied non-numeric city_wall_r still returns empty before any effect")
 game.preset_pop = saved_preset_pop_b115
 game.player.position = saved_player_pos_b115
 game.player.velocity = saved_player_vel_b115
 game._fauna_live_state_v97 = {}
 game._fauna_live_containers_v97 = {}
 parent_b115.free()
 expect(game.get_child_count() == children_before_b115 and is_equal_approx(game.preset_pop, saved_preset_pop_b115) and game.enable_fauna_live_loop_v97 == false and game.enable_bandit_camps == false and game.enable_wolf_ai == false and game.enable_weather == false and game.renderer_preset_apply_enabled == false, "fauna batch-115 defaults exercise restores preset_pop and the player leaving every switch off with no nodes added")

 print("ANDROID_BASE_SMOKE failures=", failures)
 quit(1 if failures else 0)
