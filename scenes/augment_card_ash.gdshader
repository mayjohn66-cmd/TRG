shader_type canvas_item;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
varying vec4 ink;
void vertex() { ink = COLOR; }
void fragment() {
	vec4 paint = texture(TEXTURE, UV) * ink;
	vec2 grain = floor(FRAGCOORD.xy / 2.0);
	float noise = fract(sin(dot(grain, vec2(12.9898, 78.233))) * 43758.5453);
	float keep = 1.0 - smoothstep(noise - 0.06, noise + 0.06, amount);
	if (amount < 0.001) keep = 1.0;
	if (amount > 0.999) keep = 0.0;
	paint.rgb = mix(paint.rgb, vec3(1.0, 0.68, 0.25), (1.0 - keep) * 0.55);
	COLOR = vec4(paint.rgb, paint.a * keep);
}
