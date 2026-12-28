shader_type canvas_item;

// concave thumbstick cap, the rect is larger than the cap to leave room for its shadow
uniform vec2 size = vec2(150.0);
uniform float radius = 56.0;
uniform vec3 color : source_color = vec3(0.17, 0.18, 0.2);
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	float t = r / radius;
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);

	float dish = 0.94 - facing * smoothstep(0.0, 0.76, t) * 0.24;
	float rim = 1.06 + facing * 0.3 * smoothstep(0.84, 1.0, t);
	float ridges = sin(atan(p.y, p.x) * 56.0) * 0.07 * smoothstep(0.88, 0.94, t);
	float lip = smoothstep(0.74, 0.82, t);
	vec3 cap = color * (mix(dish, rim, lip) + ridges + push * 0.12);

	// gloss on the lip facing the light and on the far wall of the dish
	float f1 = max(facing, 0.0);
	float f12 = f1 * f1;
	float eh = (t - 0.87) * (1.0 / 0.045);
	float hot = (f12 * f12 * f1) * exp(-eh * eh);
	float f2 = max(-facing, 0.0);
	float eb = (t - 0.66) * (1.0 / 0.08);
	float bounce = (f2 * f2 * f2) * exp(-eb * eb);
	cap += hot * 0.42 + bounce * 0.12;

	float solid = 1.0 - smoothstep(radius - 1.2, radius, r);
	float shadow = 0.6 * (1.0 - smoothstep(radius - 10.0, radius + 13.0, length(p - vec2(4.0, 8.0))));
	COLOR = vec4(cap * solid, max(solid, shadow));
}
