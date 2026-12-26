shader_type spatial;
render_mode unshaded;
uniform float panes = 12.0;
varying vec3 pos;
varying vec3 outward;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 cell=vec2(UV.x*panes,pos.y/4.1);
	vec2 f=fract(cell);
	vec2 edge=min(f,1.0-f);
	vec3 ray=normalize(pos-CAMERA_POSITION_WORLD);
	vec3 refl=reflect(ray,outward);
	float sky=smoothstep(-0.18,0.44,refl.y+0.06*sin(refl.x*17.0+refl.z*13.0));
	vec3 glass=mix(vec3(.009,.088,.21),vec3(.04,.58,.94),sky);
	float gleam=pow(max(0.0,dot(refl,normalize(vec3(.42,.32,-.82)))),30.0);
	float shade=fract(sin(dot(floor(cell),vec2(17.1,35.2)))*238.72);
	glass*=.70+.36*shade;
	glass+=vec3(.12,.22,.3)*smoothstep(.93,.99,cos(refl.x*14.0+refl.z*9.0));
	glass+=gleam*vec3(.94,.96,1.0);
	float mullion=1.0-smoothstep(.012,.042,min(edge.x,edge.y));
	glass=mix(glass,vec3(.025,.12,.21),mullion*.72);
	glass+=vec3(.1,.22,.28)*(1.0-smoothstep(.015,.034,f.x));
	if(abs(outward.y)>.7){glass=vec3(.58,.72,.8);}
	ALBEDO=glass;
}
