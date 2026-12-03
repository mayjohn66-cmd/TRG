shader_type canvas_item;
render_mode unshaded;
uniform float power=0.0;
uniform float phase=0.0;
uniform bool sparkle=false;
uniform float ground_y=1.0;
uniform float ground_clip=0.0;
void fragment(){
 vec2 p=UV*2.0-1.0;
 float alpha=0.0;
 vec3 color=vec3(1.0,.77,.20);
 if(sparkle){
  float r=length(p);
  float halo=exp(-r*r*9.0)*.42;
  float rays=exp(-abs(p.x)*48.0-abs(p.y)*2.7)+exp(-abs(p.y)*48.0-abs(p.x)*2.7);
  alpha=(halo+rays)*power;
  color=mix(color,vec3(1.0,.99,.84),clamp(rays,0.0,1.0));
 }else{
  float down=UV.y;
  float wave=sin(down*28.0-phase*41.0)*.035+sin(down*57.0+phase*29.0)*.018;
  float width=mix(.48,.035,down);
  float core=exp(-pow((p.x+wave)/max(width,.02),2.0)*3.0);
  float edge=exp(-pow((p.x+wave)/(width*1.7),2.0)*2.0)*.3;
  alpha=(core+edge)*pow(1.0-down,.65)*smoothstep(0.0,.07,down)*power;
  color=mix(vec3(1.0,.36,.035),vec3(1.0,.99,.72),core);
 }
 alpha*=1.0-ground_clip*smoothstep(ground_y-.002,ground_y+.002,SCREEN_UV.y);
 COLOR=vec4(color,clamp(alpha,0.0,1.0));
}
