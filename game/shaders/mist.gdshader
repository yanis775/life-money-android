shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float density=0.0;
uniform vec3 tint=vec3(.58,.68,.85);
uniform vec3 sun_dir=vec3(.6,.65,.0);
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
void fragment(){
	float depth=texture(depth_map,SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc=vec3(SCREEN_UV,depth)*2.-1.;
	#else
	vec3 ndc=vec3(SCREEN_UV*2.-1.,depth);
	#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*normalize(view.xyz);
	float reach=min(52.,length(view.xyz)/max(.00001,view.w));
	// Integrate a drifting layer in world space up to the nearest opaque surface.
	float step_len=reach/6.;
	float tau=0.;
	for(int i=0;i<6;i++){
		vec3 sample_p=CAMERA_POSITION_WORLD+ray*(float(i)+.5)*step_len;
		float layer=exp(-max(0.,sample_p.y)*.53);
		float noise_value=textureLod(turbulence,sample_p.xz*.024+vec2(TIME*.003,0.),2.).r;
		tau+=layer*(.35+noise_value)*step_len;
	}
	float forward_scatter=pow(max(0.,dot(ray,sun_dir)),8.);
	ALBEDO=tint+vec3(.52,.38,.21)*forward_scatter;
	ALPHA=min(.46,1.-exp(-density*tau));
}
