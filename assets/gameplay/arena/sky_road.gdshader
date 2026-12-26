shader_type spatial;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=abs(pos.xz);
	float pit=min(length(p)-17.35,length(p-vec2(92.0,60.0))-12.35);
	if(pit<0.0){discard;}
	vec2 tile=fract(p/8.0);
	vec2 border=min(tile,1.0-tile);
	float join=min(border.x,border.y);
	float grain=fract(sin(dot(floor(p*18.0),vec2(11.73,3.77)))*1992.2);
	vec3 c=vec3(.485,.54,.60)*(.955+grain*.065);
	c*=.75+.25*smoothstep(.001,.011,join);
	vec3 blue=vec3(.006,.245,.76);
	vec3 orange=vec3(1.0,.23,.006);
	float track=max(max(p.x-151.0,p.y-97.0),(p.x+p.y-234.0)*.707);
	if(abs(track-4.0)<.78 || abs(pit-3.8)<.31){c=blue;}
	if(abs(track-7.0)<.38 || pit<1.4){c=orange;}
	if(abs(track+3.5)<.24 && mod(p.x+p.y,8.0)<4.0){c=vec3(.93);}
	if(abs(p.x-143.0)<11.0 && p.y>61.0 && p.y<74.0 && mod(p.y+abs(p.x-143.0)*.48,5.0)<2.3){c=orange;}
	if(abs(p.y-9.4)<.34 && p.x>116.0 && p.x<163.0){c=blue;}
	ALBEDO=c;
	ROUGHNESS=.81;
}
