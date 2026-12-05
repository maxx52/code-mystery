shader_type spatial;
render_mode cull_disabled;

uniform vec4 base_color : source_color = vec4(0.82, 0.75, 0.68, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.48, 0.42, 0.4, 1.0);
uniform vec2 stone_scale = vec2(1.55, 0.58);
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 masonry(vec2 point) {
	vec2 cell = point / stone_scale;
	float row = floor(cell.y);
	cell.x += mod(row, 2.0) * 0.5;
	vec2 brick = fract(cell);
	float mortar = max(step(brick.x, 0.025), step(0.975, brick.x));
	mortar = max(mortar, max(step(brick.y, 0.055), step(0.945, brick.y)));
	float variation = hash21(floor(cell)) * 0.14 + 0.9;
	float grain = hash21(floor(point * 17.0)) * 0.035;
	return mix(base_color.rgb * (variation + grain), mortar_color.rgb, mortar);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 weights = pow(abs(n), vec3(4.0));
	weights /= max(weights.x + weights.y + weights.z, 0.0001);
	vec3 x_projection = masonry(world_position.zy);
	vec3 y_projection = masonry(world_position.xz);
	vec3 z_projection = masonry(world_position.xy);
	ALBEDO = x_projection * weights.x + y_projection * weights.y + z_projection * weights.z;
	ROUGHNESS = 0.88;
}
