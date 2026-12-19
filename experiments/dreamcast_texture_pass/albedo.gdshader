shader_type canvas_item;
render_mode unshaded;

// Original colour artwork, evaluated offline. The selected images supply the
// approved large motifs; each material gets its own period-scale surface art.
uniform sampler2D source_texture : filter_linear, repeat_enable;
uniform int material_kind = 0;
uniform int variant = 0;
uniform bool neutral = false;
uniform vec2 tile_size = vec2(256.0);

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float grain(vec2 uv,vec2 count) {
 vec2 p=uv*count, i=floor(p), f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash(mod(i,count)),hash(mod(i+vec2(1,0),count)),f.x),
            mix(hash(mod(i+vec2(0,1),count)),hash(mod(i+vec2(1),count)),f.x),f.y);
}
float field(vec2 uv) {
 return grain(uv,vec2(8))*.46+grain(uv,vec2(21))*.34+grain(uv,vec2(53))*.20;
}
float luminance(vec3 c) { return dot(c,vec3(.299,.587,.114)); }
vec3 source(vec2 uv) { return texture(source_texture,uv).rgb; }
float bevel(vec2 uv,float width) {
 vec2 offset=vec2(width)/tile_size;
 float a=luminance(source(uv-offset));
 float b=luminance(source(uv+offset));
 return clamp((a-b)*1.3,-.16,.16);
}
vec3 pigment(vec3 c,float contrast,float saturation) {
 float l=luminance(c);
 return clamp(mix(vec3(l),c,saturation)*contrast-vec3((contrast-1.0)*.38),vec3(.015),vec3(.98));
}
float blade_field(vec2 uv,float density) {
 vec2 p=uv*density, cell=floor(p);
 float cover=0.0;
 for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
  vec2 id=cell+vec2(float(x),float(y));
  float r=hash(mod(id,vec2(density)));
  vec2 q=p-id-vec2(.15+.7*r,.2+.6*hash(mod(id+vec2(8,3),vec2(density))));
  float angle=(r-.5)*2.4;
  q=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*q;
  float leaf=1.0-smoothstep(.10,.21,abs(q.x)+abs(q.y)*.32);
  leaf*=1.0-smoothstep(.22,.43,abs(q.y));
  cover=max(cover,leaf*(.45+.55*r));
 }
 return cover;
}
vec3 grass(vec2 uv,vec3 c) {
 float shade=field(uv);
 float blades=blade_field(uv,64.0);
 float tufts=grain(uv,vec2(17));
 // Keep stripe/checker values intact; short irregular strokes form the turf.
 vec3 turf=pigment(c,1.09,1.12);
 turf*=.62+.48*shade+.30*blades+.10*tufts;
 turf+=vec3(.025,.045,.004)*blades;
 if(variant==1) turf=mix(pigment(c,1.08,1.08),turf,.70);
 return turf;
}

// Tapered leaf with a dark fold and a light face. Positions are measured in
// tuft cells, so the three leaves share a root and spread in different directions.
vec2 leaf_faces(vec2 p,vec2 tip,float width) {
 float along=dot(p,tip)/dot(tip,tip);
 float side=dot(p,normalize(vec2(-tip.y,tip.x)));
 float radius=width*(1.0-clamp(along,0.0,1.0))*(.45+.55*sin(PI*clamp(along,0.0,1.0)));
 float mask=(1.0-smoothstep(radius,radius+.014,abs(side)))
          *smoothstep(-.04,.06,along)*(1.0-smoothstep(.84,1.0,along));
 return vec2(mask,mask*smoothstep(-.012,.012,side));
}
vec3 meadow(vec2 uv,vec3 motif) {
 vec2 p=uv*13.0;
 vec2 leaves=vec2(0);
 for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
  vec2 cell=floor(p)+vec2(float(x),float(y));
  vec2 key=mod(cell,vec2(13));
  float placement=hash(key+vec2(12,9));
  vec2 root=cell+vec2(.15+.70*hash(key),.17+.66*hash(key+vec2(17,5)));
  vec2 q=p-root;
  float tilt=(hash(key+vec2(4,7))-.5)*2.1;
  q=mat2(vec2(cos(tilt),-sin(tilt)),vec2(sin(tilt),cos(tilt)))*q;
  vec2 tuft=max(leaf_faces(q,vec2(-.19,-.19),.067),leaf_faces(q,vec2(.12,-.30),.065));
  tuft=max(tuft,leaf_faces(q,vec2(.27,-.095),.060));
  leaves=max(leaves,tuft*smoothstep(.28,.74,placement));
 }
 float patch=grain(uv+vec2(.05*grain(uv,vec2(5)),0),vec2(10,8));
 float undergrowth=grain(uv,vec2(40,47));
 float cut=clamp((luminance(motif)-.36)*2.4,-.20,.20);
 vec3 turf=mix(vec3(.075,.326,.116),vec3(.42,.635,.105),.12+.72*patch+cut);
 turf*=.85+.22*undergrowth+.09*blade_field(uv,60.0);
 turf=mix(turf,turf*vec3(.60,.76,.67),leaves.x*.80);
 return mix(turf,vec3(.63,.76,.21)*(.80+.18*patch),leaves.y*.76);
}

vec3 striped_turf(vec2 uv, vec3 base) {
 // Leave open ground between tufts so the original mowing pattern leads.
 vec2 grid = uv * 7.0;
 vec2 cell = floor(grid);
 if (hash(cell + vec2(15, 4)) > .34) return base;
 vec2 root = .38 + .27 * vec2(hash(cell), hash(cell + vec2(2, 9)));
 vec2 p = fract(grid) - root;
 float angle = (hash(cell + vec2(7, 3)) - .5) * 1.3;
 p = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * p;
 vec2 tips = max(leaf_faces(p, vec2(-.16, -.15), .038),
                 leaf_faces(p, vec2(.045, -.23), .042));
 tips = max(tips, leaf_faces(p, vec2(.16, -.09), .035));
 vec3 shadow = base * vec3(.78, .86, .80);
 vec3 lit = base + vec3(.075, .072, .012);
 return mix(mix(base, shadow, tips.x), lit, tips.y);
}
vec3 earth(vec2 uv,vec3 c) {
 float n=field(uv);
 float strata=grain(uv+vec2(0,.025*sin(uv.x*TAU*3.0)),vec2(19,48));
 float fissure=smoothstep(.60,.78,grain(uv,vec2(13,29)));
 c=pigment(c,1.12,1.13);
 c*=.79+.30*n+.10*strata;
 c=mix(c,c*vec3(.58,.56,.63),fissure*.34);
 return c+vec3(.04,.022,.008)*smoothstep(.58,.76,strata)+bevel(uv,1.3)*.65;
}
vec3 stone(vec2 uv,vec3 c) {
 float n=field(uv);
 float veins=grain(uv+vec2(grain(uv,vec2(7))*.025,0),vec2(18,39));
 c=pigment(c,1.11,1.09);
 c*=.84+.26*n;
 c=mix(c,c*vec3(.72,.76,.83),smoothstep(.65,.80,veins)*.48);
 c+=vec3(.04,.033,.022)*smoothstep(.59,.77,grain(uv,vec2(47)));
 return c+bevel(uv,1.4)*.8;
}
// Rooftop paving keeps the original brick coordinates for the relief maps.
// Borrow colour from either side of the mortar to soften the dark lower lip.
vec3 paving(vec2 uv, vec3 c) {
 vec2 tap = vec2(2.5) / tile_size;
 vec3 bed = .25 * (source(uv + tap) + source(uv - tap)
                 + source(uv + vec2(tap.x,-tap.y)) + source(uv - vec2(tap.x,-tap.y)));
 float joint = smoothstep(.025,.16,luminance(bed)-luminance(c));
 vec3 slab = mix(c,bed,.15+.47*joint);
 slab = mix(slab,vec3(.76,.71,.60),.17);
 return pigment(slab,1.05,1.10) * (.948+.104*field(uv)) + bevel(uv,1.4)*.20;
}
vec3 wood(vec2 uv,vec3 c) {
 float warp=grain(uv,vec2(3,8));
 vec2 q=uv+vec2(0,.018*sin(uv.x*TAU*2.0)+.024*(warp-.5));
 float fibres=grain(q,vec2(5,73));
 float rings=.5+.5*sin(q.y*TAU*39.0+grain(uv,vec2(4,13))*5.0);
 float knot=length(vec2(sin(uv.x*TAU*2.0)*.5,sin(uv.y*TAU*4.0)*1.5));
 float knot_rings=.5+.5*sin(knot*34.0);
 float knots=(1.0-smoothstep(.12,.40,knot))*.34;
 c=pigment(c,1.12,1.12);
 c*=.78+.25*fibres+.13*rings;
 c=mix(c,c*(.58+.5*knot_rings),knots);
 return c+bevel(uv,1.2)*.7;
}
float tread(vec2 uv) {
 vec2 p=uv*16.0, id=floor(p), q=fract(p)-.5;
 float direction=mod(id.x+id.y,2.0)*2.0-1.0;
 vec2 r=vec2(q.x+q.y*direction,q.y-q.x*direction);
 return (1.0-smoothstep(.10,.16,abs(r.y)))*(1.0-smoothstep(.30,.46,abs(r.x)));
}
vec3 metal(vec2 uv,vec3 c) {
 float body=grain(uv,vec2(7,4));
 float rolled=grain(uv,vec2(5,61));
 c=pigment(c,1.16,1.18);
 c*=.86+.16*body+.065*rolled;
 // Shallow stamped edges and broad rolled-steel bands survive small textures.
 c+=bevel(uv,1.5);
 if(variant==1) {
  float raised=tread(uv);
  float rim=tread(uv+vec2(1.0)/tile_size)-raised;
  c*=1.0-raised*.065;
  c+=vec3(rim*.075);
 }
 return c;
}
vec3 enamel(vec2 uv,vec3 c) {
 c=pigment(c,1.15,1.18);
 float band=grain(uv,vec2(3,13));
 c*=.91+.13*band;
 return c+bevel(uv,1.3)*.8;
}
vec3 snow(vec2 uv,vec3 c) {
 // The two closest ice-plate seeds define a fracture. Drift coverage hides
 // sections of the fractures, leaving a few connected lines in exposed ice.
 vec2 warped=uv+vec2(.010*grain(uv,vec2(9)),.007*grain(uv,vec2(13)));
 vec2 p=warped*5.0;
 float nearest=8.0, second=8.0;
 for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
  vec2 cell=floor(p)+vec2(float(x),float(y));
  vec2 key=mod(cell,vec2(5));
  vec2 center=cell+vec2(.20+.60*hash(key),.20+.60*hash(key+vec2(9,4)));
  float distance_to_seed=length(p-center);
  second=min(second,max(nearest,distance_to_seed));
  nearest=min(nearest,distance_to_seed);
 }
 float gap=second-nearest;
 float crack=1.0-smoothstep(.009,.042,gap);
 float lip=smoothstep(.014,.038,gap)*(1.0-smoothstep(.038,.069,gap));
 vec2 wind=vec2(uv.x,uv.y+uv.x+.035*sin(TAU*uv.x*2.0));
 float drift=grain(wind,vec2(4,11))*.74+grain(wind,vec2(12,34))*.26;
 // Extend the original blue pockets as directional exposed-ice shelves.
 float original_pocket=smoothstep(.14,.42,c.b-c.r);
 float exposed=smoothstep(.47,.66,drift+.19*original_pocket);
 float frost=grain(wind,vec2(30,73))-.5;
 vec3 powder=mix(vec3(.70,.78,.94),vec3(.95,.97,.99),.22+.63*grain(wind,vec2(9,27)))+frost*.035;
 vec3 glass=mix(vec3(.31,.55,.81),vec3(.48,.77,.90),grain(wind,vec2(5,28)));
 glass=mix(glass,vec3(.23,.44,.69),crack*.79);
 glass=mix(glass,vec3(.80,.94,.99),lip*.72);
 return mix(powder,glass,exposed*.87);
}
vec3 ice(vec2 uv,vec3 c) {
 float w=grain(uv,vec2(9,5));
 float ribbon=grain(uv+vec2(w*.035,0),vec2(29,8));
 c=pigment(c,1.21,1.16)*vec3(.91,.95,1.05);
 c*=.76+.35*ribbon;
 c+=vec3(.08,.12,.17)*smoothstep(.55,.78,ribbon);
 return c+bevel(uv,1.5);
}
vec3 glacier_cliff(vec2 uv,vec3 c) {
 // Two long, fractured layers across the column faces. Leave the snow lip pale.
 float fold=abs(fract(uv.x*2.0+.12)-.5);
 float depth=uv.y+.18*fold-.08*abs(fract(uv.x*3.0-.17)-.5);
 float blue=smoothstep(.35,.37,depth)-smoothstep(.64,.66,depth);
 float shelf=1.0-smoothstep(.008,.025,abs(depth-.64));
 float face=grain(uv,vec2(8,2));
 vec3 ice_blue=pigment(c,1.10,1.08)*vec3(.92,.98,1.04);
 ice_blue*=.90+.16*face;
 ice_blue-=vec3(.063,.044,.014)*blue;
 ice_blue+=vec3(.105,.13,.14)*shelf*smoothstep(.18,.67,face);
 return mix(ice_blue,c,smoothstep(.68,.92,luminance(c)))+.45*bevel(uv,1.0);
}
vec3 water(vec2 uv,vec3 c) {
 float n=grain(uv+vec2(.02*sin(uv.y*TAU*4.0),0),vec2(18,53));
 float wave=grain(uv,vec2(8,29));
 c=pigment(c,1.17,1.25);
 c*=.79+.25*wave;
 c+=vec3(.045,.09,.15)*smoothstep(.57,.77,n);
 return c;
}
vec3 foliage(vec2 uv,vec3 c) {
 float leaf=blade_field(uv,22.0);
 float cluster=field(uv);
 c=pigment(c,1.18,1.18);
 c*=.64+.42*cluster+.28*leaf;
 return c+vec3(.065,.085,.015)*leaf;
}
vec3 terracotta(vec2 uv,vec3 c) {
 float clay=field(uv);
 float grooves=grain(uv,vec2(71,7));
 c=pigment(c,1.17,1.16);
 c*=.77+.34*clay+.09*grooves;
 return c+bevel(uv,1.6)*1.2;
}
vec3 facade(vec2 uv,vec3 c) {
 float l=luminance(c);
 float window=(1.0-smoothstep(.25,.46,l))*step(c.r,c.b*1.10);
 vec3 masonry=stone(uv,c);
 vec3 glass=pigment(c,1.22,1.27)*(.78+.21*grain(uv,vec2(3,9)));
 glass+=vec3(.025,.055,.085)*smoothstep(.5,.82,grain(uv,vec2(7,4)));
 return mix(masonry,glass,window)+bevel(uv,1.0)*.35;
}
vec3 neutral_surface(vec2 uv) {
 float n=field(uv);
 if(material_kind==2) return vec3(.72+.23*n);
 if(material_kind==3) {
  float f=grain(uv+vec2(0,.03*sin(uv.x*TAU)),vec2(4,51));
  return vec3(.66+.27*f+.07*n);
 }
 if(material_kind==6 || material_kind==7) return vec3(.67+.30*n);
 if(material_kind==9) return vec3(.60+.25*n+.13*blade_field(uv,16.0));
 vec2 cell=fract(uv*2.0);
 float seam=1.0-smoothstep(.008,.018,min(min(cell.x,1.0-cell.x),min(cell.y,1.0-cell.y)));
 float edge=(1.0-smoothstep(.02,.045,min(cell.x,cell.y)))*.08;
 float base=.88+.07*grain(uv,vec2(4,27));
 if(material_kind==4) base-=tread(uv)*.025;
 return vec3(base-seam*.20+edge);
}
void fragment() {
 vec2 uv=UV;
 vec4 original=texture(source_texture,uv);
 vec3 c=original.rgb;
 if(neutral) c=neutral_surface(uv);
 else if(material_kind==0) c=grass(uv,c);
 else if(material_kind==1) c=earth(uv,c);
 else if(material_kind==2) c=stone(uv,c);
 else if(material_kind==3) c=wood(uv,c);
 else if(material_kind==4) c=metal(uv,c);
 else if(material_kind==5) c=enamel(uv,c);
 else if(material_kind==6) c=snow(uv,c);
 else if(material_kind==7) c=ice(uv,c);
 else if(material_kind==8) c=water(uv,c);
 else if(material_kind==9) c=foliage(uv,c);
 else if(material_kind==10) c=terracotta(uv,c);
 else if(material_kind==11) c=facade(uv,c);
 else if(material_kind==13) c=pigment(c,1.07,1.10)*(.94+.08*grain(uv,vec2(31,11)))+bevel(uv,1.0)*.5;
 else if(material_kind==14) c=meadow(uv,c);
 else if(material_kind==15) c=striped_turf(uv,c);
 else if(material_kind==16) c=paving(uv,c);
 else if(material_kind==17) c=glacier_cliff(uv,c);
 else c=pigment(c,1.06,1.08);
 COLOR=vec4(clamp(c,vec3(0),vec3(1)),neutral?1.0:original.a);
}
