shader_type canvas_item;
render_mode unshaded;
#include "res://scenes/victory_scene_tone.gdshaderinc"
uniform float printed : hint_range(0.0,1.0)=0.0;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 source=texture(TEXTURE,UV);
 float value=dot(source.rgb,vec3(.299,.587,.114));
 vec2 cell=fract(FRAGCOORD.xy/7.0)-vec2(.5);
 float dots=1.0-smoothstep(.16,.24,length(cell));
 vec3 plate=mix(mix(vec3(.08,.55,.48),paper_tone.rgb,smoothstep(.22,.85,value)),ink_tone.rgb,dots*.14);
 vec3 paint=mix(source.rgb,plate,printed*.65);
 float footer=smoothstep(.695-.045*SCREEN_UV.x,.705-.045*SCREEN_UV.x,SCREEN_UV.y)*printed;
 COLOR=vec4(mix(paint,ink_tone.rgb,footer),source.a)*tint;
}
