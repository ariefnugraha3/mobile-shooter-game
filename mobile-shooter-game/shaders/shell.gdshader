shader_type canvas_item;

// moulded plastic console body, optionally with coloured grips on both sides
uniform vec2 size = vec2(720.0, 1280.0);
uniform float radius = 44.0;
uniform vec3 left_color : source_color = vec3(0.424, 0.259, 0.851);
uniform vec3 mid_color : source_color = vec3(0.17, 0.18, 0.2);
uniform vec3 right_color : source_color = vec3(0.941, 0.486, 0.118);
uniform float grip = 0.0;
uniform float gloss = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

float rounded_box(vec2 p) {
	vec2 q = abs(p) - size * 0.5 + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float speckle(vec2 p) {
	vec3 q = fract(vec3(floor(p).xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z) - 0.5;
}

float seam(float x) {
	return (1.0 - smoothstep(0.8, 1.8, abs(x))) * -0.55 + (1.0 - smoothstep(0.8, 1.8, abs(x - 2.4))) * 0.22;
}

void fragment() {
	vec2 p = UV * size;
	vec2 centered = p - size * 0.5;
	float d = rounded_box(centered);
	vec2 normal = normalize(vec2(
			rounded_box(centered + vec2(1.0, 0.0)) - d,
			rounded_box(centered + vec2(0.0, 1.0)) - d) + 1e-5);

	float left_edge = size.x * grip;
	float right_edge = size.x * (1.0 - grip);
	vec3 color = mid_color;
	float light = 1.0 + (0.5 - UV.y) * 0.08;
	if (grip > 0.0) {
		color = mix(left_color, color, smoothstep(-0.7, 0.7, p.x - left_edge));
		color = mix(color, right_color, smoothstep(-0.7, 0.7, p.x - right_edge));
		light += seam(p.x - left_edge) + (grip < 0.5 ? seam(p.x - right_edge) : 0.0);
	}
	light += speckle(p) * mix(0.035, 0.0, gloss);
	light += smoothstep(-13.0, -1.0, d) * dot(normal, LIGHT_DIR) * 0.3;
	color *= light;

	// soft highlight rolling over the edge, and window reflections on gloss
	float rim = exp(-pow((d + 6.0) / 2.6, 2.0)) * max(dot(normal, LIGHT_DIR), 0.0);
	color += rim * mix(0.16, 0.4, gloss);
	float slant = p.x + p.y * 0.55 - size.y * 0.55;
	float sheen = smoothstep(80.0, 84.0, slant) * (1.0 - smoothstep(270.0, 274.0, slant))
			+ smoothstep(300.0, 304.0, slant) * (1.0 - smoothstep(350.0, 354.0, slant));
	color += sheen * gloss * 0.055;

	COLOR = vec4(mix(color, vec3(0.0), smoothstep(-1.0, 0.0, d)), 1.0);
}
