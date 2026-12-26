// Thin round bars: aerials, trusses, rails. A bar that is thinner than a pixel would blink on and off while it
// moves, so its corners are pushed outwards until it is one pixel wide. UV2.x holds its real radius.
shader_type spatial;
render_mode ambient_light_disabled, cull_back;

uniform int ramp = 0;
uniform float base = 1.6;
uniform float span = 3.2;
global uniform float pixels_high;        // of the small picture
global uniform float least_wire;         // in pixels. Zero leaves bars as they are

void vertex() {
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float away = PROJECTION_MATRIX[3][3] == 1.0 ? 1.0 : -seen.z;
	float pixel = 2.0 * away / (abs(PROJECTION_MATRIX[1][1]) * pixels_high);
	// Shadows are drawn through the eyes of the sun, with much larger pixels. There a bar keeps its real size, or it
	// would put half of the ship in the shade.
	bool shadow = INV_VIEW_MATRIX != MAIN_CAM_INV_VIEW_MATRIX;
	if (!shadow) VERTEX += NORMAL * max(least_wire * 0.5 * pixel - UV2.x, 0.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 0.0;                     // tells pixelate.glsl that this is a bar
	EMISSION = vec3(base, float(ramp + 1), 0.0);
}

void light() {
	float power = clamp(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0, 1.0) * span * ATTENUATION;
	vec3 color = LIGHT_COLOR / PI;
	float strength = max(color.r, max(color.g, color.b));
	float warmth = strength > 0.0 ? (color.r - color.b) / strength : 0.0;
	DIFFUSE_LIGHT += vec3(power * strength, 0.0, power * strength * warmth);
}
