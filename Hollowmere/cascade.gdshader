shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
varying vec3 loc;
void vertex(){
	loc=VERTEX;
	VERTEX.x+=.065*sin(VERTEX.y*.4+TIME*1.9+VERTEX.z*2.6);
}
void fragment(){
	float flow=loc.y+TIME*8.0;
	float x=loc.z*6.5+loc.x*.39;
	float ribbon=.5+.5*sin(x+sin(flow*.25+x)*.5);
	float foam=pow(max(0.,sin(flow*1.8+sin(x*.7)*6.)),7.)*pow(ribbon,3.);
	ALBEDO=mix(vec3(.042,.31,.39),vec3(.38,.91,.96),ribbon*.64+foam*.57);
	ALPHA=.37+.29*ribbon+.24*foam;
}
