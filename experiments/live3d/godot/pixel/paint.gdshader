// The skin of every model. It doesn't make a color. It says which ramp a place belongs to and how much light
// falls on it, and pixelate.glsl turns that into a color of the palette after it has shrunk the picture.
//   red    the light, in steps of the ramp: 0 is the darkest color and 5 the brightest
//   green  the number of the ramp plus one. Zero is empty space
//   blue   how much of that light is warm (above zero, a fire) or cold (below zero, an engine)
shader_type spatial;
render_mode ambient_light_disabled;

uniform int ramp = 0;
uniform float base = 0.75;               // light without the sun
uniform float span = 4.7;                // light that the sun adds
uniform float shine = 0.0;               // a hard glint
uniform sampler2D skin : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_skin = false;

varying float open;

void fragment() {
	vec3 s = has_skin ? texture(skin, UV).rgb : vec3(1.0, 0.5, 0.0);
	open = s.r;
	ALBEDO = vec3(1.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = vec3(base * mix(0.25, 1.0, open) + (s.g - 0.5) * 4.0 * 0.85, float(ramp + 1), 0.0);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float glint = shine * pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 24.0);
	float power = (facing * mix(0.45, 1.0, open) * span + glint) * ATTENUATION;
	vec3 color = LIGHT_COLOR / PI;
	float strength = max(color.r, max(color.g, color.b));
	float warmth = strength > 0.0 ? (color.r - color.b) / strength : 0.0;
	DIFFUSE_LIGHT += vec3(power * strength, 0.0, power * strength * warmth);
}
