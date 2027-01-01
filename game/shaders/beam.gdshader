shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, depth_test_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest;
uniform float power = 0.0;
varying vec3 local_exit;
void vertex(){ local_exit=VERTEX; }
void fragment(){
	float depth=texture(scene_depth,SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc=vec3(SCREEN_UV,depth)*2.0-1.0;
	#else
	vec3 ndc=vec3(SCREEN_UV*2.0-1.0,depth);
	#endif
	vec4 scene=INV_PROJECTION_MATRIX*vec4(ndc,1.0);
	float opaque_distance=length(scene.xyz)/max(scene.w,0.00001);
	vec3 origin=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
	vec3 ray=normalize(local_exit-origin);
	vec3 bounds=vec3(2.4,1.65,2.4);
	vec3 entry=(-sign(ray)*bounds-origin)/(ray+vec3(0.000001));
	float start=max(0.0,max(entry.x,max(entry.y,entry.z)));
	float finish=min(opaque_distance,length(local_exit-origin));
	float stride=max(finish-start,0.0)/12.0;
	float energy=0.0;
	for(int i=0;i<12;i++){
		vec3 pos=origin+ray*(start+(float(i)+0.5)*stride);
		float h=1.65-pos.y;
		float radius=0.13+0.65*h;
		float cone=1.0-smoothstep(0.1,1.0,length(pos.xz)/max(radius,0.01));
		energy+=stride*cone*(1.0-smoothstep(2.8,3.3,h))/(0.65+h*h);
	}
	ALBEDO=vec3(1.0,0.67,0.32)*energy*power;
	ALPHA=1.0;
}
