shader_type spatial;
// A frozen spectrum keeps the jackpot identifiable without an idle animation.
void fragment() {
	float hue = fract(UV.x + UV.y * 0.35);
	vec3 wave = abs(fract(vec3(hue) + vec3(0.0, 0.666667, 0.333333)) * 6.0 - 3.0);
	ALBEDO = mix(vec3(1.0), clamp(wave - 1.0, 0.0, 1.0), 0.60);
	METALLIC = 0.12;
	ROUGHNESS = 0.25;
}
