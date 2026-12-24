shader_type canvas_item;

// ribbed foot pedal in a well. pushed in, the far end sinks away from the light
uniform vec2 size = vec2(120.0, 200.0);
uniform vec3 color : source_color = vec3(0.2, 0.21, 0.24);
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float WELL = 7.0;
const float RIB = 19.0;

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - 1.0;
	float well = bar(p, half_size, 22.0);
	vec3 paint = vec3(0.07, 0.075, 0.09) + (p.y / size.y + 0.5) * 0.05;

	// tilts around its lower edge
	float depth = push * (0.5 - UV.y);
	vec2 c = p + vec2(0.0, 5.0 * (1.0 - push));
	c.x *= 1.0 + max(depth, 0.0) * 0.3;
	vec2 face = half_size - vec2(WELL, WELL + 4.0);
	float d = bar(c, face, 16.0);
	vec2 slope = vec2(bar(c + vec2(1.0, 0.0), face, 16.0) - d, bar(c + vec2(0.0, 1.0), face, 16.0) - d);
	float wave = fract(c.y / RIB);
	float on_rib = 1.0 - smoothstep(-13.0, -11.0, bar(c, face, 12.0));
	float rib = (smoothstep(0.0, 0.12, wave) - smoothstep(0.5, 0.62, wave)) * on_rib;
	float ridge = (exp(-pow((wave - 0.1) / 0.07, 2.0)) * 0.3 - exp(-pow((wave - 0.6) / 0.08, 2.0)) * 0.24) * on_rib;
	vec3 cap = color * (0.96 + dot(slope, LIGHT_DIR) * 0.4 * smoothstep(-7.0, 0.0, d) + rib * 0.1 + ridge);
	cap *= 1.0 - push * 0.16 - max(depth, 0.0) * 0.9;
	float shadow = 1.0 - smoothstep(-4.0, 9.0, bar(p - vec2(2.0, 5.0), face, 16.0));
	paint *= 1.0 - shadow * 0.6;
	paint = mix(paint, cap, 1.0 - smoothstep(-1.0, 0.2, d));
	COLOR = vec4(paint, 1.0 - smoothstep(-1.2, 0.0, well));
}
