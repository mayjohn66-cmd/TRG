shader_type spatial;
varying vec3 local_point;
void vertex(){local_point=VERTEX;}
void fragment(){
 vec2 nostril=vec2((abs(local_point.x)-0.43)/0.13,(local_point.y-0.33)/0.075);
 float ink=(1.0-smoothstep(0.8,1.0,length(nostril)))*smoothstep(1.15,1.35,local_point.z);
 ALBEDO=mix(vec3(0.44,0.78,0.26),vec3(0.045,0.16,0.06),ink);
 ROUGHNESS=0.46;
}
