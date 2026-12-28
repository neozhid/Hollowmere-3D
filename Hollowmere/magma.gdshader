shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
float hash(vec2 p){return fract(sin(dot(p,vec2(39.31,74.17)))*2531.77);}
float fb(vec2 p){
	vec2 s=floor(p);
	vec2 a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(hash(s),hash(s+vec2(1,0)),a.x),mix(hash(s+vec2(0,1)),hash(s+1.),a.x),a.y);
}
void fragment(){
	vec2 p=local.xz*1.15;
	float t=TIME*.25;
	p+=fb(p*1.17+t)*.5+vec2(t,.4*t);
	float q=fb(p)+.28*fb(p*2.83+vec2(t,0))+.18*fb(p*7.31);
	float c=abs(.7-q);
	vec3 col=mix(vec3(1.6,.72,.065),vec3(.89,.12,.015),smoothstep(.01,.13,c));
	ALBEDO=mix(col,vec3(.20,.023,.041),smoothstep(.11,.26,c));
}