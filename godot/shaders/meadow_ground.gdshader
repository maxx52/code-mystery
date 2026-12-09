shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_grass : source_color = vec3(0.27, 0.39, 0.18);
uniform vec3 sunlit_grass : source_color = vec3(0.56, 0.67, 0.30);
uniform vec3 meadow_earth : source_color = vec3(0.43, 0.32, 0.22);
uniform sampler2D grass_albedo : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float broad = value_noise(world_xz * 0.16);
	float fine = value_noise(world_xz * 1.8);
	float worn = smoothstep(0.48, 0.72, value_noise(world_xz * 0.055 + 19.0));
	vec3 grass = mix(deep_grass, sunlit_grass, broad * 0.62 + fine * 0.10);
	vec3 texture_color = texture(grass_albedo, world_xz * 0.105).rgb;
	grass *= mix(vec3(0.82), texture_color * 1.52, 0.68);
	ALBEDO = mix(grass, meadow_earth, worn * 0.30);
	ROUGHNESS = 0.98;
}
