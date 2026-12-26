// All paths are local to the portrait so the same pal can appear twice on a page.
globalThis.gardenPal = function gardenPal(id, mood = "idle") {
  const owl = id === "pip";
  const flower = id === "poppy";
  const win = mood === "win";
  const lose = mood === "lose";
  const wow = mood === "wow";
  const ink = owl ? "#492f63" : flower ? "#733330" : "#205147";
  const pose = lose ? "translate(0 8) scale(1 .92)" : win ? "rotate(-5 60 60)" :
    wow ? "rotate(6 60 60)" : "translate(0 0)";
  const mirror = markup => markup + `<g transform="translate(120 0) scale(-1 1)">${markup}</g>`;

  function sprout() {
    return `
      <path d="M56 39Q59 23 48 16L54 13Q60 17 61 24L69 16L73 21Q63 27 64 39Z" fill="#66c743"/>
      <path d="M58 25C55 5 38 3 26 7Q28 29 58 25ZM62 24C66 5 82 1 94 6Q89 28 62 24Z" fill="#a5df42"/>
      <path d="M37 14Q46 15 56 24M66 22Q74 14 82 13" fill="none" stroke="#52a640" stroke-width="3"/>
      ${mirror(`
        <path d="M29 44Q14 33 5 37Q3 64 27 70Z" fill="#54cf9d"/>
        <path d="M25 51Q17 43 9 42Q11 55 25 62Z" stroke="none" fill="#a3f6b9"/>`)}
      <path d="M60 28C87 28 99 42 104 61C112 95 84 102 60 102S8 95 16 61Q25 28 60 28Z" fill="#6de5ad"/>
      <g stroke="none">
        <path d="M18 61C20 89 40 92 69 92Q92 92 103 72Q103 100 60 100Q11 100 18 61Z" fill="#39bfa0"/>
        <path d="M30 74C30 58 42 44 60 48C82 43 90 60 90 74Q88 91 60 94Q31 92 30 74Z" fill="#d2ffce"/>
        <path d="M37 39Q43 30 58 32Q53 41 37 39ZM63 33Q74 31 79 38Q68 40 63 33Z" fill="#b9ffd0"/>
        <ellipse cx="30" cy="45" rx="4" ry="3" fill="#eaffd8"/>
      </g>`;
  }

  function blossom() {
    return `
      <path d="M44 21C44-2 76-2 76 21C92 4 114 23 99 42C123 38 123 71 101 71C121 84 97 108 80 91C76 113 44 113 40 91C23 108-1 84 19 71C-3 71-3 38 21 42C6 23 28 4 44 21Z" fill="#ff6470"/>
      <g stroke="none">
        <path d="M6 57Q14 68 32 59L40 81L78 78L88 60Q107 67 114 54Q116 66 98 68Q97 73 105 81Q105 98 86 91L77 87Q71 105 60 105Q48 105 43 87Q21 102 15 84Q14 79 23 69Q6 68 6 57Z" fill="#e73e59"/>
        <path d="M48 18Q54 0 69 10Q57 9 48 18Z" fill="#ffbd9a"/>
        ${mirror(`
          <path d="M21 32Q20 18 34 21Q24 24 21 32Z" fill="#ffbd9a"/>
          <circle cx="13" cy="53" r="3" fill="#ffba93"/>`)}
      </g>
      <ellipse cx="60" cy="58" rx="40" ry="36" fill="#ffab27"/>
      <g stroke="none">
        <ellipse cx="60" cy="54" rx="37" ry="30" fill="#ffdf4a"/>
        <ellipse cx="60" cy="69" rx="28" ry="18" fill="#ffef92"/>
        <path d="M39 37Q44 26 60 27Q53 34 39 37Z" fill="#fff5a8"/>
        <circle cx="35" cy="41" r="2.7" fill="#fff9cc"/>
      </g>
      <path d="M55 34L60 39L65 34" fill="none" stroke="#ea8b1e" stroke-width="3"/>`;
  }

  function owlet() {
    return `
      <path d="M17 51Q6 33 12 11Q29 13 42 24Q60 17 78 24Q91 13 108 11Q114 33 103 51Q112 69 100 84Q87 103 60 103Q33 103 20 84Q8 69 17 51Z" fill="#aa8dea"/>
      <path d="M20 53Q22 90 60 90Q98 90 100 53Q110 69 96 85Q84 101 60 101Q36 101 24 85Q10 69 20 53Z" fill="#8061bc" stroke="none"/>
      ${mirror(`
        <path d="M17 19Q28 21 36 29L22 42Q17 35 17 19Z" fill="#7856ac" stroke="none"/>
        <path d="M28 34Q38 22 50 27Q42 35 28 34Z" fill="#ddc3ff" stroke="none"/>`)}
      <path d="M60 49C33 18 5 57 29 77Q35 83 48 86L60 94L72 86Q85 83 91 77C115 57 87 18 60 49Z" fill="#f3e8ff" stroke="none"/>
      <path d="M49 32L54 36M71 32L66 36M57 28L60 31L63 28" stroke="#7856ac" fill="none" stroke-width="3"/>`;
  }

  function eyes() {
    if (win) return mirror('<path d="M33 59Q42 43 50 59" stroke-width="5"/>');
    if (lose) return mirror(`
      <path d="M34 59Q44 60 50 53" stroke-width="5"/>
      <path d="M34 63Q25 74 34 76Q43 74 34 63Z" fill="#69d6fc" stroke-width="2"/>`);
    if (!wow && !flower && !owl) return mirror('<path d="M33 56Q41 64 50 56" stroke-width="5"/>');
    if (!wow && owl) return mirror(`
      <path d="M36 51Q33 63 42 64Q49 64 49 55Z" fill="${ink}"/>
      <path d="M30 47L51 56" stroke-width="4.5"/>
      <circle cx="40" cy="56" r="2" fill="white" stroke="none"/>`);
    return mirror(`
      <ellipse cx="42" cy="55" rx="${wow ? 9 : 6}" ry="${wow ? 11 : 9}" fill="${ink}" stroke="none"/>
      <circle cx="40" cy="51" r="${wow ? 4 : 2.8}" fill="white" stroke="none"/>
      <circle cx="45" cy="59" r="1.5" fill="#fff4d9" stroke="none"/>`);
  }

  function mouth() {
    if (owl) return `
      <path d="M52 67Q60 ${lose ? 57 : 60} 68 67L60 ${wow || win ? 81 : 75}Z" fill="#ffb331" stroke-width="2.8"/>
      ${win || wow ? '<path d="M55 68L60 72L65 68" stroke-width="2.5"/>' : ""}`;
    if (wow) return `<ellipse cx="60" cy="72" rx="6" ry="8" fill="#e5616c"/>`;
    if (lose) return '<path d="M54 74Q60 66 66 74"/>';
    if (win || flower) return `
      <path d="M49 67Q60 70 71 67Q69 81 60 81Q51 81 49 67Z" fill="#ea5768"/>
      <ellipse cx="60" cy="76" rx="5" ry="2.6" stroke="none" fill="#ffa1a0"/>`;
    return '<path d="M52 69Q56 74 60 69Q64 74 68 69"/>';
  }

  const armColor = owl ? "#b798f5" : flower ? "#ffca37" : "#89f4be";
  const arms = mirror(`<g transform="${win ? "translate(16 73) rotate(-32)" : wow ?
    "translate(40 85) rotate(-15)" : "translate(31 92) rotate(25)"}">
    <ellipse rx="11" ry="${win ? 16 : 12}" fill="${armColor}"/>
    <path d="M-5-3Q-6-7-2-8" stroke="#fff9da" opacity=".8" stroke-width="3"/>
  </g>`);
  return `<svg viewBox="0 0 120 110" xmlns="http://www.w3.org/2000/svg" aria-hidden="true"
    fill="none" stroke="${ink}" stroke-width="3.6" stroke-linejoin="round" stroke-linecap="round">
    <g transform="${pose}">
      ${owl ? owlet() : flower ? blossom() : sprout()}
      <g transform="translate(0 ${lose ? 5 : win ? -2 : 0})">
        ${mirror('<ellipse cx="32" cy="68" rx="7.5" ry="4" fill="#ff8c91" stroke="none"/>')}
        ${eyes()}${mouth()}
      </g>
      ${arms}
    </g>
  </svg>`;
};
