'use strict';
const $=s=>document.querySelector(s), $$=s=>Array.from(document.querySelectorAll(s)), el=id=>document.getElementById(id);
const esc=x=>String(x??'').replace(/[&<>"']/g,v=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[v]));
const n=x=>Number(x).toLocaleString('en-US'),pct=(i,d)=>(100*i/d).toFixed(0)+'%',nice=s=>shortNames[s]||s.replaceAll('_',' ').replace(/\b\w/g,c=>c.toUpperCase()), vals=Object.values, pairs=Object.entries;
const z=D.zones, ids=D.ids,ref=D.ref, actNames=Object.keys(D.acts),rotation=D.rotation;
const nav={zones:'Zones',acts:'Acts',props:'Décor',kit:'Mechanics',people:'Cast',tex:'Textures',trials:'Trials',review:'Proposals',evidence:'Evidence'};
const media=k=>reviewMedia[k]||'',pic=(k,title,cls='pic',label='')=>media(k)?`<button class="${cls}" data-img="${esc(k)}" data-label="${esc(title)}" aria-label="Enlarge ${esc(title)}"><img loading="lazy" decoding="async" alt="${esc(title)}" src="${media(k)}">${label?'<span>'+esc(label)+'</span>':''}</button>`:'';
let storeKey='spinball-review-20261219', decisions={},gallery=[],current=0,focusBack,openPage,locale=true;
try{decisions=JSON.parse(localStorage.getItem(storeKey)||'{}')}catch(e){locale=false}
const statuses=['Open','Accept','Revise','Keep as is','Later'], priorities=['First','Tune','Keep','Archive'];
function save(){try{localStorage.setItem(storeKey,JSON.stringify(decisions))}catch(e){locale=false}counter()}
function counter(){el('counter').textContent=ids.filter(k=>decisions[k]?.choice&&decisions[k].choice!=='Open').length+' / '+ids.length+' reviewed'}
function download(name,data,type='application/json'){let a=document.createElement('a');a.href=URL.createObjectURL(new Blob([data],{type}));a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),2000)}
function csv(name,rows){download(name+'.csv','\ufeff'+rows.map(row=>row.map(y=>'"'+String(y??'').replace(/^(?=[=+@\-\t\r])/,"'").replaceAll('"','""')+'"').join(',')).join('\r\n'),'text/csv;charset=utf-8')}
function exportData(k){
 if(k=='notes')return download('Spinball-decisions.json',JSON.stringify({edition:1,decisions},null,2));
 if(k=='proposal')return csv('Spinball-proposals',[['Zone','Priority','Finding','Evidence','Proposal','Acceptance check','Status','Comment','Reference'],...ids.map(t=>[z[t].name,...notes[t].slice(0,5),decisions[t]?.choice||'Open',decisions[t]?.text||'',notes[t][7]])]);
 if(k=='raw')return download('Spinball-audit.json',JSON.stringify({measurements:D,proposals:notes,kitNotes,peopleNotes,references},null,2));
 if(k=='matrix')return csv('Spinball-geometry',[['Theme','Act','Pool','Table tri','Local tri','Far tri','Combined tri','Combined vertices','Shadow only tri','Instanced tri','Hidden flags tri','Rings','Decor','Batches'],...ids.flatMap(t=>pairs(z[t].matrix).map(([a,m])=>[t,a,pool(a),m.fg.tri,m.near.tri,z[t].bg.fg.tri,m.total,...['v','shadow','mm','hidden'].map(i=>sum(t,m,i)),m.ring,vals(m.decor).reduce((a,b)=>a+b,0),m.batches+z[t].bg.batches]))]);
 if(k=='props')return csv('Spinball-props',[['Theme','Model','Slot','Source tri','Capped tri','Capped vertices','Shadow only','Number of placements','Reference placements'],...props.map(x=>[x.t,x.id,x.roles.join(' / '),x.raw.tri,x.cap.tri,x.cap.v,x.cap.shadow,x.count,x.sample])]);
 if(k=='tex')return csv('Spinball-textures',[['File','Scope','Width','Height','Bytes','Matches','Key'],...D.tex.map(v=>[v.path,v.scope,v.w,v.h,v.bytes,Object.keys(v.refs).join(', '),v.key])])
}
const button=(txt,attr,cls='')=>`<button class="${cls}" ${attr}>${txt}</button>`,exportBtn=(key,txt)=>button(txt,'data-export="'+key+'"'),link=(dest,title,cls='btn')=>`<a class="${cls}" href="#${dest}">${esc(title)}</a>`,ext=(url,title)=>`<a target="_blank" rel="noopener noreferrer" href="${esc(url)}">${esc(title)} ↗</a>`;
function select(id,options,current,label){return `<select id="${id}" aria-label="${esc(label||id)}">${options.map(x=>{let [k,v]=Array.isArray(x)?x:[x,x];return '<option value="'+esc(k)+'" '+(k==current?'selected':'')+'>'+esc(v)+'</option>'}).join('')}</select>`}
const zoneOptions=ids.map(t=>[t,z[t].name]), allZones=[['','All zones'],...zoneOptions],tag=(key,title=key)=>`<span class="tag ${key}">${esc(title)}</span>`,table=(cols,rows)=>`<div class="tablewrap"><table><thead><tr>${cols.map(x=>'<th>'+x+'</th>').join('')}</tr></thead><tbody>${rows.map(r=>'<tr>'+r.map(c=>'<td>'+c+'</td>').join('')+'</tr>').join('')}</tbody></table></div>`;
const stats=arr=>`<div class="stats">${arr.map(([k,v])=>'<div><strong>'+v+'</strong><span>'+k+'</span></div>').join('')}</div>`, heading=(title,desc,eyebrow='')=>`<div class="eyebrow">${eyebrow}</div><h1>${title}</h1><p class="lede">${desc}</p>`,subhead=(title,desc='',right='')=>`<div class="heading"><div><h2>${title}</h2>${desc?'<p class="sub">'+desc+'</p>':''}</div>${right}</div>`;
const details=(label,content,opened=false)=>`<details ${opened?'open':''}><summary>${label}</summary>${content}</details>`,empty='<div class="empty">No results. Try a different filter.</div>',search=(placeholder='Search')=>`<input type="search" aria-label="${placeholder}" placeholder="${placeholder}" id="query">`;
const legend='<div class="legend"><span><i class="sw a"></i>Board</span><span><i class="sw b"></i>Near scenery</span><span><i class="sw c"></i>Far scenery</span></div>';
const sum=(t,m,k)=>m.fg[k]+m.near[k]+z[t].bg.fg[k], rowFor=(t,act=ref)=>z[t].matrix[act],total=(t,a=ref)=>rowFor(t,a).total,maxRef=Math.max(...ids.map(t=>total(t)));
function bar(t,a=ref,max=0){let m=rowFor(t,a);return `<div class="scale" title="${n(m.fg.tri)} board · ${n(m.near.tri)} near · ${n(z[t].bg.fg.tri)} far">${[m.fg.tri,m.near.tri,z[t].bg.fg.tri].map((x,i)=>'<i class="'+['a','b','c'][i]+'" style="width:'+100*x/(max||m.total)+'%"></i>').join('')}</div>`}
const content=html=>{el('main').innerHTML=html+'<footer class="between"><span>Spinball Runners &nbsp; / &nbsp; Local art review &nbsp; · &nbsp; 19 Dec 2026 &nbsp; · &nbsp; Godot 4.7.2</span>'+link('evidence','Measurements and sources ↗','')+'</footer>'};
function listen(names,fn){for(const id of names.split(' '))el(id).addEventListener(el(id).type==='search'?'input':'change',fn);fn()}
const opts=(k,a,l)=>`<div class="controls">${a.map(([v,title])=>button(title,'data-'+k+'="'+v+'" aria-pressed="'+(l===v)+'"',l==v?'active':'')).join('')}</div>`;
function compare(a,b,x,y){return `<div class="compare"><img src="${media(b)}" alt="${esc(y)}"><img class="upper" src="${media(a)}" alt="${esc(x)}"><span class="divider"></span><span class="float l">${esc(x)}</span><span class="float">${esc(y)}</span><input type="range" min="0" max="100" value="50" aria-label="Slide to compare ${esc(x)} and ${esc(y)}" oninput="this.parentNode.style.setProperty('--cut',this.value+'%')"></div>`}
function zones(){
 content(`<div class="hero"><div class="copy"><div class="eyebrow">01 &nbsp; / &nbsp; Visual direction &nbsp; · &nbsp; December 2026</div><h1>One game, 17 zones</h1><p>Keep the bold shapes and modern lighting. Three grass layers saved 16,688 triangles on Rooftop Run’s test board. Next, simplify the distant ships and pavilions that compete with play.</p><div class="row">${link('trials/three','Compare the grass trial ›')} ${link('review','All proposals','mutedlink')}</div></div>${compare('green_hill--default--edge','rooftop_run--default--edge','Green Hill','Rooftop Run')}</div>
 <section>${subhead('Zone contact sheet','Same Act, camera and served Ball. Open a zone for its variants, model counts and proposed edits.',link('compare','Compare any two views ⇄'))}
 <div class="between"><div class="row">${select('position',[['','Serve view'],['--edge','Edge view'],['table','Terrain only'],['near','Near scenery only'],['far','Far scenery only']],'','View')}${select('sort',['Game order','Most triangles','Fewest triangles','Review first'])}${select('status',[['','All priorities'],...priorities])}${select('scope',['All 17','Player rotation','Originals','Base five'])}</div>${legend}</div>
 <div class="meta utils" id="cameraNote"></div><div class="grid" style="margin-top:16px" id="results"></div></section>`)
 listen('position sort status scope',()=>{
  let filters=ids.filter(t=>(!el('status').value||el('status').value==notes[t][0])&&[true,t!='space_colony_ark',z[t].game=='Original Zone',ids.indexOf(t)<5][el('scope').selectedIndex]);
  let sort=el('sort').selectedIndex;
  if(sort)filters.sort((a,b)=>sort==3?priorities.indexOf(notes[a][0])-priorities.indexOf(notes[b][0]):(total(b)-total(a))*(sort==1?1:-1))
  let view=el('position').value,studio=['table','near','far'].includes(view);
  el('cameraNote').hidden=!studio;
  el('cameraNote').textContent=studio?'Isolated source geometry under studio lighting. Each view is framed separately. Bars and triangle totals still describe the complete reference board.':'';
  const thumbnail=t=>studio?z[t].layers[view]:t+'--default'+view;
  el('results').innerHTML=filters.map(t=>`<a class="card link" href="#zone/${t}/default/${studio?'layers':view?'edge':'serve'}"><div class="photo">${thumbnail(t)?'<img alt="'+z[t].name+' · '+esc(el('position').selectedOptions[0].textContent)+'" loading="lazy" src="'+media(thumbnail(t))+'">':'<div class="absent">No geometry in this layer</div>'}<span>${z[t].variants.length} looks</span></div><div class="body"><div class="between"><h3>${z[t].name}</h3>${tag(notes[t][0])}</div><p class="smalltext">${notes[t][1]}</p><div class="metric">${bar(t,ref,maxRef)}<span class="fig">${n(total(t))} tri</span></div></div></a>`).join('')||empty
 })
}
const props=ids.flatMap(t=>pairs(z[t].props).map(([id,e])=>({t,id,...e})));
const eyeName=(t,v)=>z[t].name+' · '+v.name;
const viewKey=(t,v,pos)=>t+'--'+v+(pos=='edge'?'--edge':'');
function resultCard(t){const [p,title,issue,plan,check,context,label,url]=notes[t];return `<div class="panel side"><div class="between">${tag(p,p=='First'?'Review first':p)}<span class="micro">${z[t].game=='Original Zone'?'Original design':'Art direction'}</span></div><h2>${title}</h2><p>${issue}</p><div class="proposal"><h4>Proposed change</h4><p class="smalltext">${plan}</p></div><div><h4>How to judge it</h4><p class="smalltext">${check}</p></div><div class="smalltext"><h4>${z[t].game=='Original Zone'?'Reference stage':'Source stage'}</h4><p>${context} ${ext(url,label)}</p></div>${modelSources(t)}<div class="row">${['rooftop_run','emerald_coast'].includes(t)?link('trials/'+(t=='rooftop_run'?'three':'wave'),'Before and after','btn blue'):''}${link('review/'+t,'Record a decision ›')}</div></div>`}
function zone(t,v='default',pos='serve'){
 const d=z[t],m=rowFor(t),look=d.variants.find(x=>x.id===v)||d.variants[0],grid=props.filter(x=>x.t==t),actTotals=vals(d.matrix).map(x=>x.total),base=d.variants[0],auth=d.variants.filter(x=>x.auth).length;
 if(v!='default')pos='serve';
 const cover=viewKey(t,look.id,pos),name=eyeName(t,look),tri=m.total;
 const sub=d.sub, parts=Object.keys(sub.parts).flatMap(k=>pairs(sub.parts[k]).map(([a,b])=>[k,a,b])).sort((a,b)=>b[2].tri-a[2].tri);
 const valsBy=key=>[`<b>${key}</b>`,...[m.fg,m.near,d.bg.fg].map(a=>n(a[{'Triangles':'tri','Vertex entries':'v','Mesh nodes':'nodes','Mesh copies':'inst','Shadow only':'shadow','Hidden at save':'hidden','In MultiMeshes':'mm'}[key]]))];
 content(`${link('zones','‹ All zones','breadcrumb')}<div class="heading"><div><div class="eyebrow">Zone ${String(ids.indexOf(t)+1).padStart(2,'0')} &nbsp; / &nbsp; ${d.game} ${t=='space_colony_ark'?' · Tools only':''}</div><h1>${d.name}</h1></div><div class="row">${select('zonepick',zoneOptions,t,'Switch zone')}${link('compare/'+t+'/'+look.id+'/'+(t=='green_hill'?'ice_cap':'green_hill')+'/default/'+pos,'Compare ⇄')}</div></div>
 <div class="study"><div><div class="card">${pic(cover,name+' · '+pos,'frame','Expand ↗')}<div class="caption between">${select('variant',d.variants.map(x=>[x.id,x.name+(!x.auth?' · Other':'')+(!x.enabled?' · Disabled':'')]),v,'Atmosphere')}<div class="controls">${link('zone/'+t+'/'+v+'/serve','Serve','btn '+(pos=='serve'?'active':''))}${link('zone/'+t+'/default/edge','Default edge','btn '+(pos=='edge'?'active':''))}</div></div></div>
 <div class="stats">${[['Combined tri',tri],['Board',m.fg.tri],['Near scenery',m.near.tri],['Far scenery',d.bg.fg.tri]].map(([label,x])=>'<div><strong>'+n(x)+'</strong><span>'+label+'</span></div>').join('')}</div>${bar(t)}<div class="between" style="margin-top:10px">${legend}<small>${ref} · 1,440 × 1,000</small></div></div>${resultCard(t)}</div>
 <section>${subhead('Atmosphere gallery',auth+' marked Authored · '+(d.variants.length-auth)+' other saved looks · '+d.variants.filter(x=>x.enabled).length+' enabled in settings. Select any thumbnail to inspect the same camera.',v!='default'?link('compare/'+t+'/default/'+t+'/'+v,'Compare with Default'):link('compare/'+t+'/default/'+t+'/'+d.variants[1].id,'Compare looks'))}
 <div class="grid sm">${d.variants.map(x=>`<a class="card link ${x.id==v?'selectedCard':''}" href="#zone/${t}/${x.id}"><div class="photo"><img src="${media(x.key)}" alt="${esc(x.name)}" loading="lazy"></div><div class="body"><b>${esc(x.name)}</b><div class="meta">${x.auth?'Authored':'Other'} · ${x.enabled?'Enabled':'Disabled'}<br>${esc(x.id)} · Weight ${x.weight}</div></div></a>`).join('')}</div>
 ${details(esc(look.name)+(v=='default'?' · Saved settings':' · Differences from Default'),'<div class="variantChange">'+table(['Setting','Default','Selected'],Array.from(new Set([...Object.keys(look.changes),...Object.keys(base.changes)])).sort().filter(k=>v=='default'||JSON.stringify(look.changes[k])!==JSON.stringify(base.changes[k])).map(k=>[esc(k),esc(base.changes[k]??'Inherited'),esc(look.changes[k]??'Inherited')]))+'</div>')}</section>
 ${t==='emerald_coast'?whiteCheck():''}
 <section id="layers" class="anchor">${subhead('Layers in isolation','Source geometry under studio lighting. Each view is framed independently. The terrain study omits hardware. Large ground planes can extend beyond the far view.')}
 <div class="responsiveCards">${[['table','Terrain and placed décor'],['near','Near scenery'],['far','Far scenery']].map(([key,title])=>'<article class="card">'+(d.layers[key]?pic(d.layers[key],d.name+' · '+title,'photo'):'<div class="photo"><div class="absent">No geometry in this layer</div></div>')+'<div class="body"><b>'+title+'</b></div></article>').join('')}</div></section>
 <section>${subhead('Where the triangles go','Combined totals across the '+actNames.length+' saved layouts range from '+n(Math.min(...actTotals))+' to '+n(Math.max(...actTotals))+'.',link('acts/'+t,'Explore Act totals'))}
 <div class="duo"><div class="card">${table(['Reference recipe','Board','Near','Far'],['Triangles','Vertex entries','Mesh nodes','Mesh copies','In MultiMeshes','Hidden at save','Shadow only'].map(valsBy))}</div>
 <div class="panel"><div class="eyebrow">Source construction · largest groups</div>${parts.slice(0,6).map(([k,a,b])=>`<div class="between" style="padding:6px 0;border-bottom:1px solid #e6ebf0"><span class="smalltext path">${esc(a.replace(/([a-z])([A-Z])/g,'$1 $2'))} <small> · ${k}</small></span><b class="fig">${n(b.tri)}</b></div>`).join('')}<p class="meta" style="margin-top:12px">Nearest named source groups before spatial batching. Hardware is measured separately. Do not add these groups to baked totals.</p></div></div>
 ${details('Inspect terrain, buildings and background models · '+parts.length+' groups',table(['Source group','Layer','Tri','Vertices','Copies','Shadow only'],parts.map(([k,a,b])=>[esc(a),k,n(b.tri),n(b.v),n(b.inst),n(b.shadow)])))}
 </section><section>${subhead('Décor library',grid.length+' distinct models · '+n(vals(m.decor).reduce((a,b)=>a+b,0))+' placements on the reference Act.',link('props/'+t,'Browse models'))}
 ${grid.length?`<div class="grid sm">${grid.sort((a,b)=>b.cap.tri-a.cap.tri).map(propCard).join('')}</div>`:'<div class="note">This archived skin has no placeable décor. Terrain and sky materials provide its identity.</div>'}
 ${d.extra.length?'<h3 class="topic">Outside the slot library</h3><div class="grid sm">'+d.extra.map(id=>basicModel('special--'+id,nice(id),D.extra[id],'Scenery only')).join('')+'</div>':''}</section>
 <section>${subhead('Mechanics and materials','Themed source previews · '+nice(sub.profile)+' loop profile · '+d.active.length+' unique image payloads across the bakes.',`<div class="row">${link('kit/'+t,'All mechanics')}${link('tex/'+t,'Textures')}</div>`)}
 <div class="grid sm">${themed.map(k=>basicModel('kit--'+t+'--'+k,nice(k),d.kit[k].cap,d.name)).join('')}</div></section>
 ${mapStrip(t)}
 <div class="file utils">scripts/themes/${t}_theme.gd · data/atmospheres/${t}.cfg · Pipeline ${d.fingerprint}</div>`)
 el('zonepick').onchange=e=>location.hash='zone/'+e.target.value+'/default/'+pos;
 el('variant').onchange=e=>location.hash='zone/'+t+'/'+e.target.value;
}

function mapStrip(t){
 const maps=[...new Map(D.tex.filter(v=>v.scope==='Zone'&&v.refs[t]).map(v=>[v.key,v])).values()].sort((a,b)=>b.w*b.h-a.w*a.h),bySize={};
 for(let a of maps){let k=a.w+' × '+a.h;bySize[k]=(bySize[k]||0)+1}
 const info=pairs(bySize).map(([k,v])=>v+' at '+k).join(' · ');
 return '<section>'+subhead('Texture scale',maps.length+' distinct matched source images · '+info+'. Generated inlay layouts are separate.',link('tex/'+t,'Open all images'))+
 '<div class="grid xs">'+maps.slice(0,6).map(v=>'<div class="card">'+pic(v.key,v.path,'pic tilepic')+'<div class="body"><b class="path">'+esc(titleFor(v))+'</b><div class="meta">'+v.w+' × '+v.h+'</div></div></div>').join('')+'</div></section>'
}

function comparePage(a='green_hill',av='default',b='rooftop_run',bv='default',pos='serve'){
 const picker=(id,t,v)=>'<div class="controls"><b>'+id+'</b>'+select('zone'+id,zoneOptions,t,'Zone '+id)+select('look'+id,z[t].variants.map(x=>[x.id,x.name]),v,'Look '+id)+'</div>';
 if(pos=='edge')av=bv='default';
 content(heading('Compare two views','Drag across the frame to inspect the same location. Enemy skins can change between sessions. The edge camera is available for Defaults.','Matched Prototype captures')+
 `<div class="toolbar between">${picker('A',a,av)}${picker('B',b,bv)}<div class="row">${select('comparePos',[['serve','Serve'],['edge','Default edge']],pos,'Camera')}${select('mode',['Wipe','Side by side'],'Wipe','Comparison mode')}</div></div><div id="canvas"></div><div class="duo" id="pairInfo"></div>`);
 function update(){
  const keys=['A','B'].map(i=>{let t=el('zone'+i).value,v=el('look'+i).value;if(el('comparePos').value=='edge'){v='default';el('look'+i).value=v}let x=z[t].variants.find(r=>r.id==v);return {t,v,k:viewKey(t,v,el('comparePos').value),label:eyeName(t,x)}})
  const [x,y]=keys
  el('canvas').innerHTML=el('mode').selectedIndex===0?`<div class="card" style="max-width:min(100%,104vh);margin:auto">${compare(x.k,y.k,x.label,y.label)}</div>`:'<div class="duo">'+keys.map(o=>'<div class="card">'+pic(o.k,o.label,'frame',o.label)+'</div>').join('')+'</div>';
  el('pairInfo').innerHTML=keys.map(o=>`<div class="panel" style="margin-top:14px"><div class="between"><h3>${esc(o.label)}</h3>${link('zone/'+o.t+'/'+o.v,'Open zone')}</div><div class="metric">${bar(o.t,ref,Math.max(total(x.t),total(y.t)))}<b class="fig">${n(total(o.t))} tri</b></div><p class="smalltext">${notes[o.t][2]}</p></div>`).join('')
 }
 for(let i of ['A','B']){
  el('zone'+i).onchange=e=>{const t=e.target.value;el('look'+i).innerHTML=z[t].variants.map(r=>'<option value="'+r.id+'">'+esc(r.name)+'</option>').join('');update()}
  el('look'+i).onchange=()=>{el('comparePos').value='serve';update()}
 }
 listen('mode comparePos',update)
}
function pool(a){return D.current?.includes(a)?'Numbered boards':rotation.includes(a)?(D.current?'Earlier rotation':'Rotation'):'Authoring'}
function acts(t='green_hill'){
 let sources=Array.from(new Set(actNames.map(pool))),allTypes=[...new Set(vals(D.acts).flatMap(a=>Object.keys(a.objects)))].sort();
 content(heading('Act gallery','Every saved layout has a serve shot and a second view. The camera pairs use one theme per Act. Change the measurement theme to inspect any baked combination.','Layouts &nbsp; / &nbsp; '+n(actNames.length*ids.length)+' measured pairs')+
 `<div class="note">${D.current?'The project changed during capture. Board 1–30 are the later rotation. The earlier named layouts remain available for comparison. ':'The layout names follow the initial working copy. '}First Try Smooth Decor is the shared theme control. Each card names the photographed theme separately.</div><div class="toolbar">${select('pool',[['','All layouts'],...sources],D.current?'Numbered boards':'','Act pool')}${select('type',[['','All mechanics'],...allTypes.map(k=>[k,nice(k)])],'','Mechanic')}${search('Find an Act')}<label class="field push" for="measure">Measure in</label>${select('measure',zoneOptions,t,'Measure theme')}${select('order',['Board order','Most triangles','Most décor','Most hardware'])}</div>
 <div class="heading"><span id="actCount" class="meta"></span>${legend}${exportBtn('matrix','Export all pairs ↓')}</div><div class="grid" id="results"></div>`)
 listen('pool type query measure order',()=>{
  let t=el('measure').value,k=el('type').value,g=el('pool').value,q=el('query').value.toLowerCase(),sort=el('order').selectedIndex
  let all=actNames.filter(a=>(!g||pool(a)==g)&&(!k||D.acts[a].objects[k])&&a.toLowerCase().includes(q))
  function value(a){let x=D.acts[a];return [0,total(t,a),x.decor,vals(x.objects).reduce((a,b)=>a+b,0)][sort]}
  const ord=[...(D.current||[]),...rotation,...actNames]
  all.sort((a,b)=>sort?value(b)-value(a):ord.indexOf(a)-ord.indexOf(b))
  el('actCount').textContent=all.length+' layouts · triangle bars use '+z[t].name
  const max=Math.max(...all.map(a=>total(t,a)));
  el('results').innerHTML=all.map(a=>{let x=D.acts[a],m=rowFor(t,a),r=x.theme||'green_hill';return `<article class="card">${pic(x.key,a+' · '+z[r].name,'photo',z[r].name)}<div class="body"><div class="between"><h3>${esc(a)}</h3>${x.key?button('Second view ↗','data-img="'+x.key+'--edge" data-label="'+esc(a)+' · '+z[r].name+' · '+(a==ref?'Edge':'Center')+'"','noline'):''}</div><div class="meta">${x.layout.join(' × ')} cells · ${x.terrain} terrain pieces · ${m.ring} Rings</div><div class="metric">${bar(t,a,max)}<span class="fig">${n(m.total)} tri</span></div><div class="meta">${z[t].name} · ${vals(m.decor).reduce((a,b)=>a+b,0)} props · ${n(sum(t,m,'v'))} vertices</div>
 ${details('Hardware and theme counts','<div class="inset smalltext">'+(x.focus?'<p>'+esc(x.focus)+'</p>':'')+pairs(x.objects).map(([k,v])=>'<div class="between"><span>'+nice(k)+'</span><b>'+v+'</b></div>').join('')+'</div>'+table(['Zone','Board','Near','Total'],ids.map(id=>[link('zone/'+id,z[id].name,''),n(rowFor(id,a).fg.tri),n(rowFor(id,a).near.tri),n(total(id,a))])))}</div></article>`}).join('')||empty
 })
}
const themed=['sonic_loop','terrain_ramp','elevated_rail','launch_tube','one_way_gate']
function basicModel(key,name,m,desc=''){return `<article class="card">${pic(key,name+' · '+desc)}<div class="body"><h3>${esc(name)}</h3><div class="meta">${esc(desc)}</div><p class="fig">${n(m.tri)} tri · ${n(m.v)} v</p></div></article>`}
function propCard(p){
 let issue=proplabel[p.id],isFocus=notes[p.t][8].includes(p.id)
 return `<article class="card">${pic(p.t+'--'+p.id,z[p.t].name+' · '+nice(p.id))}<div class="body"><div class="micro">${link('zone/'+p.t,z[p.t].name,'')}</div><h3 style="margin-top:5px">${nice(p.id)}</h3><p class="fig">${n(p.cap.tri)} tri · ${n(p.cap.v)} v</p><div class="meta">${p.roles.map(nice).join(' / ')} · ${n(p.count)} placed</div>
 ${issue?'<p class="smalltext watch">'+issue+'</p>':isFocus?'<p class="meta">See zone proposal</p>':''}
 ${details('Mesh details',`<div class="inset tiny"><b>Source</b> ${n(p.raw.tri)} tri · ${n(p.raw.v)} v<br><b>After caps</b> ${n(p.cap.tri)} tri · ${n(p.cap.inst)} copies<br>${p.cap.surfaces} surfaces · ${p.cap.shadow} shadow-only tri<br>${p.sample} on reference Act · ${p.frequency} layouts<br><b>Placements × tri</b> ${n(p.cap.tri*p.count)}<p class="file">${p.id}</p></div>`)}</div></article>`
}
function decor(t=''){
 content(heading('Décor library','Inspect every placeable design under the same studio lighting. Each preview fits its frame independently. Counts apply the bake’s primitive caps and exclude separately bound animals.','202 models &nbsp; / &nbsp; 16 populated skins')+
 `<div class="toolbar">${select('zonepick',allZones,t,'Filter by zone')}${select('size',[['','All sizes'],['small','Small'],['medium','Medium'],['large','Large'],['landmark','Landmark']])}${select('propSort',['Most triangles','Most repeated','Placements × triangles','Alphabetical'])}${search('Find a model')}${exportBtn('props','Export CSV ↓')}</div><div class="heading"><p class="meta" id="propCount"></p>${link('props/extras','Scenery outside the pools ↓','')}</div><div class="grid sm" id="results"></div>
 <section class="anchor" id="extras">${subhead('Beyond the slot library','These factory models appear only in scenery. Open any zone for its terrain, near objects and distant structure counts.')}<div class="grid sm">${['carrier_ship','escort_ship','orca'].map(x=>basicModel('special--'+x,nice(x),D.extra[x],x=='orca'?'Emerald Coast':'Egg Fleet')).join('')}</div>
 ${details('All construction groups by zone',table(['Zone','Source group','Layer','Tri','Vertices','Meshes'],ids.flatMap(k=>['near','far','terrain'].flatMap(layer=>pairs(z[k].sub.parts[layer]).filter(([label])=>!label.startsWith('Decor ·')).map(([label,a])=>[link('zone/'+k,z[k].name,''),esc(label),layer,n(a.tri),n(a.v),n(a.inst)])))))}</section>`)
 listen('zonepick size propSort query',()=>{
  let t=el('zonepick').value,s=el('size').value,q=el('query').value.toLowerCase(),rank=el('propSort').selectedIndex
  let matches=props.filter(p=>(!t||p.t==t)&&(!s||p.roles.includes(s))&&(nice(p.id)+' '+p.id+' '+z[p.t].name).toLowerCase().includes(q))
  let cost=p=>[p.cap.tri,p.count,p.count*p.cap.tri][rank]
  matches.sort((a,b)=>rank==3?a.id.localeCompare(b.id):cost(b)-cost(a))
  el('propCount').textContent=matches.length+' models · '+n(matches.reduce((v,p)=>v+p.count,0))+' placements over '+actNames.length+' saved layouts · v = vertex entries'
  el('results').innerHTML=matches.map(propCard).join('')||(t=='space_colony_ark'?'<div class="note">ARK has an empty editor pool. Its look uses terrain and a panorama.</div>':empty)
 })
 if(t=='extras')el('extras').scrollIntoView()
}
function kit(t='green_hill'){
 const group=z[t].kit,acts=vals(D.acts)
 content(heading('Pinball mechanics','The editor defines 22 object types. A single enemy slot binds one of three models. Rings, the Goal and the two alternate track constructions appear here as well.','50 px cell &nbsp; / &nbsp; Default dimensions')+
 `<div class="toolbar">${select('zonepick',zoneOptions,t,'Mechanics theme')}${select('mechanic',themed.map(k=>[k,nice(k)]),'sonic_loop','Compare model')}<button id="compareKit">Compare in 17 zones ↓</button></div>
 <div class="note">Only the original five skins define a dedicated gate style. The other twelve use Green Hill’s flap geometry. Keep the floor arrow and its direction. Try changing the housing trim with each theme’s existing materials.</div>
 <div class="panel">${subhead('Object counts','Constructed models at editor defaults. Bends, lane count, target count and length can change the total.')}<div id="kitTable"></div></div><section>${subhead('Model inspection','Shared objects use Green Hill for the studio photo. Five themed models use the selected zone.')}<div class="grid sm" id="kitCards"></div></section>
 <section class="anchor" id="compareAll">${subhead('Theme comparison','All 17 studio versions of the selected object. Colors can change in a live atmosphere.','<div id="switchKit"></div>')}<div class="grid sm" id="kitGrid"></div></section>`)
 function show(){
 let t=el('zonepick').value,which=el('mechanic').value,model=z[t].kit,sorted=pairs(model).sort((a,b)=>b[1].cap.tri-a[1].cap.tri)
 el('kitTable').innerHTML=table(['Model','Source tri','Capped tri','Vertices','Shadow only','Mesh copies','Layouts¹'],sorted.map(([k,a])=>[nice(k),n(a.raw.tri),'<b>'+n(a.cap.tri)+'</b>',n(a.cap.v),n(a.cap.shadow),n(a.cap.inst),['goal','covered_tube','terrain_ramp'].includes(k)?'—':acts.filter(x=>k=='ring'?x.trails:x.objects[k]).length]).concat([[link('people/Badnik','Badnik slot · 3 skins',''),'850–896','Live','—','—','—',acts.filter(x=>x.objects.buzz_bomber).length]]))+'<p class="meta utils">¹ Counts layouts with an authored object ID or Ring trail. The rail and tube rows include their alternate modes. The Goal is a live 32 × 8 torus. Shadow-only copies are additional geometry.</p>'
 el('kitCards').innerHTML=sorted.map(([k,a])=>{let id=themed.includes(k)?t:'green_hill';return `<article class="card">${pic('kit--'+id+'--'+k,nice(k)+' · '+z[id].name)}<div class="body"><h3>${nice(k)}</h3><div class="meta">${n(a.cap.tri)} tri · ${n(a.cap.v)} v</div><p class="smalltext">${kitNotes[k]}</p>${modelSources(k)}</div></article>`}).join('')
 el('switchKit').innerHTML=select('pickKit',themed.map(k=>[k,nice(k)]),which,'Compare across themes')
 el('pickKit').onchange=e=>{el('mechanic').value=e.target.value;show()}
 el('kitGrid').innerHTML=ids.map(t=>basicModel('kit--'+t+'--'+which,z[t].name,z[t].kit[which].cap,nice(which)+(which=='sonic_loop'?' · '+nice(z[t].sub.profile):''))).join('')
 }
 listen('zonepick mechanic',show)
 el('compareKit').onclick=()=>el('compareAll').scrollIntoView()
}

function people(kind=''){
 const index=['Runner','Animal','Badnik','Guest'],crew=vals(D.people),folders={Runner:'Playable runners',Animal:'Flickies and other animals',Badnik:'Enemies',Guest:'Guest studies'}, modelKey=x=>x.id=='metal'?'metal':x.id;
 content(heading('Character and creature models','Inspect one rig or pose at a time. The ten runners use 1,160–3,278 triangles each. Sage and Amy are the two to compare first at the size of the Ball.','33 GLB files &nbsp; / &nbsp; 23 subjects')+
 `<div class="toolbar">${select('castGroup',[['','All groups'],...index.map(x=>[x,folders[x]]),['Buddy','2D Buddies']],kind,'Group')}${search('Find a character')}${link('tex/GLB','Embedded textures')}</div><div id="results"></div>`)
 function character(x){
  const k=x.id,parts=x.main.parts,poses=x.poses?.parts||[],desc=x.type?nice(x.type)+' · '+nice(x.team):x.kind=='Animal'?'Idle rig':x.kind=='Badnik'?'Patrol skin':'Preview only';
  let source=p=>'<p class="file">'+esc(p.path)+'</p>'+table(['Mesh','Tri','Vertices','Primitives'],p.parts.map(m=>[esc(m.name),n(m.tri),n(m.v),m.s]))
  return `<article class="card">${pic('cast--'+k,nice(k)+' · '+desc)}<div class="body"><div class="between"><h3>${nice(k)}</h3><span class="fig">${n(x.tri)} tri</span></div><div class="meta">${desc} · ${n(x.v)} vertices</div><div class="metric">${'<div class="scale"><i class="a" style="width:'+pct(x.tri,Math.max(...crew.filter(c=>c.kind==x.kind).map(c=>c.tri)))+'"></i></div>'}</div><p class="smalltext">${peopleNotes[k]}</p>${modelSources(k)}<p class="meta">${x.main.mats} materials · ${x.main.joints} joints · ${x.main.clips.length} clips</p>
  ${poses.length?'<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:3px;margin-top:12px">'+poses.slice(0,4).map((part,i)=>'<div>'+pic('pose--'+k+'--'+i,nice(k)+' · '+part.name)+'<div class="tiny" style="text-align:center">'+n(part.tri+(k=='tails'&&i==0?140:0))+'</div></div>').join('')+'</div><small>Curl and three tricks · triangles</small>':''}
  ${x.kind=='Badnik'?'<p class="meta">Procedural fallback · '+n(D.extra[k].tri)+' tri &nbsp; '+button('Inspect','data-img="special--'+k+'" data-label="'+nice(k)+' fallback"','noline')+'</p>':''}
  ${details('Mesh, pose and clip data','<div class="inset">'+source(x.main)+(x.poses?source(x.poses):'')+'<p class="file">'+esc(x.main.clips.join(' · '))+'</p></div>')}</div></article>`
 }
 listen('castGroup query',()=>{
  let group=el('castGroup').value,q=el('query').value.toLowerCase(),html='';
  for(let key of index){
   let list=crew.filter(x=>x.kind==key&&(!group||group==key)&&nice(x.id).toLowerCase().includes(q)).sort((a,b)=>b.tri-a.tri)
   if(!list.length)continue;
   html+='<section>'+subhead(folders[key]+' · '+list.length,{Runner:'Studio frames show motion rigs. Tails’ curl includes the separate 140-triangle tail part. Sage uses one animated file.',Badnik:'The Buzz Bomber gameplay slot rolls three skins. Procedural fallbacks replace a missing rig. Never sum them with a live skin.',Animal:'All seven visitors share an idle system. The gold Flicky uses a separate environment texture.',Guest:'Metal Sonic, the Eggmobile and its bomb are preview assets outside the selectable roster.'}[key])+'<div class="grid">'+list.map(character).join('')+'</div></section>'
  }
  let friends=D.tex.filter(a=>a.path.includes('/buddies/sra/')&&a.path.toLowerCase().includes(q.replaceAll(' ','_')))
  if((!group||group=='Buddy')&&friends.length)html+='<section>'+subhead('Buddy illustrations · '+friends.length,'These rewards use 2D portraits. A model triangle count does not apply. Keep the face and the outer silhouette clear at draft size.')+'<div class="grid xs">'+friends.map(a=>'<article class="card">'+pic(a.key,nice(a.path.split('/').pop().split('.')[0]))+'<div class="body"><b>'+nice(a.path.split('/').pop().split('.')[0])+'</b><p class="meta">'+a.w+' × '+a.h+' px</p></div></article>').join('')+'</div></section>';
  el('results').innerHTML=html||empty
 })
}
const titleFor=v=>v.scope=='Baked'?'Inlay map · '+v.key.slice(2,8):v.path.split('/').pop().trim()
function textures(filter=''){
 const t=ids.includes(filter)?filter:'', extra=['GLB','UI','Model','Baked'].includes(filter)?filter:'',num=s=>D.tex.filter(x=>x.scope==s).length;
 content(heading('Texture library','Compare patterns at play scale. Preserve bold silhouettes and material response. Test lower contrast in the secondary detail before reducing the resolution of close surfaces.','Saved images, embedded maps and generated layouts')+
 `<div class="stats">${[['Zone PNGs',num('Zone')],['Baked payloads',D.payloads],['GLB image views',num('GLB')],['Spin maps',num('Model')],['UI images',num('UI')]].map(x=>'<div><strong>'+x[1]+'</strong><span>'+x[0]+'</span></div>').join('')}</div>
 <div class="note">${D.payloads-num('Baked')} of the ${D.payloads} distinct baked images match source pixels. The remaining ${num("Baked")} are tiny Tapestry Heights inlay maps. A shared image can match several files. An unmatched source can be used outside these recipes, including sky, tools and legacy art.</div>
 <div class="toolbar">${select('zonepick',allZones,t,'Filter by recipe')}${select('family',[['','All images'],['runtime','Recipe matches'],['Zone','Zone sources'],['offline','No recipe match'],['Baked','Generated inlays'],['GLB','GLB views'],['Model','Spin maps'],['UI','UI images']],extra||(!t?'runtime':''),'Image group')}${select('texSort',['Largest first','Smallest first','Path'])}${search('Search path or size')}${button('Tile ×3','id="repeat" aria-pressed="false"')}${exportBtn('tex','Export CSV ↓')}</div><div class="heading"><span class="meta" id="texCount"></span></div><div class="grid sm" id="results"></div>`)
 let tile=false
 function update(){
  const q=el('query').value.toLowerCase(),group=el('family').value,t=el('zonepick').value,sort=el('texSort').selectedIndex,all=D.tex.filter(a=>(!t||a.refs[t])&&(!group||(group=='runtime'?Object.keys(a.refs).length:group=='offline'?a.scope=='Zone'&&!Object.keys(a.refs).length:a.scope==group))&&(a.path+' '+a.w+'x'+a.h+' '+a.scope).toLowerCase().includes(q))
  all.sort((a,b)=>sort==2?a.path.localeCompare(b.path):(b.w*b.h-a.w*a.h)*(sort==0?1:-1))
  let unique=[...new Map(all.map(x=>[x.key,x])).values()]
  el('texCount').textContent=all.length+' entries · '+unique.length+' distinct image keys · '+(unique.reduce((s,x)=>s+x.w*x.h,0)/1e6).toFixed(2)+' MP in source dimensions · previews fit the card'
  el('results').innerHTML=all.map(v=>{let refs=Object.keys(v.refs),name=titleFor(v),path=v.path.replace('assets/textures/','').replace('experiments/emerald_coast_texture_choices/swatches/','Emerald Coast / ').replace('assets/models/','');return `<article class="card">${pic(v.key,path,'pic tilepic')}<div class="body"><div class="micro">${v.scope} · ${v.w} × ${v.h}</div><h4 class="path">${esc(name)}</h4><p class="file">${esc(v.scope=='Baked'?'Tapestry Heights / '+v.key.slice(2,17):path)}</p>
  ${v.scope=='Baked'||v.scope=='Zone'?'<p class="meta">'+(refs.length?refs.map(k=>link('zone/'+k,z[k].name,'')).join(', '):'No pixel match')+'</p>':''}
  <p class="meta">${v.bytes!=null?(v.bytes/1024).toFixed(1)+' KiB':''}${v.mip!=null?(v.mip?' · Mipmapped':' · No mips'):''}</p></div></article>`}).join('')||empty
  if(tile)for(let b of $$('.tilepic')){b.classList.add('repeat');b.style.backgroundImage='url("'+media(b.dataset.img)+'")'}
 }
 el('repeat').onclick=e=>{tile=!tile;e.target.classList.toggle('active',tile);e.target.setAttribute('aria-pressed',tile);update()}
 el('family').onchange=()=>{if(['GLB','Model','UI','offline'].includes(el('family').value))el('zonepick').value='';update()}
 el('zonepick').onchange=()=>{if(el('zonepick').value&&['GLB','Model','UI','offline'].includes(el('family').value))el('family').value='runtime';update()}
 listen('texSort query',update)
}
function review(t=''){
 const items=[...ids].sort((a,b)=>priorities.indexOf(notes[a][0])-priorities.indexOf(notes[b][0]));
 content(heading('Proposed art pass','Test one change at a time on the same board. Keep the camera, collision contours and physics fixed. All recommendations are review choices. No artwork was changed.','Decision log')+
 `<div class="toolbar">${select('filter',[['','All priorities'],...priorities],'','Priority')}${select('state',[['','Any decision'],...statuses],'','Decision')}${exportBtn('proposal','Export CSV ↓')}${exportBtn('notes','Save decisions ↓')}${button('Load decisions','id="load"')}${link('trials/three','View the grass trial')}</div>
 <p class="note" id="saveState">${locale?'Decisions stay in this browser when local storage is available.':'Browser storage unavailable. Changes last until the page closes.'} Save decisions to keep a portable copy or move them to another computer.</p>
 <div class="responsiveCards">${[['01 · On the board','Change the grass shell count first','The Rooftop Run trial saved 16,688 triangles. Reject exposed gaps or shimmer in motion. The saving applies to the reference board only.'],['02 · In the distance','Keep one clear landmark','Start with Egg Fleet, Aquarium Park and Meridian Garden. Give the main silhouette a gap, then simplify the furthest repeated parts.'],['03 · At Ball size','Keep the live signals distinct','Review decorative arrows and stars beside the flippers. Test Sage’s outline and Amy’s boots against Sonic before setting model targets.']].map(([a,b,c])=>'<div class="panel release"><div class="eyebrow">'+a+'</div><h3>'+b+'</h3><p class="smalltext" style="margin-top:7px">'+c+'</p></div>').join('')}</div>
 ${whiteCheck()}
 <section>${subhead('Zone decisions','First indicates a visible conflict or a large concentration of geometry. Tune is a small art test. Keep protects an existing reference.')}
 <div id="reviewlist">${items.map(k=>{let x=notes[k];return `<article class="panel anchor" id="choose-${k}"><div class="study"><div><div class="row">${tag(x[0])}${link('zone/'+k,z[k].name,'')}<b>${x[1]}</b></div><p style="margin:12px 0">${x[3]}</p><p class="smalltext"><b>Pass if</b> &nbsp;${x[4]}</p><div class="action utils"><label class="field" for="state-${k}">Your decision</label>${select('state-'+k,statuses,decisions[k]?.choice||'Open','Decision for '+z[k].name)}<textarea aria-label="Notes for ${z[k].name}" placeholder="Add a note for the art pass…" id="comment-${k}">${esc(decisions[k]?.text)}</textarea></div></div><div>${pic(k+'--default--edge',z[k].name+' · Edge','frame','Inspect ↗')}</div></div></article>`}).join('')}</div></section>`)
 function refreshFilter(){
  for(let k of items)el('choose-'+k).hidden=Boolean((el('filter').value&&el('filter').value!=notes[k][0])||(el('state').value&&el('state').value!=(decisions[k]?.choice||'Open')))
 }
 for(let k of items){
  function record(){decisions[k]={choice:el('state-'+k).value,text:el('comment-'+k).value};save();if(!locale)el('saveState').textContent='Storage unavailable. Save decisions to keep a file.'}
  el('state-'+k).onchange=record;el('comment-'+k).oninput=record;
 }
 el('load').onclick=()=>el('loadfile').click()
 listen('filter state',refreshFilter)
 if(ids.includes(t))el('choose-'+t).scrollIntoView()
}

const trialNames={three:'Rooftop Run · Grass layers',wave:'Emerald Coast · Wave Ocean',stone:'Emerald Coast · White Stone'};
function trials(pick='three'){
 if(!Object.hasOwn(trialNames,pick))pick='three';
 const roof=pick==='three',t=roof?'rooftop_run':'emerald_coast',base='trial--'+pick,ctrl=roof?'rooftop_run--default':base+'-base',test=roof?base:base+'-dim',level=k=>D.trials[k].atmosphere.values['brightness/terrain_ground'].toFixed(2),wt=k=>D.trials[k].nearWhite.toFixed(2)+'%',b=roof?'10 layers':level(ctrl),a=roof?'3 layers':'0.75';
 const experiment=roof?'The three-layer curb keeps a continuous green edge in these shots. Switch to the detail view to check the thinner fringe. A slow camera pan is still needed to check shimmer.':'Only ground brightness changes. At 1.00 the floor still loses detail. At 0.75 the grain and Ring shadows return. The saved look is disabled. Keep it off until it passes a moving camera check.';
 content(heading(roof?'Three layers of grass':pick==='wave'?'Recover the sand in Wave Ocean':'Recover the sand in White Stone',experiment,'Before and after &nbsp; / &nbsp; Prototype trials')+
 '<div class="toolbar">'+pairs(trialNames).map(([k,v])=>link('trials/'+k,v,'btn '+(pick==k?'active':''))).join('')+'</div>'+
 '<div class="study"><div><div class="card" id="testview"></div><div class="toolbar">'+select('trialView',roof?['Serve','Curb detail','Edge']:['Serve','Ground detail'],'Serve','Trial view')+(!roof?select('valueTest',[['-dim','Brightness 0.75'],['','Brightness 1.00']],'-dim','Test value'):'')+button('Open baseline','id="openCtrl"','noline')+button('Open trial','id="openTrial"','noline')+'</div></div>'+
 '<div class="panel side"><div><div class="eyebrow">'+(roof?'Measured change':'Controlled lighting test')+'</div><h2>'+(roof?'16,688 fewer triangles':wt(ctrl)+' to '+wt(test)+' near white')+'</h2></div>'+
 (roof?table(['Reference Act','10 layers','3 layers'],[['Grass alone','23,840','7,152'],['Board','56,142','39,454'],['Near + far','13,852','13,852'],['<b>Combined</b>','<b>69,994</b>','<b>53,306</b>']]):table(['Ground brightness','Near white'],[ctrl,base,test].map(k=>[level(k)+(k==ctrl?' · Saved':''),wt(k)])))+
 '<div class="proposal"><h4>What changed</h4><p class="smalltext">'+(roof?'Only GRASS_LAYERS changed, from 10 to 3. The same shader distributes them through the existing height range. A fresh bake reduced combined geometry by 23.8%. The clock and pavers are untouched.':'Only brightness/terrain_ground changed. The sky, lighting, fog, textures and mesh are the same. Each comparison here uses independent Prototype loads. The Default look stays untouched.')+'</p></div><p class="smalltext">'+(roof?'This number applies to First Try Smooth Decor. The saving varies with the length and shape of the border. Frame time still needs profiling.':'The central 960 × 666 pixels are checked for RGB channels all ≥ 245. The rebinding used for the gallery and a fresh load can differ slightly. The table uses fresh loads throughout.')+'</p><div class="row">'+link('zone/'+t,'Back to zone')+link('review/'+t,'Record a decision','btn blue')+'</div></div></div>'+
 '<p class="note">These are new Godot captures from a separate test copy. All use seed 18, the same saved Act, camera and served Ball. Enemy skins can vary. The project files retain their original art and settings.</p>')
 function render(){
  const view=el('trialView').selectedIndex,ed=view===2?'--edge':'',now=roof?test+ed:base+el('valueTest').value;
  el('testview').innerHTML=compare(ctrl+ed,now,b,roof?a:level(now));
  if(view===1){
   for(const im of $$('#testview img')){
    im.style.width='250%';im.style.height='250%';im.style.maxWidth='none';im.style.position='absolute';im.style.left=roof?'-112%':'-35%';im.style.top=roof?'-81%':'-91%';
    if(im.classList.contains('upper'))im.style.clipPath='inset(0 calc('+(roof?'55.2':'86')+'% - var(--cut) / 2.5) 0 0)'
   }
  }
  for(const [id,key,label] of [['openCtrl',ctrl+ed,'Baseline'],['openTrial',now,'Trial']]){
   const btn=el(id);btn.dataset.img=key;btn.dataset.label=trialNames[pick]+' · '+label
  }
 }
 listen(roof?'trialView':'trialView valueTest',render)
}
function modelSources(id){
 const list=references.filter(r=>r[5]===id);
 if(!list.length)return '';
 return '<div class="meta utils"><b>Published model '+(list.length>1?'examples':'example')+'</b>'+list.map(([name,tri,v,desc,url])=>'<p>'+ext(url,name)+' · '+tri+' tri · '+v+' v</p>').join('')+'<p>Third-party uploads. '+link('evidence','See scope and caveats','')+'</p></div>'
}
function whiteCheck(){
 return `<div class="panel utils"><div class="between"><div><div class="eyebrow">Lighting check · Other saved looks</div><h3>Recover the lane on the brightest sand</h3></div>${'<div class="row">'+link('trials/wave','Wave Ocean trial')+link('trials/stone','White Stone trial')+'</div>'}</div>
 <p class="smalltext utils">In Wave Ocean and Ocean Palace the ground loses much of its surface detail. Both alternates are disabled. The test at 1.00 still washed out the sand. At 0.75 the grain and shadows return. The gallery below shows saved settings. Open the trials for independent before-and-after captures.</p>
 <div class="responsiveCards utils">${['default','EC1','EC7'].map(id=>{let v=z.emerald_coast.variants.find(x=>x.id==id);return '<div class="card">'+pic(v.key,v.name,'photo')+'<div class="body">'+link('zone/emerald_coast/'+v.id,v.name,'')+'<p class="fig">'+v.white.toFixed(2)+'% near white</p></div></div>'}).join('')}</div>
 <p class="meta utils">The sample is the center 960 × 666 pixels of each 1,440 × 1,000 WebP capture. Near white means all three 8-bit RGB channels are at least 245. The rest of the 149 looks top out at 7.12%. This is a screen-space check. Intentional snow, white paint and specular highlights count too.</p></div>`
}
function evidence(){
 const looks=ids.flatMap(t=>z[t].variants),cases=vals(D.receipts),keys=ids.slice().sort((a,b)=>total(b)-total(a)),actual=actNames.filter(a=>!rotation.includes(a)),refCount=cases.length+cases.filter(r=>r.second_target).length;
 const extrefs=references.map(x=>{let k=x[5];return z[k]?[total(k),z[k].name+' · all layers']:D.people[k]?[D.people[k].tri,nice(k)+' · rig']:[z.green_hill.kit[k].cap.tri,nice(k)]});
 const ranges=(t)=>{let ns=actual.map(a=>total(t,a));return n(Math.min(...ns))+' – '+n(Math.max(...ns))};
 content(heading('Evidence and comparisons','The art target is a late-Saturn or early-Dreamcast silhouette seen through the current Hybrid materials. Treat the published counts below as scale examples. The project’s own matched camera is the consistent test.','19 December 2026 &nbsp; / &nbsp; Snapshot and method')+
 `<div class="toolbar">${exportBtn('matrix','All geometry pairs ↓')}${exportBtn('props','Décor CSV ↓')}${exportBtn('tex','Textures CSV ↓')}${exportBtn('raw','Full data and receipts ↓')}</div>
 ${stats([['Default themes',ids.length],['Saved looks',looks.length],['Tagged Authored',looks.filter(x=>x.auth).length],['Gallery frames',refCount]])}
 <section>${subhead('Same board, different density','Each row uses First Try Smooth Decor. The range covers the 30 numbered boards and nine editor layouts. Separate bars show the contribution of each layer.',legend)}
 ${table(['Theme','Board','Near','Far','Combined','Far %','Vertices','Separate shadow','Bake images¹','Current range'],keys.map(t=>{let m=rowFor(t);return [link('zone/'+t,z[t].name,'')+'<div style="width:155px;margin-top:6px">'+bar(t,ref,maxRef)+'</div>',n(m.fg.tri),n(m.near.tri),n(z[t].bg.fg.tri),'<b>'+n(total(t))+'</b>',pct(z[t].bg.fg.tri,total(t)),n(sum(t,m,'v')),n(sum(t,m,'shadow')),z[t].active.length,'<span class="nowrap">'+ranges(t)+'</span>']}))}
 <p class="meta utils">¹ Unique image payloads referenced by each theme’s bake dependencies across both snapshots. The Tapestry Heights count includes generated inlay maps. A single view can use a subset. Shadow-only copies are additional triangles.</p></section>
 <section>${subhead('Published model counts','Third-party viewer statistics retain the precision of the upload. A stage upload can cover part of an area and can include welded, converted or omitted geometry. The figures give no reliable frame budget.')}
 ${table(['Published model · source','Tri','Vertices','Local comparison','Local tri','Scope and interpretation'],references.map(([title,tr,v,desc,url],i)=>[ext(url,title),tr,v,extrefs[i][1],n(extrefs[i][0]),'<div style="min-width:235px;max-width:48ch;white-space:normal">'+desc+'</div>']))}
 <div class="duo utils">
 <article class="panel"><div class="eyebrow">Dreamcast &nbsp; / &nbsp; Texture manifests</div><h3>Green Hill and Emerald Coast</h3>
 <p class="smalltext utils">The ${ext('https://models.spriters-resource.com/dreamcast/sonicadventure2/asset/299074/page-1/','SA2 Green Hill listing')} contains 12 PNGs with one OBJ and one MTL. The ${ext('https://models.spriters-resource.com/dreamcast/sonicadventure/asset/326421/','Sonic Adventure Emerald Coast listing')} has 111 PNGs and three OBJ/MTL pairs. Here the two themes have ${z.green_hill.active.length} and ${z.emerald_coast.active.length} distinct baked image payloads. Stage files and recipe dependencies have different boundaries.</p>
 <p class="smalltext">Texture packing can change between ports. ${ext('https://dreamcastify.unreliable.network/index.php/character-model-downgrades/','Dreamcastify’s model comparison')} illustrates why a single map count is a poor measure of surface detail. Check tile repetition and painted scale at the gameplay camera.</p></article>
 <article class="panel"><div class="eyebrow">Project &nbsp; / &nbsp; Construction guide</div><h3>Where to spend detail</h3>
 <p class="smalltext utils">Follow the existing density guide. Small parts use 4–8 sides, ordinary scenery usually 6–10, interactive hardware 12–16 and hero silhouettes 16–24 samples where appropriate. Keep the distinctive form and modern light response. These ranges describe construction choices.</p>
 <p class="smalltext">The original 2D stages have no direct triangle equivalent. Four original zones use analogues. Each zone page links its visual reference. Only cited uploads provide external numbers. All pictures in this review come from the project.</p><p class="file utils">docs/THEME_IDENTITY.md · docs/GEOMETRIC_DENSITY.md · docs/PRODUCTION_APPEARANCE.md</p></article></div></section>
 <section>${subhead('Visual reference by zone','These are art-direction comparisons. For new locations the named analogue is a design reference only.')}
 ${table(['Zone','Origin','Observation','Reference'],ids.map(t=>[link('zone/'+t,z[t].name,''),z[t].game,'<div style="white-space:normal;min-width:240px;max-width:78ch">'+notes[t][5]+'</div>',ext(notes[t][7],notes[t][6])]))}</section>
 <section>${subhead('How to read the audit')}
 <div class="duo">
 <div class="panel"><h3>What was captured</h3><p class="smalltext utils">Two isolated working copies cover the change from 3acda2bc to the 3482c044 rotation. The new 30 boards, nine authoring layouts and 30 earlier layouts are measured across 17 themes. The first five are the base selection. Space Colony ARK is available to tools. Counts include both snapshots unless labeled current.</p><p class="smalltext">The real Prototype fixture loaded one Act and one theme from disk with zero fallback builds per session. Forward+ and Vulkan ran on an RTX 4060 at 1,440 × 1,000 with 4× MSAA, Retro off and seed 18. The shared board starts with Sonic served, time frozen, zero score and a locked Goal. The extra Default camera targets (570, 500). For other Acts the extra view targets the terrain center.</p>
 <p class="smalltext">Of the 149 looks, 23 are enabled in the saved settings. Authored is a name tag, independent of the enabled flag. Every Default and every layout used a fresh session. ${cases.filter(r=>r.rebind).length} alternate captures reapplied the runtime atmosphere, materials, weather, camera and HUD in a loaded session. The served state was checked for changes. A Green Hill GH1 repeat differed from an independent load by ${D.probes['green_hill--GH1'].join(' / ')} mean RGB levels out of 255. Two Emerald Coast alternates were also loaded independently for the trials. Their near-white measurements vary by up to 2.96 percentage points from the gallery. Randomized enemy skins can differ.</p>
 <p class="smalltext">The gallery covers one theme per Act, plus every saved look on the common Act. The full theme–Act matrix is numeric. The Trials page adds eight frames from separate test loads. The images are static WebP captures. Motion, timing, effects in play and frame cost require a running build.</p></div>
 <div class="panel"><h3>How geometry was counted</h3><p class="smalltext utils">A triangle list contributes index count divided by three, or vertex count divided by three for an unindexed surface. Strips use element count minus two. Each stored instance contributes another copy. Vertices count surface entries, including seams. The MultiMesh subtotal covers records with multiple instances.</p>
 <p class="smalltext">Board and near scenery come from the Act’s baked visual recipe. Far is one shared theme recipe. Combined counts include off-camera and hidden geometry. Shadow-only copies are separate. The score, live actors, HUD, particles and shader effects have separate paths. The combined total is a stored geometry measure. It cannot predict frame rate, draw calls or visible polygons.</p>
 <p class="smalltext">The source breakdown uses the nearest named construction group before spatial batching. The 48 terrain and scenery studies use an orthographic studio camera and a common light rig. They omit gameplay elements. Large backdrops can extend beyond these views. Studio models show editor defaults and isolated slot designs with independent framing. Capped counts apply the production primitive rules. Do not add these to the baked counts. Each GLB pose is measured independently from its indexed mesh primitives.</p>
 <p class="smalltext">Source PNGs are compared by decoded image digest. Identical pixels can match multiple files. Generated maps are recorded separately. GLB views retain embedded dimensions and byte counts. Studio and texture thumbnails show shape and pattern. Use the full gameplay images to judge final material response.</p>
 <p class="file utils">scripts/themes/theme_roster.gd · tests/prototype_appearance_fixture.gd · scripts/endless/visual_detail.gd · scripts/endless/geometry_bake.gd · data/acts/Authored/</p></div></div></section>`)
}

function showFrame(i){
 current=(i+gallery.length)%gallery.length;
 const b=gallery[current],source=b.dataset.img;
 el('picture').src=media(source);el('picture').alt=b.dataset.label;
 el('caption').textContent=b.dataset.label;el('pos').textContent=(current+1)+' / '+gallery.length;
 el('stage').classList.remove('zoom');el('zoom').textContent='Zoom';el('stage').scrollTo(0,0);
}
function openLab(b){
 focusBack=b;gallery=$$('#main [data-img]').filter(x=>!x.closest('[hidden]')&&x.getClientRects().length);
 if(!gallery.includes(b))gallery=[b];
 el('lab').classList.add('open');$('header').inert=el('main').inert=true;document.body.style.overflow='hidden';showFrame(gallery.indexOf(b));el('close').focus()
}
function closeLab(){
 if(!el('lab').classList.contains('open'))return;
 el('lab').classList.remove('open');$('header').inert=el('main').inert=false;document.body.style.overflow='';el('picture').removeAttribute('src');focusBack?.focus({preventScroll:true});gallery=[];focusBack=null;
}
el('previous').onclick=()=>showFrame(current-1);
el('next').onclick=()=>showFrame(current+1);
el('close').onclick=closeLab;
el('stage').onclick=e=>{if(e.target===el('stage'))closeLab()};
el('picture').onclick=el('zoom').onclick=()=>el('zoom').textContent=el('stage').classList.toggle('zoom')?'Fit':'Zoom';
el('light').onclick=()=>el('stage').classList.toggle('light');
document.addEventListener('keydown',e=>{
 if(!el('lab').classList.contains('open'))return;
 if(e.key==='Escape')closeLab();
 if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();showFrame(current+(e.key==='ArrowRight'?1:-1))}
 if(e.key==='Tab'&&(e.shiftKey&&document.activeElement===el('light')||!e.shiftKey&&document.activeElement===el('next'))){e.preventDefault();el(e.shiftKey?'next':'light').focus()}
});
document.addEventListener('click',e=>{
 const b=e.target.closest('[data-img]'),dl=e.target.closest('[data-export]');
 if(b)openLab(b);else if(dl)exportData(dl.dataset.export)
});
el('loadfile').onchange=async e=>{
 const file=e.target.files[0];if(!file)return;
 try{
  const {edition,decisions:input}=JSON.parse(await file.text());
  if(edition!==1||!input||typeof input!=='object'||Array.isArray(input))throw Error();
  let incoming={}
  for(let [k,v] of pairs(input)){
   if(!ids.includes(k)||!statuses.includes(v.choice)||typeof v.text!=='string')throw Error()
   incoming[k]={choice:v.choice,text:v.text}
  }
  if(Object.keys(incoming).some(k=>decisions[k]&&JSON.stringify(incoming[k])!==JSON.stringify(decisions[k]))&&!confirm('Replace overlapping decisions with the ones in this file?'))return;
  Object.assign(decisions,incoming);save();route();el('saveState').textContent='Loaded '+Object.keys(incoming).length+' decisions. Save to a file to keep a portable copy.'
 }catch(err){alert('Choose a decisions JSON file exported from this review.')}finally{e.target.value=''}
};
function route(){
 closeLab();
 let [page,...args]=location.hash.slice(1).split('/');
 let handlers={zones,zone,compare:comparePage,acts,props:decor,kit,people,trials,tex:textures,review,evidence};
 if(!Object.hasOwn(handlers,page))page='zones';
 const active=['zone','compare'].includes(page)?'zones':page;
 el('tabs').innerHTML=pairs(nav).map(([k,v])=>'<a href="#'+k+'" '+(active==k?'class="here" aria-current="page"':'')+'>'+v+'</a>').join('');
 let [a,v,b,w,side]=args;
 if(['zone','kit','acts'].includes(page)&&!ids.includes(a))args=['green_hill'];
 if(page==='zone'&&ids.includes(a))args=[a,z[a].variants.some(q=>q.id===v)?v:'default',b==='edge'?'edge':'serve'];
 if(page==='compare'&&(!ids.includes(a)||!ids.includes(b)||!z[a].variants.some(q=>q.id==v)||!z[b].variants.some(q=>q.id==w)))args=[];
 window.scrollTo(0,0);counter();handlers[page](...args);document.title=($('h1')?.textContent||'Art review')+' · Spinball Runners';
 $('#tabs .here').scrollIntoView({block:'nearest',inline:'nearest'});
 if(page==='zone'&&b==='layers')el('layers').scrollIntoView();
}
window.onhashchange=route;
route();
