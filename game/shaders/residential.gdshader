shader_type spatial;
varying float seed;
void vertex(){
	seed=fract(sin(dot(MODEL_MATRIX[3].xyz,vec3(3.73,17.52,10.26)))*1473.0);
}
void fragment(){
	vec3 sight=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL));
	vec2 uv=UV-.065*sight.xy/max(.2,sight.z);
	float fold=.5+.5*cos(uv.x*128.0+seed);
	float curtain=smoothstep(.15+.26*seed,.2+.26*seed,abs(uv.x-.5));
	float blind=step(uv.y,.13+seed*.35)*(.55+.35*sin(uv.y*144.0));
	vec3 lining=mix(vec3(.018,.028,.033),vec3(.33,.282,.206)*(.55+.4*fold),curtain);
	lining=mix(lining,vec3(.23,.23,.20),blind);
	float grazing=pow(1.0-clamp(sight.z,0.0,1.0),3.0);
	ALBEDO=mix(lining,vec3(.115,.19,.228),.24+.55*grazing);
	ROUGHNESS=.105;
	METALLIC=.35+.44*grazing;
	SPECULAR=.8;
}
