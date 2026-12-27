shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float wind_strength = 0.14;

void vertex() {
	vec2 field = MODEL_MATRIX[3].xz;
	float phase = TIME * 1.65 + dot(field, vec2(0.84, 0.47)) + INSTANCE_CUSTOM.r * 0.82;
	float height_factor = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.x += sin(phase) * wind_strength * height_factor;
	VERTEX.z += cos(phase * 0.73) * wind_strength * 0.42 * height_factor;
}

void fragment() {
	float variation = clamp(COLOR.r, 0.0, 1.0);
	vec3 tip = mix(vec3(0.25, 0.51, 0.23), vec3(0.72, 0.82, 0.34), variation);
	ALBEDO = mix(vec3(0.13, 0.28, 0.11), tip, UV.y);
	ROUGHNESS = 0.94;
}
