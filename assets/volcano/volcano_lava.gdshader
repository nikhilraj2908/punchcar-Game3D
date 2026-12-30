shader_type spatial;
render_mode cull_back;

uniform vec3 crust_color : source_color = vec3(0.05, 0.015, 0.012);
uniform vec3 hot_crust : source_color = vec3(0.24, 0.032, 0.014);
uniform vec3 magma_color : source_color = vec3(0.90, 0.22, 0.02);
uniform vec3 ember_color : source_color = vec3(1.0, 0.74, 0.16);
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * 0.042;
	float t = TIME * 0.24;
	float w1 = sin(p.x * 1.9 + sin(p.y * 1.5 + t) * 1.35 + t * 0.7);
	float w2 = cos(p.y * 2.3 - sin(p.x * 1.7 - t * 0.8) * 1.25 - t * 0.5);
	float ridge = 1.0 - abs(w1 * 0.55 + w2 * 0.45);
	float vein = pow(clamp(ridge, 0.0, 1.0), 4.0);
	float pool = smoothstep(0.22, 0.92, 0.5 + 0.5 * sin(p.x * 0.95 - p.y * 1.15 + t * 0.65));
	float heat = clamp(max(vein, pool * 0.52), 0.0, 1.0);
	float core = smoothstep(0.70, 0.96, heat);

	vec3 col = mix(crust_color, hot_crust, smoothstep(0.18, 0.50, heat));
	col = mix(col, magma_color, smoothstep(0.45, 0.78, heat));
	col = mix(col, ember_color, core);

	ALBEDO = col;
	EMISSION = magma_color * smoothstep(0.44, 0.86, heat) * 0.90 + ember_color * core * 1.55;
	ROUGHNESS = mix(0.86, 0.35, heat);
	METALLIC = 0.05;
}
