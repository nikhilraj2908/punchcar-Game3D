shader_type sky;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, -0.25, 1.0);
	vec3 zenith = vec3(0.115, 0.088, 0.225);
	vec3 mid_sky = vec3(0.255, 0.240, 0.415);
	vec3 horizon = vec3(0.415, 0.425, 0.585);
	vec3 mist_low = vec3(0.215, 0.225, 0.345);

	vec3 col = mix(horizon, mid_sky, smoothstep(0.0, 0.34, h));
	col = mix(col, zenith, smoothstep(0.28, 0.86, h));
	if (h < 0.0) {
		col = mix(horizon, mist_low, clamp(-h * 4.5, 0.0, 1.0));
	}

	// Soft ghostly twilight clouds (cheap 2-wave pattern, zero heavy FBM)
	vec2 sky_uv = dir.xz / max(dir.y + 0.28, 0.14);
	float w1 = sin(sky_uv.x * 0.85 + TIME * 0.015) * cos(sky_uv.y * 0.72 - TIME * 0.01);
	float w2 = sin((sky_uv.x + sky_uv.y) * 1.45 - TIME * 0.02);
	float cloud = smoothstep(0.15, 0.85, w1 * 0.6 + w2 * 0.4) * smoothstep(0.02, 0.26, h) * (1.0 - smoothstep(0.55, 0.92, h));
	col = mix(col, vec3(0.365, 0.345, 0.535), cloud * 0.35);

	// Soft pale moon halo behind the spooky sky
	vec3 moon_dir = normalize(vec3(-0.38, 0.32, -0.87));
	float m_dot = max(dot(dir, moon_dir), 0.0);
	float halo = pow(m_dot, 18.0) * 0.24;
	float disc = smoothstep(0.9965, 0.9978, m_dot) * 0.55;
	col += vec3(0.76, 0.80, 0.98) * (halo + disc);

	COLOR = col;
}
