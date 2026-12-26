'use strict'
const $=s=>document.querySelector(s),$$=s=>Array.from(document.querySelectorAll(s))
const esc=s=>String(s??'').replace(/[<>"&']/g,c=>'&#'+c.charCodeAt(0)+';')
const list=Object.values(machines),categories=['Impact','Scoring','Travel','Objectives']
const media='../../docs/art-review-20261219/media/'
const states={undecided:'Undecided',approved:'Approved',revision:'Revision',rejected:'Rejected'}
const symbols={approved:'✓',revision:'↺',rejected:'×',undecided:'○'}
const materials={enamel:'Zone enamel',pearl:'Porcelain',circuit:'Prize cabinet',pit:'Pit crew'}
const orig=['current','Current','Extracted production meshes. Original paint and motion stay together. The workshop approximates lighting, texture and timing.']
const version='factory-1',storageKey='spinball-runners/'+version
const fresh=()=>({version,decisions:{}})
const variants=m=>[orig,...m.variants]
const candidate=(m,v)=>m.variants[v]||orig
const indexFor=(m,id)=>m.variants.findIndex(row=>row[0]===id)
const choice=(m,v)=>m.id+'/'+candidate(m,v)[0]
const rating=(m,v)=>book.decisions[m.id]?.candidates?.[candidate(m,v)[0]]||{status:'undecided',notes:''}
const favourite=m=>book.decisions[m.id]?.favorite
const preferred=m=>favourite(m)?indexFor(m,favourite(m).model):0
const done=m=>variants(m).every((_,j)=>rating(m,j-1).status!=='undecided')
const changed=m=>variants(m).some((_,j)=>rating(m,j-1).status!=='undecided')
const prefersQuiet=matchMedia('(prefers-reduced-motion: reduce)').matches
const defaults=(m,v)=>v<0?{model:'current',material:'current',animation:'current',effects:'current',intensity:'current'}:
 {model:candidate(m,v)[0],material:'enamel',animation:candidate(m,v)[0],effects:'burst',intensity:prefersQuiet?'Classic':'Arcade'}
let book=fresh(),msgTimer
function notify(text){
 $('#toast').textContent=text
 clearTimeout(msgTimer)
 msgTimer=setTimeout(()=>$('#toast').textContent='',3800)
}
function validate(obj){
 if(obj?.version!==version||!obj.decisions||Array.isArray(obj.decisions)||typeof obj.decisions!=='object')throw Error('Unknown review format')
 const clean=fresh()
 for(const [id,d] of Object.entries(obj.decisions)){
  const m=Object.hasOwn(machines,id)?machines[id]:null
  if(!m||typeof d?.candidates!=='object'||Array.isArray(d.candidates))throw Error('Unknown record for '+id)
  const target=clean.decisions[id]={candidates:{}}
  for(const [key,r] of Object.entries(d.candidates)){
   if(!variants(m).some(a=>a[0]===key)||!Object.hasOwn(states,r.status)||typeof r.notes!=='string')throw Error('Invalid candidate '+id+'/'+key)
   target.candidates[key]={status:r.status,notes:r.notes}
  }
  if(d.favorite){
   const f=d.favorite
   const valid=f.model==='current'?['material','animation','effects','intensity'].every(k=>f[k]==='current'):
    [f.model,f.animation].every(k=>indexFor(m,k)>=0)&&Object.hasOwn(materials,f.material)&&Object.hasOwn(fxNames,f.effects)&&intensities.includes(f.intensity)
   if(!valid)throw Error('Incompatible selection for '+id)
   target.favorite={model:f.model,material:f.material,animation:f.animation,effects:f.effects,intensity:f.intensity}
  }
 }
 return clean
}
let persistent=true
try{book=validate(JSON.parse(localStorage.getItem(storageKey)||'null')||fresh())}
catch(e){persistent=false;notify('Storage unavailable or unreadable. Export a JSON backup.')}
function persist(){
 try{
  if(persistent)localStorage.setItem(storageKey,JSON.stringify(book))
  else throw Error()
 }catch{persistent=false;notify('Session only. Use Export JSON to save decisions.')}
}
function record(m){return book.decisions[m.id]??={candidates:{}}}
function download(){
 const data={...book,inventory:list.map(m=>({mechanic:m.id,candidates:variants(m).map(v=>m.id+'/'+v[0])}))}
 const link=document.createElement('a')
 link.href=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}))
 link.download='gimmick-factory-review.json';link.click()
 setTimeout(()=>URL.revokeObjectURL(link.href),3000)
}
$('#save').onclick=download
$('#load').onclick=()=>$('#file').click()
$('#file').onchange=async e=>{
 const file=e.target.files[0]
 if(!file)return
 try{
  const next=validate(JSON.parse(await file.text()))
  if(Object.keys(book.decisions).length&&!confirm('Replace this browser’s decisions with '+Object.keys(next.decisions).length+' imported records?'))return
  book=next;persistent=true;persist()
  blind=false;openMachine(current.id,preferred(current));notify(persistent?'Review imported.':'Imported for this session. Export to save.')
 }catch(err){notify('Import stopped. '+err.message)}
 finally{e.target.value=''}
}
const select=(map,selected)=>Object.entries(map).map(([v,label])=>'<option value="'+esc(v)+'" '+(v===selected?'selected':'')+'>'+esc(label)+'</option>').join('')
const pick=(map,selected,action)=>Object.entries(map).map(([key,title])=>'<button class="'+(key===selected?'on ':'')+(action==='rate'?key:'')+'" data-'+action+'="'+esc(key)+'">'+esc(title)+'</button>').join('')
$('#group').innerHTML=select({'':'All types',...Object.fromEntries(categories.map(g=>[g,g]))},'')
$('#status').innerHTML=select({'':'All states',...states,favorite:'Favorites'},'')
let mode='inspect',current=machines.score_chute,v=preferred(current),recipe=favourite(current)||defaults(current,v)
let view='solo',zone='studio',light='neutral',appearance='default',angle='bench',zoom=1,tilt=-.58,yaw=-.29
let blind=false,order=[],time=0,playing=!prefersQuiet,speed=1,loop=true,rapid=false,ball=true,fx=true,power=1,entry=.38,repel=false,combo=1,wipe=50,dirty=true
let last=0,previousDraw=0,frames=0,stamp=0,stress=1
const desk=$('#desk')
function filter(m,k){
 const key=$('#status').value,q=$('#search').value.toLowerCase().trim()
 const v=k-1
 return (!$('#group').value||m.group===$('#group').value)&&(!key||(key==='favorite'?favourite(m)&&preferred(m)===v:rating(m,v).status===key))
 &&(!q||[m.name,m.id,m.group,...(blind?[]:candidate(m,v))].join(' ').toLowerCase().includes(q))
}
const visible=m=>variants(m).some((_,i)=>filter(m,i))
function sidebar(){
 const roster=$('#roster')
 const total=list.reduce((n,m)=>n+m.variants.length+1,0),rated=list.reduce((n,m)=>n+variants(m).filter((_,j)=>rating(m,j-1).status!=='undecided').length,0)
 $('.progress').innerHTML='<div><b>Review</b><span class="meter">'+rated+' / '+total+'</span></div><progress max="'+total+'" value="'+rated+'"></progress>'
 roster.innerHTML=categories.map(group=>{
  const rows=list.filter(m=>m.group===group&&visible(m))
  return rows.length?'<h3>'+group+' / '+rows.length+'</h3>'+rows.map(m=>'<button data-id="'+m.id+'" class="'+(m===current&&mode==='inspect'?'on':'')+'"><b>'+String(list.indexOf(m)+1).padStart(2,'0')+'</b>'+esc(m.name)+'<i>'+(blind?'':favourite(m)?'★':done(m)?'✓':changed(m)?'◐':'')+'</i></button>').join(''):''
 }).join('')||'<p class="quiet">No matches. Change a filter.</p>'
}
function next(){
 for(let offset=1;offset<=list.length;offset++){
  const m=list[(list.indexOf(current)+offset)%list.length]
  if(!visible(m)||done(m))continue
  const i=variants(m).findIndex((_,j)=>filter(m,j)&&rating(m,j-1).status==='undecided')
  if(i>=0){openMachine(m.id,i-1);return}
 }
 notify('All visible candidates reviewed.')
}
$('#next').onclick=next
$('#roster').onclick=e=>{
 const id=e.target.closest('button')?.dataset.id
 if(!id)return
 const m=machines[id]
 openMachine(id,filter(m,preferred(m)+1)?preferred(m):variants(m).findIndex((_,i)=>filter(m,i))-1)
}
for(const id of ['search','group','status'])$('#'+id).oninput=()=>{sidebar();if(mode!=='inspect')layout()}
function shuffle(m){
 const a=variants(m).map((_,j)=>j-1)
 for(let i=a.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[a[i],a[j]]=[a[j],a[i]]}
 return a
}
function openMachine(id,i){
 current=machines[id];time=0;mode='inspect';zoom=1
 order=shuffle(current)
 choose(blind?order[0]:i??preferred(current))
 $('#roster .on')?.scrollIntoView({block:'nearest',inline:'nearest'})
}
function choose(i){
 v=i
 recipe=!blind&&favourite(current)?.model===candidate(current,v)[0]?{...favourite(current)}:defaults(current,v)
 layout()
}
function heading(title,sub,extra=''){
 return '<div class="heading"><div><span class="kicker">'+esc(sub)+'</span><h1>'+esc(title)+'</h1></div><div class="tabs">'+extra+'</div></div>'
}
function zoneTools(){
 const zones={studio:'Neutral studio',...Object.fromEntries(D.ids.map(id=>[id,D.zones[id].name]))}
 const looks=D.zones[zone]?.variants
 return '<select aria-label="Zone" id="zone">'+select(zones,zone)+'</select>'+
  (looks?'<select id="look" aria-label="Captured atmosphere">'+select(Object.fromEntries(looks.map(q=>[q.id,q.name])),appearance)+'</select>':'')+
  '<select id="light" aria-label="Lighting">'+select({neutral:'Softbox',sun:'Warm key',dusk:'Night fill',snow:'Cold rim'},light)+'</select>'
}
const pathFor=()=>media+'zones/'+(zone==='studio'?'green_hill':zone)+'--'+appearance+'.webp'
const label=i=>blind?'Sample '+String.fromCharCode(65+order.indexOf(i)):candidate(current,i)[1]
const indices=()=>view==='solo'?[v]:[blind?order.find(i=>i!==v):v===-1?0:-1,v]
function backdrop(){
 const field=angle==='field'
 const idx=indices()
 return '<div id="stage" class="'+view+(field?' field':'')+'" style="--wipe:'+(view==='wipe'?wipe:50)+'%">'+
  (field?Array.from({length:view==='split'?2:1},(_,i)=>'<img alt="" class="back '+(i?'second':'')+'" src="'+pathFor()+'">').join(''):'')+
  idx.map(()=>'<canvas></canvas>').join('')+
  idx.map((i,n)=>'<div class="serial '+(n?'r':'')+'">'+esc(label(i))+'</div>').join('')+
  '<div class="fieldnote">'+(field?'Staged on Prototype frame · 1.3×':'Staged interaction · 3D')+'</div>'+
  '<div class="scale">'+(field?'<button id="plate">View capture</button>':'<button id="minus" aria-label="Zoom out">−</button><button id="fit">Fit</button><button id="plus" aria-label="Zoom in">+</button>')+'</div></div>'
}
function card(m,i,big=false){
 const r=rating(m,i),f=favourite(m)&&preferred(m)===i
 return '<button class="card '+(m===current&&i===v&&!big?'on':'')+'" data-model="'+i+'" data-item="'+m.id+'"><span class="art"><canvas></canvas></span><span class="label">'+
  (big?esc(m.name)+'<small>'+esc(candidate(m,i)[1])+' · '+states[r.status]+'</small>':esc(label(i)))+'</span>'+
  (!blind&&(f||r.status!=='undecided')?'<span class="badge">'+(f?'★ ':'')+symbols[r.status]+'</span>':'')+'</button>'
}
function director(){
 if(blind)return '<section class="review"><span class="kicker">Blind review</span><h2>'+label(v)+'</h2><p>Models are shuffled. Pick by silhouette and motion. The pick saves this sample as your favorite and reveals all names.</p><button id="blindPick">★ Pick &amp; reveal</button></section>'
 const m=current,k=candidate(m,v),r=rating(m,v),original=v===-1
 const favorite=favourite(m)?.model===k[0]
 return '<section class="review"><span class="kicker">'+esc(choice(m,v))+'</span><h2>'+esc(k[1])+'</h2><p>'+esc(k[2])+'</p>'+
  (original?'<p>Production components use their own rig and finish. Mix treatments on any redesign.</p>':
  '<label class="setting">Material<select id="material">'+select(materials,recipe.material)+'</select></label>'+
  '<label class="setting">Motion<select id="animation">'+select(Object.fromEntries(m.variants.map(a=>[a[0],a[1]])),recipe.animation)+'</select></label>'+
  '<label class="setting">VFX<select id="effects">'+select(fxNames,recipe.effects)+'</select></label>'+
  '<div class="line levels" style="margin-top:9px">'+pick(Object.fromEntries(intensities.map(x=>[x,x])),recipe.intensity,'level')+'</div>')+
  '<button id="favorite">'+(favorite?'★ Favorite · update mix':original?'★ Keep original':'☆ Save favorite mix')+'</button>'+
  '<div class="quiet" id="mix">'+(favourite(m)?'Saved · '+esc(label(preferred(m))):'No favorite saved yet.')+'</div>'+
  '<hr><div class="row"><span class="kicker">This candidate</span><button id="clear" title="Clear decision">Reset vote</button></div>'+
  '<div class="verdicts" style="margin-top:7px">'+pick({approved:'Approve',revision:'Revise',rejected:'Reject'},r.status,'rate')+'</div>'+
  '<textarea id="notes" rows="3" placeholder="Notes for the next art pass" aria-label="Candidate notes">'+esc(r.notes)+'</textarea>'+
  '<p class="quiet">'+(persistent?'Saved to this browser. Export to keep a copy.':'Session only. Export before closing.')+'</p></section>'
}
function tick(label,key,value){return '<label><input id="'+key+'" type="checkbox" '+(value?'checked':'')+'>'+label+'</label>'}
function inspect(){
 const m=current
 const extra=pick({solo:'Solo',split:'Side by side',wipe:'Wipe'},view,'view')+'<button id="blind" class="'+(blind?'on':'')+'">'+(blind?'Leave blind':'Blind test')+'</button>'
 const options=m.id==='score_chute'?'<label>Entry X<input id="entry" type="range" min="-1" max="1" step=".01" value="'+entry+'"></label>':
  m.id==='magnetic_field'?tick('Repel','repel',repel):m.group==='Impact'&&!['spawn','launch_tube'].includes(m.id)?'<label>Contact<input id="power" type="range" min=".05" max="1" step=".05" value="'+power+'"></label>':''
 return heading(m.name,m.group+'   /   '+m.variants.length+' designs + current',extra)+
 '<div class="inspect"><div class="inspector"><div class="bench"><div class="tools">'+zoneTools()+
 '<span class="grow"></span><select id="angle" aria-label="View">'+select({bench:'Three-quarter',plan:'Top view',low:'Low angle',reverse:'Reverse',field:'Play camera'},angle)+'</select>'+
 '<button id="archive">Evidence</button></div>'+backdrop()+
 (view==='wipe'?'<div class="line" style="padding:0 12px;color:white">Before<input id="wipe" style="flex:1" type="range" value="'+wipe+'" aria-label="Before and after">After</div>':'')+
 '<div class="player"><button id="play">'+(playing?'Ⅱ Pause':'▶ Play')+'</button><button id="replay">↻ Replay</button><input id="scrub" aria-label="Timeline" type="range" min="0" max="'+m.duration+'" step=".001" value="'+time+'"><output id="clock"></output><select id="speed" aria-label="Speed">'+select({'0.125':'⅛×','0.25':'¼×','0.5':'½×','1':'1×','2':'2×'},String(speed))+'</select></div>'+
 '<div class="marks">'+Object.entries(m.stages).map(([key,t])=>'<button data-mark="'+t+'">'+esc(key)+'</button>').join('')+'</div>'+
 '<div class="hardware">'+tick('Ball','ball',ball)+tick('VFX','fx',fx)+tick('Loop','loop',loop)+tick('Rapid','rapid',rapid)+options+
 '<select id="combo" aria-label="Staged combo tier">'+select({'1':'×1 combo','2':'×2 combo','3':'×3 combo','4':'×4 combo'},String(combo))+'</select></div><div class="readout" id="stats"></div></div>'+
 '<div class="strip" style="--n:'+variants(m).length+'">'+(blind?order:variants(m).map((_,j)=>j-1)).map(i=>card(m,i)).join('')+'</div>'+
 (blind?'':'<details class="box" open><summary>Playfield notes</summary><p>'+esc(m.audit)+'</p><p>Drag to orbit. Scroll to zoom. Space toggles playback. The arrow keys step at 60 fps.</p></details>')+
 '</div>'+director()+'</div>'
}

function collection(){
 return heading('Mechanics gallery',list.length+' mechanisms · '+list.reduce((sum,m)=>sum+m.variants.length,0)+' redesigns',zoneTools())+
 categories.map(group=>{
  const cards=list.filter(m=>m.group===group).flatMap(m=>variants(m).map((_,i)=>filter(m,i)?card(m,i-1,true):'')).join('')
  return cards?'<h2>'+group+'</h2><div class="gallery">'+cards+'</div>':''
 }).join('')
}
function summary(){
 const counts=Object.fromEntries(Object.keys(states).map(key=>[key,0]))
 const rows=list.map(m=>{
  const items=variants(m).map(([id,name],i)=>{
   const r=rating(m,i-1)
   counts[r.status]++
   if(!filter(m,i))return ''
   const f=favourite(m)?.model===id?favourite(m):null
   return '<tr><td>'+esc(m.name)+'</td><td><button data-item="'+m.id+'" data-model="'+(i-1)+'">'+esc(name)+'</button></td><td class="'+r.status+'">'+states[r.status]+'</td><td>'+
    (f?'★ '+esc([f.material,f.animation,f.effects,f.intensity].join(' / ')):'')+'</td><td>'+esc(r.notes)+'</td></tr>'
  })
  return items.join('')
 }).join('')
 return heading('Decision sheet',list.filter(m=>!favourite(m)).length+' mechanics without a favorite','<button id="backup">Export JSON ↓</button>')+
 '<div class="line">'+Object.entries(counts).map(([k,n])=>'<button data-status="'+k+'">'+states[k]+' · '+n+'</button>').join('')+'<button data-status="">All</button></div>'+
 '<div class="box summary"><table><thead><tr><th>Mechanic</th><th>Candidate</th><th>Decision</th><th>Favorite mix</th><th>Notes</th></tr></thead><tbody>'+rows+'</tbody></table></div>'
}
function exhibition(){
 const rows=list.filter(visible)
 return heading('Showroom','Selected hardware · staged interaction',zoneTools())+
 '<div class="line"><button id="play">'+(playing?'Ⅱ Pause':'▶ Play')+'</button><button id="replay">Together</button><button id="stress">'+(stress===1?'Stress ×12':'Whole collection')+'</button>'+tick('VFX','fx',fx)+tick('Ball','ball',ball)+'<span id="perf" class="keys"></span></div>'+
 '<p class="quiet">★ marks saved choices. Other stations use the first design. Click a station to inspect it. Stress repeats the current selection on twelve benches.</p>'+
 '<div class="showgrid">'+(stress===1?rows:Array(12).fill(current)).map(m=>'<button data-item="'+m.id+'" data-model="'+preferred(m)+'" class="mini"><canvas></canvas><figcaption>'+(favourite(m)?'★ ':'')+esc(m.name)+'</figcaption></button>').join('')+'</div>'
}
function contactPose(m){return ({enemy_hit:.51,spawn:.1,spinner:0,launch_tube:.94,sonic_loop:.54})[m.id]||0}
function paintModel(canvas,m,i,t,opt){
 const stats=compose(m,i,t,opt)
 opt.focus=({ring:6,sonic_loop:68,spinner:11,spring:13})[m.id]
 let rect=canvas.getBoundingClientRect()
 const factor=Math.min(devicePixelRatio*1.25,2)
 let w=Math.max(2,Math.round(rect.width*factor)),h=Math.max(2,Math.round(rect.height*factor))
 if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
 const ctx=canvas.getContext('2d')
 ctx.clearRect(0,0,w,h)
 if(opt.field){
  const img=$('.back'),aspect=img?.naturalWidth/img?.naturalHeight||1.44
  const fw=Math.min(w,Math.round(h*aspect)),fh=Math.round(fw/aspect)
  // Fit the unmodified frame and the perspective overlay to exactly the same rectangle.
  ctx.drawImage(render(fw,fh,m.size,opt,stats.solid,stats.ballStart),(w-fw)/2,(h-fh)/2)
 }else ctx.drawImage(render(w,h,m.size,opt,stats.solid,stats.ballStart),0,0)
 return stats
}
const baseOptions={zone:'studio',finish:'enamel',power:1,combo:1,entry:.38,tilt:-.58,yaw:-.29,zoom:1,ball:false,fx:'off',intensity:'Arcade'}
function options(m,i,sel,tile=false){
 return {...baseOptions,spec:m,zone,light,tilt:tile?-.58:tilt,yaw:tile?-.29:yaw,zoom:tile?1:zoom,field:!tile&&angle==='field',
  power,entry,repel,combo,ball,fx:fx?sel.effects:'off',intensity:sel.intensity,
  finish:i<0?'enamel':sel.material,motion:i<0?Math.max(v,0):indexFor(m,sel.animation)}
}
let observer
function thumbnails(){
 observer?.disconnect()
 observer=new IntersectionObserver(entries=>{
  for(const entry of entries){
   if(!entry.isIntersecting)continue
   const ele=entry.target,m=machines[ele.dataset.item],i=Number(ele.dataset.model)
   const canvas=ele.querySelector('canvas')
   paintModel(canvas,m,i,contactPose(m),{...baseOptions,zone,light,motion:Math.max(i,0),zoom:1.04})
   observer.unobserve(ele)
  }
 },{rootMargin:'140px'})
 $$('.card').forEach(el=>observer.observe(el))
}
function frame(){
 if(mode==='show'){
  let solids=0,calls=0,tris=0
  $$('.mini').forEach((el,j)=>{
   const m=machines[el.dataset.item],i=Number(el.dataset.model),sel=favourite(m)||defaults(m,i)
   let t=(time+(stress===1?j*.11:0))%m.duration
   if(stress>1)t=(time%(m.duration*.68))
   const stats=paintModel(el.querySelector('canvas'),m,i,t,options(m,i,sel,true))
   solids+=stats.solid;calls+=stats.calls;tris+=stats.total
  })
  $('#perf').textContent=solids.toLocaleString()+' model △ / '+tris.toLocaleString()+' incl. effects & Balls / '+calls+' WebGL calls'
  return
 }
 if(mode!=='inspect')return
 const panes=$$('#stage canvas')
 const details=indices().map((i,n)=>{
  const sel=i===v?recipe:defaults(current,i)
  const opt=options(current,i,sel)
  if(i<0)opt.motion=Math.max(0,indexFor(current,recipe.animation))
  const stats=paintModel(panes[n],current,i,time,opt)
  return stats.solid+' △  +'+(stats.ballStart-stats.solid)+' FX · '+stats.calls+' calls'
 })
 $('#stats').textContent=blind?'Identity & measurements hidden':details.join('     /     ')+'    ·    WebGL'
 $('#scrub').value=time
 $('#clock').value=time.toFixed(2)+' / '+current.duration.toFixed(2)+' s'
 const mark=Object.values(current.stages).filter(t=>t<=time).pop()
 $$('[data-mark]').forEach(el=>el.classList.toggle('on',+el.dataset.mark===mark))
}
function animate(now){
 const dt=last?Math.min(.1,(now-last)/1000):0
 last=now
 if(playing&&(mode==='inspect'||mode==='show')){
  time+=dt*speed
  if(mode==='inspect'){
   const cycle=current.duration
   const start=rapid?Math.max(0,(Object.values(current.stages)[2]??.36)-.15):0
   let end=rapid?Math.min(cycle,Math.max(start+.42,cycle*.72)):cycle
   if(time>=end){
    if(loop||rapid)time=start+(time-end)%(end-start)
    else{time=end;play(false)}
   }
  }
  dirty=true
 }
 if(dirty&&now-previousDraw>=(mode==='show'?60:14)){
  dirty=false;previousDraw=now;frame()
 }
 requestAnimationFrame(animate)
}
function play(value){
 playing=value
 if(playing&&mode==='inspect'&&time>=current.duration)time=0
 if($('#play'))$('#play').textContent=playing?'Ⅱ Pause':'▶ Play'
 dirty=true
}
function layout(){
 $('#nav').innerHTML=pick({inspect:'Workbench',gallery:'Gallery',show:'Showroom',summary:'Decisions'},mode,'mode')
 sidebar()
 desk.innerHTML=({inspect,gallery:collection,summary,show:exhibition})[mode]()
 thumbnails()
 dirty=true
 if(mode==='inspect')bindStage()
}
function vote(status){
 record(current).candidates[candidate(current,v)[0]]={status,notes:$('#notes').value}
 persist();layout()
}
function saveMix(){
 const d=record(current)
 d.favorite={...recipe}
 blind=false;persist();layout()
 notify('Favorite saved · '+candidate(current,v)[1])
}
function evidence(full){
 const dlg=$('#dialog')
 const archiveZone=['elevated_rail','terrain_ramp','one_way_gate','sonic_loop','launch_tube'].includes(current.id)&&zone!=='studio'?zone:'green_hill'
 const key=({aux_flipper:'left_flipper',bonus_rack:'ring',ring_link:'ring',lane_indicator:'lane_barrier'})[current.id]||current.id
 const url=media+'mechanics/kit--'+archiveZone+'--'+key+'.webp'
 dlg.innerHTML='<button id="close">Close ×</button><span class="kicker">19 DEC 2026 · ARCHIVE</span><h2>'+ (full?'Prototype gameplay capture':'Engine reference')+'</h2>'+
 (full?'':'<p class="quiet">The archive predates several details in the current meshes. Linked features share a hardware reference.</p>'+
  (['spawn','enemy_hit'].includes(key)?'':'<img style="max-height:28vh;background:#203253" alt="Archived model" src="'+url+'">'))+
 '<p class="quiet">First Try Smooth Decor · '+esc(D.zones[zone==='studio'?'green_hill':zone].name)+' · original frame without overlay</p><img src="'+pathFor()+'" alt="Prototype gameplay archive">'+
 '<p><a target="_blank" href="../../docs/art-review-20261219/index.html">Open complete December review</a></p>'
 dlg.querySelector('button').onclick=()=>dlg.close()
 play(false);dlg.showModal()
}
function camera(name){
 angle=name
 if(name==='field'&&zone==='studio')zone='green_hill'
 ;[tilt,yaw]=({bench:[-.58,-.29],plan:[0,0],low:[-1.11,-.36],reverse:[-.69,2.77],field:[-40*Math.PI/180,0]})[angle]
 zoom=1
 layout()
}
function bindStage(){
 let drag=null
 const stage=$('#stage')
 stage.onpointerdown=e=>{
  if(e.target.closest('button')||angle==='field')return
  stage.setPointerCapture(e.pointerId)
  drag=[e.clientX,e.clientY,yaw,tilt]
 }
 stage.onpointermove=e=>{
  if(!drag)return
  yaw=drag[2]+(e.clientX-drag[0])*.009;tilt=clamp(drag[3]-(e.clientY-drag[1])*.009,-1.55,1.3);dirty=true
 }
 stage.onlostpointercapture=()=>drag=null
 stage.onwheel=e=>{
  if(angle==='field')return
  e.preventDefault();zoom=clamp(zoom*Math.exp(-e.deltaY*.001),.34,4.6);dirty=true
 }
}
document.onclick=e=>{
 const b=e.target.closest('button')
 if(!b)return
 const d=b.dataset
 if(d.mode){mode=d.mode;blind=false;layout();return}
 if(d.item){
  if(mode==='inspect')choose(+d.model)
  else openMachine(d.item,+d.model)
  return
 }
 if(d.rate)vote(d.rate)
 if(d.view){view=d.view;layout()}
 if(d.status!==undefined){$('#status').value=d.status;layout()}
 if(d.level){recipe.intensity=d.level;layout()}
 if(d.mark){time=+d.mark;play(false)}
 switch(b.id){
  case 'clear':vote('undecided');break
  case 'blind':blind=!blind;order=shuffle(current);choose(blind?order[0]:preferred(current));break
  case 'blindPick':case 'favorite':saveMix();break
  case 'archive':evidence(false);break
  case 'plate':evidence(true);break
  case 'play':play(!playing);break
  case 'replay':time=0;play(true);break
  case 'plus':zoom=Math.min(4.6,zoom*1.2);break
  case 'minus':zoom=Math.max(.34,zoom/1.2);break
  case 'fit':camera('bench');break
  case 'stress':stress=stress===1?12:1;time=0;layout();break
  case 'backup':download();break
 }
 dirty=true
}
desk.oninput=e=>{
 const id=e.target.id,x=e.target.value,on=e.target.checked
 switch(id){
  case 'material':case 'animation':case 'effects':recipe[id]=x;$('#mix').textContent='Preview changed. Save to update favorite.';break
  case 'notes':record(current).candidates[candidate(current,v)[0]]={status:rating(current,v).status,notes:x};persist();return
  case 'angle':camera(x);break
  case 'zone':zone=x;appearance='default';if(zone==='studio'&&angle==='field')camera('bench');else layout();break
  case 'look':appearance=x;if(mode==='inspect')camera('field');break
  case 'light':light=x;layout();break
  case 'scrub':time=+x;play(false);break
  case 'speed':speed=+x;break
  case 'wipe':wipe=+x;$('#stage').style.setProperty('--wipe',wipe+'%');break
  case 'combo':combo=+x;break
  case 'fx':fx=on;break
  case 'ball':ball=on;break
  case 'loop':loop=on;break
  case 'rapid':rapid=on;break
  case 'power':power=+x;break
  case 'entry':entry=+x;break
  case 'repel':repel=on;break
 }
 dirty=true
}
window.onresize=()=>{dirty=true;thumbnails()}
window.onkeydown=e=>{
 if(e.target.matches('button,textarea,select,input')||$('#dialog').open||mode!=='inspect')return
 if(e.code==='Space'){e.preventDefault();play(!playing)}
 if(['ArrowLeft','ArrowRight'].includes(e.code)){
  e.preventDefault();play(false);time=clamp(time+(e.code==='ArrowLeft'?-1:1)/60,0,current.duration)
 }
}
layout()
requestAnimationFrame(animate)
