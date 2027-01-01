shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 0.035) = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 direction = (uv - vec2(0.5)) * strength;
	vec3 c = texture(screen_tex, uv).rgb * 0.4;
	c += texture(screen_tex, clamp(uv-direction,vec2(0.0),vec2(1.0))).rgb*0.2;
	c += texture(screen_tex, clamp(uv-direction*2.0,vec2(0.0),vec2(1.0))).rgb*0.2;
	c += texture(screen_tex, clamp(uv+direction,vec2(0.0),vec2(1.0))).rgb*0.2;
	COLOR = vec4(c,1.0);
}
