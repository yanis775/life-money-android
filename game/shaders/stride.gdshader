shader_type spatial;
render_mode cull_disabled;
uniform sampler2D height_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D weave_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fabric_orm : repeat_enable, filter_linear_mipmap;
varying vec2 garment_uv;
varying float skin_mask;
varying float woven;
varying float crease;
uniform vec4 joints;
uniform vec4 arms;
uniform vec2 ankles;
uniform vec4 body;
uniform vec4 torso;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform bool textured=false;
uniform bool painted=false;
uniform vec4 base_color : source_color=vec4(1.0);
mat2 spin(float a){
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
vec2 pivot(vec2 p,float h,float a){
	return spin(a)*(p-vec2(h,0.))+vec2(h,0.);
}
void vertex(){
	// UV.x identifies complete anatomical regions, including shoes, cuffs and fingers.
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	float h=p.y;
	skin_mask=UV2.x;
	woven=UV2.y;
	garment_uv=vec2(p.x+p.z*.61,p.y)*2.1;
	float relief=textureLod(height_tex,garment_uv,1.).r-.5;
	p+=n*(relief*.009*woven);
	crease=1.-.19*exp(-abs(h-1.465)*45.)-.12*exp(-abs(h-.99)*64.);
	float id=floor(UV.x*4.+.5);
	float side=mod(id+1.,2.);
	if(id>.5 && id<2.5){
		float ankle=mix(ankles.x,ankles.y,side)*(1.-smoothstep(.115,.19,h));
		float knee=mix(joints.z,joints.w,side)*(1.-smoothstep(.42,.56,h));
		float hip=mix(joints.x,joints.y,side)*(1.-smoothstep(.79,.94,h));
		p.yz=pivot(p.yz,.11,ankle);
		p.yz=pivot(p.yz,.51,knee);
		p.yz=pivot(p.yz,.91,hip);
		n.yz=spin(hip+knee+ankle)*n.yz;
		p.x+=body.y*smoothstep(.15,.9,h);
	}else{
		bool arm=id>2.5;
		if(arm){
			float elbow=mix(arms.z,arms.w,side)*(1.-smoothstep(1.02,1.17,h));
			float shoulder=mix(arms.x,arms.y,side)*(1.-smoothstep(1.32,1.44,h));
			p.yz=pivot(p.yz,1.10,elbow);
			p.yz=pivot(p.yz,1.38,shoulder);
			n.yz=spin(shoulder+elbow)*n.yz;
		}
		float chest=arm ? 1. : smoothstep(.96,1.36,h);
		float head=smoothstep(1.45,1.55,h);
		float yaw=mix(torso.x*chest,torso.y,head);
		float lean=body.z*(1.-head*.44);
		p.y+=chest*torso.z;
		p.yz=pivot(p.yz,.95,lean);
		n.yz=spin(lean)*n.yz;
		p.xz=spin(yaw)*p.xz;
		n.xz=spin(yaw)*n.xz;
		p.xy=spin(-body.w)*(p.xy-vec2(0.,.94))+vec2(body.y,.94);
		n.xy=spin(-body.w)*n.xy;
	}
	p.y+=body.x;
	VERTEX=p;
	NORMAL=n;
}
void fragment(){
	vec4 tint=base_color;
	if(textured){tint*=texture(cloth,UV);}
	if(painted){tint*=COLOR;}
	if(tint.a<.32){discard;}
	vec3 orm=texture(fabric_orm,garment_uv).rgb;
	vec3 weave=texture(weave_tex,garment_uv).rgb;
	float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	// Mobile approximation for diffuse light transmitted through warm skin.
	BACKLIGHT=skin_mask*vec3(.24,.077,.042)*(.44+.56*grazing);
	ALBEDO=tint.rgb*mix(vec3(1.),vec3(.53)+weave,woven);
	AO=crease*mix(1.,orm.r,woven);
	ROUGHNESS=mix(.72,orm.g,woven)-.19*skin_mask;
	SPECULAR=.32+.06*skin_mask;
}
