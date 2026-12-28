shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 mineral : source_color;
uniform vec3 bloom : source_color;
uniform float damp = 0.5;
varying vec3 surface;
varying vec3 facing;
varying float height;
void vertex(){
	surface=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	facing=abs(MODEL_NORMAL_MATRIX*NORMAL);
	height=VERTEX.y;
}
float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float fleck(vec2 st){
	vec2 p=floor(st), k=fract(st);
	k=k*k*(3.0-2.0*k);
	return mix(mix(grain(p),grain(p+vec2(1.,0.)),k.x),
		mix(grain(p+vec2(0.,1.)),grain(p+vec2(1.)),k.x),k.y);
}
void fragment(){
	// Mirrored tunnel segments share this material. Light the viewing side.
	if (dot(NORMAL,VIEW)<0.0) { NORMAL=-NORMAL; }
	vec2 uv=surface.xz+surface.y*vec2(.72,-1.19);
	float flatness=smoothstep(.48,.93,facing.y);
	float wash=fleck(uv*.43);
	float chips=fleck(uv*2.3+wash*.84);
	float grit=fleck(uv*11.7+vec2(chips,0.));
	float strata=surface.y*1.71+dot(surface.xz,vec2(.16,-.21))+wash*1.54+chips*.21;
	float seam=abs(fract(strata)-.5);
	float vein=(1.-smoothstep(.004,.043+fwidth(strata),seam))*(1.-flatness)*smoothstep(.36,.84,chips);
	float patina=smoothstep(.63,.81,.53*wash+.31*chips+.16*grit);
	float toe=(1.-smoothstep(-.1,1.62,height))*(1.-flatness);
	vec3 tone=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){ tone=pow(tone,vec3(2.2)); }
	tone=mix(tone,mineral,(.055+.12*chips)*(1.-flatness));
	tone=mix(tone,bloom,patina*.21+.07*toe);
	tone*=.72+.29*wash+.19*chips+.13*grit-.23*toe;
	float wet=smoothstep(.54,.76,1.-wash*.77+chips*.22)*flatness*damp;
	ALBEDO=tone*(1.-wet*.13)+mineral*vein*.144;
	EMISSION=tone*(.049+.048*vein);
	ROUGHNESS=.91-wet*.59;
	SPECULAR=.19+.32*wet;
}
