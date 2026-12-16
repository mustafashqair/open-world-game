extends RefCounted
const WS := preload("res://town_exam/weather_save.gd")
const DC := preload("res://town_exam/day_cycle.gd")
const T := preload("res://tests/town_exam/t.gd")

func _w(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()

func run() -> int:
	var t := T.new("save_daycycle")
	var dir := OS.get_user_data_dir() + "/town_exam"
	DirAccess.make_dir_recursive_absolute(dir)
	var src := dir + "/partial.json"
	_w(src, '{"weather":{"rain":0.7,"aurora_x":5},"mystery":{"a":1,"b":[1,2]}}')
	var a := WS.new()
	t.ok(a.load_file(src), "partial_accepted", "repairs=%s extra=%s" % [a.repairs, a.extra])
	t.ok(a.data.weather.rain == 0.7 and a.data.weather.fog == 0.2 and a.data.weather.kind == "clear" and a.data.time.day_fraction == 0.3, "merged_with_defaults", str(a.data))
	var p1 := dir + "/rt1.json"; var p2 := dir + "/rt2.json"
	t.ok(a.save_file(p1) == "", "save1")
	var b := WS.new(); b.load_file(p1); t.ok(b.save_file(p2) == "", "save2")
	var c := WS.new(); c.load_file(p2); var p3 := dir + "/rt3.json"; c.save_file(p3)
	var s1 := FileAccess.get_file_as_string(p1); var s2 := FileAccess.get_file_as_string(p2); var s3 := FileAccess.get_file_as_string(p3)
	t.ok(s1 == s2 and s2 == s3, "roundtrip_twice_byte_identical", "len=%d sha1=%s sha2=%s" % [s1.length(), s1.sha256_text().substr(0, 12), s2.sha256_text().substr(0, 12)])
	var parsed: Dictionary = JSON.parse_string(s2)
	t.ok(parsed.weather.has("aurora_x") and parsed.has("mystery") and parsed.mystery.b == [1.0, 2.0], "unknown_keys_preserved", JSON.stringify(parsed))
	# invalid known values are repaired, not crash
	var d := WS.new(); d.load_text('{"weather":{"rain":"lots","fog":7,"kind":"lava"},"time":5}')
	t.ok(d.loaded_ok and d.data.weather.rain == 0.0 and d.data.weather.fog == 0.2 and d.repairs.size() == 4, "invalid_values_repaired", str(d.repairs))
	# unparsable source: no overwrite
	var bad := dir + "/bad.json"; _w(bad, "{not json"); var before := FileAccess.get_file_as_string(bad)
	print("EXPECT_ERR Parse JSON failed")
	var e := WS.new(); var okl := e.load_file(bad); var r := e.save_file(bad, bad)
	t.ok(not okl and r == "refuse_overwrite_unparsed_source" and FileAccess.get_file_as_string(bad) == before, "garbage_not_overwritten", "load=%s save=%s" % [okl, r])
	# newer version: read-only
	var fut := dir + "/future.json"; _w(fut, '{"version":9,"weather":{"rain":0.5}}')
	var f := WS.new(); f.load_file(fut); var r2 := f.save_file(fut, fut)
	t.ok(f.read_only and r2 == "refuse_overwrite_newer_version", "newer_version_read_only", r2)
	# night save restores saved time, not current run time
	var dc := DC.new(true, func(p): return p)
	var night_sim_t := (0.92 - 0.30) * DC.PERIOD
	var g := WS.new(); g.data.time.day_fraction = snappedf(dc.day_fraction(night_sim_t), 0.000001); g.data.weather.kind = "storm"; g.data.weather.rain = 0.9
	var np := dir + "/night.json"; g.save_file(np)
	var h := WS.new(); h.load_file(np)
	var dc2 := DC.new(true, func(p): return p); dc2.start_fraction = h.data.time.day_fraction
	t.ok(absf(dc2.day_fraction(0.0) - 0.92) < 1e-5 and h.data.weather.kind == "storm" and h.data.weather.rain == 0.9, "night_save_restore", "restored_fraction=%.6f kind=%s rain=%.2f" % [dc2.day_fraction(0.0), h.data.weather.kind, h.data.weather.rain])

	# day cycle OFF: legacy values bit-exact at all times, no EXR load
	var loads := [0]
	var off := DC.new(false, func(p): loads[0] += 1; return p)
	var drift := 0
	for i in 2000:
		var st := i * 0.5
		if off.sun_energy(st) != DC.LEGACY_SUN_ENERGY or off.sun_pitch_deg(st) != DC.LEGACY_SUN_PITCH_DEG or off.day_fraction(st) != off.start_fraction: drift += 1
	t.ok(drift == 0 and loads[0] == 0 and off.exr_loads == 0, "off_no_drift_no_exr", "drift=%d exr_loader_calls=%d" % [drift, loads[0]])
	# ON: fraction from sim time, smooth energy
	var on := DC.new(true, func(p): loads[0] += 1; return p)
	t.ok(loads[0] == 2, "on_loads_two_exr", "exr_loader_calls=%d" % loads[0])
	t.ok(absf(on.day_fraction(450.0) - fposmod(0.30 + 0.5, 1.0)) < 1e-9 and absf(on.day_fraction(900.0) - 0.30) < 1e-9, "on_fraction_from_sim_time", "f(450)=%.4f f(900)=%.4f" % [on.day_fraction(450.0), on.day_fraction(900.0)])
	var noon_t := (0.5 - 0.30) * DC.PERIOD; var mid_t := (1.0 - 0.30) * DC.PERIOD
	t.ok(on.sun_energy(noon_t) > on.sun_energy(mid_t) * 5.0 and on.sun_pitch_deg(noon_t) < -74.9, "on_noon_bright_midnight_dark", "E_noon=%.3f E_mid=%.3f pitch_noon=%.2f" % [on.sun_energy(noon_t), on.sun_energy(mid_t), on.sun_pitch_deg(noon_t)])
	var max_de := 0.0; var prev := on.sun_energy(0.0)
	for i in range(1, 900 * 60):
		var e2 := on.sun_energy(i / 60.0); max_de = maxf(max_de, absf(e2 - prev)); prev = e2
	t.ok(max_de < 0.002, "on_energy_smooth", "max_delta_per_step=%.6f" % max_de)
	# real EXR files present? (only meaningful if the assets were copied in)
	for p in DC.EXR_PATHS:
		print("  exr %s exists=%s size=%d" % [p, FileAccess.file_exists(p), FileAccess.get_file_as_bytes(p).size() if FileAccess.file_exists(p) else -1])
	return t.done()
