shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform int style_mode = 0; // 0: trim sheet, 1: wall masonry, 2: fence lattice
uniform float is_dome = 0.0;
uniform float alpha_cutout = 0.0;
uniform sampler2D detail_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (alpha_cutout > 0.5 && tex.a < 0.38) {
		discard;
	}
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float sat = max(tex.r, max(tex.g, tex.b)) - min(tex.r, min(tex.g, tex.b));
	float seam_delta = clamp((lum - 0.34) * 1.4, -0.25, 0.25);
	float shade = 1.0 + seam_delta;

	vec3 col = vec3(0.13, 0.125, 0.135);
	vec3 glow = vec3(0.0);
	float rough = 0.82;
	float metal = 0.12;

	if (style_mode == 0) {
		bool left_half = UV.x < 0.5;
		if (is_dome > 0.5) {
			vec3 iron = vec3(0.085, 0.078, 0.085);
			vec3 rim = vec3(0.92, 0.30, 0.04);
			float accent = smoothstep(0.76, 0.94, UV.y);
			col = mix(iron, rim, accent * 0.72) * clamp(shade, 0.78, 1.22);
			glow = rim * accent * 0.40;
			rough = 0.45;
			metal = 0.52;
		} else if (UV.y < 0.5) {
			vec3 base_rock = left_half ? vec3(0.125, 0.125, 0.145) : vec3(0.165, 0.135, 0.125);
			col = base_rock * shade;
			rough = 0.84;
			metal = 0.08;
		} else if (UV.y < 0.75) {
			bool trim_stripe = (UV.x >= 0.36 && UV.x < 0.50) || (UV.x >= 0.86);
			if (trim_stripe && sat > 0.30) {
				vec3 hot = left_half ? vec3(0.76, 0.20, 0.04) : vec3(0.90, 0.36, 0.05);
				col = hot * shade;
				glow = hot * 0.35;
				rough = 0.52;
				metal = 0.24;
			} else {
				vec3 ring_rock = left_half ? vec3(0.115, 0.105, 0.118) : vec3(0.155, 0.118, 0.108);
				col = ring_rock * shade;
				rough = 0.80;
			}
		} else {
			vec3 block_rock = left_half ? vec3(0.11, 0.102, 0.114) : vec3(0.15, 0.115, 0.105);
			float bevel = smoothstep(0.035, 0.14, fwidth(lum));
			vec3 trim_c = left_half ? vec3(0.88, 0.22, 0.04) : vec3(0.96, 0.40, 0.05);
			col = mix(block_rock * shade, trim_c, bevel * 0.82);
			glow = trim_c * bevel * 0.50;
			rough = mix(0.82, 0.42, bevel);
			metal = 0.20;
		}
	} else if (style_mode == 1) {
		float grout = smoothstep(0.04, 0.15, fwidth(lum));
		vec3 stone = vec3(0.095, 0.082, 0.088) * clamp(shade, 0.78, 1.22);
		vec3 ember_seam = vec3(0.95, 0.34, 0.05);
		col = mix(stone, ember_seam, grout * 0.72);
		glow = ember_seam * grout * 0.40;
		rough = 0.76;
		metal = 0.22;
	} else {
		bool left_half = UV.x < 0.5;
		vec3 grate = left_half ? vec3(0.20, 0.18, 0.19) : vec3(0.76, 0.30, 0.07);
		col = grate * clamp(shade, 0.75, 1.25);
		glow = left_half ? vec3(0.04, 0.015, 0.01) : grate * 0.22;
		rough = 0.44;
		metal = 0.52;
	}

	vec2 detail_uv=wp.xz/9.0;
	float micro=dot(texture(detail_color,detail_uv).rgb,vec3(.299,.587,.114));
	col = mix(col*1.26,col*clamp(micro*3.4,.72,1.35),.68);
	NORMAL_MAP=texture(detail_normal,detail_uv).rgb;
	NORMAL_MAP_DEPTH=.55;
	rough=mix(rough,texture(detail_rough,detail_uv).r,.35);
	ALBEDO = col;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
}
