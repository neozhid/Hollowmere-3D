shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int hide_kind;
varying vec3 point;
void vertex() {
	point = VERTEX;
}
void fragment() {
	vec3 p = point;
	float ribs = sin(p.x * 35.0 + 2.6*sin(p.y*8.0 + p.z*14.0) + sin(p.z*39.0));
	float grain = sin(p.y * 54.0 + sin(31.0*p.x + 9.0*p.z));
	float growth = sin(p.z*15.0 + p.x*7.0) + sin(p.y*22.0 - p.x*12.0);
	vec3 base = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		base = pow(base,vec3(2.2));
	}
	if (hide_kind == 0) {
		float groove = smoothstep(0.67,0.96,ribs);
		vec3 bark = base * (1.02 - 0.41*groove + 0.08*grain);
		ALBEDO = mix(bark,vec3(0.25,0.42,0.12),smoothstep(1.03,1.83,growth + 0.35*ribs) * 0.8);
		ROUGHNESS = 0.91;
	} else if (hide_kind == 1) {
		float band = sin((p.z + abs(p.x)*0.51 + 0.14*sin(p.y*6.0))*29.0);
		ALBEDO = base * (0.86 + 0.16*band + 0.08*ribs);
		EMISSION = vec3(0.24,0.025,0.09)*smoothstep(0.83,1.0,band);
		ROUGHNESS = 0.32;
		METALLIC = 0.28;
	} else {
		float rim = pow(1.0 - abs(dot(NORMAL,VIEW)),2.7);
		float line = sin(dot(p,vec3(12.1,16.0,-6.0)));
		ALBEDO = base * (0.94 + 0.16*line);
		EMISSION = base * (0.15+rim*0.75+0.3*smoothstep(0.92,0.99,line));
		ROUGHNESS = 0.15;
		METALLIC = 0.45;
	}
}