shader_type canvas_item;

// toggle switch lying on the deck: a chrome collar in a dark slot, and the lever that leans out of it
uniform vec2 size = vec2(176.0, 120.0);
// the slot never moves and is baked, the lever is drawn live
uniform bool is_slot = false;
uniform vec3 shell : source_color = vec3(0.5);
uniform vec3 color : source_color = vec3(0.2, 0.2, 0.22);
// -1 to the left, 1 to the right
uniform float lean : hint_range(-1.2, 1.2) = -1.0;
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float REACH = 60.0;

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

vec4 slot(vec2 p) {
	vec2 half_size = size * 0.5 - 1.0;
	float round_by = half_size.y;
	float d = bar(p, half_size, round_by);
	vec2 slope = vec2(bar(p + vec2(1.0, 0.0), half_size, round_by) - d, bar(p + vec2(0.0, 1.0), half_size, round_by) - d);
	float facing = dot(slope, LIGHT_DIR);
	// the shell rolls down into the hole: dark towards the light, bright away from it
	vec3 paint = shell * (0.92 - facing * 0.34);
	vec3 well = vec3(0.105, 0.11, 0.125) * (1.0 - facing * 0.5);
	well *= mix(0.45, 1.0, smoothstep(9.0, 26.0, -d + facing * -6.0));

	// an arrow at each end
	float along = abs(p.x) - half_size.x + 24.0;
	float arrow = smoothstep(-0.7, 0.7, (8.0 - along) * 0.8 - abs(p.y)) * smoothstep(-6.0, -5.0, along);
	well = mix(well, vec3(0.86, 0.87, 0.9), arrow * 0.6);

	float r = length(p);
	float turn = dot(p / max(r, 0.001), LIGHT_DIR);
	vec3 chrome = vec3(0.68, 0.7, 0.73) * (0.95 + turn * 0.4 * cos((r - 24.0) * 0.32));
	well *= 1.0 - 0.5 * (1.0 - smoothstep(29.0, 40.0, length(p - vec2(3.0, 6.0))));
	well = mix(well, chrome, 1.0 - smoothstep(30.0, 31.2, r));
	well = mix(well, vec3(0.04), 1.0 - smoothstep(16.0, 17.5, r));

	paint = mix(paint, well, smoothstep(7.0, 8.4, -d));
	return vec4(paint, 1.0 - smoothstep(-1.2, 0.0, d));
}

// thin at the foot, thick at the tip. returns distance and how far along
vec2 bat(vec2 p, vec2 tip) {
	float along = clamp(dot(p, tip) / max(dot(tip, tip), 1.0), 0.0, 1.0);
	return vec2(length(p - tip * along) - mix(10.0, 28.0, along * along), along);
}

vec4 lever(vec2 p) {
	float angle = lean * 0.95;
	vec2 tip = vec2(sin(angle) / sin(0.95) * REACH, 0.0);
	// standing up it comes closer to the eye
	p /= 1.0 + 0.14 * cos(angle * 1.6);
	vec2 b = bat(p, tip);
	if (b.x > 16.0) {
		return vec4(0.0);
	}
	float solid = 1.0 - smoothstep(-1.2, 0.0, b.x);
	vec3 paint = vec3(0.0);
	if (solid > 0.001) {
		vec2 slope = vec2(bat(p + vec2(1.0, 0.0), tip).x - b.x, bat(p + vec2(0.0, 1.0), tip).x - b.x);
		float rim = smoothstep(-22.0, 0.0, b.x);
		float facing = dot(slope, LIGHT_DIR);
		vec3 chrome = vec3(0.66, 0.68, 0.71) * (0.95 + facing * 0.55 * rim);
		vec3 cap = color * (1.0 + facing * 0.46 * rim + push * 0.14);
		float f = max(facing, 0.0);
		float f2 = f * f;
		float eb = (b.x + 8.0) * 0.25;
		cap += (f2 * f2) * exp(-eb * eb) * 0.42;
		float tip_ratio = min(length(tip) * (1.0 / 24.0), 1.0);
		float on_cap = smoothstep(0.42, 0.45, b.y + (1.0 - tip_ratio));
		paint = mix(chrome, cap, on_cap);
		paint *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.05, abs(b.y - 0.44))) * tip_ratio;
	}
	float shadow = 0.6 * (1.0 - smoothstep(-10.0, 10.0, bat(p - vec2(5.0, 10.0), tip).x));
	return vec4(paint * solid, max(solid, shadow));
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	COLOR = is_slot ? slot(p) : lever(p);
}
