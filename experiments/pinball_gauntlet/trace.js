// Plot recorded ticks only. A trail of dots avoids inferring collision paths between samples.
window.showTrace = function showTrace(trace) {
  const {frames, width, height, pads, goal, walls, objects, radius} = trace;
  const last = frames.length - 1;
  const dialog = document.createElement("dialog");
  dialog.id = "pg-trace";
  dialog.setAttribute("aria-labelledby", "pg-trace-title");
  dialog.innerHTML = `
    <style>
      #pg-trace {box-sizing:border-box;width:min(790px,96vw);max-height:94dvh;padding:18px;margin:auto;
        background:#0b152a;color:#ecf6ff;border:1px solid #34516e;border-radius:20px;
        color-scheme:dark;font:14px/1.45 system-ui,sans-serif;font-variant-numeric:tabular-nums}
      #pg-trace::backdrop {background:#020814d9}
      #pg-trace .tr-row {display:flex;align-items:center;gap:10px;justify-content:space-between}
      #pg-trace-title {font-size:20px;font-weight:800;letter-spacing:-.03em}
      #pg-trace .tr-body {display:grid;grid-template-columns:1fr 190px;gap:16px;margin:14px 0}
      #pg-trace .tr-field {background:#050d1e;border:1px solid #273c56;border-radius:12px;display:grid;place-items:center}
      #pg-trace canvas {display:block;width:100%;height:clamp(240px,min(55dvh,94dvh - 260px),520px);object-fit:contain}
      #pg-trace .tr-data {display:grid;gap:9px;align-content:center}
      #pg-trace .tr-score {font-size:30px;font-weight:800;color:#ffcc65;line-height:1.15}
      #pg-trace .tr-muted {color:#a6bad2;font-size:12px}
      #pg-trace .tr-key {flex:1;text-align:center;padding:5px;border:1px solid #34516e;border-radius:6px;color:#a6bad2}
      #pg-trace .tr-key.on {background:#5ae8ed;color:#071124}
      #pg-trace .tr-state {color:#ffcc65;font-weight:700}
      #pg-trace button,#pg-trace select {background:#152844;border:1px solid #34516e;border-radius:8px;
        font:600 13px/1.2 system-ui,sans-serif;color:inherit;padding:9px 11px;cursor:pointer;min-height:36px}
      #pg-trace button:enabled:hover,#pg-trace select:hover {border-color:#5ae8ed}
      #pg-trace button:disabled {opacity:.5;cursor:default}
      #pg-trace .tr-play {width:77px;background:#5ae8ed;color:#081427}
      #pg-trace input {flex:1;min-width:40px;accent-color:#5ae8ed;cursor:pointer}
      #pg-trace .tr-skip {display:flex;flex-wrap:wrap;gap:7px;margin:10px 0}
      @media(max-width:620px) {
        #pg-trace {padding:12px}
        #pg-trace .tr-body {grid-template-columns:100%;gap:8px}
        #pg-trace canvas {height:clamp(200px,min(40dvh,94dvh - 427px),410px)}
        #pg-trace .tr-data {grid-template-columns:1fr 1fr;gap:4px 16px;font-size:12px}
        #pg-trace .tr-points {grid-column:1/-1;display:flex;align-items:center;gap:8px}
        #pg-trace .tr-score {font-size:22px}
        #pg-trace .tr-row {gap:5px;flex-wrap:wrap}
        #pg-trace .tr-clock {width:100%;text-align:right}
      }
    </style>
    <div class="tr-row">
      <div><div id="pg-trace-title"></div><div class="tr-muted tr-meta"></div></div>
      <button class="tr-close" type="button" autofocus>Close</button>
    </div>
    <div class="tr-body">
      <div class="tr-field"><canvas aria-label="Recorded Ball positions and flipper poses on a schematic Board"></canvas></div>
      <div class="tr-data">
        <div class="tr-points">
          <div class="tr-muted">SCORE</div><div class="tr-score"></div>
          <div class="tr-muted tr-target"></div>
        </div>
        <div class="tr-row">Combo <b class="tr-tier"></b></div>
        <div class="tr-row">Ball <b class="tr-ball"></b></div>
        <div class="tr-row">Flipper shots <b class="tr-shots"></b></div>
        <div class="tr-row">Specials <b class="tr-specials"></b></div>
        <div class="tr-row">Steer <b class="tr-steer"></b></div>
        <div class="tr-row"><div class="tr-key tr-l">L</div><div class="tr-key tr-r">R</div></div>
        <div class="tr-state"></div>
      </div>
    </div>
    <div class="tr-row">
      <button class="tr-play" type="button"></button>
      <input type="range" min="0" step="1" value="0" aria-label="Recorded sample">
      <select aria-label="Playback speed"><option value=".25">¼×</option><option value=".5">½×</option>
        <option value="1" selected>1×</option><option value="2">2×</option><option value="4">4×</option></select>
      <span class="tr-clock"></span>
    </div>
    <div class="tr-skip">
      <button type="button" class="tr-lit">Goal lit</button>
      <button type="button" class="tr-shot">Next shot</button>
      <button type="button" class="tr-special">Next Special</button>
      <button type="button" class="tr-stall">First stall</button>
      <button type="button" class="tr-end">Last 5 s</button>
    </div>
    <div class="tr-muted">Trial clock includes serves and transfers. Positions and inputs sampled at 12 Hz.
      Short taps may fall between samples. Purple markers show static object locations. Moving obstacles and Rings are omitted.</div>`;

  const get = selector => dialog.querySelector(selector);
  const format = number => number.toLocaleString("en-US");
  const seconds = i => (frames[i][0] / 120).toFixed(2) + " s";
  const title = text => text[0].toUpperCase() + text.slice(1);
  get("#pg-trace-title").textContent = `Board ${trace.board} · ${trace.matched ? "Matched rerun" : "Separate rerun"}`;
  get(".tr-meta").textContent = `${title(trace.character)} · ${title(trace.style)} · ${title(trace.mode)} · Seed ${trace.seed}`;
  get(".tr-target").textContent = "Target " + format(trace.target);
  const canvas = get("canvas");
  canvas.width = width * 2;
  canvas.height = height * 2;
  const ctx = canvas.getContext("2d");
  ctx.scale(2, 2);
  ctx.lineJoin = ctx.lineCap = "round";
  function circle(x, y, r, color, stroke = 0) {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    if (stroke) {
      ctx.strokeStyle = color;
      ctx.lineWidth = stroke;
      ctx.stroke();
    } else {
      ctx.fillStyle = color;
      ctx.fill();
    }
  }
  function draw(i) {
    ctx.clearRect(0, 0, width, height);
    ctx.strokeStyle = "#527a99";
    ctx.lineWidth = 3;
    for (const wall of walls) {
      ctx.beginPath();
      for (const [x, y] of wall) ctx.lineTo(x, y);
      ctx.stroke();
    }
    for (const [kind, x, y, r] of objects) {
      if (kind.endsWith("_flipper") || ["moving_bumper", "buzz_bomber", "ring"].includes(kind)) continue;
      if (kind === "round_bumper" && r > 0) {
        circle(x, y, r, "#302452");
        circle(x, y, r, "#a893ed", 3);
      } else {
        circle(x, y, 5, "#a893ed");
      }
    }
    const f = frames[i];
    for (const [tick, x, y] of trace.repeat.stalls) {
      if (f[0] >= tick - 480 && f[0] <= tick + 240) circle(x, y, radius*2.7, "#ff8f9c", 2);
    }
    circle(...goal, f[9] ? "#ffcc65" : "#6f7f9d", 6);
    pads.forEach(([x, y, , r], n) => {
      ctx.strokeStyle = "#77bae4";
      ctx.lineWidth = 2 * r;
      ctx.beginPath();
      ctx.moveTo(x, y);
      ctx.lineTo(f[13 + 2*n], f[14 + 2*n]);
      ctx.stroke();
      circle(x, y, r / 2, "#132641");
    });
    if (f[10]) return;
    for (let j = i - 1; j >= 0 && j >= i - 12; j--) {
      const prev = frames[j];
      if (prev[10] || prev[8] !== f[8]) break;
      circle(prev[1], prev[2], radius * (14 + j - i) / 18, "#5ae8ed96");
    }
    circle(f[1], f[2], radius, "#5ae8ed");
    circle(f[1], f[2], radius * .62, "#fff");
  }

  const play = get(".tr-play"), scrub = get("input"), speed = get("select");
  const lit = frames.findIndex(f => f[9]);
  const outcomes = {cleared:"Goal reached", out:"Out of Balls", limit:"Time limit"};
  let index = 0, animation = 0, elapsed = 0, start = 0;
  scrub.max = last;
  function render(i) {
    index = i;
    const [, , , score, tier, axis, left, right, ball, ready, transfer, shots, specials] = frames[i];
    scrub.value = i;
    scrub.setAttribute("aria-valuetext", seconds(i));
    get(".tr-clock").textContent = seconds(i) + " / " + seconds(last);
    get(".tr-score").textContent = format(score);
    get(".tr-tier").textContent = "×" + tier;
    // On the last drain the game increments the counter before ending the Act.
    get(".tr-ball").textContent = i === last && trace.outcome === "out" ? "None left" : ball;
    get(".tr-shots").textContent = shots;
    get(".tr-specials").textContent = specials;
    get(".tr-steer").textContent = axis ? (axis > 0 ? "R " : "L ") + Math.round(100 * Math.abs(axis)) + "%" : "Neutral";
    get(".tr-l").classList.toggle("on", !!left);
    get(".tr-r").classList.toggle("on", !!right);
    get(".tr-state").textContent = i === last ? outcomes[trace.outcome] || trace.outcome :
      transfer ? "Transfer" : ready ? "Goal lit" : "Goal locked";
    get(".tr-shot").disabled = shots >= frames[last][11];
    get(".tr-special").disabled = specials >= frames[last][12];
    play.textContent = animation ? "Pause" : i === last ? "Replay" : "Play";
    draw(i);
  }
  function pause() {
    cancelAnimationFrame(animation);
    animation = 0;
  }
  function seek(i) {
    pause();
    render(i);
  }
  function step(now) {
    elapsed += (now - start) * .12 * Number(speed.value);
    start = now;
    let i = index;
    while (i < last && frames[i + 1][0] <= elapsed) i++;
    if (i === last) pause();
    else animation = requestAnimationFrame(step);
    if (index !== i) render(i);
  }
  function toggle() {
    if (animation) return seek(index);
    const i = index === last ? 0 : index;
    elapsed = frames[i][0];
    start = performance.now();
    animation = requestAnimationFrame(step);
    render(i);
  }
  play.onclick = toggle;
  scrub.oninput = () => seek(Number(scrub.value));
  get(".tr-lit").disabled = lit < 0;
  get(".tr-lit").onclick = () => seek(lit);
  get(".tr-shot").onclick = () => seek(frames.findIndex(f => f[11] > frames[index][11]));
  get(".tr-special").onclick = () => seek(frames.findIndex(f => f[12] > frames[index][12]));
  const flag = trace.repeat.stalls[0];
  get(".tr-stall").hidden = !flag;
  if (flag) get(".tr-stall").onclick = () => seek(frames.findIndex(f => f[0] >= flag[0]));
  get(".tr-end").onclick = () => seek(frames.findIndex(f => f[0] >= frames[last][0] - 600));
  get(".tr-close").onclick = () => dialog.close();
  dialog.onclose = () => { pause(); dialog.remove(); };
  document.body.append(dialog);
  dialog.showModal();
  if (last && !matchMedia("(prefers-reduced-motion: reduce)").matches) toggle();
  else render(0);
};
