shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float opacity=0.0;
uniform float phase=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float cloud(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 p=UV*2.0-1.0;
 vec2 drift=vec2(phase*.15,-phase*.24);
 float density=cloud(p*2.6+drift)*.65+cloud(p*5.2+drift)*.35;
 float edge=length(p)+(density-.5)*.28;
 float body=1.0-smoothstep(.25,1.0,edge);
 ALBEDO=mix(vec3(.27,.28,.30),vec3(.65,.66,.65),density*.65+UV.y*.15);
 ALPHA=body*(.55+.45*density)*opacity;
}
