shader_type canvas_item;
render_mode unshaded;
#include "res://scenes/victory_scene_tone.gdshaderinc"
uniform float printed : hint_range(0.0,1.0) = 0.0;
uniform float depth : hint_range(0.0,1.0) = 1.0;
uniform float hit : hint_range(0.0,1.0) = 0.0;
uniform float print_scale = 1.0;
varying vec2 print_position;
varying vec4 tint;
void vertex(){print_position=VERTEX/max(print_scale,.2);tint=COLOR;}
void fragment(){
 vec4 source=texture(TEXTURE,UV);
 vec3 paint=source.rgb*mix(.65,1.0,depth);
 paint=mix(paint,vec3(1.0,.82,.51),hit);
 float value=dot(source.rgb,vec3(.299,.587,.114));
 vec2 cell=fract(print_position/6.0)-vec2(.5);
 float dots=1.0-smoothstep(.17,.24,length(cell));
 vec3 middle=mix(vec3(.79,.165,.165),ink_tone.rgb,dots*.7);
 vec3 plate=value<.19?ink_tone.rgb:(value>.68?paper_tone.rgb:middle);
 COLOR=vec4(mix(victory_scene_tone(paint),plate,printed),victory_backdrop_alpha(source.a,SCREEN_UV))*tint;
}
