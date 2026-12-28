shader_type canvas_item;

// moulded cross that rocks towards the pressed side
uniform float size = 200.0;
uniform float reach = 72.0;
uniform vec3 color : source_color = vec3(0.2, 0.21, 0.24);
uniform vec2 tilt = vec2(0.0);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

float bar(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

float plus(vec2 p) {
	float arm = reach * 0.36;
	return min(bar(p, vec2(reach, arm), 7.0), bar(p, vec2(arm, reach), 7.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float d = plus(p);
	if (d > 18.0) {
		COLOR = vec4(0.0);
	} else {
		float solid = 1.0 - smoothstep(-1.0, 0.2, d);
		vec3 paint = vec3(0.0);
		if (solid > 0.001) {
			vec2 slope = vec2(plus(p + vec2(1.0, 0.0)) - d, plus(p + vec2(0.0, 1.0)) - d);
			float r = length(p);
			paint = color * (1.0 + dot(slope, LIGHT_DIR) * 0.45 * smoothstep(-6.0, 0.0, d));
			paint *= 1.0 - dot(tilt, p / reach) * 0.3;

			// dimple in the middle, grooves on the arms
			float facing = dot(p / max(r, 0.001), LIGHT_DIR);
			paint *= 1.0 - facing * 0.3 * smoothstep(0.0, 14.0, r) * (1.0 - smoothstep(14.0, 17.0, r));
			vec2 q = abs(p.x) > abs(p.y) ? vec2(abs(p.x), p.y) : vec2(abs(p.y), p.x);
			float groove = 1.0 - smoothstep(1.0, 2.0, abs(fract(q.x * (1.0 / 9.0)) * 9.0 - 4.5));
			groove *= step(reach * 0.55, q.x) * step(q.x, reach * 0.9) * (1.0 - smoothstep(13.0, 15.0, abs(q.y)));
			paint *= 1.0 - groove * 0.4;
		}
		float shadow = 0.6 * (1.0 - smoothstep(-5.0, 11.0, plus(p - vec2(3.0, 8.0))));
		COLOR = vec4(paint * solid, max(solid, shadow));
	}
}
