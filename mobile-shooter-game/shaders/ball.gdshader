shader_type canvas_item;

// big trackball in its socket. the pattern turns, the light stays put. the rect leaves room for the
// shadow it throws on the ring
uniform float size = 250.0;
uniform float radius = 100.0;
uniform mat3 turn = mat3(1.0);
uniform vec3 color : source_color = vec3(0.9, 0.3, 0.25);
uniform vec3 band : source_color = vec3(0.95, 0.92, 0.85);
uniform float push : hint_range(0.0, 1.0) = 0.0;

const vec3 LIGHT_DIR = vec3(-0.42, -0.62, 0.66);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	float inside = clamp(1.0 - dot(p, p) / (radius * radius), 0.0, 1.0);
	vec3 normal = vec3(p / radius, sqrt(inside));
	// where this spot of the ball is when it lies still
	vec3 q = normal * turn;

	// two bands that wind around like the glass in a marble, and a dot at each pole
	float around = atan(q.z, q.x);
	float wave = sin(around * 2.0 + q.y * 4.2);
	float edge = 0.035 + 0.05 * (1.0 - normal.z);
	float stripe = smoothstep(0.45 - edge * 4.0, 0.45 + edge * 4.0, wave) * smoothstep(0.93, 0.88, abs(q.y));
	float pole = smoothstep(0.95 - edge * 0.4, 0.95 + edge * 0.4, abs(q.y));
	vec3 paint = mix(color, band, max(stripe, pole));

	float lit = dot(normal, normalize(LIGHT_DIR));
	paint *= 0.62 + max(lit, 0.0) * 0.55 + push * 0.05;
	paint *= mix(0.55, 1.0, smoothstep(0.0, 0.42, normal.z));
	// one crisp window of gloss
	paint += smoothstep(0.93, 0.975, lit) * 0.5 + pow(max(lit, 0.0), 9.0) * 0.16;

	float solid = 1.0 - smoothstep(radius - 1.2, radius, r);
	float shadow = 0.5 * (1.0 - smoothstep(radius - 8.0, radius + 12.0, length(p - vec2(3.0, 7.0))));
	COLOR = vec4(paint * solid, max(solid, shadow));
}
