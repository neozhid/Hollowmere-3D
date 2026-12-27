shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform vec3 tint : source_color = vec3(1.,.95,.6);
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	float f=clamp(p.y/16.,0.,1.);
	float x=p.x+f*4.0;
	float grain=.86+.14*sin(x*11.+TIME*.43);
	ALBEDO=tint;
	ALPHA=.065*grain*(.2+f)*smoothstep(0.,.8,p.y)*pow(max(0.,1.-abs(x)/3.7),1.4);
}
