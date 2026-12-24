shader_type canvas_item;

// counter bell seen from above: a dome on a plate, and the knob on top that goes down
uniform vec2 size = vec2(200.0);
uniform bool is_knob = false;
uniform vec3 shell : source_color = vec3(0.5);
uniform vec3 color : source_color = vec3(0.8, 0.3, 0.2);

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

vec4 dome(vec2 p) {
	float r = length(p);
	float outer = size.x * 0.5 - 1.0;
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);
	vec3 paint = shell * (0.92 - facing * 0.34);
	vec3 plate = vec3(0.1, 0.105, 0.12) * (1.0 - facing * 0.4);
	paint = mix(paint, plate, smoothstep(6.0, 7.4, outer - r));
	float wide = outer - 13.0;
	float shadow = 1.0 - smoothstep(wide - 6.0, wide + 8.0, length(p - vec2(3.0, 6.0)));
	paint *= 1.0 - shadow * 0.55;
	float t = r / wide;
	vec3 metal = color * (0.94 + facing * t * t * 0.46);
	// two turned grooves
	metal *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.03, abs(t - 0.8)));
	metal *= 1.0 + 0.12 * (1.0 - smoothstep(0.0, 0.03, abs(t - 0.76)));
	metal += exp(-pow(length((p - LIGHT_DIR * wide * 0.52) / vec2(1.7, 0.8)) / (wide * 0.2), 2.0)) * 0.42;
	metal *= 1.0 - 0.5 * (1.0 - smoothstep(wide * 0.3, wide * 0.44, length(p - vec2(3.0, 7.0))));
	paint = mix(paint, metal, 1.0 - smoothstep(wide - 1.2, wide, r));
	return vec4(paint, 1.0 - smoothstep(outer - 1.2, outer, r));
}

vec4 knob(vec2 p) {
	float wide = size.x * 0.5 - 1.0;
	float r = length(p);
	float t = r / wide;
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);
	vec3 chrome = vec3(0.72, 0.74, 0.77) * (0.95 + facing * t * t * 0.42);
	chrome += exp(-pow(length((p - LIGHT_DIR * wide * 0.45) / vec2(1.4, 0.8)) / (wide * 0.26), 2.0)) * 0.3;
	return vec4(chrome, 1.0 - smoothstep(wide - 1.2, wide, r));
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	COLOR = is_knob ? knob(p) : dome(p);
}
