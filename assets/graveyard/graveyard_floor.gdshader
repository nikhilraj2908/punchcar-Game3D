shader_type spatial;
render_mode cull_back;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 ap = abs(p);

	// Playable enclosure is 224 x 168 ([-112..112] x [-84..84]).
	bool in_arena = (ap.x <= 112.2 && ap.y <= 84.2);

	// 1. Moody checkered haunted blue-teal cemetery grass inside playable yard
	vec2 grass_cell = floor(p / 7.5);
	float grass_chk = mod(grass_cell.x + grass_cell.y, 2.0);
	float grass_rnd = hash21(grass_cell) * 0.025;
	vec3 grass_a = vec3(0.058, 0.155, 0.220) + grass_rnd;
	vec3 grass_b = vec3(0.082, 0.205, 0.278) + grass_rnd;
	vec3 col = mix(grass_a, grass_b, grass_chk);

	// Dark moonlit hillside turf immediately beyond the perimeter fence
	float outer_blend = smoothstep(109.5, 113.5, max(ap.x, ap.y * (112.0 / 84.0)));
	float outer_wave = sin(p.x * 0.04) * cos(p.y * 0.04) * 0.5 + 0.5;
	vec3 hill_col = mix(vec3(0.070, 0.115, 0.195), vec3(0.110, 0.155, 0.245), outer_wave);
	col = mix(col, hill_col, outer_blend);
	float rough = 0.90;

	// 2. Outer asphalt cemetery loop road (between grass quadrants and perimeter walls)
	float d_road_out = length(max(ap - vec2(96.0, 68.0), 0.0)) - 12.0;
	float d_road_in = length(max(ap - vec2(72.0, 44.0), 0.0)) - 12.0;
	float on_loop = (1.0 - smoothstep(-0.35, 0.35, d_road_out)) * smoothstep(-0.35, 0.35, d_road_in);

	if (on_loop > 0.01 && in_arena) {
		float road_rnd = (hash21(floor(p * 1.4)) - 0.5) * 0.018;
		vec3 asphalt = vec3(0.125, 0.148, 0.205) + road_rnd;
		float road_mid = length(max(ap - vec2(84.0, 56.0), 0.0)) - 12.0;
		float dash_mask = 0.0;
		if (ap.x < 82.0) {
			dash_mask = step(0.5, fract(p.x / 10.0));
		} else if (ap.y < 54.0) {
			dash_mask = step(0.5, fract(p.y / 10.0));
		}
		float stripe = (1.0 - smoothstep(0.28, 0.58, abs(road_mid))) * dash_mask;
		float curb_out = 1.0 - smoothstep(0.0, 0.95, abs(d_road_out));
		float curb_in = 1.0 - smoothstep(0.0, 0.95, abs(d_road_in));
		vec3 road_col = mix(asphalt, vec3(0.52, 0.56, 0.66), stripe * 0.80);
		road_col = mix(road_col, vec3(0.28, 0.32, 0.40), clamp(curb_out + curb_in, 0.0, 1.0));
		col = mix(col, road_col, on_loop);
		rough = mix(rough, 0.78, on_loop);
	}

	// 3. Central chamfered cobblestone plaza + 4-way cross avenues
	float d_arm_z = max(ap.x - 9.0, ap.y - 57.0);
	float d_arm_x = max(ap.y - 9.0, ap.x - 85.0);
	float d_cross = min(length(max(ap - vec2(26.0, 20.0), 0.0)) - 8.0, min(d_arm_z, d_arm_x));
	float on_stone = 1.0 - smoothstep(-0.35, 0.35, d_cross);

	if (on_stone > 0.01 && in_arena) {
		vec2 tile_uv = p / 5.4;
		vec2 tile_id = floor(tile_uv);
		vec2 tile_f = fract(tile_uv);
		float joint = min(min(tile_f.x, 1.0 - tile_f.x), min(tile_f.y, 1.0 - tile_f.y));
		float grout = 1.0 - smoothstep(0.025, 0.065, joint);
		float t_var = (hash21(tile_id) - 0.5) * 0.045;
		vec3 stone_lit = vec3(0.255, 0.285, 0.360) + t_var;
		vec3 stone_grout = vec3(0.145, 0.168, 0.220);
		vec3 stone_col = mix(stone_lit, stone_grout, grout);
		float curb = 1.0 - smoothstep(0.0, 1.25, abs(d_cross));
		stone_col = mix(stone_col, vec3(0.35, 0.38, 0.47), curb * 0.85);
		col = mix(col, stone_col, on_stone);
		rough = mix(rough, mix(0.74, 0.90, grout), on_stone);
	}

	// Distance horizon mist blend
	float mist = smoothstep(145.0, 340.0, length(p));
	col = mix(col, vec3(0.185, 0.195, 0.310), mist * 0.85);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.02;
	SPECULAR = 0.22;
}
