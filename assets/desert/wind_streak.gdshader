shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;

uniform float speed = 2.6;
uniform float alpha_gain = 0.24;
varying float v_phase;

void vertex() {
	v_phase = INSTANCE_CUSTOM.x;
}

void fragment() {
	float scroll_u = fract(UV.x - TIME * speed * 0.35 + v_phase);
	float edge_u = sin(scroll_u * 3.14159265);
	float edge_v = pow(sin(UV.y * 3.14159265), 1.6);
	float wisp = smoothstep(0.22, 0.78, sin(scroll_u * 12.566 + UV.y * 5.0) * 0.5 + 0.5);
	ALBEDO = vec3(0.89, 0.69, 0.44);
	ALPHA = edge_u * edge_v * (0.25 + 0.75 * wisp) * alpha_gain;
}
