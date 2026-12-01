shader_type canvas_item;
render_mode unshaded;

// Offline tile paintings. Heights describe joints, bedding and cut channels.
// Pigment, mineral stains and variations between blocks do not emboss the rock.
uniform int family;
uniform int output_map;
const float TAU_F = 6.28318530718;

float hash(vec2 p) {
 return fract(sin(dot(p, vec2(127.1,311.7))) * 4375.5453);
}
float noise_tile(vec2 uv, vec2 cells) {
 vec2 p = uv * cells;
 vec2 i = floor(p);
 vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
 return mix(mix(hash(mod(i,cells)),hash(mod(i+vec2(1,0),cells)),f.x),
            mix(hash(mod(i+vec2(0,1),cells)),hash(mod(i+vec2(1,1),cells)),f.x),f.y);
}
float line_at(float value, float center, float width) {
 return 1.0-smoothstep(width, width+.009, abs(value-center));
}
float cells_edge(vec2 uv) {
 vec2 grid = vec2(5.,4.);
 vec2 p = uv*grid;
 float nearest=8., second=8.;
 for(int y=-1;y<=1;y++){
  for(int x=-1;x<=1;x++){
   vec2 offset=vec2(float(x),float(y));
   vec2 key=mod(floor(p)+offset,grid);
   vec2 site=offset+.18+.64*vec2(hash(key),hash(key+18.47));
   float d=length(site-fract(p));
   second=min(second,max(nearest,d));
   nearest=min(nearest,d);
  }
 }
 return second-nearest;
}
void paint(vec2 uv, out vec3 ink, out float height, out vec3 response) {
 uv=fract(uv);
 float grit=noise_tile(uv,vec2(96.,96.))-.5;
 float mottle=noise_tile(uv,vec2(9.,8.));
 float wash=noise_tile(uv,vec2(4.,4.));
 height=.5;
 response=vec3(.87,.015,0.);
 if(family==0 || family==5){
  // Broad ropes in cooled basalt, split by irregular contraction joints.
  vec2 warped=uv+vec2(.042*(mottle-.5),.041*(wash-.5));
  float seam=cells_edge(warped);
  float flow=sin(TAU_F*(warped.y*7.+warped.x*3.+.67*sin(TAU_F*uv.x)+wash*1.54+mottle*.39));
  float fold=smoothstep(-.4,.95,flow);
  float crust=smoothstep(.018,.10,seam);
  ink=mix(vec3(.265,.277,.302),vec3(.435,.436,.445),wash*.59+mottle*.25+fold*.16);
  ink=mix(ink,vec3(.218,.218,.241),(.13+.48*smoothstep(.35,.76,mottle))*(1.-crust));
  ink+=vec3(.064,.037,.018)*smoothstep(.48,.78,mottle)*fold;
  height=.37+.067*fold+.19*crust;
  if(family==5){
   // Cropped column faces and a bent horizontal tuff stratum on the exterior.
   float slip=.13*sin(uv.y*TAU_F*2.+wash*4.)+.19*(mottle-.5);
   float joint=abs(fract(uv.x*7.+.34*uv.y+slip)-.5);
   float rim=smoothstep(.012,.065,joint);
   float stratum=fract(uv.y+.10*sin(uv.x*TAU_F)+.13*(mottle-.5));
   float bed=smoothstep(.32,.37,stratum)*(1.-smoothstep(.43,.50,stratum));
   ink=mix(vec3(.21,.22,.25),vec3(.395,.38,.395),rim*(.28+.72*mottle))+bed*vec3(.075,.054,.04);
   ink+=vec3(.055,.046,.048)*smoothstep(.25,.68,fract(stratum*3.+.18*wash));
   height=.32+.27*rim+.08*bed;
  }
 } else if(family==1 || family==2){
  // Offset foundation courses with a chamfered corner and paired blind keyways.
  vec2 grid=family==1 ? vec2(3.,4.) : vec2(2.,2.);
  vec2 pos=uv*grid;
  pos.x+=mod(floor(pos.y),2.)*.5;
  vec2 p=fract(pos);
  float variation=hash(mod(floor(pos),grid));
  vec2 lip=min(p,1.-p);
  float edge=min(min(lip.x,lip.y),min(p.x+p.y,2.-p.x-p.y)*.71-.085);
  float body=smoothstep(.012,.031,edge);
  float bevel=smoothstep(.03,.065,edge);
  float dogleg=p.y+.52*clamp(p.x-.28,0.,.26);
  float channels=(line_at(dogleg,.48,.012)+line_at(dogleg,.56,.009)) *
     smoothstep(.08,.13,p.x)*(1.-smoothstep(.76,.80,p.x));
  vec3 block=mix(vec3(.44,.443,.45),vec3(.59,.595,.573),variation*.44+mottle*.28+wash*.28);
  if(family==2){block*=vec3(.78,.785,.80);}
  ink=mix(vec3(.19,.202,.24),block+vec3(.075)*(1.-bevel),body);
  ink=mix(ink,vec3(.27,.29,.315),channels*.87);
  height=.24+.37*body+.11*bevel-.17*channels;
 } else if(family==3 || family==4 || family==7){
  // Longitudinal stone bindings. Small ceramic keys sit between dark lips.
  vec2 p=vec2(fract(uv.x*2.),uv.y);
  float y=min(p.y,1.-p.y);
  float inner=smoothstep(.12,.17,y);
  float bevel=line_at(y,.12,.038);
  float joint=smoothstep(.012,.037,min(p.x,1.-p.x));
  vec3 inner_color=family==3 ? vec3(.55,.53,.49) : vec3(.49,.53,.57);
  ink=mix(vec3(.21,.225,.255),inner_color,inner);
  ink+=bevel*.14;
  ink*=.80+.20*joint;
  float key=line_at(abs(p.x-.5)+.19*abs(p.y-.5),.16,.025)*smoothstep(.19,.25,y);
  ink=mix(ink,vec3(.30,.345,.37),key);
  if(family==7){
   float filament=line_at(y,.33,.038)*smoothstep(.05,.13,p.x)*(1.-smoothstep(.83,.94,p.x));
   ink=mix(ink,vec3(.39,.73,.75),filament);
   response.b=.30*filament;
   response.g=.40;
  }
  height=.35+.26*inner+.09*bevel-.12*key-.19*(1.-joint);
 } else if(family==8) {
  // Neutral weathering multiplies the palette of ancient stone and lava shelves.
  float fissure=cells_edge(uv+vec2(.027*wash,.034*mottle));
  float hairline=1.-smoothstep(.007,.032,fissure);
  float exposed=smoothstep(.35,.68,wash+.16*(mottle-.5));
  float lichen=smoothstep(.51,.68,mottle)*smoothstep(.40,.64,wash);
  ink=mix(vec3(.79,.80,.83),vec3(.99,.97,.94),exposed);
  ink-=vec3(.12)*hairline*(.35+.65*wash);
  ink+=lichen*vec3(.025,.038,-.012);
 } else {
  // Dark violet ceramic running plates, central spine and intermittent contacts.
  vec2 p=uv;
  float x=abs(p.x-.5);
  float plate=fract(p.y*3.+.41*clamp(x-.12,0.,.27));
  float edge=smoothstep(.008,.045,min(plate,1.-plate));
  float line=line_at(x,.315,.012)+line_at(x,.437,.015);
  float insert=line_at(x,.36,.020)*smoothstep(.09,.14,plate)*(1.-smoothstep(.50,.57,plate));
  ink=mix(vec3(.16,.18,.22),vec3(.36,.345,.414),edge);
  ink+=vec3(.069,.052,.08)*smoothstep(.15,.03+.26,abs(x-.18));
  ink=mix(ink,vec3(.61,.60,.59),line*.67);
  ink=mix(ink,vec3(.37,.73,.76),insert);
  height=.29+.35*edge-.11*line-.08*insert;
  response=vec3(.52,.25,.25*insert);
 }
 ink+=vec3((mottle-.5)*.032+grit*.023);
}
void fragment() {
 vec3 ink, response;
 float h;
 paint(UV,ink,h,response);
 if(output_map==1) {
  vec3 unused_color,unused_response;
  float a,b,c,d;
  float px=1./512.;
  paint(UV-vec2(px,0),unused_color,a,unused_response);
  paint(UV+vec2(px,0),unused_color,b,unused_response);
  paint(UV-vec2(0,px),unused_color,c,unused_response);
  paint(UV+vec2(0,px),unused_color,d,unused_response);
  ink=.5+.5*normalize(vec3((a-b)*1.8,(d-c)*1.8,1.));
 } else if(output_map==2){ink=response;}
 COLOR=vec4(ink,1.);
}
