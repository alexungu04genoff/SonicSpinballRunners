// Compare recorded button shifts on one 120 Hz clock. Never synthesize a pose or a collision.
(() => {
  const hz = 120;
  const css = `
  .bf {--accent:#5eecdf;--line:#2c4662;--muted:#aac0dc;--base:#0a1525;--card:#111f33;
    color:#f0f7ff;font:14px/1.45 "Segoe UI",sans-serif;font-variant-numeric:tabular-nums;min-width:0}
  .bf * {box-sizing:border-box}
  .bf .bf-flex {display:flex;align-items:center;gap:8px;flex-wrap:wrap}
  .bf .bf-edge {justify-content:space-between}
  .bf .bf-label {font:700 11px/1.45 Consolas,monospace;text-transform:uppercase;letter-spacing:.055em}
  .bf .bf-muted {color:var(--muted);font-size:13px}
  .bf .bf-good {color:#5eecdf}
  .bf .bf-lead {padding:0 0 14px}
  .bf h2,.bf h3,.bf p {margin:0;color:inherit}
  .bf h2 {font:800 clamp(21px,2.4vw,27px)/1.2 "Segoe UI",sans-serif;letter-spacing:-.03em}
  .bf h3 {font-size:16px;margin-bottom:7px;letter-spacing:-.01em}
  .bf .bf-meta {margin:6px 0 0}
  .bf button,.bf select {border:1px solid #35516e;border-radius:8px;min-height:34px;padding:7px 10px;
    background:#152a44;color:inherit;font:600 13px/1.25 "Segoe UI",sans-serif;white-space:nowrap;cursor:pointer;box-shadow:none}
  .bf select {width:auto;min-width:0;max-width:100%;text-overflow:ellipsis;color-scheme:dark;padding-right:24px}
  .bf button:enabled:hover,.bf select:hover,.bf [aria-pressed=true] {border-color:var(--accent);color:var(--accent)}
  .bf button:disabled {opacity:.55;cursor:default}
  .bf button:focus-visible,.bf input:focus-visible,.bf select:focus-visible {outline:2px solid #ffcf65;outline-offset:3px}
  .bf .bf-box {min-width:0;background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px}
  .bf .bf-track {display:flex;align-items:center;gap:13px}
  .bf .bf-rail {position:relative;flex:1 1 80px;min-width:0;padding:13px 0;--knob:14px}
  .bf .bf-marks {position:absolute;inset:0 calc(var(--knob)/2);pointer-events:none}
  .bf .bf-mark {position:absolute;top:3px;bottom:3px;width:2px;background:var(--flag);border-radius:2px}
  .bf .bf-mark:before {position:absolute;content:"";top:0;left:-3px;border-top:6px solid var(--flag);border-inline:4px solid transparent}
  .bf .bf-other {--flag:var(--accent);top:18px;transform:rotate(180deg)}
  .bf .bf-ref {--flag:#ffcf65;bottom:18px}
  .bf .bf-rail input {margin:0;position:relative;display:block;width:100%;height:8px;cursor:pointer;
    background:transparent;padding:0;accent-color:#e4f1ff;box-shadow:none;border:0}
  .bf .bf-clock {text-align:right;font:700 14px/1.14 Consolas,monospace;min-width:106px}
  .bf .bf-clock small {font-size:12px;display:block;color:var(--muted);margin-top:4px}
  .bf .bf-jog {gap:5px}
  .bf .bf-jog button {min-width:34px}
  .bf button.bf-play,.bf button.bf-play:hover {min-width:75px;background:#5eecdf;color:#051926;border-color:#5eecdf}
  .bf .bf-pair {display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin-top:8px}
  .bf .bf-pane {padding:0;overflow:hidden;border-color:color-mix(in srgb,var(--accent),var(--card) 50%)}
  .bf .bf-head,.bf .bf-foot {padding:9px 13px}
  .bf .bf-head {color:var(--accent);border-bottom:1px solid var(--line)}
  .bf .bf-head strong {font:700 15px/1.3 "Segoe UI",sans-serif}
  .bf .bf-head button {font:600 12px/1.2 Consolas,monospace;min-height:26px;padding:4px 8px;color:inherit}
  .bf .bf-head button.bf-now {color:#071525;background:var(--accent)}
  .bf canvas {display:block;width:100%;background:#071221}
  .bf .bf-pane canvas {height:clamp(182px,27vw,350px)}
  .bf .bf-ribbon {padding:8px 12px 6px;border-top:1px solid var(--line);font:11px/1.2 Consolas,monospace;color:var(--muted)}
  .bf .bf-pulses {display:grid;grid-template-columns:repeat(37,1fr);gap:1px;margin-bottom:5px}
  .bf .bf-pulses i {background:#29425e;height:9px}
  .bf .bf-pulses i.bf-held {background:var(--accent)}
  .bf .bf-pulses i:nth-child(19) {box-shadow:0 -3px #ffcf65}
  .bf .bf-pulses i.bf-now {outline:1px solid white;outline-offset:1px;z-index:1}
  .bf .bf-foot {display:grid;gap:6px;border-top:1px solid var(--line)}
  .bf .bf-score {font:700 17px/1.2 Consolas,monospace;color:#f0f7ff}
  .bf .bf-data {font:13px/1.3 Consolas,monospace}
  .bf .bf-key {font:700 13px/1.25 Consolas,monospace;text-align:center;border-radius:5px;
    color:#b9c9de;border:1px solid #455b77;width:30px;padding:3px 4px;display:inline-block}
  .bf .bf-on {color:#061422;background:var(--accent);border-color:var(--accent)}
  .bf .bf-keyline {display:flex;gap:4px}
  .bf .bf-info {margin:11px 0 7px}
  .bf .bf-cards {display:grid;grid-template-columns:repeat(var(--count),minmax(0,1fr));gap:7px}
  .bf .bf-thumb {padding:0 0 6px;overflow:hidden;border-radius:10px;display:grid;gap:4px;min-width:0;
    background:#0d1d32;align-content:space-between;font:700 13px/1.4 Consolas,monospace;color:#bdd2e8}
  .bf .bf-thumb span {padding-top:6px}
  .bf .bf-thumb canvas {aspect-ratio:1.55;max-height:150px}
  .bf .bf-thumb small {font-size:11px;font-weight:400}
  .bf .bf-thumb[aria-pressed=true] {border-color:var(--accent);color:var(--accent);box-shadow:inset 0 0 0 1px var(--accent)}
  .bf .bf-source {color:#ffcf65;opacity:1!important;cursor:default}
  .bf .bf-notes {margin-top:13px}
  .bf .bf-scroll {overflow-x:auto;margin:8px 0 12px}
  .bf table {font-size:13px;width:100%;border-collapse:collapse;white-space:nowrap}
  .bf th,.bf td {text-align:right;border-bottom:1px solid var(--line);padding:7px}
  .bf th {font:600 12px/1.3 "Segoe UI",sans-serif;color:var(--muted)}
  .bf th:first-child,.bf td:first-child {text-align:left}
  .bf tr.bf-current {background:#12373e}
  .bf td button {border:0;background:transparent;color:var(--accent);padding:0;min-height:23px}
  .bf .bf-details {margin-top:7px;color:var(--muted);font-size:13px}
  .bf .bf-details summary {cursor:pointer;color:#d9e8ff}
  .bf .bf-details p {margin:6px 0}
  @media(max-width:850px) {
    .bf .bf-box:not(.bf-pane) {padding:10px}
    .bf .bf-head,.bf .bf-foot {padding:8px}
    .bf .bf-cards {gap:5px}
    .bf .bf-thumb {font-size:12px}
    .bf .bf-thumb canvas {aspect-ratio:1}
    .bf .bf-pair {gap:6px}
  }
  @media(max-width:620px) {
    .bf .bf-cards {grid-template-columns:repeat(4,minmax(0,1fr))}
    .bf .bf-thumb {gap:2px}
    .bf .bf-thumb canvas {aspect-ratio:1.5}
    .bf .bf-jog button {padding:6px 8px}
    .bf .bf-head strong,.bf .bf-score {font-size:14px}
    .bf .bf-foot .bf-flex {gap:5px}
    .bf .bf-head button,.bf .bf-foot .bf-muted,.bf .bf-data {font-size:11px}
    .bf .bf-key {width:23px}
    .bf .bf-track {gap:8px}
    .bf .bf-info {font-size:12px}
    .bf .bf-clock {min-width:88px;font-size:12px}
    .bf .bf-head,.bf .bf-foot>.bf-flex {flex-direction:column;align-items:flex-start}
    .bf .bf-foot>.bf-flex:first-child {gap:3px}
    .bf .bf-foot>.bf-flex:last-child {display:grid;grid-template-columns:auto 1fr}
    .bf .bf-status {grid-column:1/-1}
    .bf .bf-label {font-size:10px}
    .bf .bf-lead select {flex:0 0 100%}
    .bf .bf-ribbon {font-size:10px;padding-inline:8px}
  }`;

  const escape = value => String(value).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
  const number = n => n.toLocaleString("en-US");
  const sign = n => n < 0 ? "−" : n > 0 ? "+" : "";
  const shift = ms => sign(ms) + Math.abs(ms) + " ms";
  const delta = ticks => shift(Math.round(ticks * 10000 / hz) / 10);
  const title = s => s ? s[0].toUpperCase()+s.slice(1) : "";
  const endLabel = b => b.cleared ? "Goal reached" : b.outcome === "defeat" ? "Out of Balls" :
    b.outcome === "stall" ? "Stall" : "Clip end";

  // Take the last recorded state at or before a clock tick. Short branches hold their final pose.
  function sample(frames, tick) {
    if (tick < frames.length && frames[tick]?.[0] === tick) return tick;
    let lo = 0, hi = frames.length;
    while (lo + 1 < hi) {
      const mid = (lo + hi) >> 1;
      if (frames[mid][0] <= tick) lo = mid;
      else hi = mid;
    }
    return lo;
  }

  function drawing(canvas, trace) {
    const {width, height, pads, objects, frames, walls, goal, radius} = trace;
    const ctx = canvas.getContext("2d");
    const terrain = new Path2D();
    for (const wall of walls) {
      if (!wall.length) continue;
      terrain.moveTo(...wall[0]);
      for (let i=1;i<wall.length;i++) terrain.lineTo(...wall[i]);
    }
    function disk(x,y,r,color,stroke=0) {
      ctx.beginPath();
      ctx.arc(x,y,r,0,Math.PI*2);
      if (stroke) {ctx.lineWidth=stroke;ctx.strokeStyle=color;ctx.stroke()}
      else {ctx.fillStyle=color;ctx.fill()}
    }
    function line(x1,y1,x2,y2,w,color) {
      ctx.beginPath();
      ctx.moveTo(x1,y1);
      ctx.lineTo(x2,y2);
      ctx.lineWidth=w;ctx.strokeStyle=color;ctx.stroke();
    }
    function resize() {
      const dpr = Math.min(2,window.devicePixelRatio || 1);
      const w = Math.round(canvas.clientWidth*dpr), h = Math.round(canvas.clientHeight*dpr);
      if (w && h && (canvas.width!==w || canvas.height!==h)) {
        canvas.width=w;canvas.height=h;
      }
    }
    function draw(index, color, focus) {
      const f=frames[index], w=canvas.width, h=canvas.height;
      const [cx,cy,sx,sy] = focus || [width/2,height/2,width+10,height+10];
      const scale = Math.min(w/sx,h/sy);
      const pixel = 1/scale;
      ctx.setTransform(1,0,0,1,0,0);
      ctx.clearRect(0,0,w,h);
      ctx.setTransform(scale,0,0,scale,w/2-cx*scale,h/2-cy*scale);
      ctx.lineCap=ctx.lineJoin="round";
      ctx.save();
      ctx.strokeStyle="#162a41";
      ctx.lineWidth=pixel;
      ctx.beginPath();
      for(let x=0;x<=width;x+=50) {ctx.moveTo(x,0);ctx.lineTo(x,height)}
      for(let y=0;y<=height;y+=50) {ctx.moveTo(0,y);ctx.lineTo(width,y)}
      ctx.stroke();
      ctx.restore();
      ctx.strokeStyle="#385a7b";
      ctx.lineWidth=Math.max(5,1.8*pixel);
      ctx.stroke(terrain);
      ctx.strokeStyle="#81a6c2";
      ctx.lineWidth=Math.max(1.7,.75*pixel);
      ctx.stroke(terrain);
      for (const [kind,x,y,r] of objects) {
        if (kind.endsWith("_flipper") || ["ring","moving_bumper","buzz_bomber"].includes(kind)) continue;
        if(kind==="round_bumper" && r>0) {
          disk(x,y,r,"#293053");
          disk(x,y,r,"#a996ed",Math.max(2,pixel));
          disk(x,y,r*.54,"#69599f",Math.max(1.25,pixel));
        } else disk(x,y,4.5,"#a58cdd");
      }
      disk(...goal,f[9]?"#ffcf65":"#48607e",Math.max(4,pixel*1.35));
      disk(goal[0],goal[1],goal[2]*.86,f[9]?"#9e7c42":"#273c53",Math.max(1.5,pixel));
      pads.forEach(([x,y,,r], n) => {
        const tx=f[13+2*n], ty=f[14+2*n];
        const displaced=tx!==frames[0][13+2*n] || ty!==frames[0][14+2*n];
        line(x,y,tx,ty,Math.max(2*r+3,4*pixel),"#1c3551");
        line(x,y,tx,ty,Math.max(2*r,2.4*pixel),displaced?color:"#8fcaff");
        disk(x,y,Math.max(2,r*.76),"#233d60");
      });
      if(f[10]) return;
      // Dots are past observations. Break the trail on a new Ball or transfer.
      for(let i=index-1;i>=0;i--) {
        const p=frames[i], lag=f[0]-p[0];
        if(lag>24 || p[10] || p[8]!==f[8]) break;
        if(lag%2) continue;
        const t=1-lag/26;
        ctx.globalAlpha=.13+.63*t;
        disk(p[1],p[2],Math.max(radius*.84,pixel*1.5)*t,color);
      }
      ctx.globalAlpha=1;
      const halo=Math.max(radius*1.8,4*pixel);
      disk(f[1],f[2],halo,color+"33");
      disk(f[1],f[2],halo,color,Math.max(.7,pixel));
      disk(f[1],f[2],radius,color);
      disk(f[1],f[2],.55*radius,"#ffffff");
    }
    return {draw,resize};
  }

  window.mountWings = function mountWings(root, studies) {
    // Keep failed or incomplete checks out of the side-by-side comparison.
    const usable = study => study.branches.filter(b=>b.verified===true && b.trace?.frames?.length);
    const cases=(studies||[]).filter(s=>usable(s).length>1 && usable(s).some(b=>b.ms===0));
    const omitted=(studies||[]).reduce((n,s)=>n+s.branches.length-(cases.includes(s)?usable(s).length:0),0);
    root.innerHTML=`<section class="bf"><style>${css}</style>
      <div class="bf-flex bf-edge bf-lead"><h2>The Butterfly Effect</h2>
      ${cases.length>1 ? `<select aria-label="Recorded decision">${cases.map((s,i)=>`<option value="${i}">${escape(s.title)}</option>`).join("")}</select>`:""}</div>
      ${omitted?`<p class="bf-muted">Excluded ${omitted} recordings without a complete verified pair.</p>`:""}
      <div class="bf-content"></div></section>`;
    const host=root.querySelector(".bf-content");
    if (!cases.length) {
      host.textContent="No verified pair of recordings is available in this report.";
      return;
    }
    let destroy;
    const selector=root.querySelector(".bf-lead select");
    if (selector) selector.onchange=()=>start(cases[+selector.value]);
    function start(study) {
      destroy?.();
      const branches=usable(study).sort((a,b)=>a.ms-b.ms);
      const base=branches.find(b=>b.ms===0), t0=study.tick;
      const at=(b,t)=>b.trace.frames[sample(b.trace.frames,t)];
      const final=b=>b.trace.frames.at(-1);
      const last=Math.max(...branches.map(b=>final(b)[0]));
      // Tick T records state after the preceding button sample and before command T.
      const before=branches[0].tick;
      const startAt=Math.max(0,t0-54);
      const split=b=>b.trace.frames.find(f=>{
        if(f[0]<Math.min(b.tick,t0)||f[0]>final(base)[0]) return false;
        const g=at(base,f[0]);
        return f[0]===g[0]&&!f[10]&&!g[10]&&(f[1]!==g[1]||f[2]!==g[2]);
      })?.[0];
      const shot=b=>b.trace.frames.find(f=>f[0]>before && f[11]>at(b,before)[11])?.[0];
      const index=branches.map(b=>({b,split:split(b),shot:shot(b)}));
      // Prefer a small shift with a visibly different result. All verified offsets remain selectable.
      const ranking=b=>1000*Math.abs(b.drains-base.drains)+500*Number(b.cleared!==base.cleared)
        +200*Number((shot(b)<=t0+36)!==(shot(base)<=t0+36))
        +100*Number(final(b)[11]!==final(base)[11])+50*Number(split(b)!=null)-Math.abs(b.ms)/10;
      let chosen=branches.filter(b=>b.ms!==0).sort((a,b)=>ranking(b)-ranking(a))[0];
      const colors=b=>b===base?"#ffcf65":b.ms<0?"#5eecdf":"#c3a6ff";
      const pane=side=>`<div class="bf-pane bf-box" data-pane="${side}">
        <div class="bf-head bf-flex bf-edge"><strong></strong><button type="button" title="Seek to command tick"></button></div>
        <canvas aria-label="${side} motion recording"></canvas>
        <div class="bf-ribbon"><div class="bf-pulses"></div><div class="bf-flex bf-edge">
          <span>−150</span><span>0</span><span>+150 ms</span></div></div>
        <div class="bf-foot"><div class="bf-flex bf-edge"><span class="bf-score"></span><span class="bf-data"></span></div>
          <div class="bf-flex bf-edge"><div class="bf-keyline"><span class="bf-key">L</span><span class="bf-key">R</span></div>
          <span class="bf-steer bf-muted"></span><span class="bf-status bf-muted"></span></div></div></div>`;
      const studyLabel=[title(study.profile),title(study.character),study.config,`Seed ${study.seed}`,
        study.board?`Board ${study.board}`:"",`${title(study.side)} flipper`].filter(Boolean).join(" · ");
      host.innerHTML=`<div class="bf-box">
        <div class="bf-flex bf-edge"><strong>${escape(study.title)}</strong>
          <span class="bf-label bf-good">${branches.length} verified recordings · 120 Hz</span></div>
        <p class="bf-meta bf-muted">${escape(studyLabel)}. One shifted flipper pulse. Every other command stays on its recorded tick.</p>
        <div class="bf-pair">${pane("Original")}${pane("Alternative")}</div>
        <div class="bf-track">
          <div class="bf-rail"><div class="bf-marks"><i class="bf-mark bf-ref"></i><i class="bf-mark bf-other"></i></div>
            <input type="range" min="0" max="${last}" step="1" aria-label="Recording tick"></div>
          <div class="bf-clock"><span></span><small></small></div>
        </div>
        <div class="bf-flex bf-edge">
          <div class="bf-flex bf-jog">
            <button type="button" class="bf-play">Play</button>
            <select aria-label="Playback speed">${[.125,.25,.5,1,2].map(n=>`<option value="${n}" ${n===.25?"selected":""}>${n}×</option>`).join("")}</select>
            <button type="button" class="bf-back" aria-label="Previous tick">−1</button>
            <button type="button" class="bf-next" aria-label="Next tick">+1</button>
          </div>
          <div class="bf-flex bf-jog">
            <button type="button" class="bf-cue">Lead-in</button><button type="button" class="bf-split">First split</button>
            <button type="button" class="bf-finish">End</button><button type="button" class="bf-follow" aria-pressed="true">Follow Balls</button>
          </div>
        </div>
        <p class="bf-info bf-muted">Select a recording to compare with the original. The strips show the ${escape(study.side)} button around the original press. Each colored block is one held tick. L and R show the state after the preceding command.</p>
        <div class="bf-cards" style="--count:${branches.length}">
          ${branches.map((b,i)=>`<button type="button" data-alt="${i}" style="--accent:${colors(b)}"
            class="bf-thumb ${b===base?"bf-source":""}" ${b===base?"disabled":""}>
            <span>${b===base?"Original":shift(b.ms)}</span><canvas aria-hidden="true"></canvas><small></small></button>`).join("")}
        </div>
      </div>
      <div class="bf-notes bf-box"><h3>What changed?</h3>
        <p class="bf-muted bf-summary"></p>
        <div class="bf-scroll"><table>
          <thead><tr><th>Press shift</th><th>Command tick</th><th>Matched prefix</th><th>First split</th>
            <th>Next shot</th><th>All shots</th><th>Drains</th><th>Retries</th><th>Score</th><th>End tick</th><th>Result</th></tr></thead>
          <tbody>${index.map(({b,shot,split},i)=>`<tr>
            <td>${b===base?'<b style="color:#ffcf65">Original</b>':`<button type="button" data-alt="${i}">${shift(b.ms)}</button>`}</td>
            <td>${number(b.tick)}</td><td>${number(b.prefix)} ticks</td>
            <td>${split==null?"—":delta(split-t0)}</td><td>${shot==null?"—":delta(shot-t0)}</td>
            <td>${final(b)[11]}</td><td>${b.drains}</td><td>${b.retries}</td><td>${number(final(b)[3])}</td>
            <td>${number(final(b)[0])}</td><td>${endLabel(b)}</td></tr>`).join("")}</tbody>
        </table></div>
        <p class="bf-muted">Times are relative to the original press. First split marks the first differing recorded Ball position in comparable frames. Next shot counts from the earliest branch command. Dashes indicate no observed event. Totals cover each recording through its own end.</p>
        <details class="bf-details"><summary>Verification and viewing limits</summary>
          <p>Each replay starts at tick zero. The game state matched the reference up to the first changed input. The controller never replans. If a trajectory changes, later inputs may become badly timed.</p>
          <p>All panels use the same clock. A shorter recording freezes at its final tick. The two large views share a camera. Turn off Follow Balls for the full Board. Dots are past positions. A flipper changes color when its recorded tip moves away from its starting pose. Static geometry is schematic. Moving obstacles and Rings are omitted.</p>
        </details>
      </div>`;

      const get=s=>host.querySelector(s), find=s=>Array.from(host.querySelectorAll(s));
      const scrub=get("input"), speed=get("select"), play=get(".bf-play"), follow=get(".bf-follow");
      const thumbs=find(".bf-thumb"), rows=find("tbody tr");
      const mini=thumbs.map((el,i)=>drawing(el.querySelector("canvas"),branches[i].trace));
      let big=[], animation=0, tick=startAt, elapsed=0, previous=0;
      const resize=()=>[...mini,...big].forEach(view=>view.resize());
      function fit() {
        if(follow.ariaPressed!=="true") return null;
        const a=at(base,tick), b=at(chosen,tick);
        return [(a[1]+b[1])/2,(a[2]+b[2])/2,Math.max(205,Math.abs(a[1]-b[1])+110),Math.max(144,Math.abs(a[2]-b[2])+100)];
      }
      function paint() {
        const focus=fit();
        scrub.value=tick;
        scrub.setAttribute("aria-valuetext",`Tick ${tick}, ${delta(tick-t0)}`);
        get(".bf-clock span").textContent=delta(tick-t0);
        get(".bf-clock small").textContent="Tick "+number(tick);
        play.textContent=animation?"Pause":tick===last?"Replay":"Play";
        get(".bf-back").disabled=tick===0;
        get(".bf-next").disabled=tick===last;
        branches.forEach((b,i)=>{
          const index=sample(b.trace.frames,tick), f=b.trace.frames[index];
          const stopped=tick>=final(b)[0];
          const status=stopped?endLabel(b):f[10]?"Transfer":f[9]?"Goal lit":`Ball ${f[8]}`;
          mini[i].draw(index,colors(b));
          thumbs[i].querySelector("small").textContent=stopped?status:`${number(f[3])} · ×${f[4]}`;
          if(b!==base && b!==chosen) return;
          const n=b===base?0:1, pane=panes[n];
          big[n].draw(index,colors(b),focus);
          pane.querySelector("button").classList.toggle("bf-now",tick===b.tick);
          pane.querySelector(".bf-pulses .bf-now")?.classList.remove("bf-now");
          pane.querySelector(".bf-pulses").children[tick-t0+18]?.classList.add("bf-now");
          const score=number(f[3]), shots=f[11];
          pane.querySelector(".bf-score").textContent=`${score} · ×${f[4]}`;
          pane.querySelector(".bf-data").textContent=`${shots} shot${shots===1?"":"s"} · ${f[12]} Special${f[12]===1?"":"s"}`;
          pane.querySelector(".bf-status").textContent=status;
          pane.querySelector(".bf-steer").textContent=f[5]?`Steer ${f[5]>0?"R":"L"} ${Math.round(Math.abs(f[5])*100)}%`:"Neutral";
          pane.querySelectorAll(".bf-key").forEach((el,k)=>el.classList.toggle("bf-on",!!f[6+k]));
        });
      }
      function stop() {
        if(animation) cancelAnimationFrame(animation);
        animation=0;
      }
      function seek(t) {
        stop();
        tick=Math.min(last,Math.max(0,t));
        paint();
      }
      function step(now) {
        if(!host.isConnected || !play.isConnected) return cleanup();
        elapsed+=Math.max(0,now-previous)*hz/1000*Number(speed.value);
        previous=now;
        if(elapsed>=last) return seek(last);
        animation=requestAnimationFrame(step);
        if(tick!==Math.floor(elapsed)) {tick=Math.floor(elapsed);paint()}
      }
      const panes=find(".bf-pane");
      function compare(b) {
        chosen=b;
        host.parentElement.style.setProperty("--accent",colors(b));
        big=[base,b].map((r,n)=>{
          const el=panes[n], button=el.querySelector("button");
          el.style.setProperty("--accent",colors(r));
          el.querySelector("strong").textContent=n?`${Math.abs(r.ms)} ms ${r.ms<0?"earlier":"later"}`:"Original";
          button.textContent=`Press · ${number(r.tick)}`;
          button.onclick=()=>seek(r.tick);
          const held=study.side==="left"?6:7;
          el.querySelector(".bf-pulses").innerHTML=Array.from({length:37},(_,j)=>{
            const t=t0+j-18, f=at(r,t);
            if(f[0]!==t) return "<i style='visibility:hidden'></i>";
            return `<i class="${f[held]?"bf-held":""}" title="${delta(t-t0)} · Tick ${t} · ${f[held]?"Held":"Released"}"></i>`;
          }).join("");
          return drawing(el.querySelector("canvas"),r.trace);
        });
        thumbs.forEach((el,i)=>{
          const current=b===branches[i];
          if(branches[i]!==base) el.setAttribute("aria-pressed",String(current));
          rows[i].classList.toggle("bf-current",current);
        });
        get(".bf-ref").style.left=(t0/last*100)+"%";
        get(".bf-other").style.left=(b.tick/last*100)+"%";
        const t=split(b), button=get(".bf-split");
        button.disabled=t==null;
        button.onclick=()=>seek(t);
        const until=Math.min(final(b)[0],final(base)[0]);
        const describe=r=>{
          const f=at(r,until), n=f[11]-at(r,before)[11];
          return `${n} shot${n===1?"":"s"} and ${number(f[3]-at(r,before)[3])} points`;
        };
        get(".bf-summary").textContent=`Through tick ${number(until)}, the original recorded ${describe(base)} from the start of the timing window. The ${shift(b.ms)} branch recorded ${describe(b)} over the same interval.`;
        resize();
        paint();
      }
      play.onclick=()=>{
        if(animation) return seek(tick);
        if(tick===last) tick=startAt;
        previous=performance.now();elapsed=tick;
        animation=requestAnimationFrame(step);
        paint();
      };
      get(".bf-back").onclick=()=>seek(tick-1);
      get(".bf-next").onclick=()=>seek(tick+1);
      get(".bf-cue").onclick=()=>seek(startAt);
      get(".bf-finish").onclick=()=>seek(last);
      scrub.oninput=()=>seek(+scrub.value);
      follow.onclick=()=>{follow.ariaPressed=String(follow.ariaPressed!=="true");paint()};
      find("[data-alt]:enabled").forEach(el=>el.onclick=()=>compare(branches[+el.dataset.alt]));
      const observer=new ResizeObserver(()=>{
        if(!host.isConnected || !play.isConnected) return cleanup();
        resize();paint();
      });
      const cleanup=()=>{stop();observer.disconnect()};
      destroy=cleanup;
      compare(chosen);
      observer.observe(host);
    }
    start(cases[0]);
  };
})();
