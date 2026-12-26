// 1.5.0 M4 그림: 생떼 카드 3장(ACT_29·30·34), 특수 승리 2종(LAW_12·13), 초증강 2종(SUPER_22·23)과 승리 무대 소품.
// 저장소 안에서 직접 그린 벡터(SVG)를 굽는다. 실행: node tools/art/v150_m4/build.js (Playwright/Chromium 필요).
// 같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다. OUT_DIR=폴더 를 주면 저장소 대신 그 폴더에 쓴다.
const fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const ROOT = process.env.OUT_DIR || path.resolve(__dirname, '../../..');
const INK = '#2b1511';
const g = (id, a, b, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
const rg = (id, a, b, r = .6) => `<radialGradient id="${id}" cx=".5" cy=".5" r="${r}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></radialGradient>`;
const line = (d, w = 12, c = INK, x = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round" ${x}/>`;
const shape = (d, fill, w = 12, x = '') => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" ${x}/>`;
const spot = (d, c = '#fff', o = 1) => `<path d="${d}" fill="${c}" opacity="${o}"/>`;
const at = (x, y, s, r, body) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})">${body}</g>`;
const star = (x, y, s, c = '#ffe08a') => at(x, y, s, 0, spot('M0 -40 Q5 -5 34 0 Q5 5 0 40 Q-5 5 -34 0 Q-5 -5 0 -40Z', c));

// 표정 있는 말: 원점은 발밑 가운데, 키 약 260
const FACES = {
  panic: `<circle cx="-24" cy="-196" r="13" fill="#fff" stroke="${INK}" stroke-width="6"/><circle cx="24" cy="-196" r="13" fill="#fff" stroke="${INK}" stroke-width="6"/><circle cx="-24" cy="-196" r="4" fill="${INK}"/><circle cx="24" cy="-196" r="4" fill="${INK}"/><path d="M-20 -164 q10 -12 20 0 t20 0" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round"/>`,
  angry: `${line('M-42 -218 L-14 -204 M42 -218 L14 -204', 9)}<circle cx="-24" cy="-194" r="9" fill="${INK}"/><circle cx="24" cy="-194" r="9" fill="${INK}"/><path d="M-20 -158 q20 -18 40 0" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>`,
  smug: `${line('M-40 -196 q14 -14 28 0 M12 -196 q14 -14 28 0', 8)}<path d="M-24 -170 q28 26 48 -6" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>`,
  dizzy: `${line('M-36 -206 l22 20 m0 -20 l-22 20 M14 -206 l22 20 m0 -20 l-22 20', 7)}<ellipse cx="0" cy="-160" rx="13" ry="10" fill="${INK}"/>`,
};
const pawn = (x, y, s, r, id, face = 'panic') => at(x, y, s, r, `
  ${shape('M-84 0 Q-90 -30 -58 -40 Q-34 -70 -32 -124 H32 Q34 -70 58 -40 Q90 -30 84 0 Q0 26 -84 0Z', `url(#${id})`, 13)}
  <path d="M30 -118 Q34 -70 56 -40 Q84 -30 80 -2 Q50 10 22 12 Q34 -50 14 -118Z" fill="#000" opacity=".16"/>
  <circle cx="0" cy="-188" r="70" fill="url(#${id})" stroke="${INK}" stroke-width="13"/>
  <path d="M-50 -214 Q-36 -246 -6 -248 Q-30 -232 -38 -206Z" fill="#fff" opacity=".75"/>
  <path d="M-58 -30 Q-44 -44 -36 -70 L-22 -70 Q-26 -40 -44 -22Z" fill="#fff" opacity=".5"/>${FACES[face]}`);
const COLORS = g('red', '#ff8f7d', '#d5382f') + g('blue', '#8fd0ff', '#2f7de0') + g('green', '#a7ec7d', '#3aa44a') + g('gold', '#fff0a0', '#f2a516') + g('cream', '#fff7e2', '#e6cfa2') + g('purple', '#d3a5ff', '#7b3fc9');
const die = (x, y, s, r) => at(x, y, s, r, `${shape('M-80 -46 L0 -86 L80 -46 V46 L0 90 L-80 46Z', '#fff')}
  <path d="M0 -4 L80 -46 V46 L0 90Z" fill="#cfd8ea"/><path d="M-80 -46 L0 -4 V90 L-80 46Z" fill="#eef2fa"/>
  ${line('M-80 -46 L0 -4 L80 -46 M0 -4 V90', 9)}<ellipse cx="0" cy="-46" rx="17" ry="9" fill="#e23b3b"/>
  <ellipse cx="-58" cy="-8" rx="8" ry="12" fill="${INK}"/><ellipse cx="-22" cy="52" rx="8" ry="12" fill="${INK}"/><ellipse cx="-40" cy="22" rx="8" ry="12" fill="${INK}"/>
  <ellipse cx="22" cy="18" rx="8" ry="12" fill="${INK}"/><ellipse cx="58" cy="32" rx="8" ry="12" fill="${INK}"/><ellipse cx="22" cy="58" rx="8" ry="12" fill="${INK}"/><ellipse cx="58" cy="-8" rx="8" ry="12" fill="${INK}"/>`);
// 불꽃 한 줄기 (원점 = 밑동 가운데, 위로 200)
const flame = (x, y, s, r) => at(x, y, s, r, `${shape('M0 0 C-70 -8 -84 -74 -48 -116 C-44 -92 -30 -86 -24 -92 C-36 -140 -4 -176 22 -204 C16 -160 46 -146 58 -104 C64 -118 62 -128 60 -136 C96 -84 80 -6 0 0Z', '#f04f23', 10)}
  <path d="M2 -8 C-44 -14 -46 -62 -20 -84 C-14 -66 0 -72 0 -88 C0 -108 10 -122 20 -134 C22 -104 46 -90 46 -58 C46 -26 30 -8 2 -8Z" fill="#ffb02e"/><path d="M6 -14 C-14 -16 -18 -42 2 -58 C6 -48 24 -48 24 -34 C24 -22 18 -14 6 -14Z" fill="#fff0a8"/>`);
// 앞으로 뻗은 손가락: 원점 = 손목 왼쪽, 오른쪽으로 420
const hand = `
  ${shape('M-10 -78 L70 -92 L78 92 L-10 78Z', '#2a3350', 13)}<path d="M-4 40 L74 50 L77 86 L-4 72Z" fill="#000" opacity=".28"/>
  ${shape('M64 -84 Q92 -98 112 -92 L116 92 Q92 98 70 84Z', '#fff', 12)}
  ${shape('M110 -84 C150 -112 206 -112 240 -92 L396 -74 C430 -70 430 -22 396 -20 L270 -18 C284 0 282 20 268 30 C282 48 274 70 256 76 C258 98 238 110 214 108 L146 104 C128 102 116 96 110 88Z', 'url(#skin)', 14)}
  <path d="M116 78 C128 92 160 92 214 96 C234 98 250 92 250 74 C262 70 270 56 258 40 C200 52 150 50 114 34Z" fill="#c9723f" opacity=".45"/>
  ${line('M270 -18 L214 -14 M268 30 L206 28 M256 76 L200 70 M214 -14 q-22 2 -20 22', 10)}
  ${shape('M150 -96 C168 -136 214 -140 232 -118 C244 -102 226 -78 200 -70 C184 -60 170 -58 158 -62Z', 'url(#skin)', 12)}
  <path d="M388 -66 q22 4 22 18 q0 14 -18 16 q-10 -16 -4 -34Z" fill="#fff" opacity=".85"/>
  <path d="M250 -80 L372 -66" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".55"/>`;
const HANDS = g('skin', '#ffe3c4', '#f0a878');
// 저울 부품
const STAND = `
  ${shape('M118 470 Q126 430 200 424 H312 Q386 430 394 470 Q396 492 370 492 H142 Q116 492 118 470Z', 'url(#au)', 14)}<path d="M136 474 Q256 494 376 474 L372 484 H142Z" fill="#8a4d06" opacity=".5"/>
  ${shape('M232 426 Q246 330 236 120 H276 Q266 330 280 426Z', 'url(#au)', 13)}<path d="M246 130 Q254 320 246 416" stroke="#fffbe0" stroke-width="8" fill="none" opacity=".8"/>
  ${shape('M214 300 Q256 278 298 300 Q256 326 214 300Z', 'url(#au)', 11)}
  <circle cx="256" cy="92" r="42" fill="url(#au)" stroke="${INK}" stroke-width="13"/>${spot('M256 64 l8 18 20 3 -14 14 3 20 -17 -9 -17 9 3 -20 -14 -14 20 -3Z', '#fff6c9')}
  ${line('M160 450 H352', 7, '#fff3b0', 'opacity=".8"')}`;
const BEAM = `${shape('M20 60 Q18 34 46 36 Q150 52 256 28 Q362 52 466 36 Q494 34 492 60 Q490 82 464 78 Q360 66 256 84 Q152 66 48 78 Q22 82 20 60Z', 'url(#au)', 12)}
  ${line('M54 50 Q150 62 256 42 Q362 62 458 50', 6, '#fffbe0', 'opacity=".85"')}<circle cx="256" cy="56" r="26" fill="#d5382f" stroke="${INK}" stroke-width="10"/><circle cx="248" cy="48" r="8" fill="#fff" opacity=".85"/>
  <circle cx="44" cy="58" r="13" fill="#fff0a0" stroke="${INK}" stroke-width="8"/><circle cx="468" cy="58" r="13" fill="#fff0a0" stroke="${INK}" stroke-width="8"/>`;
const PAN = `${line('M128 8 L22 176 M128 8 L234 176 ', 7, '#7a4305')}${line('M128 8 L22 176 M128 8 L234 176', 3, '#ffd76a')}
  ${shape('M8 172 H248 Q240 236 128 240 Q16 236 8 172Z', 'url(#au)', 12)}<path d="M26 184 H150 Q100 196 40 200Z" fill="#fffbe0" opacity=".8"/><path d="M150 232 Q226 226 238 184 Q200 214 150 232Z" fill="#8a4d06" opacity=".5"/>`;
const GOLD = g('au', '#ffe98a', '#dd8d10');
const night = (a = '#26205c', b = '#0d0b2c') => `${rg('nt', a, b, .72)}<rect width="512" height="512" fill="url(#nt)"/>`;
// 굽은 화살: 원 둘레를 따라 도는 띠 + 화살촉 (시계 반대 방향)
const swirl = (cx, cy, r, from, to, w, c, tip = true) => {
  const p = (a, q = r) => [cx + Math.cos(a) * q, cy + Math.sin(a) * q * .62];
  const pts = (q0, q1) => Array.from({ length: 41 }, (_, i) => { const t = i / 40, a = from + (to - from) * t; return p(a, r + (q0 * (1 - t) * .25 + q1 * t) * w); });
  const o = pts(.5, .5), n = pts(-.5, -.5).reverse();
  let d = 'M' + o.concat(n).map(v => v.map(z => z.toFixed(1)).join(' ')).join('L') + 'Z';
  let out = shape(d, c, 11);
  if (tip) {
    const s = Math.sign(to - from), a = to, [ax, ay] = p(a + s * .36), [bx, by] = p(a, r + w * 1.25), [ex, ey] = p(a, r - w * 1.25);
    out += shape(`M${ax} ${ay}L${bx} ${by}L${ex} ${ey}Z`, c, 11);
  }
  return out;
};

const OMR_ROWS = [0, 2, 1, 3, 4, 1, 2].map((m, i) => `<g transform="translate(0 ${i * 62})">
  <rect x="0" y="0" width="54" height="46" rx="6" fill="#ffd9d2"/><text x="27" y="34" font-family="Arial" font-weight="900" font-size="30" text-anchor="middle" fill="#d5382f">${i + 1}</text>
  ${[0, 1, 2, 3, 4].map(k => `<rect x="${76 + k * 62}" y="4" width="40" height="38" rx="19" fill="${k === m ? '#231a2b' : '#fff'}" stroke="#e0695d" stroke-width="5"/>${k === m ? '' : `<text x="${96 + k * 62}" y="33" font-family="Arial" font-weight="700" font-size="25" text-anchor="middle" fill="#e0695d">${k + 1}</text>`}`).join('')}</g>`).join('');

const CARDS = {
  // OMR 밀려 쓰기: 한 칸씩 밀린 답안지와 얼어붙은 말
  ACT_29: `${COLORS}${g('bg', '#dff1ff', '#a9cff2')}${g('pc', '#ffd84d', '#f0a01c')}<rect width="1024" height="768" fill="url(#bg)"/>
    ${spot('M0 610 H1024 V768 H0Z', '#c98d52')}${spot('M0 610 H1024 V632 H0Z', '#e8b478')}${[90, 380, 700].map(x => line(`M${x} 690 h150`, 7, '#a56c36')).join('')}
    ${spot('M612 120 L700 60 M0 0', '#fff')}
    <g transform="translate(476 78) rotate(9)">${shape('M-24 -30 H436 V590 H-24Z', '#fffdf4', 14)}<rect x="-24" y="-30" width="460" height="56" fill="#ff8d7f"/>${line('M20 -2 h150 M210 -2 h90', 12, '#fff')}
      ${line('M-24 -30 H436 V590 H-24Z', 14)}<g transform="translate(18 62)">${OMR_ROWS}</g></g>
    ${[0, 1, 2].map(i => at(890 - i * 14, 236 + i * 122, .9, 8, shape('M-20 -40 H20 V6 H44 L0 54 L-44 6 H-20Z', '#ff4f43', 11))).join('')}
    ${pawn(250, 640, 1.62, -6, 'blue', 'panic')}
    ${at(116, 250, 1, 0, shape('M0 -40 Q34 8 0 26 Q-34 8 0 -40Z', '#8fdcff', 9))}${at(404, 214, .8, 0, shape('M0 -40 Q34 8 0 26 Q-34 8 0 -40Z', '#8fdcff', 9))}
    ${line('M150 128 l-28 -52 M222 104 l-8 -62 M300 110 l22 -56', 13, '#ff6a4d')}
    <g transform="translate(396 560) rotate(-38)">${shape('M0 -26 H210 L272 0 L210 26 H0Z', 'url(#pc)', 12)}${shape('M210 -26 L272 0 L210 26 Q222 0 210 -26Z', '#ffe9c7', 9)}${spot('M250 -9 L272 0 L250 9Z', INK)}${shape('M-46 -26 H0 V26 H-46 Q-60 0 -46 -26Z', '#ff8f9c', 11)}${line('M6 -8 H204', 6, '#fff2b8')}</g>`,
  // 트릭: 모자에서 다른 판정 도구가 튀어나온다
  ACT_30: `${COLORS}${rg('bg', '#7a4bd6', '#2a1660', .75)}${g('hat', '#4a4068', '#1c1430')}<rect width="1024" height="768" fill="url(#bg)"/>
    ${Array.from({ length: 12 }, (_, i) => `<path d="M512 430 L${512 + 900 * Math.cos(i * Math.PI / 6)} ${430 + 900 * Math.sin(i * Math.PI / 6)} L${512 + 900 * Math.cos(i * Math.PI / 6 + .22)} ${430 + 900 * Math.sin(i * Math.PI / 6 + .22)}Z" fill="#fff" opacity=".07"/>`).join('')}
    ${shape('M0 0 H190 Q150 300 40 520 Q14 640 0 768Z', '#d2323a', 14)}${shape('M1024 0 H834 Q874 300 984 520 Q1010 640 1024 768Z', '#d2323a', 14)}${line('M60 0 Q60 260 14 470 M124 0 Q104 270 40 470 M964 0 Q964 260 1010 470 M900 0 Q920 270 984 470', 10, '#8f1822')}
    <ellipse cx="512" cy="700" rx="360" ry="44" fill="#140a30" opacity=".55"/>
    ${die(318, 250, 1.3, -16)}
    ${at(724, 252, 1.25, 18, `${shape('M-34 -110 Q0 -128 34 -110 V96 Q0 118 -34 96Z', '#f1c27a', 12)}${spot('M-20 -100 Q-8 -108 -2 -108 V98 Q-14 98 -20 92Z', '#fff', .55)}${line('M-14 -56 l28 26 m0 -26 l-28 26 M-14 10 l28 26 m0 -26 l-28 26', 9)}`)}
    ${line('M428 156 Q512 86 604 144', 22, '#ffe066')}${shape('M590 98 L668 170 L570 192Z', '#ffe066', 10)}${line('M612 372 Q520 428 436 372', 22, '#7be0ff')}${shape('M452 324 L372 354 L444 414Z', '#7be0ff', 10)}
    ${shape('M348 476 L388 706 Q512 742 636 706 L676 476Z', 'url(#hat)', 15)}${shape('M372 616 L384 676 Q512 712 640 676 L652 616 Q512 652 372 616Z', '#ffcf3f', 11)}
    ${shape('M250 470 Q250 424 512 424 Q774 424 774 470 Q774 518 512 518 Q250 518 250 470Z', 'url(#hat)', 15)}<ellipse cx="512" cy="468" rx="166" ry="28" fill="#0c0718" stroke="${INK}" stroke-width="10"/>
    ${spot('M396 540 L416 640 Q430 648 446 650 L424 548Z', '#fff', .25)}
    <g transform="translate(700 610) rotate(-34)">${shape('M0 -14 H230 V14 H0Z', '#1c1430', 11)}${shape('M182 -14 H236 V14 H182Z', '#fff', 11)}</g>
    ${star(512, 330, 1.5, '#fff3b0')}${star(214, 420, .8)}${star(830, 420, .9)}${star(512, 62, .8)}${star(900, 640, .7)}${star(168, 620, .6)}`,
  // 옥상으로 따라와!: 옥상 난간 앞, 한 녀석이 부르고 둘이 끌려온다
  ACT_34: `${COLORS}${g('sky', '#ff9a5a', '#ffe0a0')}${g('fl', '#a8b2c4', '#76819a')}<rect width="1024" height="768" fill="url(#sky)"/><circle cx="512" cy="300" r="150" fill="#fff2b8" opacity=".9"/>
    ${spot('M0 392 L80 340 H170 V300 H260 V372 H380 V330 H470 V392 H640 V318 H730 V360 H850 V290 H940 V350 H1024 V470 H0Z', '#b5563c', .55)}
    ${Array.from({ length: 27 }, (_, i) => line(`M${-120 + i * 48} 520 L${60 + i * 48} 200 M${-120 + i * 48} 200 L${60 + i * 48} 520`, 4, '#3f8a63', 'opacity=".75"')).join('')}
    ${[60, 366, 672, 978].map(x => shape(`M${x - 11} 180 H${x + 11} V540 H${x - 11}Z`, '#58b382', 9)).join('')}${shape('M-20 186 H1044 V208 H-20Z', '#58b382', 9)}
    ${shape('M-20 516 H1044 V790 H-20Z', 'url(#fl)', 13)}${line('M0 620 H1024 M210 526 L120 768 M512 526 V768 M814 526 L904 768', 6, '#5d6880')}
    ${[0, 1, 2].map(i => line(`M${650 + i * 12} ${470 + i * 62} h${330 - i * 20}`, 13, '#fff', 'opacity=".55"')).join('')}
    ${pawn(724, 668, 1.12, 10, 'blue', 'panic')}${pawn(908, 640, 1.0, 14, 'green', 'panic')}
    ${pawn(322, 712, 1.75, -4, 'red', 'angry')}
    <g transform="translate(268 294) rotate(-24) scale(.8)">${shape('M-46 -16 H46 V16 H-46Z', '#ffe9c7', 9)}${line('M-14 -14 V14 M14 -14 V14', 6, '#c98d52')}</g>
    <g transform="translate(468 556) rotate(-8)">${shape('M-46 -50 Q-54 46 -22 58 H60 Q86 50 82 -8 Q80 -44 52 -48 L-2 -50 Q-10 -118 -34 -120 Q-60 -118 -46 -50Z', '#ff8f7d', 13)}${line('M30 -46 V4 M58 -44 V6 M4 -46 V0', 9)}</g>
    ${line('M150 300 l-54 -30 M138 372 h-66 M178 238 l-34 -54', 14, '#d5382f')}
    ${at(604, 300, 1, 0, shape('M0 -40 Q34 8 0 26 Q-34 8 0 -40Z', '#8fdcff', 9))}`,
};
const ICONS = {
  'laws/LAW_12': `${GOLD}${COLORS}${night('#3a2f7a')}<circle cx="256" cy="150" r="210" fill="#ffcf4d" opacity=".12"/>
    ${Array.from({ length: 16 }, (_, i) => `<path d="M256 118 L${256 + 330 * Math.cos(i * Math.PI / 8)} ${118 + 330 * Math.sin(i * Math.PI / 8)} L${256 + 330 * Math.cos(i * Math.PI / 8 + .12)} ${118 + 330 * Math.sin(i * Math.PI / 8 + .12)}Z" fill="#ffe08a" opacity=".16"/>`).join('')}
    ${at(26, 32, .9, 0, STAND)}${at(40, 78, .84, 0, BEAM)}
    ${line('M78 134 V262 M434 134 V262', 7, '#7a4305')}${pawn(78, 274, .47, 0, 'red', 'smug')}${pawn(434, 274, .47, 0, 'red', 'smug')}
    ${at(-7, 132, .66, 0, PAN)}${at(349, 132, .66, 0, PAN)}${star(256, 34, .7)}${star(96, 60, .6)}${star(426, 56, .5)}`,
  'laws/LAW_13': `${HANDS}${COLORS}${night('#5a1826', '#1a0713')}
    ${flame(120, 470, 1.7, -14)}${flame(396, 478, 1.75, 12)}${flame(256, 500, 2.1, 0)}${flame(66, 330, .9, -40)}
    ${at(66, 300, .98, -20, hand)}
    ${at(356, 356, 1, -8, `<text x="0" y="0" font-family="Arial Black, Arial" font-weight="900" font-size="150" text-anchor="middle" fill="#ffe066" stroke="${INK}" stroke-width="26" paint-order="stroke" stroke-linejoin="round">×2</text>`)}
    ${star(446, 70, .9)}${star(92, 96, .7)}`,
  'augments/SUPER_22': `${COLORS}${night()}${swirl(256, 278, 196, .35, -2.35, 46, '#ff5a4e')}${swirl(256, 278, 196, 3.5, .8, 46, '#3fa9ff')}
    ${pawn(262, 356, 1.02, 0, 'gold', 'dizzy')}${line('M392 176 h54 M404 214 h70 M392 252 h46', 11, '#ffe08a')}${star(92, 92, .8)}${star(430, 440, .7)}${star(430, 74, .55)}`,
  'augments/SUPER_23': `${COLORS}${night('#3c2a7e')}
    ${[[232, 462, 40, 13], [250, 420, 66, 17], [264, 366, 96, 21], [256, 300, 134, 25], [246, 222, 174, 29]].map(([x, y, r, h], i) => shape(`M${x - r} ${y - h} Q${x} ${y + h * 1.4} ${x + r} ${y - h} Q${x + r * 1.02} ${y + h * .8} ${x + r * .72} ${y + h * 1.1} Q${x} ${y + h * 3.1} ${x - r * .72} ${y + h * 1.1} Q${x - r * 1.02} ${y + h * .8} ${x - r} ${y - h}Z`, ['#6fb6ff', '#8b6bff'][i % 2], 11) + line(`M${x - r * .7} ${y + h * .7} Q${x - r * .2} ${y + h * 1.7} ${x + r * .3} ${y + h * 1.6}`, 7, '#fff', 'opacity=".6"')).join('')}
    ${pawn(116, 214, .62, -26, 'red', 'dizzy')}${pawn(410, 246, .66, 22, 'green', 'panic')}${pawn(252, 196, .62, 6, 'gold', 'dizzy')}
    ${at(168, 392, .74, -18, `${shape('M-70 0 Q-60 -54 0 -56 Q60 -54 70 0Z', '#5a6478', 11)}${shape('M-84 0 H84 V26 H-84Z', '#3a4256', 11)}<circle cx="0" cy="-60" r="15" fill="#ff4f43" stroke="${INK}" stroke-width="9"/>`)}
    ${die(372, 398, .52, 18)}${star(40, 60, .6)}${star(436, 46, .6)}${star(60, 320, .7)}`,
};
const PROPS = {
  'assets/fx/balance_v150/stand.webp': [512, 512, 512, `${GOLD}${STAND}`],
  'assets/fx/balance_v150/beam.webp': [512, 112, 512, `${GOLD}${BEAM}`],
  'assets/fx/balance_v150/pan.webp': [256, 256, 256, `${GOLD}${PAN}`],
  'assets/fx/double_back_v150/hand.webp': [448, 256, 448, `${HANDS}${at(20, 134, 1, 0, hand)}`],
};

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const bake = async (file, w, h, out, body, opaque) => {
    const oh = Math.round(out * h / w), to = path.join(ROOT, file);
    fs.mkdirSync(path.dirname(to), { recursive: true });
    await page.setViewportSize({ width: out, height: oh });
    await page.setContent(`<style>*{margin:0}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" width="${out}" height="${oh}" viewBox="0 0 ${w} ${h}">${body}</svg>`);
    const png = await page.screenshot({ omitBackground: !opaque });
    if (file.endsWith('.webp')) {
      const data = await page.evaluate(async (src) => { const i = new Image(); i.src = src; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; c.getContext('2d').drawImage(i, 0, 0); return c.toDataURL('image/webp', .86).split(',')[1]; }, 'data:image/png;base64,' + png.toString('base64'));
      fs.writeFileSync(to, Buffer.from(data, 'base64'));
    } else fs.writeFileSync(to, png);
    console.log(file, fs.statSync(to).size);
  };
  for (const [id, body] of Object.entries(CARDS)) await bake(`assets/cards/${id}.png`, 1024, 768, 640, body, true);
  for (const [id, body] of Object.entries(ICONS)) await bake(`content_trickcal/illustrations/${id}.png`, 512, 512, 512, body, true);
  for (const [file, [w, h, out, body]] of Object.entries(PROPS)) await bake(file, w, h, out, body, false);
  await browser.close();
})();
