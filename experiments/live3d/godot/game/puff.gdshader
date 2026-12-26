// One ball of an explosion. It starts as white fire, cools down to embers and smoke, and falls apart.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform int fire = 0;
uniform int ember = 0;
uniform int smoke = 0;
uniform vec3 sun = vec3(-0.6, 0.7, 0.4);
instance uniform float age = 0.0;        // 0 to 1
instance uniform float seed = 0.0;
varying vec3 place;
varying vec3 side;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x), f = smoothstep(0.0, 1.0, fract(x));
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float lumps(vec3 p) { return noise(p) * 0.62 + noise(p * 2.3) * 0.38; }

void vertex() {
	place = VERTEX * 2.0;
	float n = lumps(place * 2.2 + seed * 31.0 + vec3(0.0, age * 1.6, 0.0));
	VERTEX *= 0.62 + n * 0.8;
	side = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float n = lumps(place * 2.8 + seed * 31.0 + vec3(0.0, age * 2.4, 0.0));
	// Holes grow until nothing is left.
	if (n < smoothstep(0.4, 0.95, age) * 1.0 - 0.02) discard;
	float heat = 1.35 - age * 1.9 + (n - 0.5) * 1.7;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sunny = clamp(dot(normalize(side), normalize(sun)) * 0.7 + 0.35, 0.0, 1.0);
	ROUGHNESS = 1.0;
	if (heat > 0.35) ALBEDO = vec3(1.0 + (heat - 0.35) * 4.6 + facing * 1.2, float(fire + 1), heat * 1.1);
	else if (heat > 0.02) ALBEDO = vec3(1.0 + heat * 6.0 + facing, float(ember + 1), 0.0);
	else ALBEDO = vec3(0.6 + sunny * 3.4 + (n - 0.5) * 2.0, float(smoke + 1), 0.0);
}
