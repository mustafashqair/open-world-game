extends RefCounted

# v67 composes v66's actual nine generated trunk routes with the unchanged v65
# source-road rasterizer/chamfer field. It does not add village roads or alter gameplay.
const Routes = preload("res://scripts/source_world_roads_v66.gd")
const Clearance = preload("res://scripts/source_world_mountain_road_v65.gd")
const SOURCE_COMMIT := "584c75e66a69210ffee878d0824b0cfee90d726a"
const ROUTE_SOURCE := "v50g3/code/part-000.txt:452-480; invocation:851"
const CLEARANCE_SOURCE := "v50g3/code/part-001.txt:667-677"

func build_source_trunk_clearance(region_path: String = "res://data/source_world_regions_v62.json") -> Dictionary:
	if not FileAccess.file_exists(region_path):
		return {"ok": false, "error": "source region input is missing"}
	var region_value: Variant = JSON.parse_string(FileAccess.get_file_as_string(region_path))
	if not region_value is Dictionary:
		return {"ok": false, "error": "source region input is invalid"}
	var region: Dictionary = region_value
	var generator = Routes.new()
	if not generator.configure_from_file(region_path):
		return {"ok": false, "error": "pinned source region input did not configure"}
	var generated: Dictionary = generator.generate_base_roads()
	if not bool(generated.get("ok", false)):
		return {"ok": false, "error": "source trunk-road generation failed"}
	var roads: Array = generated.get("roads", [])
	if roads.size() != 9:
		return {"ok": false, "error": "expected exactly nine generated trunk roads"}
	var builder = Clearance.new()
	var field: Dictionary = builder.build_road_clearance(
		roads,
		float(region.get("half_width", 0.0)),
		float(region.get("half_height", 0.0)),
		20.0
	)
	if field.is_empty():
		return {"ok": false, "error": "v65 clearance calculation rejected generated roads or source bounds"}
	return {
		"ok": true,
		"source_commit": SOURCE_COMMIT,
		"route_source": ROUTE_SOURCE,
		"clearance_source": CLEARANCE_SOURCE,
		"region_sha256": FileAccess.get_sha256(region_path),
		"route_generation": generated,
		"clearance": field,
		"scope": "nine_generated_trunk_roads_only",
	}
