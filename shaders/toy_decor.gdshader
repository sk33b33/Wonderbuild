// Material for island decorations, far islands, clouds and the goal flag (WB-032).
// The same toy plastic look as the parts (toy_plastic.gdshader), but each vertex
// carries its own colour, so a whole set of trees, rocks and flowers is one mesh
// and one draw call. Vertex colours are stored linear (no conversion here).
// Vertex alpha is how much a point sways in the wind: 0 for trunks and rocks,
// up to 1 for leaf tops and the free end of the flag. sway = 0 holds it still
// (Reduced motion).
shader_type spatial;

uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform float rim : hint_range(0.0, 1.0) = 0.18;
uniform float sway = 1.0;
uniform float sway_amount = 0.06;

varying vec3 world_normal;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = TIME * 1.3 + world.x * 0.35 + world.z * 0.25;
	float weight = (1.0 - COLOR.a) * sway * sway_amount;
	VERTEX.x += sin(phase) * weight;
	VERTEX.z += sin(phase * 0.8 + 1.7) * weight * 0.6;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = COLOR.rgb;
	col *= 1.0 - 0.28 * clamp(-world_normal.y, 0.0, 1.0);
	ALBEDO = col;
	ROUGHNESS = roughness;
	SPECULAR = 0.4;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * fresnel * rim;
}
