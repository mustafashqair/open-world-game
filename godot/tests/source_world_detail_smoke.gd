extends SceneTree
const Detail = preload("res://scripts/source_chunk_detail_v84.gd")
const Stream = preload("res://scripts/source_chunk_stream_v84.gd")
const CITY := Vector2(28, -607)
var failures := 0
func _initialize() -> void: call_deferred("run")
func expect(ok: bool, label: String) -> void:
 if ok: print("PASS ", label)
 else: failures += 1; push_error(label)
func ray(point: Vector3) -> Dictionary:
 return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*30,point-Vector3.UP*30))
func run() -> void:
 var detail := Detail.new()
 var started := Time.get_ticks_msec()
 if not detail.configure(CITY): push_error("world detail configure failed"); quit(1); return
 var ms := Time.get_ticks_msec()-started
 var stats: Dictionary = detail.fields.mountain_stats()
 print("WORLD_DETAIL_BUILD msec=",ms," roads=",detail.road_count," mountain_stats=",stats)
 expect(stats.ready and stats.ranges > 0 and stats.max > 5.0 and detail.road_count > 0,"pinned roads and mountain envelope")
 var stream := Stream.new()
 root.add_child(stream)
 var mountain := Vector2.ZERO
 var rise := 0.0
 for zi in range(-48,49):
  for xi in range(-48,49):
   var x := float(xi)*100.0
   var z := float(zi)*100.0
   var m: float = detail.fields.mtn_amt(x,z)
   if m > rise: mountain=Vector2(x,z); rise=m
 expect(rise>5.0,"mountain rise exceeds 5 m in source field")
 var mlocal := mountain-CITY
 var focus := Vector3(mlocal.x,0,mlocal.y)
 stream.begin(focus,CITY,func(x:float,z:float)->float: return detail.fields.height(x+CITY.x,z+CITY.y),detail)
 await physics_frame
 await physics_frame
 var expected: float=detail.fields.height(mountain.x,mountain.y)
 var ground := ray(Vector3(focus.x,expected,focus.z))
 print("MOUNTAIN sample=",mountain," rise=",rise," field=",expected," ray=",ground.get("position"))
 expect(ground.has("position") and absf((ground.position as Vector3).y-expected)<1.0,"mountain ray hits chunk within 1 m of source at interior sample")
 var road_cell := Vector2i.ZERO
 var road_found := false
 for pl: Array in detail.fields.roads_data:
  for i in range(0, pl.size(),2):
   var p := Vector2(float(pl[i]),float(pl[i+1]))
   if p.distance_to(CITY)<900.0 or absf(p.x)>4700.0 or absf(p.y)>4700.0: continue
   var cell := Vector2i(floori(p.x/128.0),floori(p.y/128.0))
   if (detail.fields.roads_for(cell.x,cell.y,128.0).ri as PackedInt32Array).size()>20:
    road_cell=cell; road_found=true; break
  if road_found: break
 expect(road_found,"find original exterior road tile")
 var old: StaticBody3D=stream.live[stream.center].body
 stream.reschedule(road_cell)
 for i in 19: stream.pump(2)
 expect(stream.live.size()>=37 and stream.live.has(road_cell),"stream settles after move to original road")
 var road_body: StaticBody3D=stream.live[road_cell].body
 var road := road_body.get_node_or_null("ChunkRoads") as MeshInstance3D
 expect(road != null and road.mesh.get_surface_count()==1,"original road becomes a chunk mesh")
 var rocks := 0
 var cliffs := 0
 for row: Dictionary in stream.live.values():
  var rock := (row.body as Node).get_node_or_null("ChunkRocks") as MultiMeshInstance3D
  if rock != null: rocks += rock.multimesh.instance_count
  var cliff := (row.body as Node).get_node_or_null("ChunkCliffs") as MeshInstance3D
  if cliff != null: cliffs += cliff.mesh.get_surface_count()
 if road != null:
  await physics_frame
  await physics_frame
  var vertices: PackedVector3Array = road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var hits := 0
  for v: Vector3 in vertices:
   if v.x<0.1 or v.z<0.1 or v.x>127.9 or v.z>127.9: continue
   var at := road.to_global(v)
   var sample := ray(at)
   if sample.has("position") and absf(at.y-(sample.position as Vector3).y-0.12)<0.025: hits+=1
  expect(hits>5,"road vertices follow streamed collision terrain")
  print("ROAD cell=",road_cell," supported_vertices=",hits," rock_instances=",rocks," cliff_meshes=",cliffs)
 expect(rocks>0,"source surface rocks are instanced")
 expect(cliffs>0,"source cliff geometry is emitted")
 stream.reschedule(Vector2i(-35,-35)); stream.pump(1)
 await process_frame
 await process_frame
 expect(not is_instance_valid(old) and not is_instance_valid(road_body),"unloading frees old terrain and attached decor")
 print("SOURCE_WORLD_DETAIL_SMOKE failures=",failures)
 quit(1 if failures else 0)
