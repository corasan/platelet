// The ring that runs outwards from an explosion. It is never thinner than a pixel.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform int ramp = 0;
instance uniform float age = 0.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float edge = 1.0 - pow(1.0 - age, 2.5);
	float thick = max(0.045 * (1.0 - age), fwidth(r) * 1.6);
	float broken = sin(atan(UV.y - 0.5, UV.x - 0.5) * 9.0) + sin(atan(UV.y - 0.5, UV.x - 0.5) * 23.0 + 2.0);
	if (r > edge || r < edge - thick || broken > 2.6 - age * 3.4) discard;
	ROUGHNESS = 1.0;
	ALBEDO = vec3(5.5 - age * 5.0, float(ramp + 1), 0.6 * (1.0 - age));
}
