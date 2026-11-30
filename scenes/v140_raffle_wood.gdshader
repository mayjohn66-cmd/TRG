shader_type spatial;
varying vec3 local_point;
varying vec3 local_normal;
uniform bool paint_face=false;
void vertex(){local_point=VERTEX;local_normal=NORMAL;}
void fragment(){
 float grain=sin(local_point.x*45.0+sin(local_point.z*13.0)*2.0+sin(local_point.x*4.0)*0.8);
 vec3 wood=vec3(0.42,0.24,0.105)+grain*0.007;
 float edge=max(max(abs(local_point.x),abs(local_point.z)),(abs(local_point.x)+abs(local_point.z))*0.70710678);
 float panel=(1.0-smoothstep(0.635,0.65,edge))*smoothstep(0.43,0.46,local_point.y)*step(0.5,local_normal.y);
 if(!paint_face)panel=0.0;
 vec3 enamel=local_point.x*local_point.z<0.0?vec3(0.66,0.035,0.028):vec3(0.85,0.82,0.71);
 ALBEDO=mix(wood,enamel,panel);
 ROUGHNESS=mix(0.52,0.36,panel);
}
