shader_type canvas_item;
render_mode unshaded;
#include "res://scenes/victory_scene_tone.gdshaderinc"
uniform float printed : hint_range(0.0,1.0)=0.0;
uniform float print_scale=1.0;
uniform float spin=0.0;
uniform float ignition=0.0;
uniform float ground_y=1.0;
uniform float ground_clip=0.0;
varying vec2 position_in_print;
varying vec4 tint;
void vertex(){position_in_print=VERTEX/max(print_scale,.2);tint=COLOR;}
void fragment(){
 vec2 uv=UV;uv.x+=sin(UV.y*25.0)*spin;
 vec4 source=texture(TEXTURE,uv);
 float value=dot(source.rgb,vec3(.299,.587,.114));
 vec2 cell=fract(position_in_print/6.0)-vec2(.5);
 float dots=1.0-smoothstep(.17,.24,length(cell));
 vec3 middle=mix(vec3(.98,.72,.08),ink_tone.rgb,dots*.65);
 vec3 plate=value<.24?ink_tone.rgb:(value>.79?paper_tone.rgb:middle);
 COLOR=vec4(mix(mix(victory_scene_tone(source.rgb),plate,printed),vec3(1.0,.98,.73),ignition*.8),source.a*(1.0-ground_clip*smoothstep(ground_y-.002,ground_y+.002,SCREEN_UV.y)))*tint;
}
