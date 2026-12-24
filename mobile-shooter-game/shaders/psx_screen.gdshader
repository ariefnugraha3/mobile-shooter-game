shader_type canvas_item;

// ps1 video output: 15 bit colour with a 4x4 ordered dither

uniform float hurt : hint_range(0.0, 1.0) = 0.0;
// the flash frames the playfield, not the status strip above it
uniform float hurt_top = 0.0;
// 1 is black, goes in steps
uniform float fade : hint_range(0.0, 1.0) = 0.0;

const float LEVELS = 31.0;
const float HURT_BAND = 18.0;

float bayer2(vec2 p) {
	p = mod(p, 2.0);
	return mod(3.0 * p.x + 2.0 * p.y, 4.0);
}

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	float threshold = (bayer2(pixel) * 4.0 + bayer2(floor(pixel * 0.5)) + 0.5) / 16.0;
	// colours already on a 15 bit step stay flat
	threshold = mix(0.1, 0.9, threshold);
	vec3 color = texture(TEXTURE, UV).rgb;
	vec2 border = min(pixel, 1.0 / TEXTURE_PIXEL_SIZE - 1.0 - pixel);
	border.y = min(border.y, pixel.y - hurt_top);
	float band = 1.0 - clamp(min(border.x, border.y) / HURT_BAND, 0.0, 1.0);
	band *= step(hurt_top, pixel.y);
	color = mix(color, vec3(0.92, 0.2, 0.12), band * hurt * 0.75);
	color *= 1.0 - ceil(fade * 6.0) / 6.0;
	COLOR = vec4(floor(color * LEVELS + threshold) / LEVELS, 1.0);
}
