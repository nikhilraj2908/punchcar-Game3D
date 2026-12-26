shader_type spatial;
render_mode cull_back;

uniform vec3 deep_color : source_color = vec3(0.035, 0.175, 0.34);
uniform vec3 shallow_color : source_color = vec3(0.09, 0.44, 0.64);
uniform vec3 crest_color : source_color = vec3(0.68, 0.90, 1.0);
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * 0.045;
	float w1 = sin(uv.x * 2.3 + TIME * 1.15) * cos(uv.y * 1.9 - TIME * 0.95);
	float w2 = sin((uv.x + uv.y) * 3.1 - TIME * 1.6);
	float wave = clamp((w1 + w2 * 0.5) * 0.35 + 0.5, 0.0, 1.0);
	float crest = smoothstep(0.76, 0.96, wave);
	vec3 col = mix(deep_color, shallow_color, wave * 0.72);
	col = mix(col, crest_color, crest * 0.28);
	ALBEDO = col;
	ROUGHNESS = 0.28;
	METALLIC = 0.12;
}
