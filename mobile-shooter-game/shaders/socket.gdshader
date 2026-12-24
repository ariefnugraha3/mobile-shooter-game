shader_type canvas_item;

// round recess in the shell that holds a thumbstick
uniform vec2 size = vec2(196.0);
uniform vec3 shell : source_color = vec3(0.5);
uniform vec3 print : source_color = vec3(0.9);
uniform bool arrows = true;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	float outer = size.x * 0.5;
	float edge = outer - r;
	float facing = dot(p / max(r, 0.001), LIGHT_DIR);

	// the shell rolls down into the hole: dark towards the light, bright away from it
	vec3 color = shell * (0.92 - facing * 0.34);
	float depth = clamp(r / outer, 0.0, 1.0);
	vec3 well = vec3(0.105, 0.11, 0.125) * (1.0 - facing * depth * 0.55);
	well *= mix(0.45, 1.0, smoothstep(9.0, 30.0, edge + facing * -6.0));
	color = mix(color, well, smoothstep(8.0, 9.4, edge));

	// four marks, one per quadrant
	vec2 q = abs(p.x) > abs(p.y) ? vec2(abs(p.x), p.y) : vec2(abs(p.y), p.x);
	float along = q.x - outer * 0.8;
	float mark;
	if (arrows) {
		mark = smoothstep(-0.7, 0.7, (5.5 - along) * 0.75 - abs(q.y)) * smoothstep(-5.0, -4.0, along);
	} else {
		mark = (1.0 - smoothstep(1.4, 2.4, abs(q.y))) * (1.0 - smoothstep(5.0, 6.0, abs(along)));
	}
	color = mix(color, print, mark * 0.6);
	COLOR = vec4(color, smoothstep(0.0, 1.2, edge));
}
