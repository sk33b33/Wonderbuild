// Material for parts, the test cart and the builder (WB-030): smooth toy plastic
// with a soft rim of light, slightly darker undersides (reads as contact shadow
// even where the phone draws no shadow), and an optional painted-wood grain.
// WB-040 adds surface detail drawn by this same shader (no textures, no extra
// geometry, so no extra draw calls): bolt heads and a panel line on faces,
// hazard stripes along the bottom of a block, and lugs on tyres.
shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.42;
// 0 = plastic, 1 = painted wood with a faint grain along the part's X axis.
uniform float wood : hint_range(0.0, 1.0) = 0.0;
uniform float rim : hint_range(0.0, 1.0) = 0.22;
// Size of the part's box in metres. (0, 0, 0) = no bolts or panel line.
uniform vec3 part_size = vec3(0.0);
// 1 = yellow-and-dark hazard stripes along the bottom of the side faces.
uniform float hazard : hint_range(0.0, 1.0) = 0.0;
// Number of tread lugs round a tyre (0 = smooth).
uniform float lugs = 0.0;

varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 world_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = albedo;
	float grain = sin((local_pos.y * 7.0 + local_pos.z * 5.0 + sin(local_pos.x * 1.7) * 0.6) * 9.42);
	col *= 1.0 - wood * 0.08 * (grain * 0.5 + 0.5);

	vec3 an = abs(normalize(local_normal));
	float fine = 1.0 - clamp(length(fwidth(local_pos)) * 40.0, 0.0, 1.0); // fades when seen from far away

	if (part_size.x > 0.0) {
		vec3 h = part_size * 0.5;
		vec2 uv;
		vec2 e;
		if (an.x >= an.y && an.x >= an.z) {
			uv = local_pos.zy;
			e = h.zy;
		} else if (an.y >= an.z) {
			uv = local_pos.xz;
			e = h.xz;
		} else {
			uv = local_pos.xy;
			e = h.xy;
		}
		vec2 p = abs(uv);
		// Bolt heads in the corners of every face.
		float inset = min(0.13, min(e.x, e.y) * 0.5);
		float d = length(p - (e - vec2(inset)));
		float head = 1.0 - smoothstep(0.042, 0.052, d);
		float ring = smoothstep(0.052, 0.060, d) * (1.0 - smoothstep(0.060, 0.082, d));
		col = mix(col, vec3(0.80, 0.82, 0.88), head * 0.9 * fine);
		col *= 1.0 - 0.30 * ring * fine;
		// A thin panel line round big faces.
		if (max(e.x, e.y) >= 0.9) {
			float edge = min(e.x - p.x, e.y - p.y);
			float line = 1.0 - smoothstep(0.0, 0.009, abs(edge - inset * 1.7));
			col *= 1.0 - 0.22 * line * fine;
		}
		// Hazard stripes along the bottom of the side faces.
		if (hazard > 0.0 && an.y < 0.7) {
			float band = step(local_pos.y, -h.y + 0.17) * step(-h.y + 0.025, local_pos.y);
			float stripe = step(0.5, fract((local_pos.x + local_pos.z + local_pos.y) * 4.0));
			col = mix(col, vec3(0.13, 0.13, 0.16), band * stripe * hazard);
		}
	}

	if (lugs > 0.0) {
		// On the outside of a tyre the surface faces away from its axle (local Y).
		float tread = 1.0 - smoothstep(0.35, 0.7, an.y);
		float angle = atan(local_pos.z, local_pos.x);
		float lug = smoothstep(0.42, 0.58, fract(angle / TAU * lugs));
		col += vec3(0.07, 0.07, 0.09) * lug * tread * fine;   // lighter ridges on dark rubber
		// Soft spokes on the side of the tyre, so a turning wheel visibly turns.
		float side = smoothstep(0.5, 0.8, an.y);
		float spoke = smoothstep(0.40, 0.60, fract(angle / TAU * lugs * 0.5));
		col += vec3(0.11, 0.11, 0.14) * spoke * side * (0.4 + 0.6 * fine);
	}

	col *= 1.0 - 0.28 * clamp(-world_normal.y, 0.0, 1.0);
	ALBEDO = col;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * fresnel * rim;
}
