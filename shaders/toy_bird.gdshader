// Seagulls in the sky (WB-035): the toy-plastic look with vertex colours and
// wings that flap. How far a vertex is from the body (|x|) decides how much it
// moves, so the wing tips beat and the body stays put. flap = 0 holds the wings
// out gliding (Reduced motion). phase makes each gull beat at its own time.
shader_type spatial;
render_mode cull_disabled;

uniform float flap = 1.0;
uniform float phase = 0.0;
uniform float flap_speed = 5.0;
uniform float flap_height = 0.28;

void vertex() {
	float beat = sin(TIME * flap_speed + phase);
	VERTEX.y += beat * abs(VERTEX.x) * flap_height * flap;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * fresnel * 0.15;
}
