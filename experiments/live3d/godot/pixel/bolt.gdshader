// A shot. Like a lamp, but it never blinks and it is hot in the middle.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform int ramp = 0;

void fragment() {
	ROUGHNESS = 1.0;
	ALBEDO = vec3(4.4, float(ramp + 1), 1.6);
}
