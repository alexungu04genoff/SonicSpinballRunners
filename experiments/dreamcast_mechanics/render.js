'use strict'
// A common camera, shadow map and enamel response for old and new assemblies.
const stageCanvas=document.createElement('canvas'),press=new Press()
const gl=stageCanvas.getContext('webgl2',{alpha:true,antialias:true,premultipliedAlpha:true,preserveDrawingBuffer:true})
if(!gl)document.body.innerHTML='<h1>Enable WebGL 2 to inspect these assemblies.</h1>'
const vertexSource=`#version 300 es
layout(location=0) in vec3 p;
layout(location=1) in vec4 paint;
uniform mat3 camera;
uniform float span, aspect, distanceToEye, focusHeight;
uniform bool shadow;
uniform float width;
out vec4 pigment;
out vec3 local,eye,sun;
void main(){
 local=p/width;
 sun=vec3(local.xy+local.z*vec2(.34,-.29),-local.z*.54);
 eye=camera*(p-vec3(0.,0.,focusHeight));
 float w=1.-eye.z/distanceToEye;
 gl_Position=shadow?vec4(sun,1.):vec4(2.*eye.xy/span/vec2(aspect,1.),-eye.z/(width*3.),w);
 pigment=paint;
}`
const fragmentSource=`#version 300 es
precision highp float;
uniform highp sampler2DShadow depthMap;
uniform highp sampler2DArray originalArt;
uniform mat3 camera;
uniform float finish;
uniform vec3 tint;
in vec4 pigment;
in vec3 eye,local,sun;
out vec4 frag;
void main(){
 vec3 n=normalize(cross(dFdx(eye),dFdy(eye)));
 vec3 l=camera*normalize(vec3(-.34,.29,1.));
 float lambert=dot(n,l);
 float shadow=0.;
 if(all(lessThan(abs(sun.xy),vec2(.995)))){
  vec3 coord=sun*.5+.5;
  coord.z-=.0011+.0018*(1.-abs(lambert));
  for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)
   shadow+=1.-texture(depthMap,coord+vec3(float(x),float(y),0.)*.0015);
  shadow/=9.;
 }
 if(pigment.a<0.){
  frag=vec4(vec3(.012,.017,.05),.34)*shadow;
  return;
 }
 float gloss=pigment.a;
 vec3 base=pigment.rgb;
 if(gloss>4.5){
  vec2 uv=base.rg;
  float tag=base.b;
  float mask=1.;
  if(tag<-.5)uv.y=.375+.5*fract(uv.y*2.);
  if(tag>.5){
   float k=floor(uv.y);
   mask=step(0.,k)*(1.-step(tag,k));
   uv=vec2((mod(k,4.)+clamp(uv.x,.01,.99))*.25,clamp(1.-fract(uv.y),.01,.99));
  }
  vec4 texel=texture(originalArt,vec3(uv,round(gloss)-5.));
  base=mix(vec3(.095,.145,.265),texel.rgb,texel.a*mask);
  gloss=.45;
 }
 if(gloss>=2.9){
  frag=vec4(mix(base,vec3(1.),.14+.12*abs(n.y)),1.);
  return;
 }
 float metal=smoothstep(1.,1.95,gloss);
 float rim=pow(1.-abs(n.z),2.);
 float fill=dot(n,normalize(vec3(.48,-.75,.34)));
 float lum=.61+.52*max(0.,lambert)+.11*fill;
 vec3 reflected=reflect(vec3(0.,0.,-1.),n);
 float stripe=abs(reflected.y+.36*reflected.x+.1*sin(6.*local.x));
 float highlight=pow(max(0.,dot(n,normalize(l+vec3(0.,0.,1.)))),25.);
 float band=1.-smoothstep(.06,.18,stripe);
 float fleck=.5+.5*cos((local.x-local.y)*310.);
 float grain=1.-smoothstep(.002,.012,fwidth(local.x));
 vec3 enamel=base*lum*(1.-.24*shadow);
 enamel+=gloss*(.07*highlight+.028*band+.13*rim)*(1.-shadow*.6);
 enamel+=metal*(.18*band+.08*reflected.y-.08);
 enamel+=.045*vec3(.34,.55,1.)*(1.-lambert);
 enamel*=1.-grain*(.018+.016*metal)*fleck;
 if(finish>0.)enamel+=finish*(.105*band+.06*highlight)*gloss;
 frag=vec4(enamel*tint,1.);
}`
function program(fragment){
 const pipeline=gl.createProgram()
 for(const [kind,source] of [[gl.VERTEX_SHADER,vertexSource],[gl.FRAGMENT_SHADER,fragment]]){
  const shader=gl.createShader(kind)
  gl.shaderSource(shader,source);gl.compileShader(shader)
  if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader))
  gl.attachShader(pipeline,shader)
 }
 gl.linkProgram(pipeline)
 if(!gl.getProgramParameter(pipeline,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(pipeline))
 return pipeline
}
const colorProgram=program(fragmentSource),depthProgram=program('#version 300 es\nvoid main(){}')
const vertices=gl.createBuffer()
gl.bindBuffer(gl.ARRAY_BUFFER,vertices)
for(let i=0;i<2;i++){
 gl.enableVertexAttribArray(i)
 gl.vertexAttribPointer(i,i+3,gl.FLOAT,false,28,i*12)
}
gl.enable(gl.DEPTH_TEST)
const lightMap=gl.createTexture(),backing=gl.createFramebuffer()
gl.bindTexture(gl.TEXTURE_2D,lightMap)
gl.texStorage2D(gl.TEXTURE_2D,1,gl.DEPTH_COMPONENT24,768,768)
for(const [key,value] of [[gl.TEXTURE_COMPARE_MODE,gl.COMPARE_REF_TO_TEXTURE],[gl.TEXTURE_MIN_FILTER,gl.LINEAR],[gl.TEXTURE_MAG_FILTER,gl.LINEAR],[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE]])gl.texParameteri(gl.TEXTURE_2D,key,value)
gl.bindFramebuffer(gl.FRAMEBUFFER,backing)
gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.TEXTURE_2D,lightMap,0)
gl.drawBuffers([gl.NONE]);gl.readBuffer(gl.NONE)
gl.bindFramebuffer(gl.FRAMEBUFFER,null)
const loc=(program,key)=>gl.getUniformLocation(program,key)
// TablePresentation._configure_camera, Dramatic follow preset at 50 px/cell.
// Fit the complete floor and raised envelope at the actual viewport aspect.
function followDistance(aspect){
 const s=Math.sin(50*Math.PI/180),c=Math.cos(50*Math.PI/180),tan=Math.tan(26*Math.PI/180)*.94
 let d=100
 for(const y of [-143.75/1.3,143.75/1.3])for(const z of [-32,60])
  d=Math.max(d,z*s+y*c+Math.max(115.625/1.3/aspect,Math.abs(z*c-y*s))/tan)
 return d
}
function render(width,height,size,opt,solid,ballStart){
 const w=Math.round(width),h=Math.round(height),aspect=w/h
 if(stageCanvas.width!==w||stageCanvas.height!==h){stageCanvas.width=w;stageCanvas.height=h}
 const field=opt.field,loop=field&&opt.spec?.id==="sonic_loop",dist=field?Math.max(followDistance(aspect),loop?(1.58*72+14)/Math.tan(26*Math.PI/180):0):1e7
 const span=(field?2*dist*Math.tan(26*Math.PI/180):size*Math.max(1.34/aspect,1.35))/(opt.zoom||1)
 const tilt=field?(loop?-66:-40)*Math.PI/180:opt.tilt??-.56,yaw=field?0:opt.yaw??-.28
 const matrix=product(orientation(0,0,0,tilt,0,0),orientation(0,0,0,0,0,yaw))
 const floor=press.count/7,u=size*1.6

 press.face([-u,-u,-size*.027],[u,-u,-size*.027],[u,u,-size*.027],[0,0,0,-1],[-u,u,-size*.027])
 gl.bufferData(gl.ARRAY_BUFFER,press.buffer.subarray(0,press.count),gl.DYNAMIC_DRAW)
 gl.useProgram(depthProgram)
 gl.bindFramebuffer(gl.FRAMEBUFFER,backing)
 gl.viewport(0,0,768,768)
 gl.clear(gl.DEPTH_BUFFER_BIT)
 gl.uniform1i(loc(depthProgram,'shadow'),1)
 gl.uniform1f(loc(depthProgram,'width'),size)
 gl.drawArrays(gl.TRIANGLES,0,solid*3)
 gl.bindFramebuffer(gl.FRAMEBUFFER,null)
 gl.viewport(0,0,w,h)
 gl.useProgram(colorProgram)
 bindOriginalArt(gl,colorProgram)
 gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT)
 for(const [key,value] of Object.entries({width:size,span,aspect,distanceToEye:dist,focusHeight:field?(loop?79:0):opt.focus??size*.12,finish:opt.finish==='pearl'?.94:opt.finish==='circuit'?.5:0}))
  gl.uniform1f(loc(colorProgram,key),value)
 gl.uniform3fv(loc(colorProgram,'tint'),({sun:[1.08,1.01,.92],dusk:[.88,.83,1.06],snow:[.91,1,1.08]})[opt.light]||[1,1,1])
 gl.uniformMatrix3fv(loc(colorProgram,'camera'),false,[matrix[0],matrix[4],matrix[8],matrix[1],matrix[5],matrix[9],matrix[2],matrix[6],matrix[10]])
 gl.drawArrays(gl.TRIANGLES,0,ballStart*3)
 gl.depthMask(false)
 gl.drawArrays(gl.TRIANGLES,floor,6)
 gl.depthMask(true)
 if(floor>ballStart*3){
  // Readability pass keeps the reference Ball visible through the rolling gear.
  gl.clear(gl.DEPTH_BUFFER_BIT)
  gl.drawArrays(gl.TRIANGLES,ballStart*3,floor-ballStart*3)
 }
 return stageCanvas
}
