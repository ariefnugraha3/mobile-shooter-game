shader_type canvas_item;

// the ground glass of a camera: a dark pane in a soft frame, with thirds and a ring in the middle.
// the lines slide with the thumb
uniform vec2 size = vec2(330.0, 224.0);
uniform vec2 slide = vec2(0.0);
uniform vec2 thumb = vec2(0.0);
uniform float push : hint_range(0.0, 1.0) = 0.0;
uniform vec3 field : source_color = vec3(0.3, 0.32, 0.36);
uniform vec3 glow : source_color = vec3(0.9, 0.7, 0.3);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float GRID = 54.0;

float block(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 c = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - 1.0;
	float d = block(c, half_size, 34.0);
	vec2 slope = vec2(block(c + vec2(1.0, 0.0), half_size, 34.0) - d, block(c + vec2(0.0, 1.0), half_size, 34.0) - d);
	float facing = dot(slope, LIGHT_DIR);
	// raised rim, then the pane lies deeper
	vec3 paint = field * (0.9 + facing * 0.32);
	float pane = block(c, half_size - 13.0, 22.0);
	vec3 glass = vec3(0.1, 0.15, 0.17) * (1.15 - UV.y * 0.5);
	glass *= 1.0 - 0.55 * (1.0 - smoothstep(-16.0, 0.0, pane - facing * 7.0)) * 0.0;
	glass *= mix(0.45, 1.0, smoothstep(0.0, 16.0, -pane - facing * 7.0));

	vec2 g = abs(fract((c - slide) / GRID) - 0.5) * GRID;
	float line = 1.0 - smoothstep(0.6, 1.7, GRID * 0.5 - max(g.x, g.y));
	glass += vec3(0.2, 0.3, 0.3) * line * 0.5;
	// corner marks and ring stay put
	vec2 q = abs(c) - vec2(size.x * 0.5 - 44.0, size.y * 0.5 - 40.0);
	float corner = step(max(q.x, q.y), 0.0) * step(-4.0, max(q.x, q.y)) * step(-26.0, min(q.x, q.y));
	glass = mix(glass, vec3(0.86, 0.84, 0.74), corner * 0.8);
	float ring = 1.0 - smoothstep(1.2, 2.4, abs(length(c) - 24.0));
	glass = mix(glass, vec3(0.86, 0.84, 0.74), ring * 0.8);

	float near = length(c - thumb);
	glass += glow * push * (0.55 * exp(-near * near / 1700.0) + 0.5 * (1.0 - smoothstep(1.5, 3.5, abs(near - 46.0))));
	// a streak of light across the pane
	glass += 0.07 * smoothstep(0.0, 3.0, 24.0 - abs(c.x * 0.8 + c.y + 60.0));
	paint = mix(paint, glass, 1.0 - smoothstep(-1.0, 0.0, pane));
	COLOR = vec4(paint, 1.0 - smoothstep(-1.2, 0.0, d));
}
