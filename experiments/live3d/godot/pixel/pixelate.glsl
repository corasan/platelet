#[compute]
#version 450
// Turns the large picture (light, ramp, warmth) into the small one with the colors of a palette.
// The same file holds all four passes. PASS picks one.
//   0 vote    one pixel from a block: the most common ramp wins, and only its light is averaged
//   1 shade   lines at edges, light into steps, and a step stays when the light only wavers
//   2 spread  the halo of glowing things, sideways and then upwards
//   3 write   colors, stars and halo, written back over the block
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

const int RAMPS = 32;

layout(set = 0, binding = 0, std140) uniform Settings {
	mat4 unproject;
	ivec2 small;        // size of the small picture
	int block;          // a pixel of the small picture is block x block large ones
	int flags;
	vec2 sky;           // how far the stars have moved, in pixels
	vec2 gas;           // and the clouds behind them
	float calm;         // how much of the new light a pixel takes in each frame. 1 is all of it
	float unused;
	float line;         // strength of the lines
	float hold;         // how far light has to pass a border before the step changes
	int void_ramp;
	int star_ramp;
	int warm_ramp;      // what fire makes of a surface
	int cold_ramp;      // what an engine makes of a surface
	ivec4 halo_ramps;   // the colors of a halo: warm, cold, red
	vec4 colors[RAMPS * 6];   // rgb is linear. The alpha of step 0 is 1, 2 or 3 for a ramp that
	                          // shines (its halo is warm, cold or red), and 4 for one that is dithered
} s;

layout(rgba16f, set = 0, binding = 1) uniform image2D big;
layout(set = 0, binding = 2) uniform sampler2D big_depth;
layout(set = 0, binding = 3) uniform sampler2D big_normal;
layout(set = 0, binding = 4) uniform sampler2D big_motion;
layout(rgba32f, set = 0, binding = 5) uniform image2D votes;     // light, ramp + 1, distance, warmth
layout(rgba16f, set = 0, binding = 6) uniform image2D normals;   // normal, 1 for a bar
layout(rgba16f, set = 0, binding = 7) uniform image2D moves;     // movement in small pixels, halo strength
layout(rgba32f, set = 0, binding = 8) uniform image2D now;       // tint * 1000 + step * 100 + calm light + 10, ramp + 1, movement that is left over
layout(rgba32f, set = 0, binding = 9) uniform image2D before;    // the same, one frame earlier
layout(rgba16f, set = 0, binding = 10) uniform image2D halo_a;
layout(rgba16f, set = 0, binding = 11) uniform image2D halo_b;

layout(push_constant, std430) uniform Push { int pass; int a; int b; int c; } push;

const int LINES = 1, HOLD = 2, SKY = 4, HALO = 8, TINT = 16, SMOOTH = 32;
bool on(int flag) { return (s.flags & flag) != 0; }

float distance_at(ivec2 p) {
	float d = texelFetch(big_depth, p, 0).r;
	vec2 at = (vec2(p) + 0.5) / vec2(s.small * s.block) * 2.0 - 1.0;
	vec4 v = s.unproject * vec4(at, d, 1.0);
	return -v.z / v.w;
}

// A fixed pattern that decides which pixels of a half step go up.
float bayer(ivec2 p) {
	const float M[16] = float[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	p &= 3;
	return (M[p.y * 4 + p.x] + 0.5) / 16.0;
}

// Light into steps. Only a narrow seam between two steps is dithered, so that most of a surface is calm.
float stepped(float light, ivec2 p) {
	return floor(light) + step(bayer(p), clamp((fract(light) - 0.5) * 2.2 + 0.5, 0.0, 1.0) - 0.01);
}

// ---------------------------------------------------------------- vote

// Where this place of the small picture was one frame ago. Movement of less than a pixel is saved up, so that
// slow things keep their history too.
ivec2 earlier(ivec2 p, vec2 move, out vec2 left) {
	ivec2 q = p + ivec2(round(move));
	left = vec2(0.0);
	if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, s.small))) return ivec2(-1);
	vec2 whole = move + imageLoad(before, q).zw;
	left = whole - round(whole);
	q = p + ivec2(round(whole));
	if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, s.small))) return ivec2(-1);
	return q;
}

void vote(ivec2 p) {
	int n = s.block * s.block;
	int counts[RAMPS + 1];
	for (int i = 0; i <= RAMPS; i++) counts[i] = 0;
	int bars = 0, solid = 0, bar_ramp = 0;
	vec2 bar_place = vec2(0.0), bar_move = vec2(0.0), move = vec2(0.0);
	for (int i = 0; i < n; i++) {
		ivec2 at = p * s.block + ivec2(i % s.block, i / s.block);
		int id = clamp(int(imageLoad(big, at).g + 0.5), 0, RAMPS);
		if (id == 0) continue;
		vec2 m = texelFetch(big_motion, at, 0).xy;
		if (m.x <= -1.0) m = vec2(0.0);
		solid++;
		float mark = texelFetch(big_normal, at, 0).a;
		if (min(mark, 1.0 - mark) < 0.1) {
			bars++; bar_ramp = id; bar_move += m;
			bar_place += vec2(i % s.block, i / s.block) - 0.5 * float(s.block - 1);
		} else {
			counts[id]++; move += m;
		}
	}
	vec4 empty = vec4(0.0);
	if (solid == 0) {
		imageStore(votes, p, vec4(0.0, 0.0, 1e6, 0.0)); imageStore(normals, p, empty); imageStore(moves, p, empty);
		return;
	}
	vec2 m = (move + bar_move) / float(solid) * vec2(s.small);
	vec2 left;
	ivec2 q = on(HOLD) ? earlier(p, m, left) : ivec2(-1);
	int old = q.x >= 0 ? int(imageLoad(before, q).g + 0.5) : -1;
	bool old_bar = old > 100;
	if (old_bar) old -= 100;

	// A bar is one pixel wide. It gets the pixel that holds most of it, and a tie goes to the left and to the top.
	float half_of = 0.5 * float(n);
	float bar_need = half_of + (old_bar ? -0.12 : 0.03) * float(n) * float(on(HOLD));
	if (bar_place.x + bar_place.y * 0.5 > 0.0) bar_need += 0.01;
	int win = 0;
	bool bar = bars > 0 && float(bars) >= bar_need;
	if (bar) win = bar_ramp;
	else {
		int plain = solid - bars;
		float need = half_of + (old == 0 ? 0.08 : old > 0 && !old_bar ? -0.08 : 0.0) * float(n) * float(on(HOLD));
		// What a bar hides doesn't count as empty.
		if (plain > 0 && float(plain) >= need * float(n - bars) / float(n)) {
			float best = 0.0;
			for (int i = 1; i <= RAMPS; i++) {
				float c = float(counts[i]) + (i == old && counts[i] > 0 ? 0.25 * float(n) : 0.0);
				if (c > best) { best = c; win = i; }
			}
		}
	}
	if (win == 0) {
		imageStore(votes, p, vec4(0.0, 0.0, 1e6, 0.0)); imageStore(normals, p, empty); imageStore(moves, p, empty);
		return;
	}
	float light = 0.0, warm = 0.0, far = 0.0, many = 0.0;
	vec3 normal = vec3(0.0);
	for (int i = 0; i < n; i++) {
		ivec2 at = p * s.block + ivec2(i % s.block, i / s.block);
		vec4 c = imageLoad(big, at);
		if (int(c.g + 0.5) != win) continue;
		vec4 side = texelFetch(big_normal, at, 0);
		if ((min(side.a, 1.0 - side.a) < 0.1) != bar) continue;
		light += clamp(c.r, -0.5, 5.6);
		warm += c.b;
		far += distance_at(at);
		normal += side.xyz * 2.0 - 1.0;
		many += 1.0;
	}
	imageStore(votes, p, vec4(light / many, float(win), far / many, warm / many));
	imageStore(normals, p, vec4(normalize(normal + 1e-5), bar ? 1.0 : 0.0));
	imageStore(moves, p, vec4(m, 0.0, 0.0));
}

// ---------------------------------------------------------------- shade

void shade(ivec2 p) {
	vec4 v = imageLoad(votes, p);
	int id = int(v.g + 0.5);
	if (id == 0) { imageStore(now, p, vec4(0.0)); imageStore(halo_a, p, vec4(0.0)); return; }
	vec4 n = imageLoad(normals, p);
	float light = v.r;
	int kind = int(s.colors[(id - 1) * 6].a + 0.5);

	if (on(LINES) && kind == 0) {
		float dark = 0.0, bright = 0.0;
		const ivec2 WAYS[4] = ivec2[](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
		for (int i = 0; i < 4; i++) {
			ivec2 a = clamp(p + WAYS[i], ivec2(0), s.small - 1), b = clamp(p - WAYS[i], ivec2(0), s.small - 1);
			vec4 va = imageLoad(votes, a), vb = imageLoad(votes, b);
			if (va.g == 0.0) continue;
			vec4 na = imageLoad(normals, a);
			// A slope goes on in the same way on both sides. Only what sticks out of it is an edge.
			float slope = vb.g > 0.0 ? clamp(v.b - vb.b, -0.6, 0.6) : 0.0;
			float nearer = v.b + slope - va.b;
			float step_ = smoothstep(0.18, 0.5, nearer);
			dark = max(dark, step_ * (na.a > 0.5 ? 0.55 : 1.0));
			if (n.a < 0.5 && na.a < 0.5 && abs(v.b - va.b) < 0.5) {
				// Corners that point at us catch the light, inner corners lose it.
				float bend = dot(n.xyz - na.xyz, vec3(WAYS[i].x, -WAYS[i].y, 0.0));
				bright = max(bright, smoothstep(0.35, 0.9, -bend) * 0.7);
				dark = max(dark, smoothstep(0.35, 0.9, bend) * 0.4);
			}
		}
		if (n.a > 0.5) dark *= 0.3;
		light += (bright * (1.0 - dark) - dark * 2.2) * s.line;
	}

	int shown = id;
	vec2 left = vec2(0.0);
	ivec2 q = on(HOLD) ? earlier(p, imageLoad(moves, p).xy, left) : ivec2(-1);
	vec4 old = q.x >= 0 ? imageLoad(before, q) : vec4(0.0);
	int code = id + (n.a > 0.5 ? 100 : 0);
	bool same = q.x >= 0 && int(old.g + 0.5) == code;
	if (same) {
		float calm = mod(old.r, 100.0) - 10.0;
		if (abs(light - calm) < 1.6) light = mix(calm, light, s.calm);   // a flash is no flicker
	}
	float grade = clamp(floor(light + 0.5), 0.0, 5.0);
	if (same) {
		float was = mod(floor(old.r / 100.0), 10.0);
		if (abs(light - was) < 0.5 + s.hold) grade = was;
	}
	if (kind == 4) grade = clamp(stepped(light, p), 0.0, 5.0);
	int tint = 0;
	if (kind == 0 && on(TINT)) {
		float was = same ? floor(old.r / 1000.0) : 0.0;
		if (v.a > (was == 1.0 ? 0.35 : 0.55)) tint = 1;
		if (v.a < (was == 2.0 ? -0.35 : -0.55)) tint = 2;
	}
	imageStore(now, p, vec4(1000.0 * float(tint) + 100.0 * grade + clamp(light, -5.0, 9.0) + 10.0, float(code), left));
	vec4 halo = vec4(0.0);
	if (kind > 0 && kind < 4) halo[kind - 1] = v.a;
	imageStore(halo_a, p, halo);
}

// ---------------------------------------------------------------- spread

void spread(ivec2 p) {
	const int R = 14;
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = -R; i <= R; i++) {
		// A bright middle with a long tail.
		float w = exp(-float(i * i) / 10.0) + 0.22 * exp(-float(i * i) / 70.0);
		all += w;
		ivec2 q = p + (push.a == 0 ? ivec2(i, 0) : ivec2(0, i));
		if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, s.small))) continue;
		sum += w * (push.a == 0 ? imageLoad(halo_a, q).rgb : imageLoad(halo_b, q).rgb);
	}
	if (push.a == 0) imageStore(halo_b, p, vec4(sum / all, 0.0));
	else imageStore(halo_a, p, vec4(sum / all, 0.0));
}

// ---------------------------------------------------------------- write

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	float sum = 0.0, size = 0.5;
	for (int i = 0; i < 5; i++) {
		vec2 c = floor(p), f = fract(p);
		f = f * f * (3.0 - 2.0 * f);
		sum += size * mix(mix(hash(c), hash(c + vec2(1, 0)), f.x), mix(hash(c + vec2(0, 1)), hash(c + vec2(1, 1)), f.x), f.y);
		p = p * 2.03 + 17.0;
		size *= 0.5;
	}
	return sum;
}

vec3 color(int ramp, float grade) { return s.colors[ramp * 6 + int(clamp(grade, 0.0, 5.0))].rgb; }

// Stars live on a grid of whole pixels that moves with the camera, so they never twinkle.
vec3 heaven(ivec2 p) {
	ivec2 far = p + ivec2(floor(s.gas));
	float gas = smoothstep(0.42, 0.85, cloud(vec2(far) / 95.0 + 3.0)) * 3.6;
	gas *= smoothstep(0.25, 0.7, cloud(vec2(far) / 210.0 + 40.0));
	vec3 c = color(s.void_ramp, stepped(gas, far));
	for (int layer = 0; layer < 3; layer++) {
		ivec2 at = p + ivec2(floor(s.sky * (0.25 + 0.2 * float(layer))));
		int size = 13 + layer * 12;
		ivec2 cell = ivec2(floor(vec2(at) / float(size)));
		float r = hash(vec2(cell) + float(layer) * 71.0);
		if (r > 0.42) continue;
		ivec2 spot = 2 + ivec2(floor(vec2(hash(vec2(cell) + 9.1), hash(vec2(cell) + 23.7)) * float(size - 4)));
		ivec2 d = abs(at - cell * size - spot);
		float bright = 2.0 + float(layer) + floor(r * 5.0) - 1.0;
		if (d.x + d.y == 0) c = color(r < 0.06 ? s.halo_ramps.x : s.star_ramp, bright);
		else if (layer == 2 && r < 0.12 && d.x + d.y == 1) c = color(s.star_ramp, 1.0);
	}
	return c;
}

// The scene as any 3D game would show it: every sample by itself, and colors mixed between the steps.
vec3 plain_3d(ivec2 at) {
	vec4 v = imageLoad(big, at);
	int id = int(v.g + 0.5);
	if (id == 0) return color(s.void_ramp, 0.0);
	bool lit = int(s.colors[(id - 1) * 6].a + 0.5) == 0;
	int ramp = lit && v.b > 0.6 ? s.warm_ramp : lit && v.b < -0.6 ? s.cold_ramp : id - 1;
	float light = clamp(v.r, 0.0, 5.0);
	return mix(color(ramp, floor(light)), color(ramp, floor(light) + 1.0), fract(light));
}

void write_out(ivec2 p) {
	vec4 v = imageLoad(now, p);
	int code = int(v.g + 0.5);
	int id = code > 100 ? code - 100 : code;
	vec3 c;
	if (id == 0) {
		c = on(SKY) ? heaven(p) : color(s.void_ramp, 0.0);
		if (on(HALO)) {
			vec3 h = imageLoad(halo_a, p).rgb;
			int k = h.x > h.y ? (h.x > h.z ? 0 : 2) : (h.y > h.z ? 1 : 2);
			float g = floor(min(h[k] * 9.0, 2.6) + bayer(p) - 1.0);
			if (g >= 0.0) c = max(c, color(s.halo_ramps[k], g));
		}
	} else {
		int tint = int(floor(v.r / 1000.0));
		int ramp = tint == 1 ? s.warm_ramp : tint == 2 ? s.cold_ramp : id - 1;
		c = color(ramp, mod(floor(v.r / 100.0), 10.0));
	}
	for (int y = 0; y < s.block; y++)
		for (int x = 0; x < s.block; x++) {
			ivec2 at = p * s.block + ivec2(x, y);
			if (on(SMOOTH)) c = plain_3d(at);
			imageStore(big, at, vec4(c, 1.0));
		}
}

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(p, s.small))) return;
	if (push.pass == 0) vote(p);
	else if (push.pass == 1) shade(p);
	else if (push.pass == 2) spread(p);
	else write_out(p);
}
