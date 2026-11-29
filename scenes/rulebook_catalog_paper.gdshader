shader_type canvas_item;
render_mode unshaded;
uniform vec4 category_ink : source_color = vec4(0.5,0.3,0.6,1.0);
uniform vec4 selected_ink : source_color = vec4(1.0,0.18,0.58,1.0);
uniform bool selected = false;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 source = texture(TEXTURE, UV);
	float value = dot(source.rgb, vec3(0.299,0.587,0.114));
	float border = 1.0 - smoothstep(0.43,0.72,value);
	vec3 ink = selected ? selected_ink.rgb : category_ink.rgb;
	vec3 paint = mix(source.rgb,ink,border * 0.94);
	COLOR = vec4(paint,source.a) * tint;
}
