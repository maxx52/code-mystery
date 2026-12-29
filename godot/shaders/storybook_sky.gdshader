shader_type sky;
uniform bool evening = false;

uniform vec3 zenith_color : source_color = vec3(0.16, 0.32, 0.63);
uniform vec3 upper_horizon_color : source_color = vec3(0.52, 0.76, 0.95);
uniform vec3 sunset_color : source_color = vec3(1.0, 0.73, 0.56);
uniform sampler2D cloud_alpha_map : source_color, repeat_enable, filter_linear_mipmap;

float seed(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(seed(i), seed(i+vec2(1,0)), f.x),
		mix(seed(i+vec2(0,1)),seed(i+vec2(1,1)),f.x), f.y);
}

float billows(vec2 p) {
	float n = 0.0;
	float gain = 0.54;
	for (int i=0; i<5; i++) {
		n += gain*cloud_noise(p);
		p = mat2(vec2(1.7,-1.23),vec2(1.23,1.7))*p + vec2(3.2,0.9);
		gain *= 0.48;
	}
	return n;
}

// Stereographic projection keeps the constellations continuous across the panorama seam.
float stars(vec2 p) {
	vec2 cell = floor(p);
	float lum = seed(cell);
	vec2 d = abs(fract(p)-0.25-0.5*vec2(seed(cell+4.0),seed(cell-8.0)));
	float r = length(d);
	float rays = max(0.0,1.0-55.0*d.x*d.y*20.0)*exp(-r*6.0);
	return smoothstep(0.86,1.0,lum)*(exp(-r*r*680.0)+step(0.974,lum)*rays);
}

vec3 twilight(vec3 dir) {
	float y = max(dir.y,0.0);
	vec2 p = dir.xz/(1.0+y);
	float mist = billows(p*8.0);
	vec3 sky = mix(vec3(1.0,0.58,0.39),vec3(0.46,0.25,0.73),smoothstep(0.0,0.18,y));
	sky = mix(sky,vec3(0.022,0.034,0.19),smoothstep(0.06,0.37,y));
	float nebula = exp(-abs(dir.y + dir.x*0.42 - 0.37 + 0.23*(mist-0.5))*10.0);
	float filaments = billows(p*43.0);
	sky += nebula*mist*filaments*vec3(0.36,0.24,0.83);
	sky += vec3(.70,.80,1.0)*stars(p*265.0)*nebula*mist;
	sky += (stars(p*54.0)+0.45*stars(p*173.0))*smoothstep(0.04,0.28,y)*vec3(1.25,1.24,1.38);
	float moon = distance(dir, normalize(vec3(-0.54,0.31,-0.95)));
	sky += vec3(0.48,0.53,0.85)*exp(-moon*14.0);
	sky = mix(sky,vec3(1.0,0.96,0.83),1.0-smoothstep(0.035,0.038,moon));
	float vapor = billows(dir.xz*1.35/(0.18+y)) + mist*0.20 + filaments*0.095 - y*0.44;
	vec3 silk = mix(vec3(1.0,0.68,0.54),vec3(0.77,0.41,0.78),smoothstep(0.05,0.28,y));
	silk = mix(silk,vec3(0.23,0.14,0.48),smoothstep(0.52,0.79,vapor));
	return mix(sky,silk,smoothstep(0.54,0.64,vapor)*smoothstep(0.0,0.07,y));
}

void sky() {
	if (evening) {
		COLOR = twilight(normalize(EYEDIR));
	} else {
		vec3 direction = normalize(EYEDIR);
		float elevation = max(direction.y, 0.0);
		vec3 horizon = mix(upper_horizon_color, sunset_color, 0.38 + 0.32 * direction.x);
		COLOR = mix(horizon, zenith_color, smoothstep(0.0, 0.75, elevation));
		float sun_distance = distance(direction, normalize(vec3(0.42, 0.25, -0.87)));
		float sun_disc = 1.0 - smoothstep(0.018, 0.034, sun_distance);
		float sun_halo = exp(-sun_distance * 24.0) * 0.32;
		COLOR = mix(COLOR, vec3(1.0, 0.79, 0.58), clamp(sun_disc + sun_halo, 0.0, 1.0));
		// The equirectangular cloud atlas is seamless and needs only one texture sample.
		vec2 cloud_uv = vec2(atan(direction.z, direction.x) / TAU + 0.5, 0.5 - asin(clamp(direction.y, -1.0, 1.0)) / PI);
		vec4 cloud = texture(cloud_alpha_map, cloud_uv);
		COLOR = mix(COLOR, cloud.rgb, cloud.a * 0.52);
	}
}
