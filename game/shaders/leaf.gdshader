shader_type spatial;
render_mode cull_disabled;
varying float color_variation;
void vertex() {
	color_variation=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(12.9898,78.233)))*43758.5453);
	VERTEX.x += sin(TIME*1.1 + color_variation*21.0)*UV.y*.025;
}
void fragment() {
	vec2 p=UV*2.0-1.0;
	float shape=1.0-(abs(p.x)*abs(p.x)+abs(p.y)*abs(p.y)*1.6);
	ALPHA=smoothstep(-.04,.05,shape);
	ALPHA_SCISSOR_THRESHOLD=.43;
	float vein=exp(-abs(p.x)*20.0)*.09;
	ALBEDO=mix(vec3(.10,.24,.055),vec3(.27,.44,.10),color_variation)+vein;
	ROUGHNESS=.9;
	BACKLIGHT=vec3(.15,.23,.05);
}
