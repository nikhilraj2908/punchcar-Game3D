shader_type sky;
render_mode disable_fog;
uniform sampler2D bay : source_color, filter_linear_mipmap, repeat_disable;
void sky(){
	float u = abs(fract(SKY_COORDS.x*1.5+0.25)*2.0-1.0);
	// Raise the distant shoreline above the safety walls.
	float v = clamp(.858-1.32*EYEDIR.y,0.002,0.998);
	vec3 view_color = texture(bay,vec2(u,v)).rgb;
	COLOR = mix(view_color,vec3(.012,.165,.69),smoothstep(.48,.9,EYEDIR.y));
}
