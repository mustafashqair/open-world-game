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
 print("ANDROID_BASE_SMOKE failures=", failures)
 quit(1 if failures else 0)
