// Material for parts, the test cart and the builder (WB-030): smooth toy plastic
// with a soft rim of light, slightly darker undersides (reads as contact shadow
// even where the phone draws no shadow), and an optional painted-wood grain.
// No textures, one pass.
shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.42;
// 0 = plastic, 1 = painted wood with a faint grain along the part's X axis.
uniform float wood : hint_range(0.0, 1.0) = 0.0;
uniform float rim : hint_range(0.0, 1.0) = 0.22;

varying vec3 local_pos;
varying vec3 world_normal;

void vertex() {
	local_pos = VERTEX;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = albedo;
	float grain = sin((local_pos.y * 7.0 + local_pos.z * 5.0 + sin(local_pos.x * 1.7) * 0.6) * 9.42);
	col *= 1.0 - wood * 0.08 * (grain * 0.5 + 0.5);
	col *= 1.0 - 0.28 * clamp(-world_normal.y, 0.0, 1.0);
	ALBEDO = col;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * fresnel * rim;
}
