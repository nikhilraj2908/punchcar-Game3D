shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float trail_style = 0.0;
uniform float boost_amount = 0.4;
uniform float speed_factor = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.08 + vec2(17.1, 31.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	float u = clamp(UV.x, 0.0, 1.0);
	float seed = COLOR.r * 6.283185;
	float layer = COLOR.g;
	float amp = mix(0.015, 0.14, smoothstep(0.05, 0.92, u));
	if (layer < 0.25) {
		amp *= 0.22;
	} else if (trail_style > 0.5 && trail_style < 1.5) {
		amp *= 1.35;
	}
	float scroll_spd = mix(14.0, 24.0, boost_amount);
	float wx = sin(u * 10.5 - TIME * scroll_spd + seed);
	float wy = cos(u * 9.0 - TIME * (scroll_spd * 0.92) + seed * 1.37);
	VERTEX.x += wx * amp * speed_factor;
	VERTEX.y += wy * amp * speed_factor;
}

void fragment() {
	float u = clamp(UV.x, 0.0, 1.0);
	float v = clamp(UV.y, 0.0, 1.0);
	float seed = COLOR.r * 13.7;
	float layer = COLOR.g;
	float flow_spd = mix(2.7, 4.5, boost_amount) * (0.65 + 0.35 * speed_factor);
	float t = TIME * flow_spd;

	vec3 hot_col = vec3(1.0, 0.99, 1.0);
	vec3 inner_col = vec3(0.24, 0.94, 1.0);
	vec3 outer_col = vec3(0.03, 0.42, 1.0);
	if (trail_style > 0.5 && trail_style < 1.5) {
		hot_col = vec3(1.0, 0.98, 0.80);
		inner_col = vec3(1.0, 0.72, 0.07);
		outer_col = vec3(0.98, 0.24, 0.02);
	} else if (trail_style >= 1.5) {
		hot_col = vec3(1.0, 0.95, 1.0);
		inner_col = vec3(0.84, 0.18, 1.0);
		outer_col = vec3(0.32, 0.03, 0.92);
	}

	float hdr = mix(1.22, 1.72, boost_amount);
	vec3 col = inner_col;
	float alpha = 0.0;

	if (layer < 0.25) {
		// Nozzle ignition bulb: bright white-hot core fading outward into style tint.
		float ndotv = max(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0001);
		float fres = pow(ndotv, 1.15);
		float nose = 1.0 - smoothstep(0.08, 0.96, u);
		float flicker = 0.92 + 0.08 * sin(TIME * 26.0 + u * 8.0);
		float hot_mix = clamp(fres * nose * 1.32, 0.0, 1.0);
		col = mix(inner_col, hot_col, hot_mix) * (hdr * 1.24) * flicker;
		alpha = clamp(fres * nose * 1.35, 0.0, 1.0);
	} else if (layer < 0.75) {
		// Volumetric outer glow shroud for solid comet silhouette from every camera angle.
		float ndotv = max(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0001);
		float fres = pow(ndotv, 1.35);
		float n_shell = fbm(vec2(u * 3.8 - t * 1.4, sin(v * 6.283185) * 1.6 + seed));
		float tail_fade = 1.0 - smoothstep(0.10, 0.98, u);
		float head_in = smoothstep(0.0, 0.14, u + 0.06);
		float density = fres * tail_fade * head_in * (0.58 + 0.62 * n_shell);
		float hot = smoothstep(0.42, 0.95, (1.0 - u) * fres);
		col = mix(outer_col, mix(inner_col, hot_col, hot), clamp(density * 1.18, 0.0, 1.0)) * hdr;
		alpha = clamp(density * 0.80, 0.0, 0.90);
	} else {
		// Crossed flame blades: supersonic streaks, curling fire licks, or crackling lightning veins.
		float n1 = fbm(vec2(u * 3.2 - t * 1.35 + seed, v * 3.8 + seed * 0.5));
		float n2 = fbm(vec2(u * 6.5 - t * 2.1 - seed * 0.7, v * 6.2));
		float tail_taper = pow(max(0.0001, 1.0 - u), 0.70);
		float radial = 1.0 - v;

		if (trail_style < 0.5) {
			// Cyber Blue: sleek supersonic ionized jet streaks and cyan feathers.
			float streak = vnoise(vec2(u * 1.8 - t * 2.3 + seed, v * 9.5 + n1 * 1.4));
			float edge = clamp(1.0 - v * (0.82 + 0.48 * (1.0 - streak)), 0.0, 1.0);
			float body = smoothstep(0.06, 0.52, edge * tail_taper * (0.75 + 0.52 * n1));
			float tip_streaks = smoothstep(0.54, 0.94, streak) * (1.0 - smoothstep(0.48, 1.0, v)) * (1.0 - u * 0.86);
			float mask = max(body, tip_streaks * 0.86);
			float hot = max(0.0001, clamp((1.0 - u * 1.42) * (1.0 - v * 0.82) + streak * 0.25, 0.0, 1.0));
			col = mix(outer_col, inner_col, clamp(mask * 1.15, 0.0, 1.0));
			col = mix(col, hot_col, pow(hot, 1.55)) * hdr;
			alpha = clamp(mask, 0.0, 0.96);
		} else if (trail_style < 1.5) {
			// Solar Flame: ragged dancing fire tongues + detached glowing ember flecks.
			float lick = fbm(vec2(u * 3.8 - t * 1.45 + seed, v * 4.4 + sin(u * 8.0 - t * 3.2) * 0.35));
			float field = radial * tail_taper * 1.36 - (0.16 + 0.52 * (1.0 - lick)) * smoothstep(0.10, 0.95, u);
			float ember_n = max(0.0001, vnoise(vec2(u * 9.0 - t * 2.6 + seed, v * 8.5)));
			float ember = pow(ember_n, 7.0)
				* smoothstep(0.18, 0.72, u) * (1.0 - u) * (1.0 - smoothstep(0.70, 1.0, v));
			float body = smoothstep(0.02, 0.42, field);
			float hot = max(0.0001, clamp(radial * (1.0 - u * 1.22) * 1.2 + lick * 0.24, 0.0, 1.0));
			vec3 fire = mix(outer_col, inner_col, smoothstep(0.10, 0.64, field + n2 * 0.24));
			fire = mix(fire, hot_col, pow(hot, 1.42));
			fire += vec3(1.0, 0.65, 0.14) * ember * 2.35;
			col = fire * hdr;
			alpha = clamp(max(body, ember * 1.38), 0.0, 0.98);
		} else {
			// Plasma Burst: saturated ultraviolet-magenta ionized jet + sleek swirling plasma streaks.
			float swirl = vnoise(vec2(u * 2.2 - t * 2.3 + seed, v * 6.8 + sin(u * 6.0 - t * 2.6) * 0.45 + n1 * 0.9));
			float ribbon = smoothstep(0.50, 0.92, swirl) * (1.0 - smoothstep(0.45, 1.0, v)) * (1.0 - u * 0.84);
			float edge = clamp(1.0 - v * (0.84 + 0.42 * (1.0 - swirl)), 0.0, 1.0);
			float body = smoothstep(0.05, 0.48, edge * tail_taper * (0.78 + 0.48 * n1));
			float arc = smoothstep(0.76, 0.98, 1.0 - abs(sin((v * 4.0 + u * 2.8 - t * 2.2 + seed) * 3.14159)))
				* (1.0 - smoothstep(0.62, 0.98, u)) * (1.0 - smoothstep(0.58, 1.0, v));
			float mask = max(body, ribbon * 0.88);
			float hot = max(0.0001, clamp((1.0 - u * 1.48) * pow(radial, 1.15) + arc * 0.34, 0.0, 1.0));
			vec3 plasma = mix(outer_col, inner_col, clamp(mask * 1.08 + n2 * 0.16, 0.0, 1.0));
			plasma = mix(plasma, hot_col, pow(hot, 1.40));
			plasma += vec3(0.86, 0.42, 1.0) * arc * 0.88;
			col = plasma * hdr;
			alpha = clamp(max(mask, arc * 0.72), 0.0, 0.96);
		}
	}

	ALBEDO = col;
	ALPHA = alpha;
}
