/* Original cover plates. Coordinates are in 1 mm units, with a 20 mm spine hinge.
   Each instance owns its SVG paint servers so the workshop can show all six at once. */
(() => {
  "use strict";

  function gradient(id, stops, diagonal = false) {
    return `<linearGradient id="@${id}" x2="${diagonal ? 1 : 0}" y2="1">
      ${stops.map(([offset, color]) => `<stop offset="${offset}%" stop-color="${color}"/>`).join("")}
    </linearGradient>`;
  }

  function print(x, y, size, spacing, ink, title, attributes = "") {
    return `<text x="${x}" y="${y}" fill="${ink}" font-size="${size}"
      letter-spacing="${spacing}" ${attributes}>${title}</text>`;
  }

  function place(id, x, y, scale = 1, angle = 0, attributes = "") {
    return `<use href="#@${id}" transform="translate(${x} ${y}) rotate(${angle}) scale(${scale})" ${attributes}/>`;
  }

  function repeat(count, draw) {
    return Array.from({length: count}, (_, i) => draw(i)).join("");
  }

  function sparks(points, color) {
    return `<g fill="${color}">${points.map(p => place("spark", ...p)).join("")}</g>`;
  }

  const shared = `
    ${gradient("gold", [[0,"#fff9c8"],[22,"#ffe86b"],[51,"#ffbe0d"],[52,"#f49302"],[86,"#ffc202"],[100,"#fff389"]])}
    ${gradient("brass", [[0,"#c87224"],[18,"#ffe894"],[35,"#fff5b4"],[43,"#efab33"],[57,"#ffef98"],[78,"#b26824"],[100,"#ffdd76"]], true)}
    ${gradient("aluminum", [[0,"#888999"],[18,"#fafaff"],[24,"#a3afbf"],[45,"#525575"],[60,"#edeffd"],[74,"#fcfeff"],[100,"#68708a"]], true)}
    <path id="@spark" d="M0-9Q.6-1.6 6 0Q1 1 0 9Q-1 1-6 0Q-.6-1.6 0-9Z"/>
    <path id="@star" d="M0-10 2.8-3.3 10-3 4.4 1.8 6.3 8.6 0 4.7-6.3 8.6-4.4 1.8-10-3-2.8-3.3Z"/>
    <pattern id="@check" width="18" height="18" patternUnits="userSpaceOnUse">
      <path d="M0 0H9V18H18V9H0Z" fill="#fff" fill-rule="evenodd"/>
    </pattern>
    <g id="@bolt">
      <circle r="4.3" cy=".6" fill="#fff" opacity=".39"/><circle r="4.2" fill="#130939" opacity=".8"/>
      <circle r="3.1" fill="url(#@aluminum)"/><path d="M-1.5 0H1.5M0-1.5V1.5" stroke="#181328" stroke-width=".92"/>
    </g>
    <g id="@ring">
      <circle r="39" fill="none" stroke="#482060" stroke-width="16"/>
      <circle r="39" fill="none" stroke="url(#@brass)" stroke-width="12.5"/>
      <circle r="38" fill="none" stroke="url(#@gold)" stroke-width="8"/>
      <path d="M-41 0A41 41 0 0 1-7-40M30 15A33 33 0 0 1 2 33" fill="none" stroke="#fff9bc" stroke-width="2.5" stroke-linecap="round"/>
    </g>`;

  // Separate, hand-drawn faces allow for a stepped shadow and two keylines at any size.
  const logotype = `
    ${gradient("ice", [[0,"#fff"],[55,"#eaffff"],[56,"#92eeff"],[100,"#3cb9ff"]])}
    <path id="@buddy" fill-rule="evenodd" d="
      M0 0H19Q34 0 34 11Q34 17 28 20Q35 22 35 30Q35 42 21 42H0Z
      M12 9V16H18C24 16 24 9 18 9ZM12 25V33H19C25 33 25 25 19 25Z
      M37 0H50V25C50 33 59 33 59 25V0H72V26C72 49 37 49 37 26Z
      M75 0H91Q110 0 110 21Q110 42 91 42H75ZM88 11V31H90C100 31 100 11 90 11Z
      M113 0H129Q148 0 148 21Q148 42 129 42H113ZM126 11V31H128C138 31 138 11 128 11Z
      M143 0H158L165 15L172 0H187L171 27V42H158V27Z"/>
    <path id="@binder" fill-rule="evenodd" d="
      M0 0H17Q29 0 29 9Q29 14 24 17Q30 19 30 25Q30 35 17 35H0Z
      M10 8V14H15C20 14 20 8 15 8ZM10 21V27H16C21 27 21 21 16 21Z
      M33 0H44V35H33Z
      M47 0H58L69 18V0H79V35H68L57 17V35H47Z
      M82 0H96Q112 0 112 17Q112 35 96 35H82ZM93 9V26H95C103 26 103 9 95 9Z
      M115 0H142V8H126V13H140V21H126V27H143V35H115Z
      M146 0H163Q177 0 177 12Q177 20 170 22L179 35H166L159 24H157V35H146Z
      M157 8V16H162C168 16 168 8 162 8Z"/>
    <g id="@words"><use href="#@buddy"/><use href="#@binder" transform="translate(2 46) scale(1.02 1)"/></g>`;

  function logo(x, y, scale, tilt, ink, line, top, bottom, skew = -12) {
    return `<g transform="translate(${x} ${y}) rotate(${tilt}) scale(${scale}) skewX(${skew}) translate(-92 -41)" stroke-linejoin="round">
      <g fill="${ink}" stroke="${ink}">
        <use href="#@words" y="5" stroke-width="9"/>
        <use href="#@words" stroke="${line}" stroke-width="11"/>
        <use href="#@words" stroke-width="7"/>
        <use href="#@words" y="2"/>
      </g>
      <use href="#@buddy" fill="${top}"/><use href="#@binder" transform="translate(2 46) scale(1.02 1)" fill="${bottom}"/>
    </g>`;
  }

  function speedBadge(x, y, ink, color) {
    return `<g transform="translate(${x} ${y}) skewX(-15)">
      <path d="M-47-6H47V6H-47ZM-51-6H-55V6H-51ZM51-6H55V6H51Z" fill="${ink}"/>
      ${print(0, 2.6, 7.4, .55, color, "SPINBALL RUNNERS", 'textLength="82" lengthAdjust="spacingAndGlyphs"')}
    </g>`;
  }

  function purple() {
    // Moulded webs below the translucent dye, printed art and metallic flashes above it.
    return `<defs>
      ${logotype}
      <pattern id="@vent" patternUnits="userSpaceOnUse" width="4.3" height="4.3">
        <circle cx="2" cy="2.5" r="1.25" fill="#eedfff"/><circle cx="2" cy="2" r="1.25" fill="#200651"/>
      </pattern>
      <g id="@inner" fill="none" stroke-width="1.25">
        <rect x="25" y="9" width="216" height="302" rx="8"/>
        <rect x="28" y="12" width="210" height="296" rx="6"/>
        <path d="M56 12V32L28 60M64 12V35L28 71M190 12V31L238 79M197 12V28L238 69
          M28 265L70 307M28 255L81 308M183 308L238 253M194 308L238 264M25 92H36V224H25
          M238 93H231V222H238M28 153H238M28 157H238M16 5V315"/>
        ${repeat(5, i => `<rect x="6" y="${17 + i*62}" width="7" height="35" rx="3"/>`)}
        ${repeat(4, i => `<circle cx="${i%2 ? 229 : 37}" cy="${i<2 ? 21 : 299}" r="6"/>`)}
        <circle cx="132" cy="153" r="85"/><circle cx="132" cy="153" r="94"/>
      </g>
      <g id="@wing" stroke-linejoin="round">
        <path d="M-25 16C-58 18-61 8-61 8L-54 7Q-75 3-76-10L-66-9Q-82-17-85-33C-65-24-45-32-31-15Z"
          fill="url(#@ice)" stroke="#21206a" stroke-width="3"/>
        <path d="M-39-5Q-58-5-67-11M-41 4Q-50 7-58 5" fill="none" stroke="#52b7f9" stroke-width="2.5" stroke-linecap="round"/>
      </g>
      <path id="@face" d="M-5-41Q1-54 7-40L19-18L43-14Q57-12 45-1L27 17L30 40Q32 53 20 47L0 36L-22 47Q-34 52-31 38L-27 16L-45-2Q-55-12-43-14L-18-18Z"/>
    </defs>
    <rect x="3" y="3" width="244" height="314" rx="8" fill="none" stroke="#fae8ff" stroke-width=".6" opacity=".8"/>
    <use href="#@inner" y="1" stroke="#fddaff" opacity=".35"/><use href="#@inner" stroke="#220853" opacity=".37"/>
    <rect x="70" y="14" width="114" height="20" rx="4" fill="url(#@vent)" opacity=".37"/>
    <rect x="84" y="283" width="93" height="20" rx="4" fill="url(#@vent)" opacity=".37"/>
    ${repeat(4, i => place("bolt", i%2 ? 229 : 37, i<2 ? 21 : 299, .9, 15 + i*32, 'opacity=".68"'))}
    <path d="M35 88L186 37L231 57V105L31 178ZM32 201L232 130V225L38 272Z" fill="url(#@check)" opacity=".13"/>
    <g transform="rotate(-18 130 153)">
      <ellipse cx="130" cy="151" rx="87" ry="104" fill="#461a9c" opacity=".48"/>
      <path d="M22 133C77-7 219 18 239 138C212 63 139 51 84 80Z" fill="#37f1fc"/>
      <path d="M15 139Q115 14 219 100C159 81 110 133 15 139Z" fill="#fa5dba"/>
      <path d="M32 193Q77 286 225 194Q146 301 32 193Z" fill="#09dceb"/>
      <path d="M25 178Q83 257 234 179C133 253 75 250 25 178Z" fill="#ff68c2"/>
    </g>
    ${speedBadge(130, 41, "#271561", "#fff")}
    <g transform="translate(132 102) rotate(-8)">
      <use href="#@wing"/><use href="#@wing" transform="scale(-1 1)"/>
      ${place("ring", 0, 0, 1.15)}
      <g stroke-linejoin="round">
        <use href="#@face" y="3" stroke="#28176a" stroke-width="5"/>
        <use href="#@face" fill="url(#@gold)" stroke="#fff9cd" stroke-width="2.6"/>
      </g>
      <path d="M-35-9L-13-13L-3-31" fill="none" stroke="#fff" stroke-width="3.3" stroke-linecap="round"/>
      <ellipse cx="-15" cy="-1" rx="5.6" ry="11" fill="#241957"/>
      <ellipse cx="-16" cy="-6" rx="2.4" ry="3.4" fill="#fff"/>
      <path d="M9 2Q14-8 22-4" stroke="#241957" fill="none" stroke-width="4" stroke-linecap="round"/>
      <path d="M-7 10Q0 14 8 8Q3 30-7 10Z" fill="#c92264" stroke="#37164e" stroke-width="1.9" stroke-linejoin="round"/>
      <g fill="#f45364"><ellipse cx="-22" cy="10" rx="5.3" ry="2.5"/><ellipse cx="20" cy="7" rx="5.3" ry="2.5"/></g>
    </g>
    ${sparks([[73,76,1.3],[174,54,.63],[52,149,.75],[208,124,1.45],[186,228,.95],[85,255,.55]], "#fff")}
    ${sparks([[194,61,.96],[58,130,.65],[218,102,.6],[50,250,1.25],[171,257,.73]], "#ffdb46")}
    ${logo(130, 187, .965, -6.5, "#231252", "#fff", "url(#@gold)", "url(#@ice)")}
    <g transform="translate(130 241) rotate(-6.5)">
      <path d="M-60-6H61L56 7H-64Z" fill="#e52b84" stroke="#fff" stroke-width="1.25"/>
      ${print(0, 2.6, 6.7, 1, "#fff", "COLLECTOR’S SERIES", 'font-style="italic" textLength="98" lengthAdjust="spacingAndGlyphs"')}
    </g>
    ${print(130, 272, 6.4, 2, "#f2dfff", "★ 2001 ★")}
    <path d="M6 22V10Q6 6 12 6H89M41 8H66M244 18V124M244 186V213M61 314H185"
      stroke="#fff" stroke-width="1" stroke-linecap="round" fill="none" opacity=".67"/>`;
  }

  function blue() {
    return `<defs>
      ${logotype}
      <pattern id="@finish" width="32" height="32" patternUnits="userSpaceOnUse" patternTransform="rotate(-22) skewX(-23)">
        <path d="M0 0H16V32H32V16H0Z" fill="#ecf8ff"/>
      </pattern>
      <g id="@feathers" fill="url(#@gold)" stroke="#081c50" stroke-width="2.5" stroke-linejoin="round">
        <path d="M25-19H88L75-4H25ZM26 0H72L52 22H26Z"/>
        <path d="M40 11H62" fill="none"/>
      </g>
    </defs>
    <rect x="4" y="4" width="242" height="312" rx="6" fill="none" stroke="#90d5ff" stroke-width=".6"/>
    <path d="M21 98L250 9V65L21 156ZM21 274L250 183V233L34 320H21Z" fill="url(#@finish)" opacity=".85"/>
    <path d="M21 153L250 62V181L21 273Z" fill="#071b60"/>
    <path d="M21 145L250 54V64L21 155ZM21 258L250 167V177L21 268Z" fill="url(#@gold)"/>
    <path d="M21 137L250 46V51L21 142ZM21 273L250 182V187L21 278Z" fill="#ff3735"/>
    <path d="M21 156L250 65V79L21 170ZM21 238L250 147V160L21 251Z" fill="#147ddf"/>
    <g transform="translate(130 94) rotate(-10)">
      <use href="#@feathers"/><use href="#@feathers" transform="scale(-1 1)"/>
      <circle r="39" fill="#001448"/><circle r="34" fill="#039fe5"/>
      ${place("ring", 0, 0, .8)}
      ${place("star", 0, 0, 1.94, 12, 'fill="#fff" stroke="#073477" stroke-width="1.2"')}
      ${place("star", 0, 0, 1.42, 12, 'fill="#ff383a"')}
    </g>
    ${logo(130, 168, .98, -10, "#081744", "#fff", "url(#@gold)", "url(#@ice)", -15)}
    <g transform="translate(139 224) rotate(-10)">
      ${speedBadge(0, 0, "#e92d2e", "#fff")}
    </g>
    <g transform="translate(126 34) skewX(-20)">
      ${repeat(7, i => place("star", i * 12 - 36, 0, .45, 0, 'fill="#ffe84a"'))}
    </g>
    ${print(134, 285, 8, 1.6, "#fff", "RACING CLUB", 'font-style="italic"')}
    ${print(134, 295, 4.8, 1.25, "#ffde32", "EST. 2001")}
    <rect x="21" y="6" width="223" height="308" rx="5" stroke="url(#@gold)" stroke-width="1.3" fill="none"/>
    <path d="M6 0H11V320H6ZM13 0H15V320H13Z" fill="#061a55" opacity=".8"/>
    ${sparks([[100,70,.93],[158,108,.7],[53,220,.76]], "#fff")}`;
  }

  function white() {
    // Moulded dish and ventilation slots with a low-ink orbital print.
    return `<defs>
      ${gradient("bevel", [[0,"#74351b"],[54,"#cec5bc"],[56,"#f7f1e7"],[100,"#fff"]], true)}
      <g id="@slots" stroke-linecap="round">
        ${repeat(7, i => `<path d="M0 ${i*4}h22" stroke="#fff" stroke-width="2.5"/>
          <path d="M0 ${i*4 - .75}h22" stroke="#756957" stroke-width="1.3"/>`)}
      </g>
      <path id="@orbit" d="M-50 13C-42-34 25-71 48-38C60-21 45 4 25 17C47-11 45-36 22-36C-2-36-35-15-50 13Z"/>
    </defs>
    <rect x="24" y="6" width="220" height="308" rx="16" stroke="url(#@bevel)" stroke-width="1" opacity=".38" fill="none"/>
    <path d="M23 18V302M29 30V291" stroke="#825f45" stroke-width=".75" opacity=".19"/>
    <path d="M32 13H114L120 19H148L154 13H232" fill="none" stroke="#735640" stroke-width="1.2" opacity=".35"/>
    <rect x="125" y="12.5" width="18" height="4" rx="2" fill="#ff631a"/>
    <circle cx="133" cy="134" r="85" fill="url(#@bevel)" opacity=".4"/>
    <circle cx="133" cy="134" r="82" fill="var(--shell)" stroke="#fff9" stroke-width=".8"/>
    <circle cx="133" cy="134" r="77" fill="none" stroke="#71411f" stroke-opacity=".15" stroke-width=".7" stroke-dasharray=".65 3.38"/>
    <path d="M54 137A79 79 0 0 1 133 55M211 145A79 79 0 0 1 152 211" fill="none" stroke="#ff681b" stroke-width="2"/>
    <g transform="translate(133 124)">
      <use href="#@orbit" fill="#ff6516"/><use href="#@orbit" transform="rotate(180)" fill="#ff923e"/>
      <circle r="19" fill="#f9590b"/><circle r="6" fill="#fff" cx="-5" cy="-6"/>
      ${place("star", 36, -37, 1, 21, 'fill="#fff"')}
    </g>
    ${print(133, 188, 6, 1.45, "#9a3e11", "SPINBALL RUNNERS")}
    ${print(133, 245, 18, -.75, "#433735", "Buddy Binder", 'font-family="Trebuchet MS, Arial"')}
    ${print(133, 257, 5.2, 1.75, "#d94e0b", "ORBITAL COLLECTION")}
    ${place("slots", 44, 269)}${place("slots", 201, 269)}
    <g transform="translate(133 287)">
      <rect x="-18" y="-6" width="36" height="12" rx="6" fill="none" stroke="#ed5811" stroke-width=".92"/>
      ${print(0, 2.4, 6, 1.5, "#d94e0b", "2001")}
    </g>`;
  }

  function casino() {
    return `<defs>
      ${gradient("felt", [[0,"#32135b"],[48,"#09143d"],[100,"#271041"]])}
      ${gradient("ruby", [[0,"#ff88bb"],[50,"#fa2359"],[51,"#a40144"],[100,"#e7194a"]])}
      <pattern id="@velvet" width="18" height="28" patternUnits="userSpaceOnUse">
        <path d="M9 0L18 14L9 28L0 14Z" stroke="#f8b86e" fill="none" stroke-width=".55"/>
        ${place("spark", 9, 14, .33, 0, 'fill="#ffcf91"')}
      </pattern>
      <g id="@jewel">
        <path d="M-12-4L-6-10H6L12-4L0 11Z" fill="url(#@ruby)" stroke="url(#@gold)" stroke-width="1.85"/>
        <path d="M-10-4H10L0 8L4-4L0-9L-4-4L0 8Z" fill="#72043c" opacity=".62"/>
        <path d="M-9-5L-5-9H-1L-5-5Z" fill="#fff"/>
      </g>
      <g id="@flourish" stroke="url(#@brass)" stroke-width="1.3" fill="none">
        <path d="M0 65V16H16V0H67M0 57L57 0M6 57V22H22V6H58"/>
        <path d="M9 10Q57 3 50 24Q47 31 40 27Q33 20 45 18M10 9Q3 57 24 50Q31 47 27 40Q20 33 18 45"/>
        ${place("star", 12, 12, .65, 45, 'fill="url(#@gold)"')}
      </g>
      <g id="@reel">
        <rect x="-16" y="-19" width="32" height="38" rx="3" fill="#f3e5c7"/>
        <path d="M-16-16Q-16-19-13-19H13Q16-19 16-16V-11H-16ZM-16 12H16V16Q16 19 13 19H-13Q-16 19-16 16Z" fill="#bc906b" opacity=".5"/>
        <path d="M-11-12H12V-6Q4 2 3 13H-7Q-5 2 3-5H-5V-2H-11Z" fill="url(#@ruby)" stroke="#660634" stroke-width=".85"/>
      </g>
    </defs>
    <rect x="3" y="3" width="244" height="314" rx="7" stroke="url(#@brass)" stroke-width="1.45" fill="none"/>
    <rect x="20" y="5" width="225" height="310" rx="6" fill="url(#@velvet)" opacity=".22"/>
    <path d="M18 5V315M20.5 5V315" stroke="url(#@brass)" stroke-width=".74"/>
    <rect x="27" y="10" width="212" height="300" rx="4" stroke="url(#@brass)" stroke-width="1" fill="none"/>
    <g transform="translate(133 160)">
      ${repeat(4, i => `<g transform="scale(${i%2 ? -1 : 1} ${i<2 ? 1 : -1})"><use href="#@flourish" x="-101" y="-145"/></g>`)}
      <path d="M0-131L55-76Q55-57 86-47V47Q55 57 55 76L0 131L-55 76Q-55 57-86 47V-47Q-55-57-55-76Z"
        stroke="url(#@brass)" fill="url(#@felt)" stroke-width="3"/>
      <path d="M0-120L75-45V45L0 120L-75 45V-45Z" fill="none" stroke="url(#@brass)" stroke-width=".64"/>
      ${repeat(19, i => `<path d="M0-36V-${i%2 ? 62 : 75}" transform="rotate(${i*10-90})" stroke="#edba61" stroke-width=".6"/>`)}
      ${place("star", 0, -67, 2.45, 0, 'fill="url(#@brass)" stroke="#291145" stroke-width=".9"')}
      ${place("jewel", 0, -67, .82)}
      ${print(0, -98, 5, 1.65, "#f7de8b", "2001")}
      <rect x="-62" y="-50" width="124" height="54" rx="9" stroke="url(#@brass)" stroke-width="3" fill="#651040"/>
      ${repeat(2, i => repeat(17, j => `<circle cx="${j*7 - 56}" cy="${i ? -.5 : -45.4}" r="1.15" fill="#fff4b9"/>`))}
      ${repeat(3, i => place("reel", i*35-35, -23))}
      <path d="M-95 6L0 1L95 6L89 24L95 43L0 49L-95 43L-89 24Z" fill="#120d33" stroke="url(#@brass)" stroke-width="3"/>
      ${print(0, 30, 18.5, .15, "url(#@gold)", "BUDDY BINDER", 'font-family="Georgia, serif" textLength="163" lengthAdjust="spacingAndGlyphs"')}
      ${print(0, 62, 5.2, 1, "#f6e8aa", "SPINBALL RUNNERS")}
      ${place("jewel", 0, 83, 1.15)}
      ${place("star", -17, 83, .4, -10, 'fill="#ffe097"')}
      ${place("star", 17, 83, .4, 10, 'fill="#ffe097"')}
      <rect x="-24" y="106" width="48" height="14" rx="7" stroke="url(#@brass)" stroke-width="1" fill="#281144"/>
      ${print(0, 115, 5.5, 1.8, "#ffdf85", "CASINO")}
      ${print(0, 141, 5, 1.4, "#ffe8a1", "COLLECTOR EDITION")}
    </g>
    ${sparks([[73,114,.9],[194,133,.77],[191,187,.86],[145,238,.67]], "#fffbea")}`;
  }
  function black() {
    return `<defs>
      ${logotype}
      ${gradient("red", [[0,"#ff6a3a"],[38,"#ff3524"],[40,"#e31d16"],[100,"#a40112"]])}
      <pattern id="@hazard" width="13" height="13" patternUnits="userSpaceOnUse" patternTransform="skewX(-35)">
        <path d="M0 0H7V13H0Z" fill="#ffb31e"/>
      </pattern>
      <g id="@guard">
        <path d="M0 49L16 39L20 20L40 17L51 0H0Z" fill="#11111c"/>
        <path d="M0 46L15 37L18 17L38 15L47 0H0Z" fill="url(#@aluminum)"/>
        <path d="M3 39L11 34L14 14L34 11L39 3H4Z" fill="#161c28" opacity=".58"/>
        ${place("bolt", 9, 9, 1.16, 45)}
        ${place("bolt", 7, 29, .72, 0)}
        ${place("bolt", 29, 7, .72, 0)}
      </g>
      <g id="@grip">
        <path d="M0 0L13 15V75L0 90Z" fill="#13111c"/>
        <path d="M0 3L11 16V74L0 86Z" fill="url(#@red)"/>
        ${repeat(9, i => `<path d="M0 ${19+6*i}h8" stroke="#770d10" stroke-width="2.6"/>`)}
      </g>
      <g id="@brace" fill="#17181e" stroke-linejoin="round">
        <path d="M26 3H244V126H216L193 103H74L51 126H26Z" stroke="#565660" stroke-width="1.25" fill="none"/>
        <path d="M37 24V96L94 51L84 24ZM218 24V96L161 51L171 24Z" opacity=".72"/>
        <path d="M40 27V89L88 50L80 27ZM215 27V89L167 50L175 27Z" opacity=".16" fill="url(#@aluminum)"/>
        <path d="M75 5H180L164 30H90Z" fill="#18151a" stroke="#484653" stroke-width="2"/>
        <path d="M85 10H170L161 24H95Z" fill="url(#@hazard)"/>
        <path d="M27 109L98 44H157L228 109L160 67H95Z" fill="url(#@red)"/>
      </g>
    </defs>
    <rect x="2" y="2" width="246" height="316" rx="4" stroke="#c1b69d" stroke-width=".75" stroke-dasharray="2.9 1.8" opacity=".7" fill="none"/>
    <path d="M16 0H22V320H16Z" fill="#131215"/><path d="M17 0V320" stroke="#e12621" stroke-width="1.25"/>
    <use href="#@brace"/><use href="#@brace" transform="translate(0 320) scale(1 -1)"/>
    ${repeat(4, i => `<g transform="translate(${i%2 ? 250 : 0} ${i<2 ? 0 : 320}) scale(${i%2 ? -1 : 1} ${i<2 ? 1 : -1})">
      <use href="#@guard"/><use href="#@grip" y="55"/></g>`)}
    <g transform="translate(128 89) rotate(-8)">
      <path d="M-40 8L-11-24H40L12 8Z" fill="#080a10" stroke="#d72220" stroke-width="2"/>
      <path d="M-22 8L7-13H-9L-3-21H28L-2 0H13L-5 18L-1 8Z" fill="#ff3621"/>
    </g>
    ${print(127, 114, 7.3, 1.35, "#fff", "SPINBALL RUNNERS", 'font-style="italic"')}
    <path d="M19 141L41 119H214L236 141V184L214 206H41L19 184Z" stroke="#090a0d" fill="#17171d" stroke-width="4"/>
    <path d="M22 142L43 122H212L233 142V182L212 203H43L22 182Z" stroke="#b1251b" fill="none" stroke-width="1.5"/>
    ${logo(129, 162, .86, 0, "#111016", "#111016", "url(#@aluminum)", "url(#@red)", -9)}
    ${print(128, 222, 6, 1.4, "#d5d6cd", "REINFORCED CASE")}
    <rect x="99" y="231" width="58" height="18" fill="#111216" stroke="url(#@aluminum)" stroke-width="1.4"/>
    ${print(128, 243, 9.5, 1.05, "#fff", "SR-01", 'font-family="Consolas, monospace"')}
    ${repeat(16, i => `<path d="M${106+3*i} 263v9" stroke="#cac7ba" stroke-width="${i%3 ? 1 : 2.4}"/>`)}`;
  }
  function garden() {
    return `<defs>
      <g id="@daisy">
        ${repeat(6, i => `<ellipse cy="-6" rx="4" ry="6" transform="rotate(${60*i})"/>`)}
        <circle r="4.6" fill="#ffb535"/><circle cx="-1" cy="-1" r="2" fill="#ffe17a"/>
      </g>
      <g id="@frond">
        <path d="M0 0Q-8-45-42-66Q-17-40-7-8Q-29-34-47-26Q-18-11 0 0Z" fill="#38996d"/>
        <path d="M0 0Q-14-50 13-65Q18-38 0 0Z" fill="#a5da64"/>
      </g>
      <g id="@foot">
        <ellipse rx="11" ry="15" cy="-7" fill="#80c545" stroke="#286950" stroke-width="1.85"/>
        <g fill="#cfe564" stroke="#286950" stroke-width="1.3">
          <circle cx="-7" r="4.25"/><circle cx="7" r="4.25"/><circle cy="3" r="4.25"/>
        </g>
      </g>
      <g id="@eye">
        <circle r="14" cy="-1.5" fill="#c9ed67"/><circle r="11.5" fill="#fffdf3"/>
        <ellipse rx="6.1" ry="8" fill="#203d35"/>
        <circle r="2.15" cx="-1.75" cy="-3.3" fill="#fff"/>
      </g>
      <g id="@frog" stroke="#286950" stroke-width="2.25">
        <ellipse rx="31" ry="24" cy="25" fill="#88c849"/>
        <ellipse rx="23" ry="18" cy="29" fill="#ffefb0" stroke="none"/>
        ${place("foot", -29, 42, .98, -29)}
        ${place("foot", 29, 42, .98, 29)}
        <path d="M-42-1Q-42-11-34-16C-39-41-17-48-7-31Q0-32 7-31C17-48 39-41 34-16Q42-11 42-1C42 32-42 32-42-1Z" fill="#a7db51"/>
        <g stroke="none">
          <path d="M-38 1C-35-9-23-8-9-5Q0-3 9-5C23-8 35-9 38 1C38 28-38 28-38 1Z" fill="#fff4ba"/>
          ${place("eye", -20, -22)}
          ${place("eye", 20, -22)}
          <g fill="#f79589"><ellipse cx="-25" cy="2" rx="7" ry="3.5"/><ellipse cx="25" cy="2" rx="7" ry="3.5"/></g>
        </g>
        <path d="M-16 0Q0 15 16 0" fill="#fff7bd" stroke-linecap="round"/>
        <path d="M-4-9H-3M4-9H3" stroke-linecap="round"/>
        <g fill="#d2ed6e" stroke-width="1.5">
          <path d="M-21 25Q-23 42-16 46Q-8 51-8 37"/>
          <path d="M21 25Q23 42 16 46Q8 51 8 37"/>
        </g>
      </g>
      <g id="@garden-title" font-family="Comic Sans MS, Trebuchet MS, sans-serif" font-weight="bold">
        <text y="0" font-size="35" letter-spacing="-1">Buddy</text>
        <text y="33" font-size="39" letter-spacing="-2">Binder</text>
      </g>
    </defs>
    <rect x="22" y="12" width="216" height="296" rx="16" stroke="#fffae5" fill="none" stroke-width="2.5"/>
    <circle cx="132" cy="168" r="77" fill="#fff0ae"/>
    <path d="M22 182Q48 107 137 174Q210 107 238 172V277H22Z" fill="#78bf75"/>
    <path d="M22 156Q77 145 146 181Q195 185 238 154V254H22Z" fill="#badf72"/>
    <path d="M22 205Q74 166 171 189Q196 194 238 193V274H22Z" fill="#50b5aa"/>
    <path d="M22 208Q74 169 171 192Q196 197 238 196" stroke="#fff9cd" stroke-width="3" fill="none"/>
    <path d="M22 218C87 188 177 247 238 207V282H22Z" fill="#72dbcb"/>
    <g transform="translate(130 220)">
      <ellipse rx="69" ry="14" fill="#26948a"/>
      <path d="M22-1L55-9C28-25-66-22-66-5S59 19 66-3Z" fill="#a4d951" stroke="#308958" stroke-width="2"/>
      ${place("frog", 2, -48, .98, -6)}
      ${place("daisy", 33, -86, .86, 20, 'fill="#ff9388"')}
    </g>
    ${place("frond", 46, 238, .85, 9)}
    ${place("frond", 203, 252, 1, 52)}
    <path d="M22 235Q49 220 86 244T160 247Q204 223 238 234V292Q238 308 222 308H38Q22 308 22 292Z" fill="#87c875"/>
    <path d="M22 256Q78 273 132 260T238 253V292Q238 308 222 308H38Q22 308 22 292Z" fill="#addb83"/>
    <g transform="translate(130 71) rotate(-6)" stroke-linejoin="round">
      <use href="#@garden-title" y="4" stroke="#167761" stroke-width="10"/>
      <use href="#@garden-title" stroke="#fff9e7" stroke-width="10"/>
      <use href="#@garden-title" fill="#197055"/>
    </g>
    ${print(133, 34, 6, 1, "#165946", "SPINBALL RUNNERS")}
    ${[[61,114,1.15],[203,90,.98],[67,146,.49],[201,158,.68],[76,242,.5],[39,254,1.25],[56,269,.6],[212,243,1.34],[193,252,.72],[176,285,.58]]
      .map(([x,y,s], i) => place("daisy", x, y, s, 9*i, i%3 ? 'fill="#fffbea"' : 'fill="#ff8d8a"')).join("")}
    <rect x="81" y="262" width="102" height="19" rx="9" fill="#fff9de"/>
    ${print(132, 274, 6.3, .64, "#166449", "GARDEN EDITION")}
    <rect x="6" y="6" width="238" height="308" rx="10" stroke="#fffbed" fill="none" stroke-width="1.15" stroke-linecap="round" stroke-dasharray="3.5 3.5"/>
    ${sparks([[90,134,.8],[173,171,.6],[184,123,.96],[60,210,.43],[159,236,.45]], "#fff")}`;
  }

  const plates = { purple, blue, white, casino, black, garden };
  let serial = 0;
  function render(design, uid) {
    const key = Object.hasOwn(plates, design) ? design : "purple";
    const prefix = "bc-" + String(uid).replace(/[^a-zA-Z0-9_-]/g, "") + "-" + (++serial) + "-";
    return `<div class="bc-cover bc-${key}" aria-hidden="true">
      <svg viewBox="0 0 250 320" xmlns="http://www.w3.org/2000/svg" focusable="false">
        <defs>${shared}</defs>${plates[key]()}
      </svg></div>`.replaceAll("@", prefix);
  }
  window.BinderCovers = { render };
})();
