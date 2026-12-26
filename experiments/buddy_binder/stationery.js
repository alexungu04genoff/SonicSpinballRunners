// Cut vinyl. Each design is editable on a 100 × 100 sheet.
const ink = '#182452'
const decals = {
  'Gold ring': '<ellipse cx="50" cy="50" rx="34" ry="40" fill="none" stroke="#985000" stroke-width="16"/><ellipse cx="50" cy="48" rx="34" ry="40" fill="none" stroke="#ffcb05" stroke-width="11"/><path d="M22 48Q24 22 48 16M79 54Q73 80 54 81" stroke="#fff9aa" fill="none"/><path fill="white" stroke="none" d="M69 2L73 19 89 23 73 27 69 44 65 27 49 23 65 19Z"/>',
  'Spark star': '<path d="M48 5 64 34 95 39 73 62 77 94 49 78 20 94 25 61 4 38 35 33Z" fill="#ffb400"/><path stroke="none" d="M48 11 62 37 89 41 68 56 60 60 26 75 29 59 12 41 38 37Z" fill="#ffec49"/><path d="M39 45v9m18-9v9m-15 9q6 5 12 0" fill="none"/>',
  'Finish flag': '<path d="m18 94 4-82" stroke-width="9"/><path d="M22 12Q42 3 62 14T96 14L93 63Q76 73 57 62T20 60Z" fill="#fff"/><path stroke="none" d="M24 13Q32 10 42 11L41 27L23 29ZM41 27L59 32L58 49L40 44ZM60 15L78 20L77 36L59 32ZM77 36L94 32L93 48L76 52ZM23 45L40 44L39 59L22 59ZM59 49L76 53L75 67L58 61Z"/>',
  Spring: '<path d="M23 30Q-3 55 75 58T20 70M78 32Q97 45 30 55T30 77" stroke="#465b9c" stroke-width="9" fill="none"/><rect x="10" y="73" width="80" height="13" rx="6" fill="#7293ba"/><rect x="5" y="10" width="90" height="27" rx="11" fill="#f14042"/><path d="M16 19H68" stroke="#fff"/>',
  'Pop bumper': '<circle cx="50" cy="50" r="44" fill="#fb4241"/><circle cx="50" cy="49" r="32" fill="#ffed6b"/><path d="M56 19 28 54H47L40 81 72 42H52Z" fill="#ff4848"/><path d="M16 40Q21 20 42 16" fill="none" stroke="white"/>',
  'Flipper': '<path d="M12 47 79 13C92 8 103 20 90 34L42 85C16 105-9 68 12 47Z" fill="#ff4863"/><path d="M14 54 84 19C88 18 92 20 86 26L37 78C21 90 4 70 14 54Z" fill="white"/><circle cx="25" cy="65" r="8" fill="#1ee7fa"/>',
  'Combo ×4': '<path d="M5 31 30 35 31 7 52 28 79 9 74 35 95 42 75 58 86 83 56 73 38 95 31 70 4 69 17 51Z" fill="#fd5d41"/><text x="5" y="66" stroke-width="6" paint-order="stroke" fill="#fff049" font-size="46" font-family="Arial Black" font-style="italic">×4</text>',
  Speed: '<path d="M33 8H94L61 39H85L16 94 39 55H10Z" fill="#27c8ff"/><path d="M16 22H4M10 69H2M92 65H76" stroke="#ffc625" stroke-width="9"/>',
  Fly: '<path d="M14 84C-3 57 31 17 96 10Q91 32 68 36L84 35Q79 55 57 55H71Q61 75 37 72Z" fill="#fcffcd"/><path d="M25 67Q39 47 61 39" stroke="#ff9600" fill="none" stroke-width="8"/>',
  Power: '<path d="M5 43V26H22V9H78V26H95V43L50 95Z" fill="#ff4969"/><path d="M14 38H85M50 14 24 38 50 87 76 38Z" stroke="#ffe2b7" fill="none"/>',
  'Sea glass': '<path fill="#00d498" d="M21 13H78L96 42 50 89 4 42Z"/><path stroke="#007178" d="M4 42H96M21 14L32 42 49 88 68 42 78 14M32 42 50 15 68 42" fill="none"/><path fill="#aeffe7" stroke="none" d="M23 16H45L32 36ZM52 78 69 45H85Z"/>',
  'Pocket console': '<rect x="15" y="5" width="70" height="90" rx="13" fill="#5edfe8"/><rect x="22" y="13" width="56" height="43" rx="6" fill="#9ec260"/><path d="M35 64V82M26 73H44" stroke-width="7"/><path stroke="none" d="M37 24H46V30H55V24H64V40H57V46H44V40H37Z"/><circle cx="67" cy="71" r="7" fill="#f33869"/>',
  'Hibiscus': [...Array(5)].map((_, i) => '<ellipse transform="rotate('+i*72+' 50 50)" cx="50" cy="28" rx="19" ry="24" fill="#ff82ad" stroke="#be295f"/>').join('')+'<circle cx="50" cy="50" r="16" stroke="#c97704" fill="#ffe82e"/>',
  'Pond pal': '<path d="M21 38C10 2 50 10 50 27 55 6 90 9 79 38 106 54 95 85 50 85S-7 54 21 38Z" fill="#79db46"/><ellipse cx="50" cy="65" rx="37" ry="17" stroke="none" fill="#eaff9b"/><path d="M26 33v5m46-5v5" stroke-width="9"/><path d="M30 58Q50 78 70 58" fill="#ff705f"/>',
  'Good catch': '<path d="M50 4V19M50 76V96M52 5Q87 8 92 51" fill="none"/><circle cx="50" cy="48" r="32" fill="white"/><path d="M18 48A32 32 0 0 1 82 48Z" fill="#ff4345"/><path d="M30 38L42 28" stroke="white"/>',
  'Bug free': '<path d="M32 30 18 12M68 30 82 12M26 53H4M74 53H96M26 68 8 84M74 68 92 84" stroke-width="7"/><rect x="24" y="21" width="52" height="68" rx="22" fill="#a88fff"/><path d="m32 46 12 7-12 8m36-15-12 7 12 8" stroke="#21185c" fill="none"/>'
}
function sticker(name) {
  return `<svg viewBox="-8 -8 116 116" aria-hidden="true" fill="${ink}" stroke="${ink}" stroke-linecap="round" stroke-linejoin="round" stroke-width="5">${decals[name]}</svg>`
}

const symbols = {
  left:'M15 5l-7 7 7 7', right:'M9 5l7 7-7 7', close:'M6 6l12 12M6 18 18 6',
  grid:'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
  star:'m12 2 3.2 6.4 7 1-5.1 5 .9 7-6-3.4-6 3.4.9-7-5.1-5 7-1z',
  full:'M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6',
  pen:'M3 21l5-1L21 7l-4-4L4 16zM14 6l4 4M4 16l4 4',
  book:'M12 6Q8 3 2 5v15q5-2 10 0 5-2 10 0V5q-5-2-10 1v14',
  cover:'M20 3H7Q4 3 4 6v12q0 3 3 3h13zM4 19q0-2 3-2h13M9 3v14',
  page:'M5 2h10l4 4v16H5zM14 3v5h5', down:'m6 9 6 6 6-6',
  help:'M9 9a3 3 0 1 1 4.5 2.6Q12 12.5 12 14m0 3v.1M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0Z',
  flip:'M3 13Q0 3 18 5m-3-3 4 3-4 3M21 11q3 10-15 8m3 3-4-3 4-3',
  add:'M4 12h16M12 4v16', minus:'M4 12h16', check:'m4 12 5 5L20 6',
  back:'M20 12H4m7-7-7 7 7 7', save:'M12 3v12m-5-5 5 5 5-5M4 16v5h16v-5',
  undo:'M3 10q5-9 13-5T17 20M3 4v7h7', cards:'M8 3h12v16H8zM5 6H2l2 16 11-1',
  options:'M4 6h7m4 0h5M4 12h2m4 0h10M4 18h10m4 0h2M11 4v4h4V4zM6 10v4h4v-4zM14 16v4h4v-4z'
}
function icon(name) {
  return `<svg class="icon" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.35" stroke-linecap="round" stroke-linejoin="round"><path d="${symbols[name]}"/></svg>`
}
