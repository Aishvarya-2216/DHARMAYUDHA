shader_type sky;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 a=floor(p),b=fract(p);b=b*b*(3.0-2.0*b);return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),b.x),b.y);}
float fbm(vec2 p){float f=0.0;float w=0.52;for(int i=0;i<5;i++){f+=w*noise(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p;w*=0.5;}return f;}
void sky(){
 vec3 d=normalize(EYEDIR);
 vec3 sun=normalize(vec3(-0.72,0.13,-0.68));
 float height=max(d.y,0.0);
 vec3 base=mix(vec3(0.59,0.28,0.13),vec3(0.045,0.052,0.10),smoothstep(0.0,0.65,height));
 float halo=pow(max(dot(d,sun),0.0),14.0);
 base+=vec3(0.7,0.23,0.025)*halo;
 vec2 p=d.xz/(max(d.y,0.05)+0.32)*2.8;
 float cloud=fbm(p+vec2(4.1,2.4));
 float mask=smoothstep(0.40,0.67,cloud)*smoothstep(0.015,0.15,height);
 vec3 cloud_color=mix(vec3(0.13,0.105,0.17),vec3(0.025,0.03,0.063),cloud);
 float rim=pow(max(0.0,1.0-abs(cloud-0.46)*5.0),3.0)*halo;
 cloud_color+=vec3(0.72,0.29,0.045)*max(rim,0.0);
 base=mix(base,cloud_color,mask);
 base+=vec3(1.0,0.7,0.22)*pow(max(dot(d,sun),0.0),2400.0)*4.0;
 COLOR=d.y>=0.0?base:vec3(0.055,0.045,0.05);
}
