shader_type spatial;
render_mode cull_disabled;
uniform sampler2D planar : filter_linear, repeat_disable;
uniform float reflection_mix = 0.0;
void fragment() {
	vec2 p=UV*16.0;
	vec2 wave=vec2(sin(p.x*3.1+p.y*1.7+TIME*.8),cos(p.y*4.2-p.x*1.3+TIME*.71));
	wave+=.35*sin(p.yx*8.0+TIME*.49);
	NORMAL_MAP=normalize(vec3(wave*.09,1.0))*.5+.5;
	float fresnel=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),3.0);
	vec2 uv=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+wave*.004;
	vec3 reflected=texture(planar,clamp(uv,vec2(.002),vec2(.998))).rgb;
	float weight=reflection_mix*(.28+.58*fresnel);
	ALBEDO=vec3(.033,.13,.115)*(1.0-weight);
	EMISSION=reflected*weight;
	ROUGHNESS=.14+.04*wave.x;
	METALLIC=.18;
	SPECULAR=.48;
}
