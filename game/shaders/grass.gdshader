shader_type spatial;
render_mode cull_disabled;
varying float height;
varying float tint;
void vertex(){
	vec2 base=MODEL_MATRIX[3].xz;
	height=clamp(VERTEX.y*4.2,0.0,1.0);
	tint=.5+.24*sin(dot(base,vec2(.72,.36)))+.22*cos(dot(base,vec2(17.1,7.3)));
	float wind=sin(TIME*1.83+dot(base,vec2(.76,.38)))+.33*sin(TIME*3.1+base.y);
	VERTEX.xz+=height*height*wind*vec2(.048,.019);
}
void fragment(){
	vec3 tip=mix(vec3(.091,.209,.029),vec3(.29,.375,.097),tint);
	ALBEDO=mix(vec3(.019,.046,.008),tip,sqrt(height));
	ROUGHNESS=.88;
	BACKLIGHT=tip*.48;
}
