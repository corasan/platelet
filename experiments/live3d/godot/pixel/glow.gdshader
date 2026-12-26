// A thing that shines by itself: lamps, windows, engines. Blue is the halo that it throws on the picture.
shader_type spatial;
render_mode unshaded;

uniform int ramp = 0;
uniform float level = 4.0;
uniform float halo = 1.0;
uniform float blink = 0.0;               // seconds from flash to flash
global uniform float clock;
instance uniform float power = 1.0;

void fragment() {
	float now = blink > 0.0 && fract(clock / blink) > 0.35 ? 0.35 : power;
	ROUGHNESS = 1.0;
	ALBEDO = vec3(level * now, float(ramp + 1), halo * now);
}
