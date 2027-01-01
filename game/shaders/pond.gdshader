shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 p=UV*16.0;
	float u=sin(p.x*3.1+p.y*1.7+TIME*0.8);
	float v=cos(p.y*4.2-p.x*1.3+TIME*0.71);
	NORMAL_MAP=normalize(vec3(u*.13,v*.12,1.0))*.5+.5;
	float fresnel=pow(1.0-max(dot(normalize(NORMAL),normalize(VIEW)),0.0),3.0);
	ALBEDO=mix(vec3(.045,.15,.13),vec3(.12,.24,.25),fresnel);
	ROUGHNESS=.12+.08*(u*.5+.5);
	METALLIC=.28;
	SPECULAR=.8;
}
