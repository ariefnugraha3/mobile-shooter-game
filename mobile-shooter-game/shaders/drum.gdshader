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
	if (r > outer + 0.5) {
		COLOR = vec4(0.0);
	} else {
		float facing = dot(p / max(r, 0.001), LIGHT_DIR);
		float hoop = outer - 8.0;
		float wide = hoop - 15.0;
		vec3 paint;
		if (r < wide - 1.5) {
			// pure skin interior (majority of pixels: skips hoop atan/cos/screws completely!)
			float t = r / wide;
			paint = vec3(0.94, 0.91, 0.83) * (0.98 - facing * t * 0.06 - push * 0.16 * (1.0 - t * t));
			paint *= 1.0 - 0.34 * smoothstep(wide - 9.0, wide, r) * (0.6 + facing * 0.4);
			paint = mix(paint, color, 0.22 * push);
		} else {
			paint = shell * (0.92 - facing * 0.34);
			paint = mix(paint, vec3(0.07, 0.075, 0.09), smoothstep(4.0, 5.4, outer - r));
			if (r < hoop + 0.5) {
				float across = clamp((hoop - r) * (1.0 / 15.0), 0.0, 1.0);
				vec3 metal = color * (0.86 + facing * cos(across * 3.14159) * 0.46);
				float turn = abs(fract(atan(p.y, p.x) * (8.0 / 6.28318)) - 0.5) * (6.28318 / 8.0) * r;
				float screw = length(vec2(turn, (r - hoop + 7.5)));
				metal = mix(metal, vec3(0.86, 0.87, 0.88) * (0.9 + facing * 0.1), 1.0 - smoothstep(3.6, 4.8, screw));
				paint = mix(paint, metal, 1.0 - smoothstep(hoop - 1.2, hoop, r));
				if (r < wide + 0.5) {
					float t = min(r / wide, 1.0);
					vec3 skin = vec3(0.94, 0.91, 0.83) * (0.98 - facing * t * 0.06 - push * 0.16 * (1.0 - t * t));
					skin *= 1.0 - 0.34 * smoothstep(wide - 9.0, wide, r) * (0.6 + facing * 0.4);
					skin = mix(skin, color, 0.22 * push);
					paint = mix(paint, skin, 1.0 - smoothstep(wide - 1.2, wide, r));
				}
			}
		}
		COLOR = vec4(paint, 1.0 - smoothstep(outer - 1.2, outer, r));
	}
}
