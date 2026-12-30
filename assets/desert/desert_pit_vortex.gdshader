shader_type spatial;
render_mode cull_back;

uniform float speed = 1.65;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float spin = TIME * speed;
	// Sharp swirling violet-black vortex spiraling into abyssal center
	float swirl1 = sin(angle * 5.0 + (1.0 - clamp(r, 0.0, 1.0)) * 12.0 - spin * 2.4);
	float swirl2 = cos(angle * 4.0 + r * 8.5 - spin * 1.6);
	float arm = smoothstep(-0.10, 0.70, swirl1 * 0.65 + swirl2 * 0.35);
	float core_dark = smoothstep(0.14, 0.76, r);
	vec3 void_col = vec3(0.015, 0.005, 0.035);
	vec3 deep_purple = vec3(0.15, 0.03, 0.29);
	vec3 bright_purple = vec3(0.46, 0.14, 0.72);
	vec3 col = mix(void_col, mix(deep_purple, bright_purple, arm), core_dark);
	float rim = smoothstep(0.84, 0.99, r);
	col = mix(col, vec3(0.08, 0.02, 0.16), rim);
	ALBEDO = col;
	EMISSION = mix(void_col, bright_purple * 0.20, arm * core_dark);
	ROUGHNESS = 0.55;
}
