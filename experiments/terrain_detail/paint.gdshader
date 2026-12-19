shader_type canvas_item;
render_mode unshaded;

// Offline albedo painting. All coordinates repeat in tile space.
uniform sampler2D guide : repeat_enable, filter_linear;
uniform int surface;

float hash(vec2 p) {
 vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
 q += dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float grain(vec2 uv,vec2 cells) {
 vec2 p=uv*cells, i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(mod(i,cells)),hash(mod(i+vec2(1,0),cells)),f.x),
            mix(hash(mod(i+vec2(0,1),cells)),hash(mod(i+1.,cells)),f.x),f.y);
}
float lightness(vec3 c) { return dot(c,vec3(.299,.587,.114)); }

// The distance between adjacent plates paints the fracture and its lit lip.
vec2 plates(vec2 uv,float count) {
 vec2 p=uv*count;
 float first=10., second=10., tint=0.;
 for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
  vec2 cell=floor(p)+vec2(float(x),float(y)), id=mod(cell,vec2(count));
  vec2 center=cell+.16+.68*vec2(hash(id+2.),hash(id+17.));
  float d=distance(p,center);
  if(d<first) {second=first; first=d; tint=hash(id+31.);}
  else {second=min(d,second);}
 }
 return vec2(second-first,tint);
}
// A tapered tongue of snow. Wrap the centre before shearing so the pointed
// ends can cross the edge of the tile without leaving a seam.
float snow_tongue(vec2 uv,vec2 center,vec2 size) {
 vec2 p=fract(uv-center+.5)-.5;
 p.y+=.36*p.x;
 p/=size;
 return 1.-abs(p.x)-abs(p.y+.28*p.x*p.x);
}

vec3 snowfield(vec2 uv,vec3 guide_color) {
 vec2 wind=vec2(uv.x,uv.y+uv.x+.035*sin(TAU*uv.x*2.));
 float pocket=smoothstep(.14,.42,guide_color.b-guide_color.r);
 float drift=.72*grain(wind,vec2(4,11))+.24*grain(wind,vec2(12,32))+.04*grain(wind,vec2(24,63))+.14*pocket;
 float snowline=surface==0 ? .50 : .584;
 if(surface==0) {
  // Keep the playable ice blue. Cluster the drifts on one part of the
  // repeat, with a second smaller break across the exposed ice.
  float bank=max(snow_tongue(uv,vec2(.98,.34),vec2(.29,.094)),
                 snow_tongue(uv,vec2(.86,.44),vec2(.19,.064)));
  bank=max(bank,snow_tongue(uv,vec2(.14,.32),vec2(.118,.032)));
  bank=max(bank,snow_tongue(uv,vec2(.79,.81),vec2(.18,.046)));
  bank=max(bank,snow_tongue(uv,vec2(.73,.88),vec2(.073,.018)));
  drift=snowline-.24*bank+.055*(grain(wind,vec2(12,32))-.5)+.09*pocket;
 }
 float glass=smoothstep(snowline-.029,snowline+.029,drift);
 float lip=smoothstep(snowline-.065,snowline-.022,drift)*(1.-smoothstep(snowline-.016,snowline+.014,drift));
 float lee=smoothstep(snowline-.004,snowline+.019,drift)*(1.-smoothstep(snowline+.023,snowline+.075,drift));
 vec2 warped=uv+.007*vec2(grain(uv,vec2(8)),grain(uv+3.3,vec2(12)));
 vec2 plate=plates(warped,5.);
 float fissure=1.-smoothstep(.006,.026,plate.x);
 float rim=smoothstep(.010,.029,plate.x)*(1.-smoothstep(.030,.052,plate.x));
 float crystal=grain(wind,vec2(13,55));
 vec3 ice=mix(vec3(.32,.58,.78),vec3(.49,.76,.87),.35*plate.y+.65*grain(wind,vec2(5,22)));
 ice+=vec3(.025,.037,.04)*smoothstep(.51,.57,crystal);
 ice=mix(ice,vec3(.22,.41,.66),fissure*.81);
 ice=mix(ice,vec3(.78,.92,.98),rim*.66);
 // Small stress fractures stop and start under the cloudy sections of ice.
 vec2 splinter=plates(warped+.17,17.);
 float clear=smoothstep(.40,.68,grain(uv,vec2(11,8)))*(1.-fissure);
 float hairline=(1.-smoothstep(.008,.034,splinter.x))*clear;
 float catchlight=smoothstep(.019,.043,splinter.x)*(1.-smoothstep(.043,.066,splinter.x));
 ice+=vec3(.12,.16,.17)*catchlight*clear-vec3(.079,.095,.092)*hairline;
 ice+=(splinter.y-.5)*vec3(.043,.048,.037)*clear;
 vec2 crosswind=wind+vec2(0.,.013*grain(wind,vec2(6,9)));
 float streak=grain(crosswind,vec2(16,80));
 float drift_facet=smoothstep(.40,.50,grain(wind,vec2(8,25)));
 vec3 snow=mix(vec3(.76,.83,.93),vec3(.90,.935,.977),drift_facet);
 snow+=(streak-.5)*vec3(.057,.047,.030);
 // Broken wind ridges carry a shaded face and a narrow sunlit edge.
 float phase=fract(crosswind.y*44.+.53*grain(wind,vec2(15,11))+.16*sin(uv.x*TAU*9.));
 float ridges=smoothstep(.38,.68,grain(wind,vec2(19,29)));
 float trough=1.-smoothstep(.02,.18,abs(phase-.35));
 float crest=1.-smoothstep(.015,.12,abs(phase-.52));
 snow+=ridges*(vec3(.057,.054,.04)*crest-vec3(.075,.067,.045)*trough);
 if(surface==0) {
  // Preserve the polished pockets from the reflection and relief maps.
  ice=mix(ice,vec3(.29,.60,.83),.39)-vec3(.058,.034,.012)*pocket;
  snow=mix(vec3(.49,.73,.89),snow,.34);
 }
 return clamp(mix(snow,ice,glass)+lip*vec3(.068,.066,.041)-lee*vec3(.07,.065,.044),0.,1.);
}

float segment(vec2 p,vec2 a,vec2 b) {
 vec2 v=b-a;
 return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
float plate_seam(vec2 uv) {
 vec2 p=uv*2.;
 p.y+=mod(floor(p.x),2.)*.5;
 p=vec2(fract(p.x),fract(p.y+.5)-.5);
 float d=min(p.x,1.-p.x);
 d=min(d,segment(p,vec2(0,0),vec2(.32,0)));
 d=min(d,segment(p,vec2(.32,0),vec2(.32,-.18)));
 d=min(d,segment(p,vec2(.32,-.18),vec2(.68,-.18)));
 d=min(d,segment(p,vec2(.68,-.18),vec2(.68,0)));
 return min(d,segment(p,vec2(.68,0),vec2(1,0)));
}
float tread(vec2 uv) {
 vec2 p=uv*16., id=floor(p), q=fract(p)-.5;
 float tilt=mod(id.x+id.y,2.)*2.-1.;
 vec2 diag=vec2(q.x+q.y*tilt,q.y-q.x*tilt);
 return 1.-smoothstep(.0,.075,abs(diag.y)+.33*abs(diag.x)-.143);
}
vec3 deck(vec2 uv) {
 vec2 pixel=vec2(1./512.);
 float seam=plate_seam(uv), groove=1.-smoothstep(.003,.010,seam);
 float rim=(1.-smoothstep(.005,.019,plate_seam(uv-pixel*1.6)))*(1.-groove);
 float rolling=grain(uv,vec2(5,57));
 vec3 steel=vec3(.487,.613,.704)+.018*(rolling-.5)+.025*(grain(uv,vec2(8,5))-.5);
 float teeth=tread(uv);
 vec2 light_dir=pixel*vec2(.52,1.66);
 float relief=tread(uv+light_dir)-tread(uv-light_dir);
 steel+=(relief*.097+teeth*.035)*smoothstep(.018,.055,seam);
 steel=mix(steel,vec3(.269,.37,.46),groove*.86);
 steel+=rim*vec3(.115,.119,.116);
 vec2 p=fract(uv*2.);
 vec2 screw=(p-vec2(.105,.266))*256.;
 float r=length(screw);
 float head=1.-smoothstep(2.9,3.8,r);
 float socket=1.-smoothstep(.52,1.35,abs(screw.y+.44*screw.x));
 steel=mix(steel,vec3(.28,.39,.47),head*.80);
 steel+=vec3(.21)*head*(1.-smoothstep(.12,1.2,abs(length(screw+vec2(.6,.9))-2.8)));
 steel-=vec3(.095)*head*socket;
 vec2 stamp=abs(p-vec2(.161,.266))*256.;
 steel+=vec3(.086,.091,.085)*(1.-smoothstep(0.,1.,max(stamp.x-5.7,stamp.y-1.2)));
 return steel;
}

vec3 paving(vec2 uv,vec3 pigment) {
 vec2 offset=vec2(.0020,.0027);
 float near_l=lightness(texture(guide,uv-offset).rgb);
 float far_l=lightness(texture(guide,uv+offset).rgb);
 float bevel=clamp((near_l-far_l)*1.35,-.19,.19);
 float ceramic=smoothstep(.07,.22,pigment.b-pigment.r);
 float red=smoothstep(.09,.23,pigment.r-pigment.g);
 float mineral=grain(uv,vec2(22,29));
 float face=grain(uv+vec2(.008*sin(uv.y*TAU*5.),0),vec2(13,24));
 float flecks=smoothstep(.67,.77,mineral)*smoothstep(.40,.56,face);
 vec3 dressed=mix(vec3(lightness(pigment)),pigment,1.15)*1.09-.035;
 vec3 stone=dressed*(.845+.23*face+.095*smoothstep(.46,.55,mineral))+flecks*vec3(.047,.043,.031);
 vec2 slip=vec2(uv.x,uv.y-uv.x+.015*sin(uv.x*TAU*3.));
 float brush=grain(slip,vec2(8,65));
 vec3 glaze=pigment*vec3(.90,1.00,1.10)*(.80+.36*grain(slip,vec2(7,26)))+smoothstep(.65,.72,brush)*vec3(.014,.028,.035);
 return clamp(mix(mix(stone,glaze,ceramic),pigment*vec3(1.06,.92,.91),red)+bevel,0.,1.);
}
void fragment() {
 vec3 base=texture(guide,UV).rgb;
 vec3 color;
 if(surface<2) color=snowfield(UV,base);
 else if(surface==2) color=deck(UV);
 else color=paving(UV,base);
 COLOR=vec4(color,1.);
}
