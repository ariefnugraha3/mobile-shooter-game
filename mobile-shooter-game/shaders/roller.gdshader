shader_type canvas_item;

// a ribbed wheel seen from its edge, sunk into the shell. the ribs crowd together towards its ends
uniform vec2 size = vec2(92.0, 196.0);
// how far it was turned, in ribs
uniform float turn = 0.0;
uniform float push : hint_range(0.0, 1.0) = 0.0;
uniform vec3 field : source_color = vec3(0.3, 0.32, 0.36);
uniform vec3 color : source_color = vec3(0.8, 0.3, 0.2);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

float block(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 c = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - 1.0;
	float d = block(c, half_size, 26.0);
	vec2 slope = vec2(block(c + vec2(1.0, 0.0), half_size, 26.0) - d, block(c + vec2(0.0, 1.0), half_size, 26.0) - d);
	vec3 paint = mix(vec3(0.06, 0.065, 0.075), field * (0.95 - dot(slope, LIGHT_DIR) * 0.4), smoothstep(-7.0, -5.0, d));

	vec2 wheel = vec2(size.x * 0.5 - 15.0, size.y * 0.5 - 11.0);
	float on = 1.0 - smoothstep(-1.0, 0.0, block(c, wheel, 9.0));
	float y = clamp(c.y / wheel.y, -0.999, 0.999);
	float angle = asin(y);
	float rib = fract(angle * 3.4 + turn);
	float bump = smoothstep(0.0, 0.16, rib) * (1.0 - smoothstep(0.5, 0.66, rib));
	float light = 0.62 - y * 0.42 + push * 0.1;
	vec3 cap = color * (0.42 + bump * 0.62) * light * 1.45;
	cap += bump * exp(-pow((y + 0.42) * 4.2, 2.0)) * 0.2;
	cap *= mix(0.72, 1.0, smoothstep(0.0, 7.0, wheel.x - abs(c.x)));
	paint = mix(paint, cap, on);
	COLOR = vec4(paint, 1.0 - smoothstep(-1.2, 0.0, d));
}
