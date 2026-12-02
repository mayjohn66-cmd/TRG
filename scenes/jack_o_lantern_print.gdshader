shader_type canvas_item;
render_mode unshaded;
#include "res://scenes/victory_scene_tone.gdshaderinc"
uniform sampler2D carved_art : source_color, filter_linear, repeat_disable;
uniform sampler2D carve_mask : filter_linear, repeat_disable;
uniform vec3 cuts = vec3(0.0);
uniform float flame : hint_range(0.0,1.0) = 0.0;
uniform int chip = -1;
uniform float printed : hint_range(0.0,1.0) = 0.0;
uniform float print_scale = 1.0;
varying vec2 position_in_print;
varying vec4 tint;
void vertex() {position_in_print=VERTEX/max(print_scale,.2);tint=COLOR;}
void fragment() {
 vec4 skin=texture(TEXTURE,UV);
 vec4 carved=texture(carved_art,UV);
 vec4 mask=texture(carve_mask,UV);
 if(chip>=0) {
  float part=chip==0?mask.r:(chip==1?mask.g:mask.b);
  COLOR=vec4(skin.rgb,skin.a*mask.a*part)*tint;
 } else {
  float left=mask.r*step(.001,cuts.r)*(1.0-smoothstep(mix(.33,.60,cuts.r)-.008,mix(.33,.60,cuts.r)+.008,UV.y));
  float right=mask.g*step(.001,cuts.g)*(1.0-smoothstep(mix(.36,.60,cuts.g)-.008,mix(.36,.60,cuts.g)+.008,UV.y));
  float mouth=mask.b*step(.001,cuts.b)*(1.0-smoothstep(mix(.15,.85,cuts.b)-.008,mix(.15,.85,cuts.b)+.008,UV.x));
  float reveal=max(left,max(right,mouth));
  vec3 unlit=mix(carved.rgb,vec3(.105,.045,.13),mask.a*(1.0-clamp(flame,0.0,1.0)));
  vec3 paint=mix(skin.rgb,unlit,reveal);
  float value=dot(paint,vec3(.299,.587,.114));
  vec2 cell=fract(position_in_print/6.0)-vec2(.5);
  float dots=1.0-smoothstep(.17,.24,length(cell));
  vec3 middle=mix(vec3(.96,.40,.10),ink_tone.rgb,dots*.67);
  vec3 plate=value<.23?ink_tone.rgb:(value>.78?paper_tone.rgb:middle);
  COLOR=vec4(mix(victory_scene_tone(paint),plate,printed),victory_backdrop_alpha(skin.a,SCREEN_UV))*tint;
 }
}
