shader_type canvas_item;

// one hole of a switchboard: a brass collar in a moulded plate, with a ring of light around it
uniform vec2 size = vec2(124.0, 104.0);
uniform vec3 plate : source_color = vec3(0.3, 0.32, 0.36);
uniform vec3 lamp : source_color = vec3(0.2);
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float chosen : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

float block(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - 1.0;
	float d = block(p, half_size, 26.0);
	if (d > 0.5) {
		COLOR = vec4(0.0);
	} else {
		vec3 paint = plate * (0.94 - (p.y / size.y) * 0.16);
		if (d > -6.5) {
			vec2 slope = vec2(block(p + vec2(1.0, 0.0), half_size, 26.0) - d, block(p + vec2(0.0, 1.0), half_size, 26.0) - d);
			paint = mix(paint, plate * (1.0 - dot(slope, LIGHT_DIR) * -0.55), smoothstep(-6.0, -3.0, d));
		}
		if (chosen > 0.001) {
			paint = mix(paint, vec3(1.0, 0.95, 0.7), chosen * smoothstep(-8.0, -6.5, d));
		}

		float r = length(p);
		float facing = dot(p / max(r, 0.001), LIGHT_DIR);
		// groove with the lamp in it
		float ring = smoothstep(31.0, 32.0, r) * (1.0 - smoothstep(41.0, 42.0, r));
		if (ring > 0.001) {
			vec3 dull = plate * 0.42 * (1.0 - facing * 0.3);
			if (glow > 0.001) {
				float er = (r - 36.5) * (1.0 / 2.6);
				vec3 bright = lamp * (1.0 + 0.35 * exp(-er * er));
				paint = mix(paint, mix(dull, bright, glow), ring);
			} else {
				paint = mix(paint, dull, ring);
			}
		} else if (glow > 0.001 && r >= 42.0) {
			paint += lamp * glow * 0.3 * exp(-(r - 42.0) * 0.14);
		}

		// collar and hole
		if (r < 30.0) {
			vec3 brass = vec3(0.86, 0.67, 0.3) * (0.82 + facing * 0.34);
			brass = mix(brass, vec3(0.86, 0.67, 0.3) * (0.8 - facing * 0.36), step(r, 24.0));
			paint = mix(paint, brass, 1.0 - smoothstep(28.5, 29.5, r));
			paint = mix(paint, vec3(0.05, 0.05, 0.06), 1.0 - smoothstep(17.5, 19.0, r));
			paint = mix(paint, vec3(0.16, 0.16, 0.18), (1.0 - smoothstep(12.0, 16.0, length(p - vec2(2.0, 5.0)))) * 0.6);
		}
		COLOR = vec4(paint, 1.0 - smoothstep(-1.2, 0.0, d));
	}
}
