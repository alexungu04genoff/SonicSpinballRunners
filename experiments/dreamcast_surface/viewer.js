'use strict'
// A single context for all four linked views. Render the frozen vertex stream
// with texture sampling and a small moving specular band on the enamel only.
function makeViewer(){
 const surface=document.createElement('canvas')
 const gl=surface.getContext('webgl2',{alpha:false,antialias:true,preserveDrawingBuffer:true})
 if(!gl)return null
 const vs=`#version 300 es
 layout(location=0) in vec3 p;
 layout(location=1) in vec2 st;
 layout(location=2) in vec3 normal;
 layout(location=3) in float gloss;
 uniform vec2 angle;
 uniform vec3 target;
 uniform float span;
 uniform vec3 sun;
 uniform bool shadow;
 uniform float aspect;
 out vec2 uv;
 out vec3 n;
 out vec3 light;
 out float coat;
 vec3 spin(vec3 p){
  float a=angle.x,b=angle.y;
  vec3 r=vec3(cos(a)*p.x-sin(a)*p.y,sin(a)*p.x+cos(a)*p.y,p.z);
  return vec3(r.x,cos(b)*r.y+sin(b)*r.z,-sin(b)*r.y+cos(b)*r.z);
 }
 void main(){
  vec3 r=p;
  if(shadow) r=vec3(p.xy-p.z*sun.xy/sun.z,-.2);
  vec3 view=spin(r-target);
  gl_Position=vec4(2.*view.xy/span/vec2(aspect,1.),-view.z/102.,1.);
  uv=st;
  n=spin(normal);
  light=spin(sun);
  coat=gloss;
 }`
 const fs=`#version 300 es
 precision highp float;
 in vec2 uv;
 in vec3 n;
 in vec3 light;
 in float coat;
 uniform sampler2D skin;
 uniform bool shadow;
 uniform vec3 tint;
 out vec4 pixel;
 void main(){
  if(shadow){pixel=vec4(.037,.068,.142,1.);return;}
  vec3 nn=normalize(n);
  if(nn.z<0.)nn=-nn;
  vec3 l=normalize(light);
  vec3 color=texture(skin,uv).rgb;
  float shine=pow(max(0.,dot(nn,normalize(l+vec3(0.,0.,1.)))),31.);
  vec3 v=reflect(vec3(0.,0.,-1.),nn);
  float reflection=1.-smoothstep(.024,.17,abs(v.y+.31*v.x-.37));
  float rim=pow(1.-nn.z,3.);
  vec3 fill=vec3(.405,.42,.46);
  vec3 rgb=pow(color,vec3(2.2))*(fill+.74*max(0.,dot(l,nn))*tint);
  rgb+=coat*(rim*vec3(.046,.069,.096)+.038*reflection+.10*shine*tint);
  pixel=vec4(pow(rgb,vec3(1./2.2)),1.);
 }`
 const program=gl.createProgram()
 for(const [kind,text] of [[gl.VERTEX_SHADER,vs],[gl.FRAGMENT_SHADER,fs]]){
  const shader=gl.createShader(kind)
  gl.shaderSource(shader,text);gl.compileShader(shader)
  if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader))
  gl.attachShader(program,shader)
 }
 gl.linkProgram(program)
 if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program))
 gl.useProgram(program)
 const loc=k=>gl.getUniformLocation(program,k)
 const buffers=new Map(),finishes=new Map()
 function load(id){
  if(buffers.has(id))return buffers.get(id)
  const data=new Float32Array(Uint8Array.from(atob(geometry[id]),x=>x.charCodeAt(0)).buffer)
  const mesh=gl.createBuffer()
  gl.bindBuffer(gl.ARRAY_BUFFER,mesh)
  gl.bufferData(gl.ARRAY_BUFFER,data,gl.STATIC_DRAW)
  const model={mesh,count:data.length/9}
  buffers.set(id,model)
  return model
 }
 function texture(id,style){
  const key=id+style
  if(finishes.has(key))return finishes.get(key)
  const image=paintAtlas(id,style)
  const tex=gl.createTexture()
  gl.bindTexture(gl.TEXTURE_2D,tex)
  gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image)
  gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR)
  gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR)
  gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAX_LEVEL,2)
  gl.generateMipmap(gl.TEXTURE_2D)
  finishes.set(key,tex)
  return tex
 }
 function draw(canvas,id,style,cam){
  const {mesh,count}=load(id)
  const ratio=Math.min(2,window.devicePixelRatio*1.35)
  const w=Math.max(2,Math.round(canvas.clientWidth*ratio)),h=Math.max(2,Math.round(canvas.clientHeight*ratio))
  if(surface.width!==w||surface.height!==h){surface.width=w;surface.height=h}
  if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
  gl.viewport(0,0,w,h)
  gl.clearColor(.115,.167,.268,1)
  gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT)
  gl.bindBuffer(gl.ARRAY_BUFFER,mesh)
  gl.bindTexture(gl.TEXTURE_2D,texture(id,style))
  for(const [index,n,offset] of [[0,3,0],[1,2,12],[2,3,20],[3,1,32]]){
   gl.enableVertexAttribArray(index);gl.vertexAttribPointer(index,n,gl.FLOAT,false,36,offset)
  }
  const [x,y,z,span]=({sunburst:[0,0,9,47],jump:[0,0,14,48],relay:[-1,-7.7,3,43],ticker:[0,0,6,66]})[id]
  gl.uniform3f(loc('target'),x,y,z)
  gl.uniform2f(loc('angle'),cam.az*Math.PI/180,cam.pitch*Math.PI/180)
  gl.uniform1f(loc('aspect'),w/h)
  gl.uniform1f(loc('span'),span*Math.max(1,1.35*h/w)/cam.zoom)
  gl.uniform3fv(loc('sun'),{day:[-.503,.245,.829],ice:[.77,.16,.617],amber:[-.59,-.57,.58]}[cam.light])
  gl.uniform3fv(loc('tint'),{day:[.98,.936,.88],ice:[.67,.92,1.27],amber:[1.36,.86,.54]}[cam.light])
  gl.disable(gl.DEPTH_TEST)
  gl.uniform1i(loc('shadow'),1)
  gl.drawArrays(gl.TRIANGLES,0,count)
  gl.enable(gl.DEPTH_TEST)
  gl.uniform1i(loc('shadow'),0)
  gl.drawArrays(gl.TRIANGLES,0,count)
  canvas.getContext('2d').drawImage(surface,0,0)
 }
 return {draw,gl}
}
