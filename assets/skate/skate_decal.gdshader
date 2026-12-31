shader_type spatial;
render_mode depth_draw_never, cull_disabled;

uniform sampler2D decal_tex : source_color, filter_linear_mipmap;
uniform float key_black = 1.0;
uniform float push_dist = 0.14;
uniform vec2 uv_flip = vec2(1.0, 1.0);

void vertex() {
	vec4 mv = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = length(mv.xyz);
	if (d > 0.05) {
		mv.xyz += (-mv.xyz / d) * push_dist;
	}
	POSITION = PROJECTION_MATRIX * mv;
}

void fragment() {
	vec2 duv = vec2(uv_flip.x < 0.0 ? 1.0 - UV.x : UV.x, uv_flip.y < 0.0 ? 1.0 - UV.y : UV.y);
	vec4 c = texture(decal_tex, duv);
	float a = c.a;
	if (key_black > 0.5) {
		float mx = max(c.r, max(c.g, c.b));
		a = min(a, smoothstep(0.06, 0.22, mx));
	}
	if (a < 0.06) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = a;
	ROUGHNESS = 0.72;
}
