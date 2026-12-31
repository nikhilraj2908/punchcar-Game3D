shader_type spatial;
uniform bool premium_surface=false;
uniform sampler2D detail_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=abs(pos.xz);
	float pit=min(length(p)-17.35,length(p-vec2(92.0,60.0))-12.35);
	if(pit<0.0){discard;}
	vec2 tile=fract(p/8.0);
	vec2 tile_id=floor(p/8.0);
	float checker=mod(tile_id.x+tile_id.y,2.0);
	vec2 border=min(tile,1.0-tile);
	float join=min(border.x,border.y);
	float grain=fract(sin(dot(floor(p*18.0),vec2(11.73,3.77)))*1992.2);
	vec3 base_tile=mix(vec3(.036,.074,.138),vec3(.048,.094,.172),checker);
	vec3 c=base_tile*(.92+grain*.12);
	c*=.76+.24*smoothstep(.001,.014,join);
	vec3 blue=vec3(.02,.45,.96);
	vec3 orange=vec3(1.0,.32,.04);
	float track=max(max(p.x-151.0,p.y-97.0),(p.x+p.y-234.0)*.707);
	if(abs(track-4.0)<.78 || abs(pit-3.8)<.31){c=blue;}
	if(abs(track-7.0)<.38 || pit<1.4){c=orange;}
	if(abs(track+3.5)<.24 && mod(p.x+p.y,8.0)<4.0){c=vec3(.84,.92,1.0);}
	if(abs(p.x-143.0)<11.0 && p.y>61.0 && p.y<74.0 && mod(p.y+abs(p.x-143.0)*.48,5.0)<2.3){c=orange;}
	if(abs(p.y-9.4)<.34 && p.x>116.0 && p.x<163.0){c=blue;}
	// Pairs of tyre traces along the bend and hard braking into the jumps.
	vec2 bend = pos.xz - sign(pos.xz)*vec2(89.0,56.0);
	float arc = abs(abs(length(bend)-34.0)-1.52);
	float fade = smoothstep(0.0,12.0,bend.x*sign(pos.x))*(1.0-smoothstep(22.0,35.0,bend.y*sign(pos.y)));
	float line = 1.0-smoothstep(.13,.42,arc);
	c *= 1.0-line*fade*(.16+.12*grain);
	float brake = abs(abs(p.x-68.0)-1.51);
	c *= 1.0-(1.0-smoothstep(.12,.38,brake))*smoothstep(87.0,90.0,p.y)*(1.0-smoothstep(90.0,102.0,p.y))*.20;
	if(abs(p.x-68.0)<6.3 && p.y>90.0 && p.y<99.0 && mod(p.y-abs(p.x-68.0)*.48,3.5)<1.2){
		c=mix(blue,vec3(.04,.78,1.),.58);
	}
	ROUGHNESS=.84;
	if(premium_surface){
		vec2 uv=pos.xz/12.0;
		float lum=dot(texture(detail_color,uv).rgb,vec3(.299,.587,.114));
		c*=mix(.92,1.10,lum);
		NORMAL_MAP=texture(detail_normal,uv).rgb;
		NORMAL_MAP_DEPTH=.52;
		ROUGHNESS=clamp(texture(detail_rough,uv).r,0.58,0.90);
	}
	ALBEDO=c;
}
