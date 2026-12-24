shader_type canvas_item;

// ribbed grip that slides sideways, or up and down when upright, the rect is larger than the grip to leave room for its shadow
uniform vec2 size = vec2(120.0, 160.0);
uniform vec2 grip = vec2(68.0, 108.0);
uniform vec3 color : source_color = vec3(0.17, 0.18, 0.2);
uniform bool upright = false;
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float ROUND = 20.0;
const float RIB = 11.0;

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 half_size = grip * 0.5;
	float d = bar(p, half_size, ROUND);
	vec2 slope = vec2(bar(p + vec2(1.0, 0.0), half_size, ROUND) - d, bar(p + vec2(0.0, 1.0), half_size, ROUND) - d);
	float rim = smoothstep(-11.0, 0.0, d);

	// ribs across the way it slides, where the thumb pushes
	float inner = 1.0 - smoothstep(-15.0, -13.0, d);
	float wave = fract((upright ? p.y : p.x) / RIB + 0.5) - 0.5;
	float rib = (exp(-pow((wave + 0.18) / 0.12, 2.0)) * 0.26 - exp(-pow((wave - 0.24) / 0.14, 2.0)) * 0.24) * inner;
	vec3 cap = color * (0.98 + dot(slope, LIGHT_DIR) * 0.42 * rim + rib - p.y / size.y * 0.16 + push * 0.12);
	cap += pow(max(dot(slope, LIGHT_DIR), 0.0), 4.0) * exp(-pow((d + 6.0) / 3.0, 2.0)) * 0.36;

	float solid = 1.0 - smoothstep(-1.2, 0.0, d);
	float shadow = 0.6 * (1.0 - smoothstep(-8.0, 13.0, bar(p - vec2(4.0, 8.0), half_size, ROUND)));
	COLOR = vec4(cap * solid, max(solid, shadow));
}
