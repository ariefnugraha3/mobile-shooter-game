shader_type canvas_item;

// toy drum seen from above: a socket in the shell, a metal hoop with screws, and the skin
uniform float size = 168.0;
uniform vec3 shell : source_color = vec3(0.5);
uniform vec3 color : source_color = vec3(0.8, 0.3, 0.2);
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	float outer = size * 0.5 - 1.0;
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);
	vec3 paint = shell * (0.92 - facing * 0.34);
	paint = mix(paint, vec3(0.07, 0.075, 0.09), smoothstep(4.0, 5.4, outer - r));
	float hoop = outer - 8.0;
	// the hoop: painted, round in section, eight screws on it
	float across = clamp((hoop - r) / 15.0, 0.0, 1.0);
	vec3 metal = color * (0.86 + facing * cos(across * 3.14159) * 0.46);
	float turn = abs(fract(atan(p.y, p.x) / 6.28318 * 8.0) - 0.5) / 8.0 * 6.28318 * r;
	float screw = length(vec2(turn, (r - hoop + 7.5)));
	metal = mix(metal, vec3(0.86, 0.87, 0.88) * (0.9 + facing * 0.1), 1.0 - smoothstep(3.6, 4.8, screw));
	paint = mix(paint, metal, 1.0 - smoothstep(hoop - 1.2, hoop, r));
	// the skin dips when struck
	float wide = hoop - 15.0;
	float t = clamp(r / wide, 0.0, 1.0);
	vec3 skin = vec3(0.94, 0.91, 0.83) * (0.98 - facing * t * 0.06 - push * 0.16 * (1.0 - t * t));
	skin *= 1.0 - 0.34 * smoothstep(wide - 9.0, wide, r) * (0.6 + facing * 0.4);
	skin = mix(skin, color, 0.22 * push);
	paint = mix(paint, skin, 1.0 - smoothstep(wide - 1.2, wide, r));
	COLOR = vec4(paint, 1.0 - smoothstep(outer - 1.2, outer, r));
}
