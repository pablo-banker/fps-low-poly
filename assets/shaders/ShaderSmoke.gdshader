
shader_type canvas_item;
render_mode unshaded;

uniform vec4 smoke_color : source_color = vec4(0.196, 0.89, 0.416, 1.0);

uniform float speed : hint_range(0.0, 2.0) = 0.35;
uniform float density : hint_range(0.0, 2.0) = 0.8;
uniform float intensity : hint_range(0.0, 1.0) = 0.65;
uniform float noise_scale : hint_range(1.0, 10.0) = 3.0;

uniform float active : hint_range(0.0, 1.0) = 1.0;


float hash21(vec2 p) {
	return fract(
		sin(dot(p, vec2(127.1, 311.7)))
		* 43758.5453
	);
}


float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);

	vec2 u = f * f * (3.0 - 2.0 * f);

	return mix(
		mix(
			hash21(i),
			hash21(i + vec2(1.0, 0.0)),
			u.x
		),
		mix(
			hash21(i + vec2(0.0, 1.0)),
			hash21(i + vec2(1.0, 1.0)),
			u.x
		),
		u.y
	);
}


float fbm(vec2 p) {
	float result = 0.0;
	float amplitude = 0.5;

	for (int i = 0; i < 4; i++) {
		result += noise(p) * amplitude;
		p = p * 2.0 + vec2(3.7, 1.2);
		amplitude *= 0.5;
	}

	return result;
}


void fragment() {
	vec2 uv = UV;

	float t = TIME * speed;

	vec2 p = uv * vec2(2.5, 1.0) * noise_scale;

	p.x -= t * 0.4;
	p.y += t * 0.6;

	vec2 distortion = vec2(
		fbm(p + vec2(0.0, t * 0.2)),
		fbm(p + vec2(4.2, -t * 0.3))
	);

	float smoke = fbm(p + distortion * 2.5);

	smoke = smoothstep(
		0.25,
		0.8,
		smoke * density
	);

	// Concentrate the smoke near the bottom.
	float vertical_mask = smoothstep(
		0.05,
		0.85,
		uv.y
	);

	// Soften the edges.
	float horizontal_mask =
		smoothstep(0.0, 0.12, uv.x)
		* (1.0 - smoothstep(0.88, 1.0, uv.x));

	float bottom_mask =
		1.0 - smoothstep(0.94, 1.0, uv.y);

	float alpha =
		smoke
		* vertical_mask
		* horizontal_mask
		* bottom_mask
		* intensity
		* active;

	COLOR = vec4(
		smoke_color.rgb,
		alpha * smoke_color.a * COLOR.a
	);
}
