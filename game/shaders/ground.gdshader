shader_type spatial;
uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lawn_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_orm : repeat_enable, filter_linear_mipmap;
uniform sampler2D mask : repeat_enable, filter_linear_mipmap;
uniform float wet=0.0;
varying vec2 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment(){
	vec2 uv=world*.32;
	vec2 turf=mat2(vec2(.8,.6),vec2(-.6,.8))*world*.49;
	vec3 large=texture(mask,world/88.).rgb;
	vec3 fine=texture(mask,world/14.).rgb;
	float blend=smoothstep(.40,.60,.66*large.r+.24*fine.g+.1*fine.b);
	vec3 base=texture(lawn,uv).rgb;
	vec3 grass=texture(lawn,turf).rgb;
	vec3 properties=mix(texture(grass_orm,uv).rgb,texture(grass_orm,turf).rgb,blend);
	ALBEDO=mix(base,grass,blend)*mix(vec3(.82,.93,.87),vec3(1.13,1.12,.94),large.g)*(1.0-.33*wet);
	vec3 gn=texture(lawn_n,turf).rgb;
	gn.xy=mat2(vec2(.8,-.6),vec2(.6,.8))*(gn.xy-.5)+.5;
	NORMAL_MAP=mix(texture(lawn_n,uv).rgb,gn,blend);
	NORMAL_MAP_DEPTH=.83;
	ROUGHNESS=clamp(properties.g-.29*wet*large.b,.34,1.);
	AO=properties.r;
}
