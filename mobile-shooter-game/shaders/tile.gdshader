shader_type canvas_item;

// a big square key: the hole it sits in, or the cap that goes down in it. both are baked
uniform vec2 size = vec2(140.0, 110.0);
uniform bool is_well = false;
uniform vec3 color : source_color = vec3(0.9, 0.88, 0.8);
uniform float corner = 18.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

float block(vec2 p, vec2 half_size, float round_by) {
	vec2 q = abs(p) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - 1.0;
	float d = block(p, half_size, corner);
	vec2 slope = vec2(block(p + vec2(1.0, 0.0), half_size, corner) - d, block(p + vec2(0.0, 1.0), half_size, corner) - d);
	float facing = dot(slope, LIGHT_DIR);
	float solid = 1.0 - smoothstep(-1.2, 0.0, d);
	if (is_well) {
		vec3 rim = color * (0.92 - facing * 0.34);
		vec3 hole = vec3(0.07, 0.075, 0.09) * (1.0 - facing * 0.5);
		COLOR = vec4(mix(rim, hole, smoothstep(4.0, 5.4, -d)), solid);
	} else {
		float side = smoothstep(-11.0, -1.0, d);
		vec3 cap = color * (1.0 + facing * 0.3 * side);
		// a dished top, darker towards the light
		cap *= 1.0 + dot(p / size, -LIGHT_DIR) * 0.12;
		cap += pow(max(facing, 0.0), 3.0) * exp(-pow((d + 6.0) / 3.0, 2.0)) * 0.3;
		COLOR = vec4(cap, solid);
	}
}
