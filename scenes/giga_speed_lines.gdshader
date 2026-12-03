shader_type canvas_item;
render_mode unshaded;
uniform float phase=0.0;
uniform float strength=0.0;
uniform float aspect=1.778;
uniform float angle=.4;
void fragment(){
 vec2 p=(UV-vec2(.5))*vec2(aspect,1.0);
 vec2 forward=vec2(sin(angle),-cos(angle));
 vec2 across=vec2(cos(angle),sin(angle));
 float lane=dot(p,across)*25.0;
 float id=floor(lane);
 float seed=fract(sin(id*91.73)*43758.5453);
 float width=mix(.014,.044,seed);
 float line=1.0-smoothstep(width,width+.028,abs(fract(lane)-.5));
 // Dashes stream opposite the drill's flight, with different lengths/speeds.
 float travel=fract(dot(p,forward)*1.65+phase*(2.2+seed)+seed*7.0);
 float dash=smoothstep(0.0,.08,travel)*(1.0-smoothstep(.22+seed*.22,.48+seed*.22,travel));
 float border=smoothstep(.12,.36,abs(dot(p,across)));
 float feather=smoothstep(0.0,.12,UV.y)*(1.0-smoothstep(.88,1.0,UV.y));
 vec3 ink=mix(vec3(.80,.97,1.0),vec3(1.0,.91,.57),seed*.4);
 COLOR=vec4(ink,line*dash*border*feather*strength*.55);
}
