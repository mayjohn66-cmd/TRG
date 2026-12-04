shader_type canvas_item;
uniform vec4 art_region = vec4(0.0, 0.0, 1.0, 1.0);
varying vec4 ink;
void vertex() { ink = COLOR; }
void fragment() {
	vec4 paint = texture(TEXTURE, UV) * ink;
	vec2 point = (UV - art_region.xy) / art_region.zw * 2.0 - 1.0;
	float radius = length(point);
	// Runtime coverage only: preserve source PNGs while excluding stray paint
	// beyond the circular rim, with a one-screen-pixel anti-aliased perimeter.
	paint.a *= 1.0 - smoothstep(0.985 - fwidth(radius), 0.985, radius);
	COLOR = paint;
}
