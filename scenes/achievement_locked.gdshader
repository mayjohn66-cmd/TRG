shader_type canvas_item;
uniform float saturation : hint_range(0.0, 1.0) = 0.0;
uniform float brightness : hint_range(0.0, 1.0) = 0.82;
uniform float opacity : hint_range(0.0, 1.0) = 0.78;
void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	float luminance = dot(base.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(vec3(luminance), base.rgb, saturation) * brightness, base.a * opacity);
}
