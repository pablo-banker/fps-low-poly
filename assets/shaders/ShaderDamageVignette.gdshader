shader_type canvas_item;
render_mode unshaded;

uniform vec4 damage_color : source_color = vec4(0.8, 0.02, 0.02, 1.0);

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float inner_radius : hint_range(0.0, 1.0) = 0.45;
uniform float outer_radius : hint_range(0.0, 1.5) = 1.1;
uniform float softness : hint_range(0.1, 4.0) = 1.5;

void fragment() {
	vec2 uv = (UV - vec2(0.5)) * 2.0;

	float distance_from_center = length(uv);

	float vignette = smoothstep(
		inner_radius,
		outer_radius,
		distance_from_center
	);

	vignette = pow(vignette, softness);

	COLOR = vec4(
		damage_color.rgb,
		vignette * intensity * damage_color.a
	);
}