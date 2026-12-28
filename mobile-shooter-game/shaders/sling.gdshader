shader_type canvas_item;

// toy slingshot: a dished field, a wooden fork at its upper edge and a leather pouch on two
// rubber bands. everything in pixels from the upper left corner
uniform vec2 size = vec2(400.0, 236.0);
uniform vec2 rest = vec2(200.0, 40.0);
uniform vec2 pouch = vec2(200.0, 40.0);
uniform vec3 field : source_color = vec3(0.3, 0.32, 0.36);
uniform vec3 color : source_color = vec3(0.7, 0.2, 0.2);
uniform float held : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float PRONG = 74.0;
const float POUCH = 29.0;

float block(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 way = b - a;
	return length(p - a - way * clamp(dot(p - a, way) / dot(way, way), 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * size;
	vec2 c = p - size * 0.5;
	vec2 half_size = size * 0.5 - 1.0;
	float d = block(c, half_size, 34.0);
	vec2 slope = vec2(block(c + vec2(1.0, 0.0), half_size, 34.0) - d, block(c + vec2(0.0, 1.0), half_size, 34.0) - d);
	float facing = dot(slope, LIGHT_DIR);
	float solid = 1.0 - smoothstep(-1.2, 0.0, d);

	// the dish, dark where the edge throws its shadow, with arrows down the middle
	vec3 paint = field * (0.42 - facing * 0.2 * smoothstep(-26.0, -2.0, d));
	paint = mix(paint, field * (1.0 - facing * 0.4), smoothstep(-5.0, -4.0, d));
	float from_rest = (p.y - rest.y - 48.0) / 34.0;
	float arrow = abs(fract(from_rest) - 0.35 + abs(p.x - rest.x) / 60.0);
	float marks = (1.0 - smoothstep(0.05, 0.1, arrow)) * step(abs(p.x - rest.x), 21.0) * step(0.0, from_rest) * step(from_rest, 4.0);
	paint = mix(paint, field * 0.72, marks * (1.0 - held * 0.5));

	// fork
	vec2 left = rest + vec2(-PRONG, -14.0);
	vec2 right = rest + vec2(PRONG, -14.0);
	float fork = min(line(p, left, left + vec2(0.0, 30.0)), line(p, right, right + vec2(0.0, 30.0)));
	float wood = 1.0 - smoothstep(12.0, 13.2, fork);
	float shade = p.x < rest.x ? (p.x - left.x) : (p.x - right.x);
	float dark = 0.5 * (1.0 - smoothstep(10.0, 24.0, min(line(p - vec2(4.0, 8.0), left, left + vec2(0.0, 30.0)), line(p - vec2(4.0, 8.0), right, right + vec2(0.0, 30.0)))));
	dark = max(dark, 0.5 * (1.0 - smoothstep(POUCH - 8.0, POUCH + 12.0, length(p - pouch - vec2(4.0, 9.0)))));
	paint *= 1.0 - dark * (1.0 - smoothstep(-8.0, -4.0, d));
	paint = mix(paint, vec3(0.86, 0.64, 0.38) * (1.02 - shade * 0.02), wood);

	// bands get thinner the further they are pulled
	float thick = mix(6.4, 3.8, clamp(distance(pouch, rest) / 200.0, 0.0, 1.0));
	float to_left = line(p, left, pouch + vec2(-POUCH * 0.8, 0.0));
	float to_right = line(p, right, pouch + vec2(POUCH * 0.8, 0.0));
	float band = min(to_left, to_right);
	paint = mix(paint, vec3(0.8, 0.24, 0.18) * (1.15 - band * 0.09), 1.0 - smoothstep(thick - 0.8, thick, band));

	// pouch with the ball in it
	vec2 q = p - pouch;
	float r = length(q);
	if (r < POUCH + 0.5) {
		vec2 out_dir = q / max(r, 0.001);
		vec3 leather = color * (0.95 + dot(out_dir, LIGHT_DIR) * 0.38 * smoothstep(POUCH - 12.0, POUCH, r) + held * 0.1);
		vec3 ball = color * 1.25 * (0.92 + dot(q * (1.0 / POUCH), LIGHT_DIR) * 0.55);
		float sp = max(1.0 - length(q - vec2(-6.0, -7.0)) * (1.0 / 9.0), 0.0);
		ball += sp * sp * 0.5;
		leather = mix(ball, leather, smoothstep(17.0, 18.5, r));
		leather *= 1.0 - 0.35 * (1.0 - smoothstep(0.6, 2.0, abs(r - 18.0)));
		paint = mix(paint, leather, 1.0 - smoothstep(POUCH - 1.0, POUCH, r));
	}
	COLOR = vec4(paint, solid);
}
