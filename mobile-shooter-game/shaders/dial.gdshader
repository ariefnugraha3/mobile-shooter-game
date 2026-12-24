shader_type canvas_item;

// combination dial: a ring of marks around a ridged knob. the light stays put while it turns, the
// rect leaves room for the shadow
uniform float size = 250.0;
uniform float radius = 90.0;
uniform float angle = 0.0;
uniform float marks = 24.0;
uniform vec3 color : source_color = vec3(0.2, 0.21, 0.24);
uniform vec3 mark : source_color = vec3(0.95, 0.92, 0.85);
uniform vec3 first : source_color = vec3(1.0, 0.4, 0.25);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float KNOB = 0.6;
const float RIDGES = 12.0;

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);
	float edge = radius - r;
	// clockwise from the top, turned along
	float around = mod(atan(p.x, -p.y) - angle, 6.28318);

	vec3 paint = color * (0.94 + facing * 0.44 * (1.0 - smoothstep(0.0, 9.0, edge)));

	float step_at = 6.28318 / marks;
	float index = floor(around / step_at + 0.5);
	float off = (around - index * step_at) * r;
	index = mod(index, marks);
	bool is_long = mod(index, 4.0) < 0.5;
	bool is_first = index < 0.5;
	float inner = radius * (is_first ? 0.66 : (is_long ? 0.74 : 0.82));
	float wide = is_first ? 4.2 : (is_long ? 2.4 : 1.4);
	float line = (1.0 - smoothstep(wide - 0.7, wide + 0.7, abs(off))) * smoothstep(inner - 0.7, inner + 0.7, r) * (1.0 - smoothstep(radius * 0.92, radius * 0.92 + 1.2, r));
	paint = mix(paint, is_first ? first : mark, line);

	// the knob, scalloped so that a thumb finds hold
	float knob = radius * KNOB;
	float wave = cos(around * RIDGES);
	float rim = knob - 3.0 + wave * 2.6;
	float lift = length(p - vec2(4.0, 8.0));
	paint *= 1.0 - 0.5 * (1.0 - smoothstep(knob - 6.0, knob + 9.0, lift));
	float t = r / knob;
	float turned = sin(around * RIDGES) * 0.3;
	vec3 cap = (color + 0.07) * (1.06 + facing * t * t * 0.55 + turned * smoothstep(0.72, 0.95, t) * 0.6);
	// a finger hollow turns along and shows how it stands
	vec2 dent = vec2(sin(angle), -cos(angle)) * knob * 0.52;
	float d = length(p - dent) / (knob * 0.26);
	cap = mix(cap, color * (0.86 - dot((p - dent) / max(length(p - dent), 0.001), LIGHT_DIR) * d * 0.36), 1.0 - smoothstep(0.94, 1.04, d));
	paint = mix(paint, cap, 1.0 - smoothstep(rim - 0.7, rim + 0.7, r));

	float solid = smoothstep(-0.6, 0.6, edge);
	float shadow = 0.5 * (1.0 - smoothstep(-6.0, 10.0, length(p - vec2(3.0, 7.0)) - radius));
	COLOR = vec4(paint * solid, max(solid, shadow));
}
