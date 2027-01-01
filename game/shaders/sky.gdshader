shader_type sky;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float cloudiness : hint_range(0.0, 1.0) = 0.4;
uniform float cloud_quality : hint_range(0.0, 1.0) = 1.0;
uniform vec3 sun_direction = vec3(0.3, 0.7, -0.5);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.15, 0.37, 0.72));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),
	mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),
	mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(0.0, d.y);
	float sun = max(dot(d,normalize(sun_direction)),0.0);
	vec3 day = mix(vec3(0.82,0.87,0.89),vec3(0.15,0.40,0.74),pow(h,0.45));
	vec3 night = mix(vec3(0.10,0.13,0.23),vec3(0.008,0.016,0.052),h);
	vec3 base = mix(night,day,daylight) + daylight * vec3(1.0,0.68,0.32)*pow(sun,16.0)*0.45;
	base += vec3(1.0,0.91,0.72)*smoothstep(0.9988,0.9997,sun)*daylight;
	if (d.y > 0.04 && cloud_quality > 0.0) {
		vec3 accum = vec3(0.0); float trans = 1.0;
		float y = max(d.y,0.09);
		for (int i=0; i<10; i++) {
			if (float(i) >= mix(4.0,10.0,cloud_quality)) { break; }
			float t = (1.1 + float(i)*0.095)/y;
			vec3 p = d*t*3.4 + vec3(TIME*0.022,0.0,TIME*0.012);
			float n = noise3(p)*0.73 + noise3(p*2.35)*0.27;
			float dens = smoothstep(0.76-cloudiness*0.40,0.9-cloudiness*0.34,n) * 0.48;
			vec3 light = mix(vec3(0.1,0.14,0.24),mix(vec3(0.69,0.74,0.81),vec3(1.0,0.96,0.88),0.4+0.6*sun),daylight);
			accum += trans*dens*light; trans *= 1.0-dens;
		}
		base = mix(base,base*trans+accum,smoothstep(0.04,0.19,d.y));
	}
	COLOR = base;
}
