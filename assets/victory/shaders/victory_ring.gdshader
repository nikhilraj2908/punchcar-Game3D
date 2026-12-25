shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec4 ring_color : source_color = vec4(1.0, 0.80, 0.14, 1.0);
uniform vec4 accent_color : source_color = vec4(0.14, 0.86, 1.0, 1.0);
uniform float brightness = 1.0;
uniform float contrast_dark = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float spotlight = pow(max(0.0001, 1.0 - r), 2.1) * 0.42;
	float wave1 = fract(TIME * 0.48);
	float wave2 = fract(TIME * 0.48 + 0.5);
	float r1 = smoothstep(0.06, 0.0, abs(r - (0.30 + wave1 * 0.66))) * (1.0 - wave1);
	float r2 = smoothstep(0.06, 0.0, abs(r - (0.30 + wave2 * 0.66))) * (1.0 - wave2);
	float rim = smoothstep(0.045, 0.0, abs(r - 0.64)) * 0.72;
	float alpha_glow = clamp(spotlight + rim + (r1 + r2) * 0.65, 0.0, 0.88);
	vec3 col = mix(ring_color.rgb, accent_color.rgb, r2 * 0.55) * brightness;
	if (contrast_dark > 0.01) {
		float halo_ring = smoothstep(0.12, 0.0, abs(r - 0.64)) * contrast_dark * 0.55;
		col = mix(vec3(0.05, 0.12, 0.24), col, clamp((rim + spotlight) * 1.4, 0.0, 1.0));
		alpha_glow = max(alpha_glow, halo_ring);
	}
	ALBEDO = col;
	ALPHA = alpha_glow;
}
