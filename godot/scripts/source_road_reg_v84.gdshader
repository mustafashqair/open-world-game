shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D road_texture : repeat_enable, filter_linear_mipmap, source_color;

varying vec3 v_rq;

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 a = vec2(mod(cell.x, 16.0), mod(cell.y, 16.0));
	vec2 b = vec2(mod(cell.x + 1.0, 16.0), mod(cell.y, 16.0));
	vec2 c = vec2(mod(cell.x, 16.0), mod(cell.y + 1.0, 16.0));
	vec2 d = vec2(mod(cell.x + 1.0, 16.0), mod(cell.y + 1.0, 16.0));
	return mix(mix(hash12(a), hash12(b), f.x), mix(hash12(c), hash12(d), f.x), f.y);
}

void vertex() {
	v_rq = CUSTOM0.xyz;
}

void fragment() {
	float ax = v_rq.x;
	float al = v_rq.y;
	float hw = max(v_rq.z, 0.6);
	float aa = abs(ax);

	// The source samples channels of the RTX.noise canvas texture here.
	// The Godot port uses deterministic, periodic value noise instead of a
	// generated texture; n3.r/n3.g and n4.g are independent channels.
	float n3_r = value_noise(vec2(ax * 0.3, al * 0.07));
	float n3_g = value_noise(vec2(ax * 0.3 + 13.7, al * 0.07 + 7.3));
	float n4_g = value_noise(vec2(ax * 0.9 + 29.1, al * 0.21 + 17.9));

	vec3 col = texture(road_texture, vec2(ax, al) * 0.27).rgb * (0.9 + 0.2 * n3_g);

	float edge = smoothstep(hw - 1.3, hw - 0.05, aa + (n4_g - 0.5) * 0.9 + (n3_r - 0.5) * 0.55);
	col = mix(col, col * vec3(0.92, 1.0, 0.82), smoothstep(hw - 1.6, hw - 0.4, aa));

	ALBEDO = col;
	ROUGHNESS = 0.97;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ALPHA = 1.0 - edge;
}
