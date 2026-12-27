shader_type canvas_item;

// one half of the moulded plastic shutter that closes over the control bay during a cartridge swap
uniform vec2 size = vec2(360.0, 244.0);
uniform vec3 color : source_color = vec3(0.1, 0.65, 0.85);
uniform float gloss = 0.0;
// -1.0 for the left door, +1.0 for the right door
uniform float side = -1.0;

const vec2 LIGHT_DIR = vec2(-0.5, -0.866);
const float OVERHANG = 8.0;
const float TRACK_MARGIN = 4.0;

float speckle(vec2 p) {
	vec3 q = fract(vec3(floor(p).xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z) - 0.5;
}

// world-consistent stepped interlocking seam: left protrudes at top/bottom, right holds the centre latch tongue
float seam_shift(float y) {
	float ny = (y / max(size.y, 1.0)) * 2.0 - 1.0;
	float tongue = smoothstep(0.36, 0.24, abs(ny));
	return mix(5.0, -5.0, tongue);
}

// signed distance to the interlocking inner seam edge (negative = inside door)
float inner_sdf(vec2 p) {
	float x_from_seam = side < 0.0 ? p.x - (size.x - OVERHANG) : OVERHANG - p.x;
	return x_from_seam + seam_shift(p.y) * side + 0.6;
}

float door_sdf(vec2 p) {
	float d_inner = inner_sdf(p);
	float d_top = TRACK_MARGIN - p.y;
	float d_bot = p.y - (size.y - TRACK_MARGIN);
	float d_outer = side < 0.0 ? -p.x : p.x - size.x;
	float box = max(max(d_inner, d_outer), max(d_top, d_bot));
	// gentle outer-bottom corner rounding so the closed bay echoes the curved handheld shell
	float corner_r = 16.0;
	vec2 corner = vec2(side < 0.0 ? corner_r : size.x - corner_r, size.y - TRACK_MARGIN - corner_r);
	vec2 q = vec2(side < 0.0 ? corner.x - p.x : p.x - corner.x, p.y - corner.y);
	if (q.x > 0.0 && q.y > 0.0) {
		return max(box, length(q) - corner_r);
	}
	return box;
}

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	float d = door_sdf(p);
	float alpha = 1.0 - smoothstep(-0.7, 0.7, d);
	if (alpha <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 grad = vec2(door_sdf(p + vec2(1.0, 0.0)) - d, door_sdf(p + vec2(0.0, 1.0)) - d);
		vec2 normal = normalize(grad + 1e-5);

		float light = 1.0 + (0.5 - UV.y) * 0.08;
		light += speckle(p) * mix(0.035, 0.0, gloss);
		// moulded outer & interlocking seam bevel
		light += smoothstep(-9.0, -0.5, d) * dot(normal, LIGHT_DIR) * 0.34;
		// crisp dark hairline along the interlocking seam
		float d_in = inner_sdf(p);
		light -= smoothstep(-2.4, -0.2, d_in) * 0.22;

		// top & bottom raised guide rail runners
		float runner_top = smoothstep(8.0, 9.5, p.y) * (1.0 - smoothstep(14.5, 16.0, p.y));
		float runner_bot = smoothstep(size.y - 16.0, size.y - 14.5, p.y) * (1.0 - smoothstep(size.y - 9.5, size.y - 8.0, p.y));
		float runner_edge_top = (1.0 - smoothstep(0.0, 1.5, abs(p.y - 8.5))) * 0.16 - (1.0 - smoothstep(0.0, 1.5, abs(p.y - 15.5))) * 0.2;
		float runner_edge_bot = (1.0 - smoothstep(0.0, 1.5, abs(p.y - (size.y - 15.5)))) * 0.16 - (1.0 - smoothstep(0.0, 1.5, abs(p.y - (size.y - 8.5)))) * 0.2;
		light += (runner_top + runner_bot) * 0.04 + (runner_edge_top + runner_edge_bot) * step(d_in, -12.0);

		// recessed latch trim seam parallel to the interlocking edge
		float trim = abs(d_in + 30.0);
		float in_body_y = smoothstep(17.0, 19.0, p.y) * (1.0 - smoothstep(size.y - 19.0, size.y - 17.0, p.y));
		light += ((1.0 - smoothstep(0.7, 1.8, trim)) * -0.22 + (1.0 - smoothstep(0.7, 1.8, abs(d_in + 32.0))) * 0.12) * in_body_y;

		// four chunky moulded grip louvers across the door face
		float x_body = side < 0.0 ? p.x : size.x - p.x;
		float louver_left = 48.0;
		float louver_right = size.x - OVERHANG - 52.0;
		if (louver_right > louver_left + 20.0) {
			float mid_x = (louver_left + louver_right) * 0.5;
			float half_w = (louver_right - louver_left) * 0.5;
			float mid_y = size.y * 0.5;
			float pitch = min(30.0, (size.y - 76.0) / 3.5);
			for (int i = 0; i < 4; i++) {
				float row_y = mid_y + (float(i) - 1.5) * pitch;
				vec2 lp = vec2(x_body - mid_x, p.y - row_y);
				float lg = rounded_box(lp, vec2(half_w, 5.2), 5.2);
				float inside = 1.0 - smoothstep(-0.7, 0.7, lg);
				// recessed dark groove with top inner shadow and bottom lit lip
				float rim_bot = (1.0 - smoothstep(0.0, 1.8, abs(lg - 1.0))) * smoothstep(-1.0, 2.0, lp.y);
				float wall_top = inside * smoothstep(2.0, -4.5, lp.y);
				light -= inside * 0.14 + wall_top * 0.18;
				light += rim_bot * 0.16;
			}
		}

		// subtle moulded directional chevron on the latch plate (< on left, > on right)
		float chev_center = side < 0.0 ? -15.0 : -20.0;
		float inward = -(d_in - chev_center);
		float cy = p.y - size.y * 0.5;
		float chev_d = inward + abs(cy) * 0.85 - 3.0;
		float chev_mask = 1.0 - smoothstep(7.5, 9.0, abs(cy));
		float chevron = (1.0 - smoothstep(1.1, 2.2, abs(chev_d))) * chev_mask;
		float chev_hi = (1.0 - smoothstep(1.1, 2.2, abs(chev_d + 1.5))) * chev_mask;
		light -= chevron * 0.18;
		light += chev_hi * 0.10;

		// two moulded plastic pivot/fastener bosses near the outer corners
		for (int j = 0; j < 2; j++) {
			vec2 bp = vec2(x_body - 24.0, p.y - (j == 0 ? 32.0 : size.y - 32.0));
			float br = length(bp);
			float b_face = dot(bp / max(br, 0.001), LIGHT_DIR);
			float ring = 1.0 - smoothstep(6.2, 7.6, br);
			float core = 1.0 - smoothstep(3.0, 4.2, br);
			light -= ring * (0.14 + b_face * 0.18);
			light += core * (0.16 + b_face * 0.16);
		}

		vec3 result = color * light;
		// rim highlight along top-left edge and glossy sheen matching shell.gdshader
		float rim = exp(-pow((d + 3.5) / 2.0, 2.0)) * max(dot(normal, LIGHT_DIR), 0.0);
		result += rim * mix(0.14, 0.36, gloss);
		float slant = p.x + p.y * 0.55 - size.y * 0.4;
		float sheen = smoothstep(50.0, 54.0, slant) * (1.0 - smoothstep(160.0, 164.0, slant))
				+ smoothstep(185.0, 189.0, slant) * (1.0 - smoothstep(225.0, 229.0, slant));
		result += sheen * gloss * 0.055;

		COLOR = vec4(result, alpha);
	}
}
