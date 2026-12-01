shader_type spatial;
render_mode diffuse_burley;
uniform vec4 base_color : source_color = vec4(0.65,0.6,0.45,1.0);
uniform int surface_kind = 0;
varying vec3 local_pos;
varying vec3 local_normal;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
void vertex(){local_pos=VERTEX;local_normal=NORMAL;}
void fragment(){
 vec3 n=abs(local_normal);vec2 uv=local_pos.xz;
 if(n.y<0.55){uv= n.x>n.z ? local_pos.zy : local_pos.xy;}
 float broad=noise2(uv*3.0), grain=noise2(uv*35.0);
 vec3 col=base_color.rgb*(0.88+broad*0.18+grain*0.08);
 if(surface_kind==1 || surface_kind==2){
  vec2 p=uv*(surface_kind==1?vec2(3.1,4.5):vec2(2.0,3.7));
  float row=floor(p.y);p.x+=mod(row,2.0)*0.5;
  vec2 cell=floor(p),f=fract(p);float seam=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
  float edge=smoothstep(0.018,0.065,seam);
  col*=0.83+0.3*hash21(cell);
  col=mix(base_color.rgb*0.53,col,edge);
  col+=vec3(0.06)*smoothstep(0.12,0.02,f.y)*edge;
 }
 if(surface_kind==3){
  float fibres=noise2(vec2(uv.x*25.0,uv.y*1.8));
  col*=0.74+0.35*fibres;col+=0.055*sin(uv.x*74.0+noise2(uv*2.0)*4.0);
 }
 if(surface_kind==4){
  float blades=noise2(uv*vec2(55.0,15.0));
  col=mix(col,base_color.rgb*vec3(1.14,1.08,0.73),smoothstep(0.55,0.85,broad)*0.6);
  col*=0.93+0.12*blades;
 }
 if(surface_kind==5){
  float ripples=sin(uv.x*17.0+sin(uv.y*9.0)*1.8);
  col+=vec3(0.13,0.19,0.17)*smoothstep(0.83,1.0,ripples)*0.55;
 }
 ALBEDO=col;ROUGHNESS=0.95;
}
