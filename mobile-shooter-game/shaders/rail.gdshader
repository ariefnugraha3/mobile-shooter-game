shader_type canvas_item;

// long recess with a steel rail, a lever slides along it. upright turns it, the light stays put
uniform vec2 size = vec2(300.0, 92.0);
uniform vec3 shell : source_color = vec3(0.5);
uniform bool upright = false;
// ticks of the scale: how far apart, and whether one sits in the middle
uniform float tick_gap = 28.0;
uniform bool middle_tick = true;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - 1.0;
	vec2 light = LIGHT_DIR;
	if (upright) {
		p = p.yx;
		half_size = half_size.yx;
		light = light.yx;
	}
	float d = bar(p, half_size, 26.0);
	vec2 slope = vec2(bar(p + vec2(1.0, 0.0), half_size, 26.0) - d, bar(p + vec2(0.0, 1.0), half_size, 26.0) - d);
	float facing = dot(slope, light);

	// the shell rolls down into the hole: dark towards the light, bright away from it
	vec3 color = shell * (0.92 - facing * 0.34);
	vec3 well = vec3(0.105, 0.11, 0.125) * (1.0 - facing * 0.5);
	well *= mix(0.45, 1.0, smoothstep(9.0, 26.0, -d + facing * -6.0));

	float rail = bar(p, vec2(half_size.x - 44.0, 5.0), 5.0);
	vec3 steel = vec3(0.62, 0.64, 0.67) * (0.95 - p.y * 0.07);
	well *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 9.0, bar(p - vec2(2.0, 5.0), vec2(half_size.x - 44.0, 5.0), 5.0)));
	well = mix(well, steel, 1.0 - smoothstep(-0.8, 0.4, rail));

	// a scale above the rail, an arrow at each end
	float ticks = 1.0 - smoothstep(1.0, 2.0, abs(mod(p.x + (middle_tick ? tick_gap * 0.5 : 0.0), tick_gap) - tick_gap * 0.5));
	float is_middle = middle_tick ? 1.0 - step(tick_gap * 0.5, abs(p.x)) : 0.0;
	ticks *= smoothstep(-31.0, -30.0, p.y) * (1.0 - smoothstep(-24.0 + is_middle * 6.0, -23.0 + is_middle * 6.0, p.y)) * step(abs(p.x), half_size.x - 32.0);
	float along = abs(p.x) - half_size.x + 24.0;
	float arrow = smoothstep(-0.7, 0.7, (7.0 - along) * 0.8 - abs(p.y)) * smoothstep(-6.0, -5.0, along);
	well = mix(well, vec3(0.86, 0.87, 0.9), max(ticks, arrow) * 0.55);

	color = mix(color, well, smoothstep(7.0, 8.4, -d));
	COLOR = vec4(color, 1.0 - smoothstep(-1.2, 0.0, d));
}
