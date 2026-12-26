'use strict'
const $=s=>document.querySelector(s)
const $$=s=>Array.from(document.querySelectorAll(s))
const ids=Object.keys(products),looks=Object.keys(styles)
const names=['Round bumper','Spring','Left flipper','Score Chute']
const counts=[520,536,508,1984]
const playBounds=['108 × 94','110 × 107','141 × 54','192 × 121']
const angles=[[-16,37],[-20,56],[-8,39],[-15,31]]
const notes=[
 ['Enamel cap and rubber tire','Cut-gold star over a wave dial','Red center and a tachometer ring','Jade star with an engraved dial'],
 ['Primary colors and plain wire','Chrome coil and red speed marks','Checkered band and signal orange','Brass helix and garnet enamel'],
 ['Ivory paddle with a raised bolt','Blue fairing and lacquered toe','Safety stripes and a lime gauge','Gold filigree and a ruby toe'],
 ['Three drums with colored collars','Ribbed rollers and steel bearings','Finish flags and rubber tread','Jewel hubs and emerald sleeves']
]
const info={
 studio:'Matched Godot renders. Zoom together or enlarge a finish.',
 play:'Green Hill at the Prototype camera distance. Click the zoom percentage to reset.',
 orbit:'Drag any model to turn all four. Scroll to zoom. Double-click to reset.',
 texture:'Each 256 × 256 sheet wraps the same mesh. Zoom to inspect the brushwork.'
}
const details={
 studio:['Studio proof','Godot 4.7.2 · Forward+ / Vulkan. One camera and light rig per assembly. The base colors use the same studio shader as the three repaints.'],
 play:['Play camera','Staged on the game’s Green Hill floor. A 50° camera and 52° vertical field of view reproduce the 1.3× follow framing.'],
 orbit:['Live model','WebGL 2 uses the same triangles and UVs. Moving highlights approximate the studio. The floor shadow is a projection.'],
 texture:['Paint separation','One sheet per finish. Reflections, seams and contact shading share the albedo. A vertex channel controls sheen.']
}
const key='spinball.surface.v1'
let picks={},localOK=true,id=ids[0],view='studio',zoom=1,pan=[0,0],drag=null,spin=false,modalStyle=null,timer
let viewer,cam={az:-16,pitch:37,light:'day',zoom:1}
function validate(obj){
 if(obj?.format!==key||!obj.picks||typeof obj.picks!=='object'||Array.isArray(obj.picks))throw Error()
 for(const [item,style] of Object.entries(obj.picks)){
  if(!ids.includes(item)||!looks.includes(style))throw Error()
 }
 return obj.picks
}
try{
 const text=localStorage.getItem(key)
 if(text)picks=validate(JSON.parse(text))
}catch{localOK=false}
function message(s){
 $('#message').textContent=s
 clearTimeout(timer);timer=setTimeout(()=>$('#message').textContent='',2500)
}
function payload(){
 return {format:key,picks,assets:Object.entries(picks).map(([item,style])=>({
  model:products[item],surface:styles[style],texture:'assets/'+item+'-'+style+'.png',mesh:'assets/'+item+'.bin'
 }))}
}
function save(){
 try{localStorage.setItem(key,JSON.stringify(payload()));localOK=true}catch{localOK=false}
 if(!localOK)message('Storage unavailable. Export JSON to save your choices.')
}
function path(item,st,mode){
 const stem=item+'-'+st
 return mode==='texture'?'assets/'+stem+'.png':'renders/'+stem+(mode==='play'?'-play':'')+'.webp'
}
function label(style){
 const active=picks[id]===style
 return '<button class="vote" data-vote="'+style+'" aria-pressed="'+active+'" aria-label="'+(active?'Remove ':'Choose ')+styles[style]+' favorite"><span>'+(active?'★':'☆')+'</span>'+(active?'Favorite':'Pick')+'</button>'
}
function nav(){
 $('#hardware').innerHTML=ids.map((item,k)=>'<button data-hardware="'+item+'" class="'+(id===item?'checked':'')+'" aria-pressed="'+(id===item)+'"><img alt="" src="'+path(item,picks[item]||'stock','studio')+'"><div><strong>'+products[item]+'</strong><small>'+names[k]+'</small></div><i>'+(picks[item]?'★':'')+'</i></button>').join('')
 $('#counter').textContent=Object.keys(picks).length+'/4'
 $('#saved').textContent=localOK?'Stored in this browser':'Export to keep choices'
}
function photo(style,large=false){
 const alt=products[id]+' / '+styles[style]
 return '<div class="photo '+view+'" data-surface="'+style+'">'+(view==='orbit'?'<canvas role="img" aria-label="'+alt+'"></canvas>':'<img alt="'+alt+'" draggable="false" src="'+path(id,style,view)+'">')+
  (large?'':'<span class="sample">'+['BASE','A','B','C'][looks.indexOf(style)]+'</span><button class="expand" data-expand="'+style+'" title="Inspect '+styles[style]+'" aria-label="Enlarge '+styles[style]+'">⤢</button>')+'</div>'
}
function swatches(style){
 return '<span class="swatches">'+[5,6,8,7].map(i=>'<i style="background:#'+pigments[style][i]+'"></i>').join('')+'</span>'
}
function display(){
 nav()
 const n=ids.indexOf(id)
 $('#title').textContent=products[id]
 $('#object').textContent='0'+(n+1)+'   /   '+names[n]
 $('#construction').innerHTML='<dl>'+[['Triangles',counts[n].toLocaleString('en-US')],['Paint map','256 × 256'],['Model surfaces','1'],view==='play'?['Size at 960 × 720',playBounds[n]+' px']:['Geometry','Unchanged']].map(([a,b])=>'<div><dt>'+a+'</dt><dd>'+b+'</dd></div>').join('')+'</dl>'
 $('#provenance').innerHTML='<h3>'+details[view][0]+'</h3><p>'+details[view][1]+'</p>'
 $('#views').innerHTML=Object.entries({studio:'Studio',play:'Play scale',orbit:'Orbit 3D',texture:'Textures'}).map(([k,v])=>'<button data-view="'+k+'" class="'+(view===k?'active':'')+'" aria-pressed="'+(view===k)+'">'+v+'</button>').join('')
 $('#explain').textContent=info[view]
 $('#credit').textContent=({studio:'Godot 4.7.2 · 960 × 720 · studio',play:'Godot · staged Green Hill · 1.3×',orbit:'Interactive · WebGL 2',texture:'Original UV sheets · 256 px'})[view]
 $('#rig').hidden=view!=='orbit'
 $('#panels').innerHTML=looks.map((style,i)=>'<article class="'+(picks[id]===style?'selected':'')+'">'+photo(style)+'<div class="caption"><div><h3>'+styles[style]+swatches(style)+'</h3><p>'+notes[n][i]+'</p></div>'+label(style)+'</div></article>').join('')
 redraw()
}
function reset(){
 zoom=1;pan=[0,0];[cam.az,cam.pitch]=angles[ids.indexOf(id)]
 setSpin(false)
}
let pending=false
function redraw(){
 if(pending)return
 pending=true
 requestAnimationFrame(()=>{
  pending=false
  $('#fit').textContent=Math.round(zoom*100)+'%'
  if($('#mag'))$('#mag').textContent=$('#fit').textContent
  if(view==='orbit'){
   $('#turn').value=cam.az;$('#tilt').value=cam.pitch;cam.zoom=zoom
   viewer??=makeViewer()
   if(!viewer){
    view='studio';display();message('Enable WebGL 2 for live rotation. Studio captures are available.');return
   }
   for(const c of $$('.photo canvas')){
    if(c.clientWidth)viewer.draw(c,id,c.parentNode.dataset.surface,cam)
   }
  }else for(const img of $$('.photo img')){
   img.style.transform='translate('+pan[0]*100+'%,'+pan[1]*100+'%) scale('+zoom+')'
  }
 })
}
function changeZoom(f){
 zoom=Math.max(view==='orbit'?.6:1,Math.min(view==='texture'?8:4,zoom*f))
 if(zoom<=1)pan=[0,0]
 redraw()
}
function showReview(){
 modalStyle=null
 $('#detail').innerHTML='<div class="dlghead"><h2>Favorite finishes</h2><button data-close>Close ×</button></div>'+
 ids.map((item,i)=>'<div class="choice"><img src="'+path(item,picks[item]||'stock','studio')+'" alt=""><h3>'+products[item]+'</h3><b>'+(styles[picks[item]]||'Undecided')+'</b><button data-hardware="'+item+'">View</button></div>').join('')+
 '<div class="dlgtools"><button data-import>Import JSON</button><button class="strong" data-download>Export JSON ↓</button></div>'
 $('#modal').showModal()
}
function enlarge(style){
 modalStyle=style
 $('#detail').innerHTML='<div class="dlghead"><h2>'+products[id]+' · '+styles[style]+'</h2><div class="zoom"><button data-minus>−</button><button id="mag" data-reset>Fit</button><button data-plus>+</button></div><button data-close>Close ×</button></div>'+
 photo(style,true)+'<div class="dlgtools"><button data-step="-1" aria-label="Previous finish">‹</button><p>'+notes[ids.indexOf(id)][looks.indexOf(style)]+'</p>'+label(style)+'<button data-step="1" aria-label="Next finish">›</button></div>'
 if(!$('#modal').open)$('#modal').showModal()
 redraw()
}
function step(n){
 if(!modalStyle)return
 enlarge(looks[(looks.indexOf(modalStyle)+n+looks.length)%looks.length])
}
function exportJSON(){
 const blob=new Blob([JSON.stringify(payload(),null,2)],{type:'application/json'})
 const a=document.createElement('a');a.href=URL.createObjectURL(blob);a.download='dreamcast-surface.json';a.click()
 setTimeout(()=>URL.revokeObjectURL(a.href),3000)
}
$('#upload').onchange=async e=>{
 const file=e.target.files[0];if(!file)return
 try{
  const fresh=validate(JSON.parse(await file.text()))
  if(Object.keys(picks).length&&!confirm('Replace the current favorites with these imported choices?'))return
  picks=fresh;save();display();message('Favorites restored.')
 }catch{message('Invalid Surface review. Your favorites are unchanged.')}
 finally{e.target.value=''}
}
document.onclick=e=>{
 const b=e.target.closest('button')
 if(!b)return
 const d=b.dataset
 if(d.view){view=d.view;reset();display()}
 if(d.hardware){$('#modal').close();id=d.hardware;reset();display()}
 if(d.vote){
  if(picks[id]===d.vote)delete picks[id];else picks[id]=d.vote
  save();display()
  if(modalStyle)enlarge(modalStyle)
 }
 if(d.expand)enlarge(d.expand)
 if(d.step)step(+d.step)
 if(d.close!==undefined)$('#modal').close()
 if(b.id==='review')showReview()
 if(b.id==='download'||d.download!==undefined)exportJSON()
 if(b.id==='import'||d.import!==undefined){$('#modal').close();$('#upload').click()}
 if(b.id==='fit'||d.reset!==undefined){reset();redraw()}
 if(b.id==='minus'||d.minus!==undefined)changeZoom(.8)
 if(b.id==='plus'||d.plus!==undefined)changeZoom(1.25)
 if(b.id==='spin')setSpin(!spin)
}
$('#modal').onclose=()=>{modalStyle=null;$('#detail').replaceChildren();redraw()}
document.onkeydown=e=>{
 if(e.target.matches('input,select'))return
 if(e.key==='ArrowRight')step(1)
 if(e.key==='ArrowLeft')step(-1)
}
$('#turn').oninput=e=>{cam.az=+e.target.value;redraw()}
$('#tilt').oninput=e=>{cam.pitch=+e.target.value;redraw()}
$('#light').onchange=e=>{cam.light=e.target.value;redraw()}
const wrap=a=>((a+540)%360+360)%360-180
let lastTime=0,rotationFrame=0
function setSpin(active){
 cancelAnimationFrame(rotationFrame)
 spin=active
 $('#spin').textContent=spin?'Pause':'Rotate'
 if(spin){
  lastTime=performance.now()
  rotationFrame=requestAnimationFrame(rotate)
 }
}
function rotate(t){
 if(!spin||view!=='orbit')return
 cam.az=wrap(cam.az+Math.min(50,t-lastTime)*.032);lastTime=t
 redraw();rotationFrame=requestAnimationFrame(rotate)
}
document.addEventListener('wheel',e=>{
 if(!e.target.closest('.photo')||e.ctrlKey)return
 e.preventDefault();changeZoom(Math.exp(-e.deltaY*.0011))
},{passive:false})
document.ondblclick=e=>{if(e.target.closest('.photo')&&!e.target.closest('button')){reset();redraw()}}
document.onpointerdown=e=>{
 const plate=e.target.closest('.photo')
 if(!plate||e.target.closest('button'))return
 if(spin)setSpin(false)
 plate.setPointerCapture(e.pointerId)
 plate.classList.add('drag')
 drag={x:e.clientX,y:e.clientY,a:cam.az,b:cam.pitch,pan,plate}
}
document.onpointermove=e=>{
 if(!drag)return
 const dx=e.clientX-drag.x,dy=e.clientY-drag.y
 if(view==='orbit'){
  cam.az=wrap(drag.a+.42*dx);cam.pitch=Math.max(-25,Math.min(86,drag.b+.34*dy))
 }else{
  const target=drag.plate.querySelector('img')
  const limit=(zoom-1)*.5
  const keep=x=>Math.max(-limit,Math.min(limit,x))
  pan=[keep(drag.pan[0]+dx/target.clientWidth),keep(drag.pan[1]+dy/target.clientHeight)]
 }
 redraw()
}
document.addEventListener('lostpointercapture',()=>{drag?.plate.classList.remove('drag');drag=null})
window.onresize=redraw
const [requested,tab]=location.hash.slice(1).split('/')
if(ids.includes(requested))id=requested
if(Object.hasOwn(info,tab))view=tab
reset();display()
