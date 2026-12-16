## Partial-save loader/saver for weather + time-of-day.
## Accept rules: JSON object; version absent(=1) or <= CURRENT_VERSION; each KNOWN key is used only if its
## type/range is valid (else default + recorded in `repairs`); UNKNOWN keys are preserved verbatim.
## Overwrite rules: never overwrite if the source failed to parse, or came from a newer version (read_only),
## and always write atomically (tmp -> re-parse verify -> rename).
extends RefCounted

const CURRENT_VERSION := 1
const DEFAULTS := {
	"weather": {"kind": "clear", "rain": 0.0, "fog": 0.2, "wind": 0.3, "cloud": 0.4},
	"time": {"day_fraction": 0.30, "day": 1},
}
const RANGES := {"rain": [0.0, 1.0], "fog": [0.0, 1.0], "wind": [0.0, 1.0], "cloud": [0.0, 1.0], "day_fraction": [0.0, 1.0]}
const KINDS := ["clear", "cloudy", "rain", "storm", "fog"]

var data: Dictionary = {}
var extra: Dictionary = {}   # unknown keys: "top" -> {...}, "<section>" -> {...}
var repairs: Array = []
var loaded_ok := false
var read_only := false
var error := ""

func _init() -> void:
	data = DEFAULTS.duplicate(true)

func _valid(section: String, key: String, v) -> bool:
	var dv = DEFAULTS[section][key]
	if typeof(dv) == TYPE_STRING:
		return typeof(v) == TYPE_STRING and (key != "kind" or v in KINDS)
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT: return false
	if is_nan(float(v)): return false
	if RANGES.has(key):
		return float(v) >= RANGES[key][0] and float(v) <= RANGES[key][1]
	return float(v) >= 1.0

func load_text(txt: String) -> bool:
	data = DEFAULTS.duplicate(true); extra = {}; repairs = []; loaded_ok = false; read_only = false; error = ""
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		error = "not_a_json_object"; return false
	var ver: int = int(parsed.get("version", 1)) if (typeof(parsed.get("version", 1)) in [TYPE_INT, TYPE_FLOAT]) else -1
	if ver < 1:
		error = "bad_version"; return false
	if ver > CURRENT_VERSION:
		read_only = true
	for k in parsed.keys():
		if k == "version": continue
		if DEFAULTS.has(k) and typeof(parsed[k]) == TYPE_DICTIONARY:
			for sk in parsed[k].keys():
				if DEFAULTS[k].has(sk):
					if _valid(k, sk, parsed[k][sk]):
						var dv = DEFAULTS[k][sk]
						data[k][sk] = int(parsed[k][sk]) if typeof(dv) == TYPE_INT else (float(parsed[k][sk]) if typeof(dv) == TYPE_FLOAT else parsed[k][sk])
					else:
						repairs.append("%s.%s" % [k, sk])
				else:
					if not extra.has(k): extra[k] = {}
					extra[k][sk] = parsed[k][sk]
		elif DEFAULTS.has(k):
			repairs.append(k)
		else:
			if not extra.has("top"): extra["top"] = {}
			extra["top"][k] = parsed[k]
	loaded_ok = true
	return true

func to_text() -> String:
	var out: Dictionary = {"version": CURRENT_VERSION}
	for k in data.keys():
		out[k] = data[k].duplicate(true)
		if extra.has(k):
			for sk in extra[k].keys(): out[k][sk] = extra[k][sk]
	if extra.has("top"):
		for k in extra["top"].keys(): out[k] = extra["top"][k]
	return JSON.stringify(out, "  ", true)

func load_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		error = "missing"; return false
	return load_text(FileAccess.get_file_as_string(path))

## Returns "" on success or a reason string.
func save_file(path: String, original_path: String = "") -> String:
	if path == original_path and original_path != "":
		if not loaded_ok: return "refuse_overwrite_unparsed_source"
		if read_only: return "refuse_overwrite_newer_version"
	var txt := to_text()
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return "open_failed"
	f.store_string(txt); f.close()
	if typeof(JSON.parse_string(FileAccess.get_file_as_string(tmp))) != TYPE_DICTIONARY:
		DirAccess.remove_absolute(tmp); return "verify_failed"
	var err := DirAccess.rename_absolute(tmp, path)
	return "" if err == OK else "rename_failed_%d" % err
