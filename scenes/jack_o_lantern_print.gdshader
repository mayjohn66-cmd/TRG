shader_type canvas_item;
render_mode unshaded;
#include "res://scenes/victory_scene_tone.gdshaderinc"
uniform float eyes : hint_range(0.0,1.0) = 0.0;
uniform float mouth : hint_range(0.0,1.0) = 0.0;
uniform float printed : hint_range(0.0,1.0) = 0.0;
uniform float print_scale = 1.0;
varying vec2 position_in_print;
varying vec4 tint;
void vertex() {position_in_print=VERTEX/max(print_scale,.2);tint=COLOR;}
void fragment() {
 vec4 source=texture(TEXTURE,UV);
 // Only the pale yellow carved openings ignite; orange lobes and green stem stay painted.
 float opening=smoothstep(.77,.86,source.g/max(source.r,.01))*smoothstep(.67,.82,source.g)*(1.0-smoothstep(.31,.48,source.b));
 opening*=step(.18,UV.x)*step(UV.x,.84)*step(.38,UV.y);
 float fire=mix(eyes,mouth,step(.62,UV.y));
 vec3 paint=mix(source.rgb,mix(vec3(.105,.045,.13),source.rgb,fire),opening);
 float value=dot(paint,vec3(.299,.587,.114));
 vec2 cell=fract(position_in_print/6.0)-vec2(.5);
 float dots=1.0-smoothstep(.17,.24,length(cell));
 vec3 middle=mix(vec3(.96,.40,.10),ink_tone.rgb,dots*.67);
 vec3 plate=value<.23?ink_tone.rgb:(value>.78?paper_tone.rgb:middle);
 COLOR=vec4(mix(victory_scene_tone(paint),plate,printed),victory_backdrop_alpha(source.a,SCREEN_UV))*tint;
}
