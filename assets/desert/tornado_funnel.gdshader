shader_type spatial;
render_mode cull_disabled, blend_mix;

uniform float intensity = 0.7;
uniform float layer_opacity = 0.72;
uniform float twist_dir = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	// UV.y = 0 at top flare, 1 at bottom base (CylinderMesh standard UVs)
	float h_frac = 1.0 - UV.y;
	float speed = (2.4 + intensity * 3.6) * twist_dir;
	vec2 suv = vec2(UV.x * 4.0 + TIME * speed + h_frac * 2.8, h_frac * 5.0 - TIME * (1.2 + intensity * 1.8));
	float n1 = noise2(suv);
	float n2 = noise2(suv * 2.3 + vec2(3.1, -TIME * 2.1));
	float bands = smoothstep(0.22, 0.85, n1 * 0.65 + n2 * 0.35);

	// Darker gritty sand core at center/intense storm, warm golden-tan highlights on helical gusts
	vec3 dark_sand = vec3(0.46, 0.29, 0.16);
	vec3 mid_sand = vec3(0.78, 0.56, 0.33);
	vec3 sunlit_sand = vec3(0.95, 0.78, 0.53);
	vec3 col = mix(dark_sand, mix(mid_sand, sunlit_sand, bands), 0.35 + 0.65 * (1.0 - intensity * 0.35));

	float edge_fade = smoothstep(0.0, 0.14, h_frac) * (1.0 - smoothstep(0.84, 1.0, h_frac));
	ALBEDO = col;
	ALPHA = clamp(edge_fade * (0.36 + 0.64 * bands) * layer_opacity * (0.72 + 0.40 * intensity), 0.0, 0.94);
	ROUGHNESS = 0.88;
}
