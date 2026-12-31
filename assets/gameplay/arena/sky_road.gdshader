shader_type spatial;
uniform bool premium_surface=false;
uniform sampler2D detail_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D road_decal : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_road_decal = false;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=abs(pos.xz);
	float pit=min(length(p)-17.35,length(p-vec2(92.0,60.0))-12.35);
	if(pit<0.0){discard;}

	// Rounded rectangle racetrack loop around smooth matte grey courtyard
	float bx=141.0;
	float bz=95.0;
	float cr=38.0;
	float sx=bx-cr;
	float sz=bz-cr;
	vec2 q=p-vec2(sx,sz);
	float sd=0.0;
	float q_s=0.0;
	if(q.x>0.0 && q.y>0.0){
		sd=length(q)-cr;
		q_s=sx+cr*(1.5707963-atan(q.y,q.x));
	}else if(q.x<=0.0){
		sd=p.y-bz;
		q_s=p.x;
	}else{
		sd=p.x-bx;
		q_s=sx+1.5707963*cr+(sz-p.y);
	}

	float road_hw=17.5;
	float grain=fract(sin(dot(floor(p*10.0),vec2(12.9898,78.233)))*43758.5453);
	float grit=fract(sin(dot(floor(pos.xz*3.5),vec2(39.346,11.135)))*24634.6345);
	// Textured modular concrete slab deck for grey courtyard & apron
	vec2 slab_uv=fract(pos.xz/8.0);
	vec2 slab_id=floor(pos.xz/8.0);
	float slab_tint=mix(0.93,1.07,fract(sin(dot(slab_id,vec2(127.1,311.7)))*43758.5453));
	vec2 slab_edge=min(slab_uv,1.0-slab_uv);
	float slab_seam=1.0-smoothstep(0.004,0.017,min(slab_edge.x,slab_edge.y));
	float slab_hi=smoothstep(0.017,0.028,min(slab_edge.x,slab_edge.y));
	vec3 grey_deck=vec3(0.128,0.143,0.166)*slab_tint*(0.93+grain*0.06+grit*0.05);
	grey_deck*=mix(1.0,0.74,slab_seam);
	grey_deck*=mix(1.04,1.0,slab_hi);
	// Subtle curb bevel shading right beside inner and outer edge of the pink track
	if(sd<-road_hw){
		float lip=smoothstep(-road_hw-2.8,-road_hw,sd);
		grey_deck*=mix(1.0,0.70,lip);
	}else if(sd>road_hw){
		float lip_out=1.0-smoothstep(road_hw,road_hw+2.4,sd);
		grey_deck*=mix(1.0,0.76,lip_out);
	}

	vec3 pink_road=vec3(0.58,0.026,0.195)*(0.985+grain*0.03);
	vec3 white_paint=vec3(0.92,0.94,0.97);

	float road_mask=1.0-smoothstep(road_hw-0.35,road_hw+0.35,abs(sd));
	vec3 c=mix(grey_deck,pink_road,road_mask);

	// Solid white inner & outer track border lines
	float border_solid=max(
		1.0-smoothstep(0.42,0.68,abs(sd-15.95)),
		1.0-smoothstep(0.42,0.68,abs(sd+15.95))
	);
	// Continuous double white dashed lane dividers curving cleanly around corners
	float l_quad=sx+1.5707963*cr+sz;
	float dash_period=l_quad/14.0;
	float dash_phase=abs(fract(q_s/dash_period)-0.5);
	float dash_seg=smoothstep(0.245,0.275,dash_phase);
	float dash_lanes=1.0-smoothstep(0.38,0.60,abs(abs(sd)-5.2));
	float road_lines=max(border_solid,dash_seg*dash_lanes)*road_mask;
	c=mix(c,white_paint,road_lines);

	// Bold painted PUNCH text cleanly inside outer pink lanes (clear of boost pads, ramps & tire stacks)
	if(has_road_decal && road_mask>0.5){
		vec2 d_uv=vec2(-1.0);
		if(pos.z<-100.8 && pos.z>-110.2 && pos.x>16.0 && pos.x<62.0){
			d_uv=vec2((pos.x-16.0)/46.0,(pos.z+109.7)/8.5);
		}else if(pos.z>100.8 && pos.z<110.2 && pos.x<-16.0 && pos.x>-62.0){
			d_uv=vec2((-pos.x-16.0)/46.0,(109.7-pos.z)/8.5);
		}else if(pos.x>146.8 && pos.x<156.2 && abs(pos.z)<21.0){
			d_uv=vec2((pos.z+21.0)/42.0,(155.7-pos.x)/8.5);
		}else if(pos.x<-146.8 && pos.x>-156.2 && abs(pos.z)<21.0){
			d_uv=vec2((-pos.z+21.0)/42.0,(pos.x+155.7)/8.5);
		}
		if(d_uv.x>0.015 && d_uv.x<0.985 && d_uv.y>0.02 && d_uv.y<0.98){
			float d_alpha=texture(road_decal,d_uv).a;
			c=mix(c,white_paint,clamp(d_alpha,0.0,1.0));
		}
	}

	// Black and yellow diagonal hazard stripes tightly around pit holes
	if(pit<2.35){
		float diag=(pos.x+pos.z)*0.30;
		float stripe=smoothstep(0.45,0.52,abs(fract(diag)*2.0-1.0));
		vec3 haz_col=mix(vec3(0.020,0.024,0.035),vec3(0.92,0.62,0.015),stripe);
		float edge_blk=smoothstep(2.02,2.35,pit);
		haz_col=mix(haz_col,vec3(0.028,0.032,0.045),edge_blk*0.80);
		float ring_blend=1.0-smoothstep(2.18,2.35,pit);
		c=mix(c,haz_col,ring_blend);
	}

	ROUGHNESS=mix(0.84,0.56,road_mask);
	if(premium_surface){
		vec2 uv=pos.xz/20.0;
		vec2 uv_macro=pos.xz/56.0+vec2(0.37,0.19);
		float lum=dot(texture(detail_color,uv).rgb,vec3(.299,.587,.114));
		float lum_macro=dot(texture(detail_color,uv_macro).rgb,vec3(.299,.587,.114));
		float tile_var=smoothstep(0.44,0.78,lum)*0.72+smoothstep(0.48,0.76,lum_macro)*0.28;
		float grey_factor=mix(0.68,1.22,tile_var);
		float road_factor=mix(0.95,1.05,smoothstep(0.46,0.78,lum));
		c*=mix(grey_factor,road_factor,road_mask);
		NORMAL_MAP=texture(detail_normal,uv).rgb;
		NORMAL_MAP_DEPTH=mix(0.86,0.14,road_mask);
		ROUGHNESS=clamp(mix(texture(detail_rough,uv).r,0.54,road_mask*0.65),0.48,0.92);
	}
	ALBEDO=c;
}
