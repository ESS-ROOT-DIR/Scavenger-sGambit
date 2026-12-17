shader_type canvas_item;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float v=0.0;float a=0.5;for(int i=0;i<5;i++){v+=a*noise(p);p*=2.03;a*=0.5;}return v;}
void fragment(){
	vec2 uv=UV;
	float t=TIME*0.35;
	vec2 q=uv*vec2(6.0,2.0);
	float swirl=fbm(q+vec2(fbm(q+t),fbm(q-t))*2.5+vec2(t*1.4,-t));
	float edge=smoothstep(0.55,0.05,min(min(uv.x,1.0-uv.x)*3.0,min(uv.y,1.0-uv.y)));
	float smoke=smoothstep(0.42,0.85,swirl)*edge;
	float sparkle=step(0.997,hash(floor(uv*vec2(160.0,40.0))+floor(TIME*3.0)));
	float pulse=0.75+0.25*sin(TIME*2.4);
	vec3 col=mix(vec3(0.45,0.15,0.95),vec3(0.85,0.55,1.0),swirl);
	COLOR=vec4(col+sparkle*vec3(1.0),clamp(smoke*0.85*pulse+sparkle*edge,0.0,1.0));
}
