// Buddy Cards V1 fallback. A shadow root keeps the print independent of table CSS.
(() => {
  "use strict";
  const styles = `
    :host {
      display:block; position:relative; width:100%; aspect-ratio:63/88;
      container-type:inline-size; user-select:none;
    }
    .card {
      --ink:#142d49; position:absolute; inset:0; overflow:hidden; isolation:isolate;
      border-radius:4.761905% / 3.409091%; color:var(--ink); background:#fff7d9;
      box-shadow:inset 0 0 0 1.15cqw var(--ink), inset 0 0 0 2.7cqw #fffef1;
      font:800 8cqw/1.05 "Segoe UI", system-ui, sans-serif; text-align:center;
      text-transform:none; letter-spacing:normal; white-space:normal;
      transition:transform .12s ease-out;
    }
    .card * { box-sizing:border-box }
    .card::after {
      content:""; position:absolute; inset:0; pointer-events:none; opacity:var(--shine,0);
      background:linear-gradient(112deg,transparent 30%,#fff9 47%,#fff2 50%,transparent 65%) var(--tilt,50%) center/220%;
    }
    .field {
      position:absolute; inset:3cqw 3cqw auto; height:95cqw; border-radius:2.55cqw;
      background:
        repeating-conic-gradient(from 6deg at 50% 62%, #fff3 0 10deg, transparent 10deg 22.5deg),
        radial-gradient(ellipse at 50% 63%, #fffde0 4%, var(--light) 44%, var(--hue) 77%);
      box-shadow:inset 0 0 0 1cqw var(--ink);
    }
    .field::after {
      content:""; position:absolute; inset:0; border-radius:inherit;
      background:radial-gradient(#fff6 .85cqw, transparent .95cqw) 0 0/4.5cqw 4.5cqw;
      mask-image:linear-gradient(120deg, black, transparent 30% 70%,black);
    }
    .glints, .art, .bottom { position:absolute; left:50%; transform:translateX(-50%) }
    .glints { width:88cqw; top:29cqw; fill:#fffde4 }
    .art {
      display:block; max-width:none; object-fit:contain; pointer-events:none;
      filter:drop-shadow(0 1.65cqw .65cqw #0f326269);
    }
    .stat, .tag, .title, .bottom {
      display:flex; align-items:center; justify-content:center;
    }
    .stat, .tag, .title {
      position:absolute; font-family:"Segoe UI Black","Arial Black",system-ui,sans-serif;
      font-weight:900; white-space:nowrap; line-height:1;
    }
    .stat {
      top:5cqw; left:5cqw; width:29cqw; height:29cqw; font-size:21.5cqw;
      letter-spacing:-1cqw; padding:0 1cqw 1cqw 0; border-radius:50%;
      background:linear-gradient(#fffdf2,#fff2a1);
      box-shadow:0 1cqw 0 #142d4988, inset 0 0 0 1.65cqw var(--ink),
        inset 0 .7cqw 0 2.4cqw #fff9d5, inset 0 -.5cqw 0 3.8cqw #ffb930;
    }
    .tag {
      top:6cqw; right:6cqw; padding:2cqw 4cqw; gap:1.75cqw;
      color:white; background:var(--hue); border-radius:12cqw; font-size:9cqw;
      border:1.15cqw solid var(--ink); box-shadow:inset 0 .7cqw #ffffff7d, 0 1cqw #142d4975;
      text-shadow:0 .7cqw #132e4c80;
    }
    .tag svg { width:10cqw; height:10cqw; fill:#fff8bb }
    .title {
      top:88cqw; left:3cqw; right:3cqw; height:18cqw; letter-spacing:-.3cqw;
      color:white; background:linear-gradient(#24465e,var(--ink)); text-shadow:0 .95cqw #0a162a;
      border-block:1.2cqw solid var(--ink);
      box-shadow:inset 0 .7cqw var(--light), 0 1.5cqw #efb852;
    }
    .bottom { width:88cqw; top:108cqw; bottom:5cqw; text-wrap:balance }
    .plain .field { height:119cqw }
    .plain .title { top:109cqw; height:25cqw; border-radius:0 0 2.55cqw 2.55cqw }
    .collection .field { height:84cqw }
    .collection .glints { top:17cqw }
    .collection .stat {
      top:6cqw; left:6cqw; font-size:5.7cqw; letter-spacing:0; padding:0;
      width:22cqw; height:10cqw; border-radius:6cqw;
      box-shadow:inset 0 0 0 .85cqw var(--ink);
    }
    .collection .tag {
      font-size:5.25cqw; padding:1cqw 3cqw; border-width:.75cqw;
      height:10cqw; background:var(--ink); color:var(--gem);
    }
    .collection .title { top:74cqw; height:16cqw }
    .collection .bottom {
      top:93cqw; flex-direction:column; justify-content:space-around;
      font-size:5.1cqw; font-weight:700; line-height:1.12;
    }
    .level { color:var(--hue); font-weight:900; letter-spacing:.4cqw; font-size:4.4cqw }
    .flavor { font:italic 600 4.4cqw/1.15 Georgia,serif; color:#5f5140 }
    .back {
      position:absolute; inset:3cqw; overflow:hidden; border-radius:2.4cqw;
      background:
        repeating-conic-gradient(from 45deg,#7fdfff20 0 90deg,transparent 90deg 180deg) center/14cqw 14cqw,
        radial-gradient(ellipse,#33bfad,#0d6595 55%,#152e52);
      box-shadow:inset 0 0 0 1cqw #132743, inset 0 0 0 2.25cqw #f3ca6d;
    }
    .back svg { width:100%; height:100% }
    @media (prefers-reduced-motion:reduce) { .card {transition:none} }
  `;

  const types = {
    Speed: ["#217ac6", "#78eaff", "M0 4h7l8 8-8 8H0l8-8ZM11 4h7l7 8-7 8h-7l8-8Z"],
    Fly: ["#138466", "#79f5c2", "M1 21Q3 3 24 2L20 9H11L18 11 14 15H8L12 17Q7 22 1 21Z"],
    Power: ["#d84539", "#ffbe71", "M12 0H22L15 9H23L5 25 10 14H2Z"]
  };
  const gems = { Common:"#bffac4", Rare:"#88e6ff", Epic:"#f2bbff", Legendary:"#ffdb58" };

  // Center X, center Y and visible height as percentages of the source PNG.
  // Some thumbnails have nearly half a frame of transparent padding.
  const framing = {
    chao:[50,57,68], orbot:[50,49,57], dreamcast:[44,56,45], froggy:[50,53,43],
    cyan_wisp:[50,55,69], ricky:[50,56,72], chip:[52,57,64], cheese:[49,57,68],
    hero_chaos:[52,60,63], orange_wisp:[51,57,64], wizard_chao:[50,51,80],
    flicky:[51,63,53], master_king_koco:[52,56,72], cubot:[50,47,54],
    blue_wisp:[50,67,45], chocola:[50,57,68], dark_chaos:[50,54,74], koco:[50,61,56]
  };

  function face(print, card, collection) {
    const { type, strength, abilityText } = card.game;
    const [hue, light, icon] = types[type];
    const plain = !collection && !abilityText;
    if (collection || plain) print.classList.add(collection ? "collection" : "plain");
    print.style.setProperty("--hue", hue);
    print.style.setProperty("--light", light);
    print.style.setProperty("--gem", gems[card.rarity]);
    print.innerHTML = `
      <div class="field"></div>
      <svg class="glints" viewBox="0 0 88 60">
        <path d="M75 0q1 10 8 11-7 0-8 11-1-11-8-11 7-1 8-11M11 16q1 8 7 9-6 1-7 9-1-8-7-9 6-1 7-9M80 34q1 6 5 7-4 0-5 7-1-7-5-7 4-1 5-7"/>
        <path fill="#ffe479" stroke="#67431f" stroke-width=".7" d="m8 42 3 5 6 1-4 4 1 6-6-3-5 3 1-6-4-4 6-1Z"/>
        <circle cx="64" cy="3" r="1.6"/><circle cx="4" cy="12" r="2"/><circle cx="70" cy="51" r="1.5"/>
      </svg>`;
    const add = (name, value, parent = print) => {
      const el = document.createElement("div");
      el.className = name;
      el.textContent = value;
      parent.append(el);
      return el;
    };
    const [x,y,height] = framing[card.id] || [50,50,100];
    const target = collection ? 52 : plain ? 72 : 58;
    const size = target * 100 / height;
    const art = add("art", card.name.slice(0,1));
    art.style.cssText = "top:" + (collection ? 45 : plain ? 67 : 57) + "cqw;font-size:36cqw;transform:translate(-50%,-50%)";
    if (card.art) {
      const image = new Image();
      image.className = "art";
      image.alt = "";
      image.draggable = false;
      image.style.cssText = `top:${art.style.top};width:${size}cqw;height:${size}cqw;transform:translate(-${x}%,-${y}%)`;
      image.onerror = () => image.replaceWith(art);
      art.replaceWith(image);
      image.src = card.art;
    }
    add("stat", collection ? "#" + String(card.number).padStart(3,"0") : strength);
    const tag = add("tag", collection ? "◆ " + card.rarity : type);
    if (!collection) tag.insertAdjacentHTML("afterbegin", `<svg viewBox="0 0 25 25"><path d="${icon}"/></svg>`);
    const title = add("title", card.name);
    title.style.fontSize = Math.min(12.5, 153 / card.name.length) + "cqw";
    if (collection) {
      const info = add("bottom", "");
      add("level", "PINBALL  ·  LEVEL " + card.level, info);
      add("description", card.pinballText, info);
      if (card.flavorText) add("flavor", card.flavorText, info);
    } else if (abilityText) {
      const info = add("bottom", abilityText);
      info.style.fontSize = (abilityText.length > 38 ? 7.1 : 8.3) + "cqw";
    }
  }

  function mount(host, card, {view = "play", interactive = false, reducedMotion = false} = {}) {
    const shell = document.createElement("span");
    const root = shell.attachShadow({mode:"open"});
    const css = document.createElement("style");
    css.textContent = styles;
    const print = document.createElement("div");
    print.className = "card";
    root.append(css, print);
    shell.setAttribute("role", "img");
    if (view === "back") {
      shell.setAttribute("aria-label", "Face-down card");
      print.innerHTML = `
        <div class="back"><svg viewBox="0 0 94 134" fill="none" stroke="#ffe294">
          <rect x="5" y="5" width="84" height="124" rx="3" stroke-dasharray="1 1.5"/>
          <path d="M47 12 86 67 47 122 8 67Z" stroke-width="1.5"/>
          <path fill="#ffd569" d="M47 19 51 24 47 29 43 24ZM47 105 51 110 47 115 43 110Z"/>
          <circle cx="47" cy="67" r="31" stroke-width="2" fill="#183758"/>
          <circle cx="47" cy="67" r="27" stroke-dasharray="2 2"/>
          <g transform="rotate(-27 47 67)">
            <ellipse cx="46" cy="68" rx="14" ry="19" stroke="#bc681c" stroke-width="7"/>
            <ellipse cx="48" cy="66" rx="14" ry="19" stroke="#ffd14c" stroke-width="6"/>
            <path d="M32 66a16 21 0 0 1 14-21" stroke="#fffde1" stroke-width="2" stroke-linecap="round"/>
          </g>
          <path fill="#fffdf3" d="M62 43q0 11 10 12-10 1-10 12-1-11-10-12 9-1 10-12M32 69q1 8 7 8-6 1-7 9-1-8-7-9 6 0 7-8"/>
        </svg></div>`;
    } else {
      face(print, card, view === "collection");
      shell.setAttribute("aria-label", view === "collection" ?
        [card.name, card.rarity, card.pinballText].join(", ") :
        [card.name, card.game.type, card.game.strength, card.game.abilityText].filter(Boolean).join(", "));
    }
    host.append(shell);

    function setTilt(x,y) {
      if (reducedMotion) return;
      const clamp = n => Math.max(-1, Math.min(1, Number(n) || 0));
      x = clamp(x);
      y = clamp(y);
      print.style.transform = x || y ? `perspective(220cqw) rotateY(${x * 9}deg) rotateX(${-y * 9}deg)` : "";
      print.style.setProperty("--shine", Math.hypot(x,y) * .48);
      print.style.setProperty("--tilt", 50 + x * 40 + "%");
    }
    if (interactive && !reducedMotion) {
      shell.onpointermove = event => {
        const box = shell.getBoundingClientRect();
        setTilt((event.clientX - box.left) * 2 / box.width - 1, (event.clientY - box.top) * 2 / box.height - 1);
      };
      shell.onpointerleave = shell.onpointercancel = () => setTilt(0,0);
    }
    return {setTilt, destroy() {
      shell.onpointermove = shell.onpointerleave = shell.onpointercancel = null;
      shell.remove();
    }};
  }
  globalThis.ClashFallback = { mount };
})();
