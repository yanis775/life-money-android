shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pattern : filter_linear_mipmap;
varying float height;
varying float tint;
void vertex(){
	vec2 base=MODEL_MATRIX[3].xz;
	height=UV.y;
	tint=.5+.24*sin(dot(base,vec2(.72,.36)))+.22*cos(dot(base,vec2(17.1,7.3)));
	float wind=sin(TIME*1.83+dot(base,vec2(.76,.38)))+.33*sin(TIME*3.1+base.y);
	VERTEX.xz+=height*height*wind*vec2(.048,.019);
}
void fragment(){
	vec3 tip=mix(vec3(.091,.209,.029),vec3(.29,.375,.097),tint);
	vec3 veins=texture(pattern,UV.yx).rgb;
	float fiber=cos(31.416*UV.x)*.065*(1.0-smoothstep(.03,.16,fwidth(UV.x)));
	float ridge=1.0-smoothstep(.0,.09,abs(UV.x-.5));
	ALBEDO=mix(vec3(.019,.046,.008),tip,sqrt(height))*(.74+.46*veins.r+fiber+.14*ridge);
	ROUGHNESS=.68+.25*veins.g;
	BACKLIGHT=tip*.48;
}
