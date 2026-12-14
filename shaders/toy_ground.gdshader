// Grass-topped ground block for the island (WB-029): soft two-tone tiles on top
// (gives a sense of scale and movement), a grass lip over the edge, and
// layered soil below, like a cut-away toy diorama. Cheap: no textures.
shader_type spatial;

uniform vec3 grass_a : source_color = vec3(0.40, 0.69, 0.30);
uniform vec3 grass_b : source_color = vec3(0.42, 0.72, 0.31);
uniform vec3 grass_edge : source_color = vec3(0.33, 0.60, 0.25);
uniform vec3 soil_a : source_color = vec3(0.62, 0.42, 0.26);
uniform vec3 soil_b : source_color = vec3(0.56, 0.37, 0.23);
// World height of the block's top surface, and how far the grass hangs over.
uniform float top_y = 0.0;
uniform float lip = 0.16;
uniform float tile = 2.0;
uniform float band = 0.3;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth value noise in [0, 1].
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 cell = floor(world_pos.xz / tile);
	float checker = mod(cell.x + cell.y, 2.0);
	vec3 grass = mix(grass_a, grass_b, checker);
	float depth = top_y - world_pos.y;
	float soil_band = step(0.5, fract(depth / band * 0.5));
	vec3 soil = mix(soil_a, soil_b, soil_band);
	// Grass on top and on the lip; a slightly darker rim where it turns over the edge.
	float is_grass = max(step(0.6, world_normal.y), step(depth, lip));
	float rim = (1.0 - step(0.95, world_normal.y)) * is_grass;
	// Detail on the grass (WB-035): broad lighter and darker patches, plus fine
	// speckle close up that fades out with distance (far away it would only flicker).
	float patches = vnoise(world_pos.xz * 0.35) - 0.5;
	float speckle = hash21(floor(world_pos.xz * 14.0)) - 0.5;
	float near = 1.0 - smoothstep(6.0, 22.0, length(VERTEX));
	float top = step(0.6, world_normal.y) * is_grass;
	grass *= 1.0 + top * (patches * 0.16 + speckle * 0.07 * near);
	vec3 col = mix(soil, mix(grass, grass_edge, rim), is_grass);
	// Soil gets a little grain too, so the cliffs are not flat bands.
	col *= 1.0 + (1.0 - is_grass) * (hash21(floor(world_pos.xz * 9.0) + floor(world_pos.y * 9.0)) - 0.5) * 0.10;
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
