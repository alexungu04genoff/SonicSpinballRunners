// Small, static illustrations. All measurements below are local to each prop.
window.BinderDesk = (() => {
    'use strict';

    const svg = (name, box, body) => `<svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true"
        class="bd-prop bd-${name}" viewBox="0 0 ${box}">${body}</svg>`;
    const gradient = (id, colors, direction = 'x2="1" y2="1"') =>
        `<linearGradient id="bd-${id}" ${direction}>${colors.split(' ').map((color, i, stops) =>
            `<stop offset="${i / (stops.length - 1)}" stop-color="#${color}"/>`).join('')}</linearGradient>`;
    const repeat = (count, fn) => Array.from({length: count}, (_, i) => fn(i)).join('');

    // Broad growth rings complement the finer repeating grain without a large bitmap.
    function figure() {
        const rings = (x, y, angle, scale) =>
            `<use href="#bd-rings" transform="translate(${x} ${y}) rotate(${angle}) scale(${scale})"/>`;
        return `<svg class="bd-figure" width="100%" height="100%" preserveAspectRatio="none" aria-hidden="true"
                viewBox="0 0 1700 1000" stroke="#7e350e" fill="none">
            <defs><g id="bd-rings">
                ${repeat(18, i => {
                    const h = 2 + i * 1.8;
                    const d = 8 + i * 27 + Math.sin(i) * 6;
                    return `<path opacity="${.78 - i * .03}" stroke-width="${i % 5 === 1 ? 2 : 1}"
                        d="M${-d} ${-h * .25} C${-d * .36} ${-h * .1} ${-d * .07} ${-h * 1.35} ${d} 0
                        Q${d * .21} ${h * .67} ${-d} ${-h * .25}Z"/>`;
                })}
            </g></defs>
            ${rings(65, 316, 1, 1.4)}${rings(342, 777, -1, 2.4)}
            ${rings(1550, 100, -1, 2.1)}${rings(1460, 545, .5, 1.4)}${rings(1755, 930, -1, 1.6)}
        </svg>`;
    }

    // The tiny frog is drawn in LCD cells, including the screen's faint offset shadow.
    function lcd() {
        const face = [
            '  ###   ###  ',
            ' #...###...# ',
            ' #.#.....#.# ',
            '#..#.....#..#',
            '#...........#',
            '#...#...#...#',
            ' #...###...# ',
            '  ###...###  ',
            ' #.#.....#.# ',
            ' #..#...#..# ',
            '#####...#####',
        ];
        let cells = '';
        face.forEach((line, y) => [...line].forEach((cell, x) => {
            if (cell === '#') cells += `M${x * 3} ${y * 3}h2.85v2.85h-2.85Z`;
        }));
        return `<rect x="22" y="46" width="80" height="53" rx="4" fill="url(#bd-lcd)" stroke="#12353e" stroke-width="2"/>
            <defs><path id="bd-pixels" d="${cells}" fill="#253b2d"/></defs>
            <use href="#bd-pixels" x="43" y="61" opacity=".23"/>
            <use href="#bd-pixels" x="42" y="60"/>
            <g fill="#283f30">
                ${repeat(3, i => `<path transform="translate(${28 + i * 10} 51)" d="M0 1h1V0h2v1h1V0h2v1h1v2L3.5 6 0 3Z"/>`)}
                <path d="M83 51h11v1h2v3h-2v1H83zM30 71h2v2h2v2h-2v2h-2v-2h-2v-2h2zM84 80h2v2h2v2h-2v2h-2v-2h-2v-2h2z"/>
            </g>
            <path d="M25 47h56L40 98H25q-2 0-2-2V49q0-2 2-2" fill="#ffffec" opacity=".15"/>`;
    }

    function memory(arcade) {
        const shell = arcade ? 'c2caff 617bfc 4936ba 24246d' : 'afffe8 25ddca 169999 105c70';
        const rim = arcade ? '#4e3a9d' : '#105161';
        return svg('memory', '124 191', `
            <defs>
                ${gradient('shell', shell)}
                ${gradient('lcd', '798970 c7d7a1 9db285')}
                ${gradient('rubber', '6b7581 313448 131526')}
                ${gradient('candy', 'ffedea f55c71 e33350 951634')}
                ${gradient('cap', 'eeeeff ffffff b4cadb 6a7a95')}
                <path id="bd-case" d="M18 7H106Q122 7 122 22V151Q122 182 91 182H33Q2 182 2 151V22Q2 7 18 7Z"/>
                <g id="bd-bolt" stroke="#103946" stroke-width=".8">
                    <circle r="3.1" fill="url(#bd-cap)"/><path d="M-1.6 0h3.2M0-1.6v3.2"/>
                </g>
                <g id="bd-button">
                    <circle r="10.6" fill="#142436"/><circle cy="-1.8" r="9" fill="#841440"/>
                    <circle cy="-3.6" r="8.6" fill="url(#bd-candy)"/>
                </g>
            </defs>
            <rect x="27" y="0" width="70" height="18" rx="4" fill="#343437"/>
            ${repeat(14, i => `<rect x="${29 + i * 4.8}" y="1" width="3" height="9" rx=".8" fill="#e5b54d"/>`)}
            <use href="#bd-case" y="7" fill="${rim}" stroke="#0a374d" stroke-width="2"/>
            <use href="#bd-case" y="4" fill="url(#bd-shell)" stroke="#09344c" stroke-width="1.5"/>
            <use href="#bd-case" fill="url(#bd-shell)" stroke="#11394e" stroke-width="1.8"/>
            <g fill="none" stroke="#ffffff">
                <path d="M4 140V22Q4 9 18 9H106Q119 9 120 22" stroke-width="2" opacity=".8"/>
                <path d="M7 25Q7 13 22 13H102Q117 13 117 25V149Q117 177 89 177H35Q7 177 7 149Z" stroke-width="2" opacity=".4"/>
                <path d="M9 112v38q0 26 20 26" stroke-width="3" opacity=".45"/>
            </g>
            <g opacity=".36" fill="none" stroke="${rim}" stroke-width="1.5">
                <path d="M11 94v19l19 19v24l15 15h49l16-16V99 M15 94v17l19 19v24l13 13h44l15-15V99
                    M19 94v15l19 19v24l11 11h40l13-13V99 M16 32h92v76H16z"/>
                ${repeat(6, i => `<path d="M${42 + 7 * i} 12v18l7 7"/>`)}
            </g>
            <rect x="39" y="13" width="46" height="9" rx="4.5" fill="${rim}"/>
            <path d="M45 16h34" stroke="#e9fff7" stroke-width="1.4" opacity=".65"/>
            <rect x="11.5" y="27" width="101" height="84" rx="10" fill="url(#bd-rubber)" stroke="#e9fff7" stroke-opacity=".62" stroke-width="1.6"/>
            <text x="62" y="40" fill="#eefaff" font-size="7.5" font-family="Arial Black, sans-serif" font-weight="900"
                font-style="italic" text-anchor="middle" letter-spacing="1.4">POCKET • 01</text>
            ${lcd()}
            <g transform="translate(33 141)">
                <circle cy="1" r="19" fill="${rim}" stroke="#d7ffff" stroke-opacity=".4"/>
                <path d="M-6-18H6V-6H18V6H6V18H-6V6H-18V-6H-6Z" fill="#09162a"/>
                <path transform="translate(0 -3)" d="M-6-18H6V-6H18V6H6V18H-6V6H-18V-6H-6Z"
                    fill="url(#bd-rubber)" stroke="#171e2b" stroke-width="1.2"/>
                <circle cy="-3" r="5" fill="#1e2231"/>
                <path d="M-5-20H5M-17-8H-7M7-8H17" stroke="#fff" opacity=".55"/>
            </g>
            <use href="#bd-button" x="79" y="145"/>
            <use href="#bd-button" x="100" y="132"/>
            <text x="78.6" y="144" fill="#ffe2e7" font-size="8" text-anchor="middle" font-weight="bold">B</text>
            <text x="99.6" y="131" fill="#ffe2e7" font-size="8" text-anchor="middle" font-weight="bold">A</text>
            ${repeat(5, i => `<rect x="${49 + i * 6}" y="160" width="2.8" height="12" rx="1.4" fill="#073b54" stroke="#d6feff" stroke-width=".5"/>`)}
            <use href="#bd-bolt" x="14" y="19"/><use href="#bd-bolt" x="110" y="19"/>
            <use href="#bd-bolt" x="21" y="165"/><use href="#bd-bolt" x="103" y="165"/>
        `);
    }

    function pencil() {
        return svg('pencil', '22 365', `
            <defs>
                ${gradient('eraser', '96233c f9818c fbb2a8 ec6577 b33652', '')}
                ${gradient('brass', '623105 f2b523 fffdb3 af6c17 ffd86f 5b3214', '')}
                ${gradient('cut', 'af5b27 ffe1ab e6a764 99501a', '')}
            </defs>
            <rect x="1" y="0" width="20" height="26" rx="6" fill="url(#bd-eraser)"/>
            <path d="M1 314H21V327L12 361H10L1 327Z" fill="url(#bd-cut)"/>
            <path d="M7.1 350H14.9L12 364Q11 366 10 364Z" fill="#22202d"/>
            <path d="M1 29H21V328L16 324L8 328L1 325Z" fill="#ffb209"/>
            <path d="M1 29H8V328L1 325Z" fill="#ffe56c"/>
            <path d="M16 29H21V328L16 324Z" fill="#d06a06"/>
            <path d="M2 32V323" stroke="#fffccb" opacity=".6"/>
            <rect y="16" width="22" height="30" rx="2" fill="url(#bd-brass)"/>
            <path d="M0 20h22M0 23h22M0 39h22M0 42h22" stroke="#673914" opacity=".7"/>
            <path d="M0 21h22M0 24h22M0 40h22M0 43h22" stroke="#fff6d2" opacity=".7"/>
            <path d="M0 28h22v7H0zM1 51h20v7H1z" fill="#213698"/>
            <text transform="translate(10 166) rotate(-90)" fill="#5a3316" font-family="Arial, sans-serif"
                font-weight="bold" font-size="6.4" letter-spacing="1">RUNNERS ★ HB ★ 2</text>`);
    }

    function stack() {
        return svg('stack', '126 176', `
            <defs>
                ${gradient('ink', '3b92eb 1a3e9e 34187d')}
                ${gradient('star', 'fffba2 ffbc12 e87712')}
                <rect id="bd-paper" width="126" height="176" rx="6" stroke="#826952" fill="#fffbed" stroke-width=".9"/>
                <g id="bd-card">
                    <use href="#bd-paper"/>
                    <rect x="5" y="5" width="116" height="166" fill="url(#bd-ink)" rx="4"/>
                    <rect x="10" y="10" width="106" height="156" fill="none" stroke="#bfe7ff" stroke-width="1" rx="3"/>
                    <g transform="translate(63 88) rotate(-23)">
                        <circle r="44" stroke="#86c8f1" stroke-width="1.5" fill="none"/>
                        <circle r="37" fill="#0c2669" stroke="#fff4dd" stroke-width="3"/>
                        <ellipse rx="55" ry="15" stroke="#52dbff" stroke-width="4" fill="none"/>
                        <path d="M0-33L9-10 34-10 15 6 21 29 0 16 -21 29 -15 6 -34-10 -9-10Z" fill="url(#bd-star)" stroke="#fff" stroke-width="2"/>
                        <path d="M0-30V0L-9-10Z M0 0L30-9 13 5Z M0 0L19 26 0 15Z" fill="#fff3a5"/>
                    </g>
                    <path d="M19 30l2-7 6-2-6-2-2-7-2 7-6 2 6 2Z M106 163l2-7 6-2-6-2-2-7-2 7-6 2 6 2Z" fill="#fff5a9"/>
                    <path d="M6 97L86 6H103L6 121Z M6 130L120 9V16L6 137Z" fill="#fff" opacity=".09"/>
                </g>
            </defs>
            <use href="#bd-card" transform="translate(5 4) rotate(-11 63 88)"/>
            <use href="#bd-paper" transform="translate(1 5) rotate(3 63 88)"/>
            <use href="#bd-paper" transform="translate(0 3) rotate(2 63 88)"/>
            <use href="#bd-card"/>`);
    }

    function plant() {
        return svg('plant', '220 220', `
            <defs>
                ${gradient('green', 'c5e758 79ae34 235c3a')}
                ${gradient('pot', 'fff6d5 c58656 954427')}
                <g id="bd-leaf">
                    <path d="M0 5Q-35-56 2-102Q34-52 0 5" fill="url(#bd-green)" stroke="#325d28"/>
                    <path d="M0 5Q-9-52 2-102Q34-52 0 5" fill="#123d28" opacity=".28"/>
                    <path d="M-9-20Q-21-66-1-95" fill="none" stroke="#ffffbd" stroke-width="2" opacity=".42"/>
                </g>
            </defs>
            <circle cx="110" cy="110" r="69" fill="url(#bd-pot)"/>
            <circle cx="110" cy="110" r="58" fill="#372b20" stroke="#ffedad" stroke-width="5"/>
            <g transform="translate(110 110)">
                ${repeat(21, i => `<use href="#bd-leaf" transform="rotate(${i * 137 + 16}) scale(${1.08 - i * .038})"/>`)}
            </g>`);
    }

    function bloom() {
        return svg('bloom', '80 80', `
            <defs>${gradient('petal', 'fffdee ffd6da f49379')}</defs>
            <g transform="translate(40 40)">
                ${repeat(5, i => `<path transform="rotate(${i * 72})" d="M0 2C-37-23-8-47 4-36Q23-27 0 2" fill="url(#bd-petal)" stroke="#ef9a76"/>`)}
                <circle r="9" fill="#f3a220"/><circle cy="-2" r="7" fill="#ffda59"/>
            </g>`);
    }

    function cable() {
        return svg('cable', '280 270', `
            <defs><path id="bd-wire" d="M0 0C232 48 93 237 211 190S201 35 142 122S90 270 0 250"/></defs>
            <g fill="none">
                <use href="#bd-wire" stroke="#0d1433" stroke-width="11"/>
                <use href="#bd-wire" stroke="#303253" stroke-width="7"/>
                <use href="#bd-wire" stroke="#89a5c1" opacity=".67" stroke-width="1.7" y="-2"/>
            </g>`);
    }

    function render(desk, accessories = true) {
        const grain = desk === 'wood' || desk === 'picnic' ? figure() : '';
        if (!accessories) return grain;
        switch (desk) {
            case 'arcade': return cable() + stack() + memory(true);
            case 'picnic': return grain + '<div class="bd-cloth"></div>' + plant() + bloom() + stack();
            case 'studio': return '<div class="bd-sleeve"></div><div class="bd-sleeve"></div>';
            default: return grain + plant() + memory(false) + stack() + pencil();
        }
    }

    return {render};
})();
