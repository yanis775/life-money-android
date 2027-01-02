shader_type spatial;
uniform sampler2D diffuse_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D weather_map : repeat_enable, filter_linear_mipmap;
uniform float wetness=0.0;
uniform bool detailed=true;
varying vec2 world;
varying vec2 local_xz;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	local_xz=VERTEX.xz;
}
void fragment(){
	vec2 uv=world*.35;
	vec3 stain=texture(weather_map,world/18.0).rgb;
	vec3 paint=texture(diffuse_map,uv).rgb;
	vec3 orm=texture(surface_map,uv).rgb;
	vec3 bump=texture(bump_map,uv).rgb;
	float lateral=min(abs(local_xz.x),abs(local_xz.y));
	float edge=smoothstep(3.42,4.0,lateral);
	float tracks=1.0-smoothstep(.03,.38,abs(abs(lateral-1.96)-.74));
	float damp=wetness*smoothstep(.33,.68,stain.r+.12*edge);
	float puddle=smoothstep(.54,.77,damp);
	float wear=tracks*(.45+.55*stain.g);
	vec2 ripple=vec2(0.0);
	if(detailed && puddle>.01){
		vec2 cell=world*2.35;
		vec2 p=fract(cell)-.5;
		float seed=fract(sin(dot(floor(cell),vec2(43.27,72.11)))*739.12);
		float phase=fract(TIME*1.83+seed);
		float r=length(p);
		float wave=sin((r-phase*.44)*78.0)*(1.0-smoothstep(.0,.11,abs(r-phase*.44)));
		ripple=p*wave*(1.0-phase)*.18;
	}
	ALBEDO=paint*(.79+.41*stain.g)*(1.0-.17*wear)*(1.0-.48*damp-.15*wetness);
	ALBEDO=mix(ALBEDO,vec3(.085,.062,.035),edge*stain.b*.48);
	// Broken aggregate collects near the kerb, with faded rubber in the wheel paths.
	float aggregate=smoothstep(.57,.74,texture(weather_map,world*.52).b)*edge;
	ALBEDO*=1.0-.17*aggregate-.045*tracks;
	AO=orm.r*(1.0-.14*edge);
	ROUGHNESS=mix(max(.38,orm.g-.13*wear-.22*wetness),.085,puddle);
	NORMAL_MAP=mix(bump,vec3(.5+ripple,1.0),puddle*.96);
	NORMAL_MAP_DEPTH=.65;
	SPECULAR=.42+.22*damp;
}
