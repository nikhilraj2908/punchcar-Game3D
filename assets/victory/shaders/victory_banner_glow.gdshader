shader_type canvas_item;

uniform vec4 sheen_color : source_color = vec4(1.0, 0.94, 0.65, 0.45);
uniform float sweep_speed = 0.65;

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	float sweep_pos = fract(TIME * sweep_speed) * 2.4 - 0.7;
	float band = smoothstep(0.18, 0.0, abs((UV.x * 0.8 + UV.y * 0.35) - sweep_pos));
	vec3 rgb = mix(base.rgb, base.rgb + sheen_color.rgb, band * sheen_color.a);
	COLOR = vec4(rgb, base.a);
}
