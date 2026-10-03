shader_type spatial;
render_mode diffuse_burley;
// Terreno, água e neblina num único passe: sem plano de água separado e sem pós-processamento.
uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fog_map : filter_linear, repeat_disable;
uniform sampler2D clearing_map : filter_linear, repeat_disable;
uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform vec2 map_size;
uniform float shore;
uniform bool alien_world=false;
uniform bool biomes=false;
uniform vec4 alien_color: source_color=vec4(.5,.4,.3,1.0);
varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }

void fragment() {
 vec2 p=world_pos.xz;
 vec2 uv=p/map_size;
 // Manchas grandes (prado úmido x capim seco) quebram a monotonia sem texturas novas.
 float macro=noise(p*.035)*.65+noise(p*.09+vec2(17.3,5.1))*.35;
 float n=noise(p*.12);
 vec3 grass=texture(grass_texture,p/5.5).rgb;
 grass=mix(grass,texture(grass_texture,p.yx/8.7+vec2(.31,.73)).rgb,.3);
 grass*=mix(vec3(.30,.49,.27),vec3(.50,.56,.32),smoothstep(.40,.80,macro))*mix(.90,1.08,n);
 vec3 soil=texture(soil_texture,p/4.0).rgb*vec3(.66,.60,.50);
 float arid=0.0;
 if(biomes){
  // Climas do mapa-múndi: frio nos extremos, savana/deserto no centro-leste e na Oceania, trópicos úmidos.
  float wob=noise(p*.02)-.5;
  float cold=max(1.0-smoothstep(.07,.24,uv.y),smoothstep(.86,.97,uv.y));
  arid=max(1.0-smoothstep(0.0,.13,length((uv-vec2(.53,.42))*vec2(1.0,1.5))),1.0-smoothstep(0.0,.10,length((uv-vec2(.86,.75))*vec2(1.0,1.3))));
  float tropic=max(1.0-smoothstep(0.0,.12,length(uv-vec2(.30,.60))),1.0-smoothstep(0.0,.10,length(uv-vec2(.76,.46))));
  cold=smoothstep(.15,.85,cold+wob*.4);
  arid=smoothstep(.15,.85,arid+wob*.5);
  tropic=smoothstep(.15,.85,tropic+wob*.4);
  grass=mix(grass,grass*vec3(1.38,1.12,.74)+vec3(.035,.025,0.0),arid*.85);
  grass=mix(grass,vec3(dot(grass,vec3(.33)))*vec3(.94,1.04,1.02)*1.12,cold*.55);
  grass=mix(grass,grass*vec3(.78,1.04,.8),tropic*.7);
 }
 float worn=texture(clearing_map,uv).r;
 worn=smoothstep(.12,.8,worn+noise(p*1.8)*.15);
 vec3 earth=mix(grass,soil,worn*.85);
 earth=mix(earth,soil*1.12,arid*smoothstep(.55,.85,noise(p*.3))*.55);
 if(alien_world){
  earth=alien_color.rgb*mix(.48,.80,n)*mix(.85,1.0,noise(p*3.5));
  earth*=mix(vec3(.72),texture(soil_texture,p/2.8).rgb,.45);
  earth*=mix(.86,1.12,macro);
  // Dunas suaves: linhas onduladas baratas, sem textura extra.
  float dune=abs(sin(p.x*.21+p.y*.09+noise(p*.05)*6.0));
  earth*=mix(.92,1.05,dune);
 }
 // Costa suave: a máscara de navegação é lida com filtro linear e a borda recebe ruído.
 // Pequena distorção de baixa frequência deixa o litoral menos reto (menos de uma célula de navegação).
 vec2 warp=(vec2(noise(p*.05),noise(p*.05+vec2(31.7,11.3)))-.5)*1.8;
 float mask=texture(water_mask,(p+warp)/map_size).r;
 float edge=.5+(noise(p*.8)-.5)*.3;
 float water=smoothstep(edge-.035,edge+.035,mask);
 float beach=smoothstep(edge-.36,edge-.04,mask)*(1.0-water);
 vec3 sand=alien_world?earth*1.18:soil*vec3(1.32,1.24,1.02)+vec3(.05,.045,.02);
 earth=mix(earth,sand,beach*.85);
 float depth=smoothstep(edge,1.0,mask);
 float wave=sin(p.x*1.6+TIME*.8+sin(p.y*1.2))*sin(p.y*2.3-TIME*.55)*.5+.5;
 vec3 sea=mix(vec3(.10,.30,.31),vec3(.035,.115,.15),depth)*mix(.92,1.08,wave);
 float foam=(1.0-smoothstep(0.0,.16,mask-edge))*(.5+.5*sin(TIME*1.4-(mask-edge)*38.0+n*6.0));
 sea=mix(sea,vec3(.62,.70,.66),foam*.28*water);
 vec3 full=mix(earth,sea,water);
 vec3 color=full;
 // Neblina: desconhecido = ardósia escura; explorado = memória dessaturada; visível = cor plena.
 vec2 wobble=vec2(noise(p*.22),noise(p*.22+vec2(9.7,3.1)))-.5;
 float visibility=texture(fog_map,(p+wobble*2.4)/map_size).r;
 float seen=smoothstep(.03,.34,visibility);
 float lit=smoothstep(.46,.92,visibility);
 float luma=dot(color,vec3(.3,.59,.11));
 vec3 memory=mix(vec3(luma),color,.4)*vec3(.60,.64,.72);
 vec3 unknown=mix(vec3(.040,.052,.058),vec3(.062,.074,.080),noise(p*.07))*mix(1.0,.66,water);
 color=mix(unknown,memory,seen);
 color=mix(color,full,lit);
 ALBEDO=color;
 ROUGHNESS=mix(1.0,.42,water*lit);
 SPECULAR=mix(.35,.25,water);
}
