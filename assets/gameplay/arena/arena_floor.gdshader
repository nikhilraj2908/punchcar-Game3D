shader_type spatial;
render_mode cull_back;
uniform sampler2D surface_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool polished_cyber = false;
uniform bool premium_surface = false;
uniform sampler2D detail_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cyber_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cyber_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cyber_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 corner_center = vec2(92.0,60.0);
uniform float tile_size = 32.0;
uniform float surface_metallic = 0.35;
uniform float surface_roughness = 0.56;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world_pos.xz;
	vec2 corner = abs(p) - corner_center;
	if (length(p) < 17.35 || length(corner) < 12.35) {
		discard;
	}
	vec2 uv = abs(fract(p / (tile_size * 2.0)) * 2.0 - 1.0);
	vec3 tex = texture(surface_texture, uv).rgb;
	ALBEDO = tex * 1.13;
	METALLIC = surface_metallic;
	ROUGHNESS = surface_roughness;
	if (premium_surface) {
		vec2 detail_uv = p / 10.0;
		vec3 d = texture(detail_color,detail_uv).rgb;
		// Retain the original authored roadway texture and tyre marks, refine aggregate.
		ALBEDO = mix(tex*1.10,d*.72,0.48);
		NORMAL_MAP = texture(detail_normal,detail_uv).rgb;
		NORMAL_MAP_DEPTH = .70;
		ROUGHNESS = mix(surface_roughness,texture(detail_rough,detail_uv).r,.60);
	}
	if (polished_cyber) {
		vec2 panel_uv = p / 14.0;
		vec3 surf = texture(cyber_color,panel_uv).rgb;
		ALBEDO = surf;
		NORMAL_MAP = texture(cyber_normal,panel_uv).rgb;
		NORMAL_MAP_DEPTH = 0.70;
		ROUGHNESS = clamp(texture(cyber_rough,panel_uv).r,0.25,0.83);
		METALLIC = 0.52;
		AO = mix(0.65,1.0,smoothstep(0.08,0.36,surf.r));
		AO_LIGHT_AFFECT = 0.25;
	}
}
