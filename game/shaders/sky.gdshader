shader_type sky;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode disable_fog;
#else
render_mode use_half_res_pass, disable_fog;
#endif
uniform sampler2D park_light : source_color, filter_linear, repeat_enable;
uniform bool use_park=false;
uniform float daylight : hint_range(0.0,1.0) = 1.0;
uniform float cloudiness : hint_range(0.0,1.0) = .25;
uniform float cloud_quality : hint_range(0.0,1.0) = 1.0;
uniform vec3 sun_direction = vec3(.3,.7,-.5);
uniform float cloud_offset=0.0;

float hash(vec3 p) {
	p=fract(p*.3183099+vec3(.15,.37,.72)); p*=17.0;
	return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float noise3(vec3 p) {
	vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
float fbm(vec3 p) {
	return noise3(p)*.60+noise3(p*2.03+vec3(1.7,3.8,4.2))*.27+noise3(p*4.08)*.13;
}
vec3 atmosphere(vec3 d) {
	float h=max(d.y,0.0);
	float mu=dot(d,normalize(sun_direction));
	// Rayleigh-like molecular scattering and an anisotropic Mie aerosol lobe.
	float air=1.0/max(.10,h+.12);
	vec3 beta=vec3(.105,.205,.405);
	vec3 trans=exp(-beta*air);
	float rayleigh_phase=.75*(1.0+mu*mu);
	float g=.78;
	float mie_phase=(1.0-g*g)/pow(max(.04,1.0+g*g-2.0*g*mu),1.5);
	vec3 zenith=vec3(.115,.36,.78);
	vec3 horizon=vec3(.72,.80,.85);
	vec3 base=mix(horizon,zenith,pow(h,.48))*rayleigh_phase*.91;
	base+=vec3(.87,.65,.38)*mie_phase*.016;
	float evening=(1.0-smoothstep(.03,.34,sun_direction.y))*smoothstep(-.16,.06,sun_direction.y);
	base=mix(base,base*vec3(1.12,.73,.46)+vec3(.32,.092,.032)*pow(1.0-h,3.0)*max(mu,0.0),evening*.85);
	base*=mix(vec3(.74,.82,.92),trans+vec3(.18,.22,.24),.32);
	base=mix(base,mix(vec3(.058,.080,.125),vec3(.48,.53,.60),1.0-h)*.27,cloudiness*.22);
	vec3 night=mix(vec3(.034,.042,.080),vec3(.005,.012,.038),pow(h,.46));
	float stars=step(.9984,hash(floor(d*630.0)))*smoothstep(.07,.38,h);
	night+=vec3(stars*.35);
	base=mix(night,base,daylight);
	float disc=smoothstep(.99988,.999965,mu)*smoothstep(-.015,.035,sun_direction.y);
	base+=vec3(2.4,1.85,1.18)*disc;
	return base;
}
float density(vec3 p,float height_fraction) {
	float profile=smoothstep(0.0,.22,height_fraction)*(1.0-smoothstep(.70,1.0,height_fraction));
	float f=fbm(p+vec3(cloud_offset*.08,0.0,cloud_offset*.023));
	float coverage=.72-cloudiness*.34;
	return smoothstep(coverage,coverage+.23,f)*profile;
}
// Sample a finite cloud slab along the eye ray. Extinction/transmittance and a
// secondary sample toward the sun create depth and self-shadowing.
vec4 cloud_volume(vec3 ray) {
	if(ray.y<.025||cloud_quality<.1) { return vec4(0.0); }
	float y=max(ray.y,.08);
	float near_t=1.15/y;
	float far_t=2.1/y;
	float samples=mix(8.0,19.0,cloud_quality);
	float dt=(far_t-near_t)/samples;
	float transmittance=1.0;
	vec3 light=vec3(0.0);
	for(int i=0;i<20;i++) {
		if(float(i)>=samples||transmittance<.035) { break; }
		float t=near_t+(float(i)+.5)*dt;
		vec3 pos=ray*t*2.8;
		float h=clamp((ray.y*t-1.15)/.95,0.0,1.0);
		float rho=density(pos,h);
		if(rho>.005) {
			float shade=density(pos+normalize(sun_direction)*.46,clamp(h+.10,0.0,1.0));
			float direct=exp(-shade*2.25)*(.6+.4*max(dot(ray,sun_direction),0.0));
			vec3 color=mix(vec3(.35,.38,.43),vec3(1.02,.97,.88),direct)*mix(.15,1.0,daylight);
			float alpha=1.0-exp(-rho*dt*3.1);
			light+=transmittance*alpha*color;
			transmittance*=1.0-alpha;
		}
	}
	float opacity=(1.0-transmittance)*smoothstep(.025,.16,ray.y);
	return vec4(light/max(1.0-transmittance,.001),opacity);
}
void sky() {
	vec3 ray=normalize(EYEDIR);
	if(AT_HALF_RES_PASS) {
		vec4 cloud=cloud_volume(ray);
		COLOR=cloud.rgb;
		ALPHA=cloud.a;
	} else {
		vec3 base=atmosphere(ray);
		if(AT_CUBEMAP_PASS) {
			// Reflect the principal sky illumination without expensive cloud marching.
			vec2 coords=vec2(atan(ray.x,-ray.z)/6.2831853+.5,acos(clamp(ray.y,-1.0,1.0))/3.14159265);
			vec3 radiance=min(texture(park_light,coords).rgb,vec3(3.2));
			COLOR=use_park ? mix(base,radiance,.48*daylight*(1.0-cloudiness*.6)) : base;
		} else {
			if(use_park && ray.y>.07){
				vec2 uv=vec2(atan(ray.x,-ray.z)/6.2831853+.5,acos(clamp(ray.y,-1.,1.))/3.14159265);
				vec3 sky_photo=min(texture(park_light,uv).rgb,vec3(3.));
				base=mix(base,sky_photo,.22*daylight*smoothstep(.07,.38,ray.y)*(1.-cloudiness));
			}
			float horizon=exp(-max(0.,ray.y)*10.)*smoothstep(-.05,.08,ray.y);
			float gleam=pow(max(0.,dot(ray,normalize(sun_direction))),14.);
			base+=horizon*daylight*(vec3(.065,.067,.073)+gleam*vec3(.27,.145,.061));
			#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			// GLES has no separate half-resolution sky buffer on this renderer.
			vec4 direct_cloud=cloud_volume(ray);
			COLOR=mix(base,direct_cloud.rgb,direct_cloud.a);
			#else
			COLOR=mix(base,HALF_RES_COLOR.rgb,HALF_RES_COLOR.a);
			#endif
		}
	}
}
