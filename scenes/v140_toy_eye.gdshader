shader_type spatial;
render_mode cull_back;
varying vec3 local_point;
uniform vec3 eye_white : source_color = vec3(0.96,0.98,0.86);
void vertex(){local_point=VERTEX;}
void fragment(){
 vec3 p=normalize(local_point);
 float iris=smoothstep(0.76,0.82,dot(p,normalize(vec3(0.0,-0.15,1.0))));
 float pupil=smoothstep(0.92,0.95,dot(p,normalize(vec3(0.0,-0.15,1.0))));
 vec3 color=mix(eye_white,vec3(0.12,0.39,0.19),iris);
 color=mix(color,vec3(0.025,0.08,0.04),pupil);
 float shine=smoothstep(0.987,0.998,dot(p,normalize(vec3(-0.26,0.19,1.0))));
 color=mix(color,vec3(1.0),shine);
 float lid=smoothstep(0.45,0.52,p.y+0.18*p.x);
 ALBEDO=mix(color,vec3(0.24,0.58,0.15),lid);
 ROUGHNESS=0.32;
}
