shader_type spatial;
render_mode cull_back;
uniform sampler2D surface_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_size = 32.0;
uniform float surface_metallic = 0.35;
uniform float surface_roughness = 0.56;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world_pos.xz;
	vec2 corner = abs(p) - vec2(92.0, 60.0);
	if (length(p) < 17.35 || length(corner) < 12.35) {
		discard;
	}
	vec2 uv = abs(fract(p / (tile_size * 2.0)) * 2.0 - 1.0);
	vec3 tex = texture(surface_texture, uv).rgb;
	ALBEDO = tex * 1.13;
	METALLIC = surface_metallic;
	ROUGHNESS = surface_roughness;
}
