shader_type spatial;
render_mode cull_back;

uniform sampler2D arena_sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 arena_span = vec2(264.0, 204.0);
uniform float detail_tile = 13.0;
uniform float grain_tile = 3.2;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 arena_uv = world_pos.xz / arena_span + vec2(0.5);
	vec2 ripple_uv = world_pos.xz / detail_tile;
	vec2 grain_uv = world_pos.xz / grain_tile;

	vec3 base_sand = texture(arena_sand_tex, clamp(arena_uv, vec2(0.01), vec2(0.99))).rgb;

	// Undulating outer sand desert waves beyond arena fence
	float wave = sin(world_pos.x * 0.040 + sin(world_pos.z * 0.032) * 1.6) * 0.5 + 0.5;
	float ridge = cos(world_pos.z * 0.025 - world_pos.x * 0.018) * 0.5 + 0.5;
	vec3 outer_sand = mix(vec3(0.75, 0.53, 0.32), vec3(0.86, 0.64, 0.41), 0.62 * wave + 0.38 * ridge);

	float dist_edge = max(abs(world_pos.x) / (arena_span.x * 0.5), abs(world_pos.z) / (arena_span.y * 0.5));
	float mask_outer = smoothstep(0.88, 1.04, dist_edge);

	// Distance-faded micro-grain so close-up sand looks coarse & tactile without horizon shimmer
	float cam_dist = length(CAMERA_POSITION_WORLD - world_pos);
	float grain_fade = 1.0 - smoothstep(28.0, 95.0, cam_dist);

	vec3 g_col = texture(grain_tex, grain_uv).rgb;
	vec3 sand_mix = mix(base_sand, outer_sand, mask_outer) * 0.80;
	sand_mix *= mix(vec3(1.0), g_col, 0.72 * grain_fade + 0.18);

	// Combine medium wind-ripple normals + steep granular sand micro-normals
	vec3 n_rip = texture(detail_normal, ripple_uv).rgb;
	vec3 n_grn = texture(grain_normal, grain_uv).rgb;
	vec3 n_blend = normalize(vec3(
		(n_rip.x - 0.5) * 1.2 + (n_grn.x - 0.5) * (1.55 * grain_fade),
		(n_rip.y - 0.5) * 1.2 + (n_grn.y - 0.5) * (1.55 * grain_fade),
		0.75
	)) * 0.5 + vec3(0.5);

	ALBEDO = sand_mix;
	NORMAL_MAP = n_blend;
	NORMAL_MAP_DEPTH = mix(1.15, 1.45, grain_fade);
	float r_base = texture(detail_rough, ripple_uv).r;
	ROUGHNESS = clamp(mix(r_base, 0.96, 0.35), 0.80, 0.98);
	METALLIC = 0.01;
	SPECULAR = 0.24;
}
