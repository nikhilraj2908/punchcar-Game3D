shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D shadow_tex : source_color, filter_linear_mipmap;
uniform float opacity = 0.82;
void fragment() {
	ALBEDO = vec3(0.015, 0.023, 0.035);
	ALPHA = texture(shadow_tex, UV).a * opacity;
}
