shader_type canvas_item;

// glossy domed button in a shallow well, the rect leaves room for its shadow
uniform float size = 120.0;
uniform float radius = 40.0;
uniform vec3 color : source_color = vec3(0.7, 0.2, 0.2);
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	if (r > radius + 16.0) {
		COLOR = vec4(0.0);
	} else {
		float facing = dot(p / max(r, 0.001), LIGHT_DIR);

		// the well, lit on its far wall
		float well = 1.0 - smoothstep(radius + 6.0, radius + 7.4, r);
		vec3 base = vec3(0.07, 0.075, 0.09) - facing * 0.05;

		vec2 c = p + vec2(0.0, 3.5) * (1.0 - push);
		float rc = length(c);
		float solid = 1.0 - smoothstep(radius - 1.2, radius, rc);
		vec3 cap = vec3(0.0);
		if (solid > 0.001) {
			float t = rc / radius;
			float lit = dot(c / max(rc, 0.001), LIGHT_DIR);
			cap = color * (0.96 + lit * t * t * 0.36 - push * 0.1);
			vec2 h = (c - LIGHT_DIR * (radius * 0.5)) / (vec2(1.5, 0.8) * (radius * 0.24));
			cap += exp(-dot(h, h)) * 0.3;
		}
		float shadow = 0.5 * (1.0 - push * 0.7) * (1.0 - smoothstep(radius - 6.0, radius + 9.0, length(p - vec2(3.0, 6.0))));

		vec3 under = mix(base, vec3(0.0), shadow);
		COLOR = vec4(mix(under, cap, solid), max(well, shadow * (1.0 - well)));
	}
}
