shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec3 deep : source_color;
uniform vec3 rim : source_color;
uniform float speed = 1.0;
varying vec3 wp;
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.022*sin(wp.x*2.+TIME*speed)*cos(wp.z*3.-TIME*speed);
}
void fragment() {
	float t=TIME*speed;
	vec2 q=wp.xz;
	float a=sin(4.*q.y+t*1.7+sin(q.x*2.+t))+cos(6.*q.y-q.x-t);
	float b=cos(q.x*2.-t*.82+sin(q.y*5.+t))+sin(q.x+t*.7);
	float f=pow(1.-max(0.,abs(dot(NORMAL,VIEW))),3.);
	float ripple=smoothstep(2.78,3.22,a+b)*.77;
	ALBEDO=mix(deep,rim,.1+.32*f+.055*a+ripple);
	EMISSION=rim*(.085+.26*f+ripple*.65);
	ROUGHNESS=.21;
	SPECULAR=.5;
}
