shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 dye : source_color;
uniform int detail = 0;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	// Classic GLB has no authored normals. Use the actual face in view space.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face, VIEW) < 0.0) { face = -face; }
	NORMAL = face;
	float key = clamp(dot(face, normalize(vec3(-0.65, 0.6, 0.45))), 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(face, VIEW), 0.0, 1.0), 3.0);
	vec3 fabric = dye;
	if (detail == 1) {
		vec2 p = local.xy;
		float border = length(p / vec2(0.31, 0.53));
		float piping = 1.0 - smoothstep(0.015, 0.05, abs(border - 0.91));
		vec2 q = abs(p / vec2(0.14, 0.21));
		float star = 1.0 - smoothstep(0.91, 1.04, sqrt(q.x) + sqrt(q.y));
		float orbit = 1.0 - smoothstep(0.005, 0.014, abs(length(p) - 0.106));
		fabric = mix(vec3(0.15,0.07,0.4), vec3(0.39,0.16,0.59), 0.5 + p.y);
		float hem = 1.0 - smoothstep(0.005,0.022,abs(border-0.81));
		float embroidery = hem * smoothstep(0.26,0.68,cos(atan(p.y,p.x+0.00001)*24.0));
		fabric *= 0.94 + 0.06*cos(p.x*53.0+p.y*2.7);
		fabric = mix(fabric,vec3(1.0,0.74,0.26),max(max(embroidery,piping),max(star,orbit)));
	} else if (detail == 2) {
		float strand = local.x * (71.0 + local.y * 68.0) + local.y * 4.0;
		float silk = pow(max(0.0,cos(local.y*16.0+0.45*cos(strand*0.23))),12.0);
		fabric *= vec3(0.78,0.64,0.55)*(0.94+0.06*cos(strand));
		fabric += vec3(0.18,0.07,0.03)*silk*key;
	} else if (detail == 3) {
		vec2 cell = local.xy*vec2(12.0,16.0);
		cell.x += 0.5*mod(floor(cell.y),2.0);
		float scallop = length((fract(cell)-vec2(0.5,0.0))*vec2(1.0,0.7));
		fabric *= 0.92+0.15*smoothstep(0.58,0.71,scallop);
		fabric += vec3(0.14,0.32,0.24)*edge;
	} else if (detail == 4) {
		fabric = mix(dye,vec3(1.0,0.45,0.72),0.38+0.36*sin(local.x*4.5));
		fabric += vec3(0.15,0.12,0.20)*edge;
	}
	ALBEDO = fabric * (0.69 + key * 0.35);
	EMISSION = fabric * (0.07 + key * 0.22) + vec3(0.13, 0.095, 0.18) * edge;
	if (detail == 3 || detail == 4) {
		EMISSION += fabric * (0.32 + 0.12 * key);
	}
	ROUGHNESS = 0.86;
}
