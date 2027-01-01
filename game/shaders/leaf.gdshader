shader_type spatial;
render_mode cull_disabled;
varying float tint;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	tint=fract(sin(dot(p,vec3(13.13,7.57,21.41)))*4637.21);
	float sway=sin(TIME*1.67+dot(p.xz,vec2(.75,.35)))+.28*sin(TIME*3.25+tint*10.0);
	VERTEX.z+=.032*sway*UV.x+.024*abs(UV.y-.5);
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float width=pow(max(0.0,1.0-p.x*p.x),.82)*(.69+.024*sin(p.x*45.0));
	ALPHA=width-abs(p.y)>.0 ? 1.0 : 0.0;
	ALPHA_SCISSOR_THRESHOLD=.5;
	float vein=exp(-abs(p.y)*65.0)+.38*pow(max(0.0,cos((p.x-abs(p.y)*.65)*24.0)),12.0);
	ALBEDO=mix(vec3(.032,.092,.012),vec3(.174,.281,.038),tint)+vec3(.067,.07,.017)*vein;
	ROUGHNESS=.69;
	BACKLIGHT=vec3(.158,.24,.046);
}
