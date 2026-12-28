shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
varying vec2 v;
uniform float reveal = 0.;
uniform float pulse = 0.;
void vertex(){
	v=VERTEX.xy;
}
void fragment(){
	vec2 p=v*vec2(.72,.51);
	float a=atan(p.y,p.x);
	float n=sin(a*5.+TIME*2.)*.09+sin(a*13.-TIME*.91)*.058+sin(a*29.+TIME*3.3)*.021;
	float r=length(p)+n+.07*sin(9.*p.y+TIME*2.);
	float edge=1.-smoothstep(.01,.12,abs(r-.84));
	float veil=1.-smoothstep(.83,1.17,r);
	vec3 hue=mix(vec3(.12,.07,.28),vec3(.71,.37,1.),reveal);
	ALBEDO=vec3(.002,.001,.009)+edge*hue+vec3(.64,.013,.19)*pulse*edge;
	ALPHA=veil;
}