shader_type canvas_item;

// staggered holes drilled into the shell
uniform vec2 size = vec2(66.0, 40.0);

const float PITCH = 12.0;
const float HOLE = 3.4;

float hole(vec2 p) {
	float row = floor(p.y / PITCH);
	float shift = mod(row, 2.0) * PITCH * 0.5;
	float column = floor((p.x - shift) / PITCH);
	vec2 center = vec2((column + 0.5) * PITCH + shift, (row + 0.5) * PITCH);
	bool inside = row >= 0.0 && column >= 0.0
			&& (row + 1.0) * PITCH <= size.y && (column + 1.0) * PITCH + shift <= size.x;
	return inside ? 1.0 - smoothstep(HOLE - 0.6, HOLE + 0.6, length(p - center)) : 0.0;
}

void fragment() {
	vec2 p = UV * size;
	float dark = hole(p) * 0.9;
	float lit = hole(p - vec2(0.6, 1.2)) * 0.28;
	float alpha = max(dark, lit);
	COLOR = vec4(mix(vec3(1.0), vec3(0.03, 0.03, 0.04), dark / max(alpha, 0.001)), alpha);
}
