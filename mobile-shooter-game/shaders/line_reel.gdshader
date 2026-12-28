shader_type canvas_item;

// a string with little flags that runs down a dished board and winds up on a tin can
uniform vec2 size = vec2(270.0, 236.0);
// how far the string has moved down, in pixels
uniform float way = 0.0;
uniform float thumb = 100.0;
uniform float push : hint_range(0.0, 1.0) = 0.0;
uniform vec3 field : source_color = vec3(0.3, 0.32, 0.36);
uniform vec3 color : source_color = vec3(0.8, 0.3, 0.2);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float CAN = 31.0;
const float FLAGS = 64.0;

float block(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = UV * size;
	vec2 c = p - size * 0.5;
	vec2 half_size = size * 0.5 - 1.0;
	float d = block(c, half_size, 34.0);
	vec2 slope = vec2(block(c + vec2(1.0, 0.0), half_size, 34.0) - d, block(c + vec2(0.0, 1.0), half_size, 34.0) - d);
	float facing = dot(slope, LIGHT_DIR);
	vec3 paint = field * (0.42 - facing * 0.2 * smoothstep(-26.0, -2.0, d));
	paint = mix(paint, field * (1.0 - facing * 0.4), smoothstep(-5.0, -4.0, d));
	float x = p.x - size.x * 0.5;
	float can_y = size.y - CAN - 14.0;

	// arrows on the board beside the string
	float side = abs(abs(x) - 74.0);
	float along = (p.y - 42.0) / 34.0;
	float arrow = abs(fract(along) - 0.35 + side / 60.0);
	float marks = (1.0 - smoothstep(0.05, 0.1, arrow)) * step(side, 20.0) * step(0.0, along) * step(along, 3.0);
	paint = mix(paint, field * 0.72, marks);

	// the string bulges where the thumb holds it
	float en = (p.y - thumb) * (1.0 / 26.0);
	float near = push > 0.001 ? exp(-en * en) * push : 0.0;
	float thick = 7.0 + near * 3.0;
	float on_board = step(d, -5.0);
	paint *= 1.0 - 0.45 * (1.0 - smoothstep(thick - 2.0, thick + 9.0, abs(x - 6.0))) * on_board * step(p.y, can_y);

	// flags tied to it
	float flag = mod(p.y - way, FLAGS) - FLAGS * 0.5;
	float wide = 27.0 * (1.0 - abs(flag) / 13.0);
	float on_flag = step(abs(flag), 13.0) * step(0.0, x) * step(x, wide + 5.0) * step(p.y, can_y - CAN + 6.0) * on_board;
	float turn = mod(floor((p.y - way) / FLAGS), 2.0);
	paint = mix(paint, mix(color, vec3(0.93, 0.9, 0.82), turn) * (1.05 - flag * 0.015), on_flag);

	float on_string = (1.0 - smoothstep(thick - 0.8, thick, abs(x))) * on_board * step(p.y, can_y);
	float twist = sin((p.y - way + x * 1.7) * 0.42);
	vec3 rope = vec3(0.93, 0.89, 0.78) * (0.86 + twist * 0.13 - x * 0.03) + near * 0.1;
	paint = mix(paint, rope, on_string);

	// the can lies across the lower edge, wound with string between two rims
	vec2 q = vec2(x, p.y - can_y);
	float reach = size.x * 0.31;
	float over = max(abs(q.x - 4.0) - reach - 10.0, abs(q.y - 8.0) - CAN - 2.0);
	paint *= 1.0 - 0.5 * (1.0 - smoothstep(-6.0, 9.0, over)) * on_board;
	float roll = asin(clamp(q.y / CAN, -1.0, 1.0));
	float shine = cos(roll + 0.6);
	float winding = 0.5 + 0.5 * sin(q.x * 1.1 + roll * 0.8);
	vec3 wound = vec3(0.93, 0.89, 0.78) * (0.42 + 0.6 * shine) * (0.8 + 0.2 * winding);
	// a mark that goes round shows it turn
	float around = mod(roll * CAN - way, CAN * 6.28318);
	wound = mix(wound, wound * vec3(0.95, 0.45, 0.35), step(abs(around - 30.0), 7.0) * step(abs(q.x), reach));
	paint = mix(paint, wound, step(abs(q.y), CAN - 4.0) * step(abs(q.x), reach));
	float rim = step(abs(q.y), CAN + 3.0) * step(reach, abs(q.x)) * step(abs(q.x), reach + 13.0);
	paint = mix(paint, color * (0.5 + 0.62 * shine), rim);

	COLOR = vec4(paint, 1.0 - smoothstep(-1.2, 0.0, d));
}
