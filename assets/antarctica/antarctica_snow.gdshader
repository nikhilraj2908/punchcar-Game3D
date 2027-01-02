shader_type spatial;
render_mode cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;
uniform vec4 base_tint : source_color = vec4(0.54, 0.76, 0.92, 1.0);
uniform float is_ice = 0.0;
uniform float normal_strength = 0.82;
uniform float tile_units = 8.0;
uniform float has_base = 1.0;

varying vec3 wp;
varying vec3 wn;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 src = mix(vec3(1.0), texture(base_tex, UV).rgb, has_base);
	float src_lum = clamp(dot(src, vec3(0.299, 0.587, 0.114)), 0.45, 1.0);

	vec2 p = wp.xz / tile_units;
	vec3 det = texture(detail_color, p).rgb;
	float det_lum = dot(det, vec3(0.299, 0.587, 0.114));
	float fine_lum = dot(texture(detail_color, wp.xz / 2.6).rgb, vec3(0.299, 0.587, 0.114));

	// Pronounced wind-sculpted sastrugi snow drifts + cool powder-blue hue
	float drift_a = sin(wp.x * 0.19 + sin(wp.z * 0.13) * 1.5) * 0.5 + 0.5;
	float drift_b = cos(wp.z * 0.25 - wp.x * 0.12) * 0.5 + 0.5;
	float drift = drift_a * 0.62 + drift_b * 0.38;

	// Calibrated soft glacial blue snow palette (richly readable, never glaring pure white)
	vec3 snow_trough = vec3(0.36, 0.58, 0.80);
	vec3 snow_mid = vec3(0.54, 0.75, 0.90) * base_tint.rgb;
	vec3 snow_ridge = vec3(0.70, 0.85, 0.95);

	float slope_tint = smoothstep(0.45, 0.92, wn.y);
	vec3 snow_col = mix(snow_trough, mix(snow_mid, snow_ridge, drift * 0.75), slope_tint);

	if (is_ice > 0.5) {
		vec3 ice_deep = vec3(0.26, 0.54, 0.78);
		vec3 ice_bright = vec3(0.48, 0.74, 0.90);
		snow_col = mix(ice_deep, ice_bright, 0.42 + 0.58 * drift) * mix(0.80, 1.06, src_lum);
	} else {
		// Visible packed snow granularity & track texture variation
		float grain_gain = clamp(det_lum * 1.65 + (fine_lum - 0.5) * 0.72, 0.56, 1.15);
		snow_col *= mix(0.82, 1.02, src_lum) * grain_gain;
	}

	float cam_dist = length(CAMERA_POSITION_WORLD - wp);
	float near_fade = 1.0 - smoothstep(14.0, 44.0, cam_dist);
	if (near_fade > 0.01) {
		float speck = hash21(floor(wp.xz * 4.2));
		float glisten = smoothstep(0.945, 0.996, speck) * near_fade;
		snow_col += vec3(0.11, 0.15, 0.21) * glisten;
	}

	ALBEDO = snow_col;
	NORMAL_MAP = texture(detail_normal, p).rgb;
	NORMAL_MAP_DEPTH = normal_strength * (0.72 + 0.28 * near_fade);
	float det_r = texture(detail_rough, p).r;
	ROUGHNESS = is_ice > 0.5 ? clamp(mix(0.28, det_r, 0.25), 0.20, 0.55) : clamp(mix(0.80, det_r, 0.40), 0.66, 0.95);
	METALLIC = is_ice > 0.5 ? 0.08 : 0.01;
	SPECULAR = is_ice > 0.5 ? 0.52 : 0.18;
}
