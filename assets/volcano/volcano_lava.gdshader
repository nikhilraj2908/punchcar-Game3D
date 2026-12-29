shader_type spatial;
render_mode cull_disabled;

uniform vec3 crust_color : source_color = vec3(0.05, 0.015, 0.012);
uniform vec3 hot_crust : source_color = vec3(0.24, 0.032, 0.014);
uniform vec3 magma_color : source_color = vec3(0.90, 0.22, 0.02);
uniform vec3 ember_color : source_color = vec3(1.0, 0.74, 0.16);
varying vec3 world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = rot * p * 2.03 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	mat2 pre_rot = mat2(vec2(0.866, -0.5), vec2(0.5, 0.866));
	vec2 p = pre_rot * (world_pos.xz * 0.036);
	float t = TIME * 0.08;
	vec2 warp = vec2(fbm(p + vec2(t, -t * 0.6)), fbm(p + vec2(5.2 - t * 0.5, 1.3 + t)));
	float ridge = 1.0 - abs(fbm(p * 1.35 + warp * 1.45) * 2.0 - 1.0);
	float vein = pow(clamp(ridge, 0.0, 1.0), 5.2);
	float pool = smoothstep(0.60, 0.88, fbm(p * 0.62 + warp * 0.85));
	float heat = clamp(max(vein, pool * 0.55), 0.0, 1.0);
	float core = smoothstep(0.72, 0.96, heat);

	vec3 col = mix(crust_color, hot_crust, smoothstep(0.20, 0.52, heat));
	col = mix(col, magma_color, smoothstep(0.45, 0.78, heat));
	col = mix(col, ember_color, core);

	ALBEDO = col;
	EMISSION = magma_color * smoothstep(0.45, 0.86, heat) * 0.85 + ember_color * core * 1.55;
	ROUGHNESS = mix(0.88, 0.35, heat);
	METALLIC = 0.06;
}
