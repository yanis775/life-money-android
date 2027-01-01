shader_type spatial;
varying vec3 local;
varying float seed;
void vertex(){
	seed=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(23.4,17.1)))*2158.0);
	vec3 a=VERTEX*10.0+seed*17.0;
	float irregular=sin(a.x)*sin(a.z)*cos(a.y)+.4*sin(2.7*a.x+a.y)*cos(3.1*a.z);
	VERTEX+=NORMAL*(.14*irregular);
	VERTEX.x+=.028*sin(TIME*1.35+seed*8.0+VERTEX.y);
	local=VERTEX;
}
void fragment(){
	vec3 p=local*19.0;
	float clumps=sin(p.x+p.z)*cos(p.y*1.6)+.5*sin(p.z*3.0-p.x)*cos(p.y*3.6);
	float sunlit=clamp(.42+local.y*.29+.18*clumps+.19*seed,0.0,1.0);
	ALBEDO=mix(vec3(.015,.041,.009),vec3(.132,.241,.046),sunlit);
	ROUGHNESS=.88;
	BACKLIGHT=vec3(.083,.137,.025);
}
