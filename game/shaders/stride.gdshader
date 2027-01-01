shader_type spatial;
render_mode cull_disabled;
uniform mat4 to_body;
uniform mat4 from_body;
uniform vec4 joints;
uniform float carry;
uniform float bob;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform bool textured=false;
uniform bool painted=false;
uniform vec4 base_color : source_color=vec4(1.0);
vec3 rotate_at(vec3 p,float h,float a){
	vec2 yz=p.yz-vec2(h,0.);
	return vec3(p.x,mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*yz+vec2(h,0.));
}
void vertex(){
	vec3 p=(to_body*vec4(VERTEX,1.)).xyz;
	float left=smoothstep(-.032,.032,p.x);
	float hip=mix(joints.x,joints.y,left);
	float knee=mix(joints.z,joints.w,left);
	float legs=1.-smoothstep(.45,.56,p.y);
	float sleeve=smoothstep(.094,.139,abs(p.x))*(1.-smoothstep(.75,.85,p.y))*smoothstep(.315,.43,p.y);
	vec3 leg=mix(p,rotate_at(p,.28,knee),1.-smoothstep(.22,.34,p.y));
	leg=mix(p,rotate_at(leg,.52,hip),legs);
	vec3 arm=mix(p,rotate_at(p,.625,carry*.81),1.-smoothstep(.58,.68,p.y));
	arm=rotate_at(arm,.79,mix(-hip*.66,.57,carry));
	p=mix(leg,arm,sleeve);
	p.y+=bob*smoothstep(.08,.52,p.y);
	VERTEX=(from_body*vec4(p,1.)).xyz;
	NORMAL=rotate_at(NORMAL,0.,hip*legs*(1.-sleeve)-hip*.66*sleeve);
}
void fragment(){
	vec4 tint=base_color;
	if(textured){tint*=texture(cloth,UV);}
	if(painted){tint*=COLOR;}
	if(tint.a<.32){discard;}
	ALBEDO=tint.rgb;
	ROUGHNESS=.72;
}
