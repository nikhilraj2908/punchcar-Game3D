shader_type sky;

uniform vec3 sun_dir = vec3(-0.46, 0.69, 0.55);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.07 + vec2(11.3, 5.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float elev = clamp(dir.y, -0.25, 1.0);
	float up_t = smoothstep(0.0, 0.08, max(elev, 0.0));
	float zenith_t = smoothstep(0.05, 0.36, max(elev, 0.0));

	vec3 horizon_dust = vec3(0.84, 0.80, 0.72);
	vec3 mid_sky = vec3(0.32, 0.62, 0.90);
	vec3 top_sky = vec3(0.11, 0.39, 0.76);
	vec3 ground_col = vec3(0.68, 0.46, 0.27);

	vec3 col = mix(horizon_dust, mid_sky, up_t);
	col = mix(col, top_sky, zenith_t);
	if (elev < 0.0) {
		col = mix(horizon_dust, ground_col, smoothstep(0.0, -0.20, elev));
	}

	// Wispy wind-sheared desert cirrus clouds high above the mesas
	if (elev > 0.01) {
		vec2 cuv = dir.xz / (elev + 0.16);
		cuv.x *= 0.52;
		cuv += vec2(TIME * 0.008, TIME * 0.003);
		float n = fbm(cuv * 1.45);
		float cloud = smoothstep(0.50, 0.76, n) * smoothstep(0.01, 0.06, elev) * (1.0 - smoothstep(0.65, 0.95, elev));
		vec3 cloud_col = mix(vec3(0.97, 0.92, 0.85), vec3(1.0, 0.98, 0.96), zenith_t);
		col = mix(col, cloud_col, cloud * 0.62);
	}

	float sdot = max(dot(dir, normalize(sun_dir)), 0.0);
	col += vec3(1.0, 0.86, 0.62) * pow(sdot, 12.0) * 0.20;
	col += vec3(1.0, 0.95, 0.85) * smoothstep(0.9985, 0.9996, sdot) * 1.5;

	COLOR = col;
}
