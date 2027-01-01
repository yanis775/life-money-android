shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform mat4 previous_view_projection;
uniform float strength : hint_range(0.0, 0.9) = 0.35;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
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
	vec3 result = texture(screen_tex,uv).rgb * 0.34;
	for (int i=1;i<=3;i++) {
		float offset = float(i) / 3.0;
		result += texture(screen_tex,clamp(uv+velocity*offset,vec2(0.001),vec2(0.999))).rgb * 0.15;
		result += texture(screen_tex,clamp(uv-velocity*offset*0.5,vec2(0.001),vec2(0.999))).rgb * 0.07;
	}
	ALBEDO = result;
}
