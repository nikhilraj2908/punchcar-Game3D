shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D detail_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < 0.38) {
		discard;
	}
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float shade = clamp(1.0 + (lum - 0.34) * 1.4, 0.75, 1.25);
	bool left_half = UV.x < 0.5;
	vec3 grate = left_half ? vec3(0.20, 0.18, 0.19) : vec3(0.76, 0.30, 0.07);
	ALBEDO = grate * shade;
	EMISSION = left_half ? vec3(0.04, 0.015, 0.01) : grate * 0.22;
	ROUGHNESS = 0.44;
	METALLIC = 0.52;
}
