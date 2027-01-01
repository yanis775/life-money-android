shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pattern : filter_linear_mipmap;
uniform sampler2D leaf_diff : source_color, filter_linear_mipmap;
uniform sampler2D leaf_normal : filter_linear_mipmap;
varying float tint;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	tint=fract(sin(dot(p,vec3(13.13,7.57,21.41)))*4637.21);
	float sway=sin(TIME*1.67+dot(p.xz,vec2(.75,.35)))+.28*sin(TIME*3.25+tint*10.0);
	VERTEX.z+=.032*sway*UV.x+.024*abs(UV.y-.5);
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float width=pow(max(0.0,1.0-p.x*p.x),.82)*(.69+.042*sin(p.x*52.0));
	ALPHA=width-abs(p.y)>.0 ? 1.0 : 0.0;
	ALPHA_SCISSOR_THRESHOLD=.5;
	vec2 atlas_uv=UV*.24+floor(vec2(tint,fract(tint*17.))*4.)*.25;
	vec3 leaf=texture(leaf_diff,atlas_uv).rgb;
	vec3 veins=texture(leaf_normal,atlas_uv).rgb;
	vec3 detail=texture(pattern,UV).rgb;
	float vein=detail.r*1.7-.60;
	NORMAL_MAP=vec3(.5+.13*(detail.b-.5),.5+.11*sign(p.y),1.0);
	ALBEDO=mix(vec3(.032,.092,.012),vec3(.174,.281,.038),tint)+vec3(.067,.07,.017)*vein;
	ALBEDO=mix(ALBEDO,leaf,.48*smoothstep(.014,.092,leaf.g));
	NORMAL_MAP=mix(NORMAL_MAP,veins,.47);
	ROUGHNESS=.42+detail.g*.42;
	BACKLIGHT=vec3(.158,.24,.046);
}
