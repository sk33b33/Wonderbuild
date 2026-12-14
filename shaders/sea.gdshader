// Stylised sea around the island (WB-029): turquoise shallows near the beach
// fading to deep blue, a foam line on the shore and slow ripples moving out.
// One flat quad; all detail is per pixel, no textures. wave_speed is set to 0
// when Settings -> Reduced motion is on.
shader_type spatial;
render_mode cull_back;

uniform vec3 shallow : source_color = vec3(0.30, 0.78, 0.80);
uniform vec3 deep : source_color = vec3(0.12, 0.42, 0.72);
uniform vec3 foam : source_color = vec3(0.92, 0.97, 1.0);
// Half size of the beach the sea surrounds, and how wide the shallows are.
uniform vec2 shore_half = vec2(22.0, 22.0);
uniform float shore_round = 1.0;
uniform float shallow_width = 14.0;
uniform float wave_speed = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float shore_distance(vec2 p) {
	vec2 d = abs(p) - shore_half + vec2(shore_round);
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - shore_round;
}

void fragment() {
	float t = TIME * wave_speed;
	float d = max(shore_distance(world_pos.xz), 0.0);
	vec3 col = mix(shallow, deep, smoothstep(0.0, shallow_width, d));
	// Shore foam and rings of ripples travelling outwards, fading with distance.
	float shore = 1.0 - smoothstep(0.0, 0.8, d);
	float ring = smoothstep(0.86, 0.98, sin(d * 1.6 - t * 1.2)) * (1.0 - smoothstep(1.0, 7.0, d));
	col = mix(col, foam, clamp(shore * 0.85 + ring * 0.45, 0.0, 1.0));
	// Sun glints (WB-035): small bright flecks that twinkle, strongest in the
	// middle distance and gone far away and in the foam. Static with Reduced motion.
	vec2 g = world_pos.xz * 1.3;
	float cell = hash21(floor(g));
	float twinkle = 0.5 + 0.5 * sin(t * (1.5 + cell * 2.5) + cell * 40.0);
	vec2 inside = fract(g) - 0.5;
	float fleck = smoothstep(0.14, 0.04, length(inside)) * step(0.82, cell) * twinkle;
	float glint_zone = smoothstep(3.0, 12.0, d) * (1.0 - smoothstep(35.0, 90.0, length(VERTEX)));
	col += vec3(1.0, 0.98, 0.9) * fleck * glint_zone * 0.55;
	ALBEDO = col;
	ROUGHNESS = 0.2;
	SPECULAR = 0.45;
	// Gentle swell close by, calm in the distance (fine detail far away only flickers).
	float near = 1.0 - smoothstep(15.0, 70.0, length(VERTEX));
	vec2 q = world_pos.xz * 0.45;
	vec2 tilt = near * vec2(0.06 * sin(q.x + t * 0.9) + 0.04 * sin(q.y * 1.7 - t * 0.7),
		0.06 * cos(q.y * 1.3 + t * 0.8) + 0.04 * cos(q.x * 1.9 + t * 0.6));
	NORMAL_MAP = vec3(0.5 + tilt, 1.0);
}
