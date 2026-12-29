shader_type spatial;
render_mode cull_back;
uniform sampler2D base_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base_tint : source_color = vec4(1.0);
uniform float strength = 0.32;
uniform float normal_strength = 0.45;
uniform float tile_units = 12.0;
uniform float roughness = 0.65;
uniform float metallic = 0.04;
uniform float has_base = 1.0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec3 source=mix(vec3(1.0),texture(base_tex,UV).rgb,has_base)*base_tint.rgb;
	vec2 p=wp.xz/tile_units;
	vec3 detail=texture(detail_color,p).rgb;
	// Keep the existing track art and baked details, add subtle large-world surface texture.
	float lum=dot(detail,vec3(.299,.587,.114));
	float gain=mix(.98, clamp(lum*1.9,.63,1.23),strength);
	ALBEDO=source*gain;
	NORMAL_MAP=texture(detail_normal,p).rgb;
	NORMAL_MAP_DEPTH=normal_strength;
	ROUGHNESS=clamp(mix(roughness,texture(detail_rough,p).r,.30),.20,.96);
	METALLIC=metallic;
}
