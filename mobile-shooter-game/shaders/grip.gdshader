shader_type canvas_item;

// a wooden trapeze on two ropes in a dished field. it swings aside with the thumb and is taped
// where the hands go
uniform vec2 size = vec2(560.0, 176.0);
uniform float lean : hint_range(-1.0, 1.0) = 0.0;
uniform float push : hint_range(0.0, 1.0) = 0.0;
uniform vec3 field : source_color = vec3(0.3, 0.32, 0.36);
uniform vec3 color : source_color = vec3(0.8, 0.3, 0.2);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float HALF_BAR = 176.0;
const float THICK = 21.0;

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
	float d = block(c, half_size, 38.0);
	vec2 slope = vec2(block(c + vec2(1.0, 0.0), half_size, 38.0) - d, block(c + vec2(0.0, 1.0), half_size, 38.0) - d);
	float facing = dot(slope, LIGHT_DIR);
	vec3 paint = field * (0.42 - facing * 0.2 * smoothstep(-26.0, -2.0, d));
	paint = mix(paint, field * (1.0 - facing * 0.4), smoothstep(-5.0, -4.0, d));
	float inside = step(d, -5.0);

	// arrows to both sides
	float along = (abs(c.x) - 196.0) / 26.0;
	float arrow = abs(fract(along - 0.2) - 0.35 + abs(c.y - 18.0) / 46.0);
	float marks = (1.0 - smoothstep(0.05, 0.12, arrow)) * step(abs(c.y - 18.0), 17.0) * step(0.0, along) * step(along, 2.2);
	paint = mix(paint, field * 0.75, marks * inside);

	vec2 bar = vec2(lean * 62.0, 18.0 + push * 6.0 - abs(lean) * 7.0);
	vec2 q = c - bar;
	float tilt = lean * 0.05;
	q = vec2(q.x + q.y * tilt, q.y - q.x * tilt);
	float over = block(q - vec2(4.0, 12.0 - push * 5.0), vec2(HALF_BAR, THICK), THICK);
	paint *= 1.0 - 0.5 * (1.0 - smoothstep(-10.0, 9.0, over)) * inside;

	// ropes down from the upper edge
	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 top = vec2(side * 128.0, -size.y * 0.5 + 4.0);
		vec2 low = bar + vec2(side * 146.0, side * 146.0 * tilt);
		float r = line(c, top, low);
		vec3 rope = vec3(0.9, 0.85, 0.72) * (0.82 + 0.16 * sin((c.y + c.x * side) * 0.55));
		paint = mix(paint, rope, (1.0 - smoothstep(4.4, 5.4, r)) * inside);
	}

	float b = block(q, vec2(HALF_BAR, THICK), THICK);
	float round_y = clamp(q.y / THICK, -1.0, 1.0);
	float shine = 0.78 - round_y * 0.36 + 0.24 * exp(-pow((round_y + 0.45) * 5.0, 2.0));
	vec3 wood = vec3(0.86, 0.62, 0.36) * shine * (0.96 + 0.05 * sin(q.x * 0.11 + sin(q.y * 0.6)));
	float tape = step(abs(abs(q.x) - 62.0), 44.0);
	float wrap = 0.9 + 0.1 * step(0.5, fract((q.x + q.y * 0.6) / 11.0));
	wood = mix(wood, color * shine * wrap * (1.08 + push * 0.25), tape);
	wood = mix(wood, vec3(0.82, 0.64, 0.28) * shine, step(HALF_BAR - 17.0, abs(q.x)));
	wood = mix(wood, vec3(0.92, 0.88, 0.76) * shine, step(abs(abs(q.x) - 146.0), 6.0));
	paint = mix(paint, wood, 1.0 - smoothstep(-1.0, 0.0, b));

	COLOR = vec4(paint, 1.0 - smoothstep(-1.2, 0.0, d));
}
