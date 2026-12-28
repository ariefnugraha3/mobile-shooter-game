shader_type spatial;
render_mode vertex_lighting, specular_disabled;

// ps1 surface: lighting per vertex, vertices locked to whole pixels, blocky texels

uniform sampler2D grain : filter_nearest, repeat_enable;

void vertex() {
	// the compatibility renderer lights in srgb already
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92,
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	// alpha 0 marks water, its brightness wanders
	if (COLOR.a < 0.5) {
		COLOR.rgb *= 1.0 + 0.13 * sin(TIME * 1.7 + VERTEX.x * 2.1 + sin(VERTEX.z * 1.3) * 2.0);
	}
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = VIEWPORT_SIZE * 0.5;
	clip.xy = round(clip.xy * (grid / clip.w)) * (clip.w / grid);
	POSITION = clip;
}

void fragment() {
	ALBEDO = COLOR.rgb * (texture(grain, UV).r * 1.5);
}
