shader_type canvas_item;

// ps1 video output: 15 bit colour with a 4x4 ordered dither

uniform float hurt : hint_range(0.0, 1.0) = 0.0;
// the flash frames the playfield, not the status strip above it
uniform float hurt_top = 0.0;
// 1 is black, goes in steps
uniform float fade : hint_range(0.0, 1.0) = 0.0;

const float LEVELS = 31.0;
const float INV_LEVELS = 1.0 / 31.0;
const float HURT_BAND = 18.0;

// branchless 2x2 Bayer cell without mod(), safe on 16-bit mobile GPUs
float bayer2(vec2 p) {
	vec2 a = step(0.5, fract(p * 0.5 + 0.1));
	return a.x * 3.0 + a.y * 2.0 - a.x * a.y * 4.0;
}

void fragment() {
	if (fade >= 0.999) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
		// pre-folded mix(0.1, 0.9, (b0 * 4 + b1 + 0.5) / 16.0)
		float threshold = 0.125 + 0.05 * (bayer2(pixel) * 4.0 + bayer2(floor(pixel * 0.5)));
		vec3 color = texture(TEXTURE, UV).rgb;
		if (hurt > 0.001) {
			vec2 border = min(pixel, 1.0 / TEXTURE_PIXEL_SIZE - 1.0 - pixel);
			border.y = min(border.y, pixel.y - hurt_top);
			float band = (1.0 - clamp(min(border.x, border.y) / HURT_BAND, 0.0, 1.0)) * step(hurt_top, pixel.y);
			color = mix(color, vec3(0.92, 0.2, 0.12), band * hurt * 0.75);
		}
		if (fade > 0.001) {
			color *= 1.0 - ceil(fade * 6.0) * (1.0 / 6.0);
		}
		COLOR = vec4(floor(color * LEVELS + threshold) * INV_LEVELS, 1.0);
	}
}
