// A gas giant. Its ramp is marked for dither, because soft light on a large ball needs more than six steps.
shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled;

uniform int ramp = 0;
global uniform float clock;
varying vec3 place;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { place = normalize(VERTEX); }

void fragment() {
	float turn = atan(place.z, place.x) * 3.0 + clock * 0.01;
	float high = place.y * 9.0;
	float swirl = noise(vec2(turn * 1.7, high * 1.6)) + 0.5 * noise(vec2(turn * 4.1, high * 3.7));
	float band = noise(vec2(3.0, high + swirl * 0.9)) + 0.45 * noise(vec2(turn * 0.6, high * 4.0 + swirl));
	ALBEDO = vec3(1.0);
	SPECULAR = 0.0;
	EMISSION = vec3(-0.35 + (band - 0.7) * 1.9, float(ramp + 1), 0.0);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT) + 0.08, 0.0, 1.0);
	DIFFUSE_LIGHT += vec3(pow(facing, 0.75) * 4.1 * LIGHT_COLOR.r / PI * ATTENUATION, 0.0, 0.0);
}
