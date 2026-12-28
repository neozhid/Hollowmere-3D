shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
vec2 seed(vec2 cell) {
	return fract(sin(vec2(dot(cell,vec2(48.3,79.1)),dot(cell,vec2(97.3,16.8))))*2343.45);
}
void fragment(){
	vec2 p=(pos.xy+pos.z*vec2(.73,-.36))*3.9;
	vec2 v=floor(p);
	vec2 f=fract(p);
	float near=3., far=3.;
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 o=vec2(float(x),float(y));
			vec2 delta=o+.11+.78*seed(v+o)-f;
			float d=dot(delta,delta);
			far=min(far,max(near,d));
			near=min(near,d);
		}
	}
	float line=1.-smoothstep(.0,.047,far-near);
	float edge=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.);
	ALBEDO=mix(vec3(.04,.085,.17),vec3(.19,.49,.68),clamp(edge+near*.46,0.,1.));
	EMISSION=vec3(.18,.79,1.)*(.05+edge*.35+line*.73);
	ROUGHNESS=.25;
	METALLIC=.38;
}