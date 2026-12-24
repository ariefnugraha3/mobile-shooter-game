shader_type canvas_item;

// toy steering wheel. the light stays put while it turns, the rect leaves room for the shadow
uniform float size = 250.0;
uniform float radius = 98.0;
uniform float angle = 0.0;
uniform vec3 color : source_color = vec3(0.2, 0.21, 0.24);
uniform vec3 mark : source_color = vec3(0.94, 0.71, 0.23);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float RIM = 27.0;
const float HUB = 33.0;

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

float wheel(vec2 p) {
	float r = length(p);
	float rim = abs(r - radius + RIM * 0.5) - RIM * 0.5;
	float spokes = min(bar(p, vec2(radius - RIM * 0.5, 13.0), 4.0), bar(p - vec2(0.0, radius * 0.4), vec2(13.0, radius * 0.45), 4.0));
	return min(min(rim, r - HUB), spokes);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	mat2 turn = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	vec2 q = turn * p;
	float r = length(p);
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);
	float d = wheel(q);

	// flat spokes with a rolled edge
	vec2 slope = vec2(wheel(turn * (p + vec2(1.0, 0.0))) - d, wheel(turn * (p + vec2(0.0, 1.0))) - d);
	vec3 paint = color * (0.86 + dot(slope, LIGHT_DIR) * 0.34 * smoothstep(-6.0, 0.0, d));

	float across = (r - radius + RIM * 0.5) / (RIM * 0.5);
	float from_top = abs(atan(q.x, -q.y));
	if (abs(across) < 1.0) {
		vec3 skin = mix(color, mark, 1.0 - smoothstep(0.15, 0.17, from_top));
		float grooves = sin(atan(q.y, q.x) * 44.0) * 0.07 * smoothstep(0.55, 0.62, from_top) * (1.0 - smoothstep(2.3, 2.4, from_top));
		paint = skin * (1.02 + facing * across * 0.4 + grooves);
		paint += pow(max(facing, 0.0), 4.0) * exp(-pow((across - 0.35) / 0.28, 2.0)) * 0.34;
	}
	if (r < HUB) {
		float t = r / HUB;
		paint = mix(mark, color * 1.15, smoothstep(0.6, 0.64, t)) * (0.98 + facing * t * 0.3);
		paint += pow(max(facing, 0.0), 3.0) * exp(-pow((t - 0.42) / 0.14, 2.0)) * 0.3;
	}

	float solid = 1.0 - smoothstep(-1.0, 0.2, d);
	float shadow = 0.55 * (1.0 - smoothstep(-6.0, 12.0, wheel(turn * (p - vec2(4.0, 9.0)))));
	COLOR = vec4(paint * solid, max(solid, shadow));
}
