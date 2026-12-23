extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func expect(ok: bool, label: String) -> void:
 if ok: print("PASS ",label)
 else: failures += 1; push_error(label)
func ray(game: Node3D, point: Vector3) -> Dictionary:
 return game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*100,point-Vector3.UP*100,1,[game.player.get_rid()]))
func run() -> void:
 var game = load("res://scenes/main.tscn").instantiate()
 game.enable_source_chunk_stream_v84=true
 root.add_child(game)
 await physics_frame
 expect(game.has_node("SourceChunkStreamV84") and not game.has_node("SampledTerrain"), "stream replaces rendered sampled mesh only with flag on")
 if not game.has_node("SourceChunkStreamV84"): quit(1); return
 var stream = game.get_node("SourceChunkStreamV84")
 var home: Vector2i = stream.center
 expect(stream.live.size()==9 and stream.live[home].res==32,"nine spawn tiles at LOD 32")
 var spawn := Vector3(0,0,110)
 var ground := ray(game,spawn)
 expect(ground.has("position") and absf(float(ground.get("position",Vector3.INF).y)-game._sampled_city_height(0,110)) < 0.25,"spawn ray hits streamed city ground within 25 cm of old field")
 var lock_y:float=game._terrain_height(10.0,-20.0)
 expect(is_equal_approx(lock_y,game._sampled_city_height(10.0,-20.0)),"city placement height unchanged")
 var outer := Vector3(512,0,2048)
 var world: Vector2 = Vector2(outer.x,outer.z)+stream.source_origin
 var ref:Dictionary=game._source_world_adapter_v71.source_world_sample_v71(world.x,world.y,true)
 expect(ref.ok and is_equal_approx(game._terrain_height(outer.x,outer.z),ref.base_height_m),"exterior uses source height at translated coordinates")
 game.set_physics_process(false)
 stream.tick(0.25,outer)
 expect(stream.live.size()==2 and not stream.live.has(home) and stream.center==stream.cell_at(outer),"boundary jump unloads old tiles and builds two at next tick")
 for i in 21: stream.tick(0.25,outer)
 expect(stream.live.size()==37,"V84 circular radius 3 queue converges to 37 chunks")
 # Batch 21 (#11 slice 4): preset view -> stream radius, gated.
 expect(int(stream.radius_tiles)==3,"batch 21 default stream radius stays 3 tiles")
 game.renderer_preset_apply_enabled=false
 game.preset_view=4
 game._apply_preset_to_render_nodes()
 expect(int(stream.radius_tiles)==3,"batch 21 switch OFF at view 4 leaves stream radius at 3")
 game.renderer_preset_apply_enabled=true
 game._apply_preset_to_render_nodes()
 expect(int(stream.radius_tiles)==4,"batch 21 switch ON maps preset view 4 to stream radius 4")
 stream.reschedule(stream.center)
 var edge_cell: Vector2i = stream.center + Vector2i(4,0)
 var edge_queued := false
 for entry in stream.queue:
  if entry.get("cell", Vector2i(999999,999999)) == edge_cell: edge_queued = true
 expect(edge_queued,"batch 21 radius 4 reschedule queues the +4 edge cell")
 stream.pump(64)
 expect(stream.live.has(edge_cell),"batch 21 radius 4 pump builds the +4 edge cell")
 game.preset_view=3
 game._apply_preset_to_render_nodes()
 expect(int(stream.radius_tiles)==3,"batch 21 switch ON maps preset view 3 back to stream radius 3")
 game.renderer_preset_apply_enabled=false
 await physics_frame
 await physics_frame
 var hit := ray(game,outer)
 expect(hit.has("collider") and hit.get("collider").get_parent()==stream,"exterior ray hits streamed terrain collider")
 var edge_a: float=stream.edge_height(128,12,Vector2(0,0),Vector2(128,128),32,3,32)
 var edge_b: float=stream.edge_height(128,12,Vector2(128,0),Vector2(256,128),0,3,32)
 expect(is_equal_approx(edge_a,edge_b),"adjacent shared border evaluates identically")
 print("SOURCE_CHUNK_STREAM_SMOKE failures=",failures)
 quit(1 if failures else 0)
