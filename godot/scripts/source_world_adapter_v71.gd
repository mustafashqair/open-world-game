extends RefCounted

const SourceWorldHeightV71 = preload("res://scripts/source_world_mountain_v64.gd")
const SourceRoadClearanceV71 = preload("res://scripts/source_world_road_clearance_v67.gd")
const SOURCE_WORLD_REGIONS_V71 := "res://data/source_world_regions_v62.json"
var _source_world_height_v71 = null
var _source_road_clearance_v71: Dictionary = {}

func source_world_sample_v71(x: float, z: float, enabled: bool = false) -> Dictionary:
 if not enabled: return {"ok":false,"error":"disabled"}
 if not is_finite(x) or not is_finite(z): return {"ok":false,"error":"invalid coordinates"}
 if _source_world_height_v71 == null:
  var candidate = SourceWorldHeightV71.new()
  if not candidate.configure_from_file(SOURCE_WORLD_REGIONS_V71): return {"ok":false,"error":"source region data unavailable"}
  _source_world_height_v71 = candidate
 return {"ok":true,"region":_source_world_height_v71.query(x,z),"base_height_m":_source_world_height_v71.height(x,z)}

func source_trunk_clearance_v71(enabled: bool = false) -> Dictionary:
 if not enabled: return {"ok":false,"error":"disabled"}
 if _source_road_clearance_v71.is_empty():
  var result:Dictionary = SourceRoadClearanceV71.new().build_source_trunk_clearance(SOURCE_WORLD_REGIONS_V71)
  if not result.get("ok",false): return result
  _source_road_clearance_v71 = result
 return _source_road_clearance_v71.duplicate(true)

