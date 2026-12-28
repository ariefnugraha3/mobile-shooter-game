shader_type canvas_item;

// crank of a toy fishing reel: a disc with an arm and a knob. the light stays put while it
// turns, the rect leaves room for the shadow
uniform float size = 250.0;
uniform float radius = 90.0;
uniform float orbit = 54.0;
uniform float angle = 0.0;
uniform float push = 0.0;
uniform vec3 color : source_color = vec3(0.2, 0.21, 0.24);
uniform vec3 grip : source_color = vec3(0.9, 0.3, 0.2);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float KNOB = 30.0;
const float ARM = 15.0;

float arm(vec2 p) {
	p.y -= clamp(p.y, -orbit, 0.0);
	return length(p) - ARM;
}

// two arrows that run clockwise around the edge
float arrows(vec2 p) {
	float r = length(p);
	float turn = mod(atan(p.y, p.x) + 0.35, 3.14159);
	float line = (1.0 - smoothstep(1.8, 2.8, abs(r - radius + 15.0))) * step(0.75, turn) * step(turn, 2.1);
	float along = (turn - 2.1) * (radius - 15.0);
	float head = (1.0 - smoothstep(-0.7, 0.7, abs(r - radius + 15.0) - (13.0 - along) * 0.62)) * step(0.0, along);
	return max(line, head);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	mat2 turn = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	vec2 q = turn * p;
	float r = length(p);
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);

	// flat disc with a rolled edge
	float edge = radius - r;
	vec3 paint = color * (0.9 + facing * 0.42 * (1.0 - smoothstep(0.0, 8.0, edge)));
	paint = mix(paint, color * 1.9 + 0.12, arrows(q) * 0.75);

	vec2 middle = vec2(sin(angle), -cos(angle)) * orbit;
	float lift = mix(1.0, 0.45, push);
	float over = min(arm(turn * (p - vec2(3.0, 7.0))), length(p - middle - vec2(5.0, 11.0) * lift) - KNOB);
	paint *= 1.0 - 0.5 * (1.0 - smoothstep(-6.0, 9.0, over));

	float d = arm(q);
	vec2 slope = vec2(arm(turn * (p + vec2(1.0, 0.0))) - d, arm(turn * (p + vec2(0.0, 1.0))) - d);
	vec3 metal = color * (1.5 + dot(slope, LIGHT_DIR) * 0.6 * smoothstep(-8.0, 0.0, d)) + 0.05;
	metal = mix(metal, color * 0.7, 1.0 - smoothstep(5.0, 6.2, r));
	paint = mix(paint, metal, 1.0 - smoothstep(-0.7, 0.7, d));

	// round knob, hollowed for the thumb
	vec2 k = p - middle;
	float kl = length(k);
	if (kl < KNOB + 1.0) {
		float t = kl * (1.0 / KNOB);
		float turned = dot(k / max(kl, 0.001), LIGHT_DIR);
		vec3 cap = grip * (t < 0.72 ? 0.98 - turned * t * 0.24 : 1.0 + turned * 0.36);
		float f = max(turned, 0.0);
		float f2 = f * f;
		float et = (t - 0.84) * (1.0 / 0.08);
		cap += (f2 * f2) * exp(-et * et) * 0.34;
		cap *= mix(1.0, 0.9, push);
		paint = mix(paint, cap, 1.0 - smoothstep(KNOB - 0.7, KNOB + 0.7, kl));
	}

	float solid = smoothstep(-0.6, 0.6, edge);
	float shadow = 0.5 * (1.0 - smoothstep(-6.0, 10.0, length(p - vec2(3.0, 7.0)) - radius));
	COLOR = vec4(paint * solid, max(solid, shadow));
}
