shader_type spatial;
render_mode cull_disabled;
uniform vec4 heat_color : source_color = vec4(1.0, 0.24, 0.025, 1.0);
varying vec2 local_xz;
void vertex() {
	local_xz = VERTEX.xz;
}
void fragment() {
	float r = length(local_xz);
	float a = atan(local_xz.y, local_xz.x);
	float waves = sin(r * 0.9 - TIME * 2.2 + sin(a * 5.0 + TIME) * 1.6);
	float streaks = pow(max(0.0, sin(a * 15.0 + r * 0.24 + TIME * 0.8)), 7.0);
	float heat = smoothstep(0.72, 0.98, waves) * 0.50 + streaks * 0.25;
	ALBEDO = mix(vec3(0.009, 0.012, 0.023), heat_color.rgb, heat);
	EMISSION = heat_color.rgb * heat * 1.8;
	ROUGHNESS = 0.78;
}
