shader_type canvas_item;

// pull cord of a steam whistle: a brass eye in the shell, a cord and a wooden handle on it
uniform vec2 size = vec2(130.0, 200.0);
// middle of the handle, down from the upper edge
uniform float handle_y = 90.0;
uniform vec3 color : source_color = vec3(0.7, 0.2, 0.2);
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const vec2 HANDLE = vec2(46.0, 23.0);
const float EYE_Y = 20.0;
const float EYE = 15.0;

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x, UV.y * size.y);
	vec2 e = p - vec2(0.0, EYE_Y);
	float r = length(e);
	float facing = dot(e / max(r, 0.001), LIGHT_DIR);
	vec3 brass = vec3(0.86, 0.66, 0.26) * (0.92 + facing * 0.34 * cos((r - 11.0) * 0.5));
	vec3 paint = mix(vec3(0.06), brass, smoothstep(7.0, 8.2, r));
	float solid = 1.0 - smoothstep(EYE - 1.0, EYE, r);

	vec2 h = p - vec2(0.0, handle_y);
	float d = bar(h, HANDLE, 18.0);
	float shadow = 0.55 * (1.0 - smoothstep(-7.0, 11.0, bar(h - vec2(4.0, 9.0), HANDLE, 18.0)));
	float on_cord = (1.0 - smoothstep(2.6, 3.6, abs(p.x))) * step(EYE_Y, p.y) * step(p.y, handle_y);
	float cord_shade = 0.4 * (1.0 - smoothstep(2.0, 6.0, abs(p.x - 4.0))) * step(EYE_Y + EYE, p.y) * step(p.y, handle_y);
	vec3 rope = vec3(0.88, 0.84, 0.74) * (0.82 + 0.2 * sin((p.y - handle_y + p.x * 1.5) * 0.9) - p.x * 0.05);
	paint = mix(paint, rope, on_cord);
	solid = max(solid, on_cord);

	float on_grip = 1.0 - smoothstep(-1.0, 0.0, d);
	if (on_grip > 0.001) {
		vec2 slope = vec2(bar(h + vec2(1.0, 0.0), HANDLE, 18.0) - d, bar(h + vec2(0.0, 1.0), HANDLE, 18.0) - d);
		float dl = dot(slope, LIGHT_DIR);
		vec3 grip = color * (0.98 + dl * 0.4 * smoothstep(-12.0, 0.0, d) - h.y * 0.006 + push * 0.12);
		grip *= 1.0 - 0.22 * (1.0 - smoothstep(1.0, 2.2, abs(abs(h.x) - 24.0)));
		float f = max(dl, 0.0);
		float f2 = f * f;
		float ed = (d + 6.0) * (1.0 / 3.0);
		grip += (f2 * f2) * exp(-ed * ed) * 0.36;
		paint = mix(paint, grip, on_grip);
		solid = max(solid, on_grip);
	}

	float dark = max(shadow, cord_shade);
	COLOR = vec4(mix(vec3(0.0), paint, solid), max(solid, dark));
}
