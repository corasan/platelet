// The fire behind an engine: a cone that flickers in steps, like drawn frames.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform int ramp = 0;
uniform float halo = 1.5;
global uniform float clock;
instance uniform float power = 1.0;
instance uniform float seed = 0.0;
varying float along;

float noise(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.2)), dot(i + vec2(1, 0), vec2(12.99, 78.2)), dot(i + vec2(0, 1), vec2(12.99, 78.2)), dot(i + 1.0, vec2(12.99, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	along = 0.5 - VERTEX.y;              // 0 at the nozzle, 1 at the tip
	float beat = floor(clock * 15.0) + seed * 17.0;
	float swell = 1.0 + 0.35 * sin(along * 14.0 - beat * 2.1) * along;
	VERTEX.xz *= swell * mix(0.6, 1.0, min(power, 1.0));
	VERTEX.xz += (vec2(noise(vec2(beat, along * 3.0)), noise(vec2(along * 3.0, beat + 9.0))) - 0.5) * 0.35 * along;
	VERTEX.y = 0.5 - along * power * (0.85 + 0.3 * noise(vec2(beat * 3.7, seed)));
}

void fragment() {
	float beat = floor(clock * 15.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ragged = noise(vec2(UV.x * 9.0, along * 7.0 - beat * 1.3));
	if (along + ragged * 0.5 > 1.15) discard;
	ROUGHNESS = 1.0;
	ALBEDO = vec3(5.4 - along * 4.6 - (1.0 - facing) * 1.6 + ragged * 0.8, float(ramp + 1), halo * (1.0 - along) * power);
}
