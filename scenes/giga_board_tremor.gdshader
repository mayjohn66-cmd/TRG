shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture:hint_screen_texture,repeat_disable,filter_linear;
uniform vec2 centre=vec2(.5);
uniform vec2 radius=vec2(.18,.16);
uniform vec2 displacement=vec2(0.0);
uniform float strength=0.0;
void fragment(){
 float mask=1.0-smoothstep(.5,1.0,length((SCREEN_UV-centre)/radius));
 COLOR=vec4(texture(screen_texture,SCREEN_UV+displacement*mask).rgb,mask*strength);
}
