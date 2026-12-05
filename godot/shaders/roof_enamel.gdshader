shader_type spatial;
render_mode cull_disabled;

uniform vec4 roof_color : source_color = vec4(0.34, 0.22, 0.57, 1.0);
uniform vec4 seam_color : source_color = vec4(0.62, 0.48, 0.82, 1.0);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tile = world_position.xz * vec2(1.2, 1.5);
	float row = floor(tile.y);
	tile.x += mod(row, 2.0) * 0.5;
	vec2 edge = abs(fract(tile) - 0.5);
	float engraved_seam = max(step(0.475, edge.x), step(0.46, edge.y));
	float glaze = 0.96 + 0.04 * sin(world_position.x * 2.7 + world_position.z * 1.4);
	ALBEDO = mix(roof_color.rgb * glaze, seam_color.rgb, engraved_seam * 0.34);
	METALLIC = 0.17;
	ROUGHNESS = mix(0.38, 0.62, engraved_seam);
}
