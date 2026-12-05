extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func require(check: bool, message: String) -> bool:
 if not check:
  printerr("FAIL: ",message)
  quit(1)
 return check
func run() -> void:
 print("STAGE scene load")
 var scene = load("res://scenes/main.tscn").instantiate()
 if not require(not scene.source_world_sample_v71(0,0).ok and not scene.source_trunk_clearance_v71().ok,"disabled by default"): return
 scene.enable_source_world_query_v71 = true
 if not require(not scene.source_world_sample_v71(INF,0).ok,"invalid coordinates fail closed"): return
 print("STAGE sample")
 var sample:Dictionary = scene.source_world_sample_v71(0,110)
 if not require(sample.ok and is_finite(sample.base_height_m) and not sample.region.is_empty(),"source terrain sample"): return
 print("STAGE roads")
 var result:Dictionary = scene.source_trunk_clearance_v71()
 if not require(result.get("ok",false),"source road generation: "+str(result.get("error",""))): return
 var roads:Array = result.route_generation.roads
 var pairs:=0
 for road in roads: pairs += road.size()/2
 if not require(roads.size()==9 and pairs==1224,"nine trunk roads and 1224 coordinate pairs; got "+str(pairs)): return
 if not require(result.region_sha256=="e707d4a0c762b9833527135585d2361671f190bb58382aee06ff122944ad292f","region fixture hash"): return
 result.route_generation.roads.clear()
 if not require(scene.source_trunk_clearance_v71().route_generation.roads.size()==9,"cache isolation"): return
 print("PASS: default disabled, invalid coordinates, terrain sample, 9 routes and ",pairs," coordinate pairs, fixture hash, cache isolation")
 scene.free()
 quit(0)
