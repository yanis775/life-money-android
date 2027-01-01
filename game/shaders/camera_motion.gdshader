shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform mat4 previous_view_projection;
uniform float strength : hint_range(0.0, 0.9) = 0.35;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
// Reconstruct view distance from reverse-Z for the mobile renderer.
float linear_depth(float z, mat4 inv) {
	return 1.0/max(.00001,z*inv[2].w+inv[3].w);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float z = texture(depth_tex, uv).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, z) * 2.0 - 1.0;
	#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, z);
	#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view /= max(view.w,0.00001);
	vec4 world = INV_VIEW_MATRIX * view;
	vec4 previous_clip = previous_view_projection * world;
	vec2 previous_uv = previous_clip.xy / max(previous_clip.w,0.0001) * 0.5 + 0.5;
	vec2 velocity = clamp((previous_uv - uv) * strength, vec2(-0.027), vec2(0.027));
	// Avoid excessive smearing at the sky plane.
	velocity *= smoothstep(0.00001,0.0004,z);
	vec3 result=texture(screen_tex,uv).rgb;
	if (dot(velocity,velocity)>0.00000012) {
		result*=.42;
		for(int i=1;i<=2;i++){
			vec2 delta=velocity*float(i)*.45;
			result+=texture(screen_tex,clamp(uv+delta,vec2(.001),vec2(.999))).rgb*.145;
			result+=texture(screen_tex,clamp(uv-delta,vec2(.001),vec2(.999))).rgb*.145;
		}
	}
	// Opposed samples cancel the first-order slope of a flat surface.
	float dist=-view.z;
	if(dist>.15 && dist<24.0){
		vec2 radius=vec2(1.0/VIEWPORT_SIZE.x,1.0/VIEWPORT_SIZE.y)*clamp(VIEWPORT_SIZE.y*.056/dist,2.0,28.0);
		float contact=0.0;
		for(int i=0;i<3;i++){
			vec2 axis=i==0 ? vec2(1.,0.) : (i==1 ? vec2(.5,.866) : vec2(-.5,.866));
			vec2 offset=axis*radius;
			float a=dist-linear_depth(texture(depth_tex,uv+offset).r,INV_PROJECTION_MATRIX);
			float b=dist-linear_depth(texture(depth_tex,uv-offset).r,INV_PROJECTION_MATRIX);
			float curvature=clamp(a,-.2,.2)+clamp(b,-.2,.2);
			contact+=smoothstep(.007,.085,curvature)*(1.0-smoothstep(.22,.54,max(abs(a),abs(b))));
		}
		result*=1.0-.087*contact*(1.0-smoothstep(14.,24.,dist));
	}
	ALBEDO=result;
}
