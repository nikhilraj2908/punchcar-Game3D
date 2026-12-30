shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;

uniform float speed = 2.6;
uniform float alpha_gain = 0.24;

void fragment() {
	float edge_u = sin(UV.x * 3.14159265);
	float edge_v = pow(sin(UV.y * 3.14159265), 1.6);
	float flow = fract(UV.x * 1.6 - TIME * speed);
	float wisp = smoothstep(0.20, 0.75, sin(flow * 6.28318 + sin(UV.x * 6.28318) * 1.2 + UV.y * 5.0) * 0.5 + 0.5);
	ALBEDO = vec3(0.89, 0.69, 0.44);
	ALPHA = edge_u * edge_v * (0.28 + 0.72 * wisp) * alpha_gain;
}
