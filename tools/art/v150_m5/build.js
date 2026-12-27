// 1.5.0 M5 그림: 도전과제 배지 ACH_31~40 의 가운데 그림 (공유 외곽 프레임은 화면에서 덮는다, scenes/achievement_art.gd).
// 저장소 안에서 직접 그린 벡터(SVG)를 굽는다. 실행: node tools/art/v150_m5/build.js (Playwright/Chromium 필요).
// 같은 경로에 정식 그림(150px)을 덮어쓰면 그대로 바뀐다. OUT_DIR=폴더 를 주면 저장소 대신 그 폴더에 쓴다.
const fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const ROOT = process.env.OUT_DIR || path.resolve(__dirname, '../../..');
const DIR = 'assets/ui/trickcal/achievement_runtime';
const INK = '#4a2309';
const g = (id, a, b, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
const line = (d, w = 14, c = INK, x = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round" ${x}/>`;
const shape = (d, fill, w = 14, x = '') => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" ${x}/>`;
const spot = (d, c = '#fff', o = 1) => `<path d="${d}" fill="${c}" opacity="${o}"/>`;
const at = (x, y, s, r, body) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})">${body}</g>`;
const star = (x, y, s) => at(x, y, s, 0, shape('M0 -46 Q7 -9 38 0 Q7 9 0 46 Q-7 9 -38 0 Q-7 -9 0 -46Z', '#ffe680', 12));
const ray = (d) => line(d, 22) + line(d, 9, '#ffe680');
// 바탕: 분류 색 + 왼쪽 위 광택 + 오른쪽 아래 그늘 (기존 30종과 같은 문법)
const bg = (c, dark) => `<rect width="512" height="512" fill="${c}"/><path d="M512 330 Q470 470 300 512 H512Z" fill="${dark}"/><path d="M34 120 Q40 40 130 34 Q190 32 206 44 Q120 58 86 92 Q56 122 40 150 Q32 146 34 120Z" fill="#fff" opacity=".55"/>`;
const MINT = bg('#52d4ae', '#3fc09b'), NAVY = bg('#132c7c', '#0e2164'), SKY = bg('#42bdfb', '#2ba4e6'), PURPLE = bg('#983ce0', '#8230c6'), BROWN = bg('#b05c30', '#984b24'), YELLOW = bg('#fcbc16', '#eda408');
const DEF = `<defs>${g('au', '#ffe98a', '#f5a91c')}${g('red', '#ff7d66', '#d8342c')}${g('wood', '#d9924e', '#a55f28')}${g('leaf', '#a6e85f', '#3fa443')}${g('cream', '#fffaf0', '#f0d9b4')}${g('steel', '#eef4fb', '#a9b9cd')}</defs>`;

const pawn = (fill, face) => `${shape('M-88 0 Q-94 -34 -60 -44 Q-36 -74 -34 -126 H34 Q36 -74 60 -44 Q94 -34 88 0 Q0 26 -88 0Z', fill)}<circle cx="0" cy="-184" r="72" fill="${fill}" stroke="${INK}" stroke-width="14"/><path d="M-48 -212 Q-34 -242 -4 -244 Q-28 -228 -36 -202Z" fill="#fff" opacity=".8"/>${face}`;
const paw = (c) => `<g fill="${c}" stroke="${INK}" stroke-width="13" stroke-linejoin="round"><path d="M0 -14 C44 -14 74 30 66 62 C58 92 26 84 0 84 C-26 84 -58 92 -66 62 C-74 30 -44 -14 0 -14Z"/><ellipse cx="-74" cy="-18" rx="24" ry="32" transform="rotate(-24 -74 -18)"/><ellipse cx="-28" cy="-60" rx="25" ry="34" transform="rotate(-8 -28 -60)"/><ellipse cx="28" cy="-60" rx="25" ry="34" transform="rotate(8 28 -60)"/><ellipse cx="74" cy="-18" rx="24" ry="32" transform="rotate(24 74 -18)"/></g>`;
const tree = `${shape('M-22 60 H22 V130 H-22Z', 'url(#wood)')}${shape('M0 -150 L70 -40 H42 L92 66 H-92 L-42 -40 H-70Z', 'url(#leaf)')}<path d="M-6 -112 L-42 -52 H-20 L-58 40" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".5"/>`;
// 동물 얼굴 (원점 = 얼굴 가운데, 반지름 약 78)
const eyes = `<circle cx="-28" cy="-6" r="9" fill="${INK}"/><circle cx="28" cy="-6" r="9" fill="${INK}"/>`;
const HEADS = {
  tiger: `<g fill="#ffa733" stroke="${INK}" stroke-width="13"><circle cx="-56" cy="-56" r="27"/><circle cx="56" cy="-56" r="27"/><circle r="78"/></g>${line('M0 -72 V-44 M-24 -66 L-20 -46 M24 -66 L20 -46 M-74 8 h24 M74 8 h-24', 11)}<ellipse cx="0" cy="34" rx="36" ry="26" fill="#fff6e2"/>${eyes}${line('M-16 34 q8 12 16 0 q8 12 16 0', 8)}<ellipse cx="0" cy="22" rx="11" ry="8" fill="${INK}"/>`,
  bear: `<g fill="#c98247" stroke="${INK}" stroke-width="13"><circle cx="-56" cy="-54" r="29"/><circle cx="56" cy="-54" r="29"/><circle r="78"/></g><ellipse cx="0" cy="32" rx="38" ry="29" fill="#ffe8c6"/>${eyes}<ellipse cx="0" cy="20" rx="13" ry="10" fill="${INK}"/>${line('M-16 38 q16 16 32 0', 8)}`,
  fox: `${shape('M-76 -12 L-72 -100 L-24 -66 H24 L72 -100 L76 -12 Q60 50 0 80 Q-60 50 -76 -12Z', '#ff7a45', 13)}<path d="M-66 8 Q-30 14 0 44 Q30 14 66 8 Q48 46 0 72 Q-48 46 -66 8Z" fill="#fff6e8"/>${line('M-42 -10 q14 -14 28 0 M14 -10 q14 -14 28 0', 9)}<ellipse cx="0" cy="52" rx="12" ry="9" fill="${INK}"/>`,
  lion: `<path d="M0 -104 L30 -88 L62 -88 L76 -58 L100 -34 L92 0 L100 34 L76 58 L62 88 L30 88 L0 104 L-30 88 L-62 88 L-76 58 L-100 34 L-92 0 L-100 -34 L-76 -58 L-62 -88 L-30 -88Z" fill="#fff3da" stroke="${INK}" stroke-width="13" stroke-linejoin="round"/><circle r="62" fill="#ffd9a0" stroke="${INK}" stroke-width="10"/>${eyes}${line('M-14 30 q7 10 14 0 q7 10 14 0', 8)}<ellipse cx="0" cy="18" rx="10" ry="7" fill="${INK}"/>`,
};
const flame = `${shape('M0 0 C-74 -8 -88 -78 -50 -122 C-46 -98 -32 -90 -26 -96 C-38 -146 -4 -184 22 -212 C16 -166 48 -152 60 -108 C66 -122 64 -132 62 -140 C100 -88 84 -6 0 0Z', '#f4572a')}${spot('M2 -10 C-44 -16 -46 -64 -20 -86 C-14 -68 0 -74 0 -90 C0 -110 10 -124 20 -136 C22 -106 46 -92 46 -60 C46 -28 30 -10 2 -10Z', '#ffc23a')}`;

const BADGES = {
  // 수인 숲 첫 걸음: 숲 사이 발자국 깃발
  ACH_31: `${MINT}${at(104, 330, 1.02, 0, tree)}${at(412, 330, 1.02, 0, tree)}
    ${shape('M150 418 Q256 380 362 418 Q392 462 256 466 Q120 462 150 418Z', '#8fdc6a')}${at(256, 268, 1.42, 0, paw('url(#au)'))}${star(256, 88, 1)}${star(158, 126, .62)}${star(354, 126, .62)}`,
  // 잔칫상 막타 장인: 왕고기 접시
  ACH_32: `${NAVY}${shape('M58 356 Q256 316 454 356 Q444 430 256 438 Q68 430 58 356Z', 'url(#cream)')}${line('M104 376 Q256 408 408 376', 9, '#d8b27c')}
    ${shape('M196 424 H316 L332 462 H180Z', 'url(#au)')}
    ${at(256, 268, 1, -24, `${shape('M96 -26 H176 Q180 -62 208 -54 Q226 -46 214 -24 Q238 -18 232 8 Q222 30 196 18 H96Z', 'url(#cream)')}${shape('M-150 -8 C-150 -94 -70 -112 0 -100 C70 -90 124 -50 124 -4 C124 44 66 84 -10 88 C-90 92 -150 62 -150 -8Z', 'url(#wood)')}<path d="M-108 -30 Q-88 -74 -26 -72" fill="none" stroke="#ffe2b8" stroke-width="18" stroke-linecap="round" opacity=".85"/>${line('M-40 40 q26 14 54 4 M30 22 q22 4 40 -10', 11, '#7a3d12')}`)}
    ${star(256, 72, 1)}${star(140, 108, .66)}${star(400, 104, .66)}`,
  // 완벽한 균형: 황금 저울
  ACH_33: `${NAVY}${shape('M236 128 H276 L288 410 H224Z', 'url(#au)')}${shape('M150 448 Q158 402 256 400 Q354 402 362 448Z', 'url(#au)')}
    ${line('M112 156 L58 306 M112 156 L166 306 M400 156 L346 306 M400 156 L454 306', 10, '#ffe08a')}
    ${shape('M92 142 Q256 100 420 142 V170 Q256 134 92 170Z', 'url(#au)')}<circle cx="256" cy="118" r="34" fill="url(#red)" stroke="${INK}" stroke-width="14"/>
    ${shape('M36 304 H188 Q178 366 112 368 Q46 366 36 304Z', 'url(#au)')}${shape('M324 304 H476 Q466 366 400 368 Q334 366 324 304Z', 'url(#au)')}
    ${at(112, 300, .52, 0, pawn('url(#red)', ''))}${at(400, 300, .52, 0, pawn('url(#red)', ''))}${star(256, 48, .7)}`,
  // 배로 갚아준다!: 불타는 주먹과 2배
  ACH_34: `${NAVY}${at(150, 470, 1.6, -12, flame)}${at(366, 470, 1.6, 12, flame)}${at(256, 480, 1.9, 0, flame)}
    ${at(250, 262, 1.08, -8, `${shape('M-70 86 H78 V168 H-70Z', 'url(#au)')}${shape('M-112 -20 Q-120 -96 -66 -100 Q-52 -122 -20 -112 Q2 -132 32 -114 Q62 -126 80 -100 Q118 -92 116 -44 V40 Q112 100 40 102 H-44 Q-112 96 -112 -20Z', 'url(#cream)')}${line('M-60 -96 V-34 M-14 -108 V-36 M36 -108 V-36 M-104 -8 Q-40 -44 22 -10 Q44 16 12 34 L-46 36', 13)}`)}
    ${at(384, 142, .86, 8, `<text text-anchor="middle" font-family="Arial Black,Arial" font-weight="900" font-size="128" fill="#ffe680" stroke="${INK}" stroke-width="26" paint-order="stroke" stroke-linejoin="round">×2</text>`)}${star(98, 108, .7)}`,
  // 찍기 신공: 별이 나온 육각 연필
  ACH_35: `${SKY}${at(262, 292, .98, -38, `${shape('M-196 -54 H92 V54 H-196Z', 'url(#au)')}<path d="M-190 -22 H92 V20 H-190Z" fill="#fff1a8"/>${line('M-196 -20 H92 M-196 20 H92', 8)}${shape('M92 -54 L196 0 L92 54Z', 'url(#cream)')}${spot('M158 -20 L200 0 L158 20Z', INK)}${shape('M-196 -54 H-228 Q-258 0 -228 54 H-196Z', 'url(#red)')}`)}
    ${at(196, 190, 1.8, 0, `<path d="M0 -62 L18 -22 L60 -18 L28 12 L38 54 L0 32 L-38 54 L-28 12 L-60 -18 L-18 -22Z" fill="#fff36b" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>`)}
    ${star(380, 96, .8)}${star(432, 300, .62)}${ray('M56 330 l-20 14 M76 90 l-14 -18')}`,
  // 전설의 월척: 물 위로 솟은 황금 대어
  ACH_36: `${SKY}${line('M470 -6 Q440 100 372 154', 9)}${shape('M-20 400 Q60 352 130 400 T290 400 T450 400 T560 400 V540 H-20Z', '#1c78cf')}${line('M40 444 q34 -20 70 0 M330 446 q34 -20 70 0', 12, '#8fdcff')}
    ${at(246, 262, 1.16, -34, `${shape('M-116 0 L-206 -74 Q-186 0 -206 74Z', 'url(#au)')}${shape('M-40 -76 Q0 -140 70 -92Z', 'url(#au)')}${shape('M-130 0 C-90 -96 60 -112 146 -8 C60 104 -90 96 -130 0Z', 'url(#au)')}<path d="M-84 -20 C-40 -72 40 -76 92 -44" fill="none" stroke="#fffbe0" stroke-width="16" stroke-linecap="round" opacity=".9"/><circle cx="86" cy="-18" r="17" fill="#fff" stroke="${INK}" stroke-width="10"/><circle cx="89" cy="-17" r="6" fill="${INK}"/>${line('M48 -58 Q24 0 48 58 M-34 -20 q22 20 0 40 M-76 -16 q18 16 0 32', 10)}${shape('M0 40 Q-20 92 -64 88 Q-50 54 -36 38Z', 'url(#au)', 11)}`)}
    ${at(96, 372, .9, 0, shape('M0 -44 Q36 8 0 28 Q-36 8 0 -44Z', '#c8f0ff', 11))}${at(428, 366, .9, 0, shape('M0 -44 Q36 8 0 28 Q-36 8 0 -44Z', '#c8f0ff', 11))}${star(146, 104, .8)}${star(408, 262, .6)}`,
  // 인형뽑기 고수: 집게에 매달린 황금 인형
  ACH_37: `${SKY}${shape('M238 -20 H274 V84 H238Z', 'url(#steel)')}
    ${at(256, 322, 1.24, 0, `<g fill="url(#au)" stroke="${INK}" stroke-width="13" stroke-linejoin="round"><ellipse cx="-50" cy="104" rx="36" ry="27"/><ellipse cx="50" cy="104" rx="36" ry="27"/><ellipse cx="0" cy="62" rx="66" ry="58"/><circle cx="-58" cy="-84" r="28"/><circle cx="58" cy="-84" r="28"/><circle cx="0" cy="-34" r="78"/></g><ellipse cx="0" cy="-8" rx="36" ry="27" fill="#fff8d8"/><circle cx="-30" cy="-44" r="9" fill="${INK}"/><circle cx="30" cy="-44" r="9" fill="${INK}"/><ellipse cx="0" cy="-20" rx="12" ry="9" fill="${INK}"/>${line('M-14 -4 q14 14 28 0', 8)}${shape('M0 42 L-34 26 V64Z M0 42 L34 26 V64Z', 'url(#red)', 10)}`)}
    ${line('M226 116 Q104 150 116 290 L164 326 M286 116 Q408 150 396 290 L348 326', 44)}${line('M226 116 Q104 150 116 290 L164 326 M286 116 Q408 150 396 290 L348 326', 20, '#dbe6f2')}
    ${shape('M190 84 H322 Q334 140 256 146 Q178 140 190 84Z', 'url(#red)')}${star(70, 210, .66)}${star(442, 210, .66)}`,
  // 수인 마을 인싸: 네 수인의 얼굴
  ACH_38: `${BROWN}${at(152, 176, 1.12, -6, HEADS.tiger)}${at(362, 176, 1.12, 6, HEADS.bear)}${at(152, 384, 1.1, -4, HEADS.fox)}${at(362, 380, .98, 4, HEADS.lion)}${star(256, 278, 1)}${star(256, 58, .56)}${star(256, 462, .5)}`,
  // 문방구와 캠핑: 텐트·모닥불·연필·지우개
  ACH_39: `${YELLOW}${shape('M176 86 L330 352 H26Z', 'url(#leaf)')}${shape('M176 150 L240 352 H112Z', '#4a2f1c')}${line('M176 86 L164 58 M176 86 L190 58', 14)}
    ${at(380, 214, .92, 62, `${shape('M-150 -36 H70 V36 H-150Z', 'url(#red)')}${line('M-146 0 H70', 8)}${shape('M70 -36 L146 0 L70 36Z', 'url(#cream)')}${spot('M120 -13 L150 0 L120 13Z', INK)}${shape('M-150 -36 H-186 V36 H-150Z', 'url(#steel)')}`)}
    ${line('M178 446 L330 410 M182 410 L334 446', 42)}${line('M178 446 L330 410 M182 410 L334 446', 20, '#c07a3c')}${at(256, 424, .94, 0, flame)}
    ${at(108, 410, .92, -14, `${shape('M-70 -40 H70 V44 H-70Z', '#5aa9f5')}${shape('M-20 -40 H70 V44 H-20Z', 'url(#cream)')}`)}${star(70, 92, .6)}${star(268, 92, .6)}`,
  // 역주행 무법자: 되돌아 달리는 선글라스 말
  ACH_40: `${PURPLE}${line('M424 148 Q462 392 262 420 H150', 70)}${line('M424 148 Q462 392 262 420 H150', 42, '#ff5a4e')}${shape('M166 334 L48 420 L166 502Z', '#ff5a4e')}
    ${at(248, 370, 1.22, -12, pawn('url(#au)', `${shape('M-72 -204 H72 V-180 Q66 -150 36 -152 Q10 -154 4 -184 H-4 Q-10 -154 -36 -152 Q-66 -150 -72 -180Z', '#2d2338', 11)}${line('M-52 -190 l16 0 M22 -190 l16 0', 8, '#fff', 'opacity=".8"')}${line('M-14 -134 q18 8 32 -8', 9)}`))}
    ${ray('M400 60 h62 M416 102 h40')}${star(92, 176, .8)}${star(96, 292, .5)}`,
};

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 150, height: 150 } });
  fs.mkdirSync(path.join(ROOT, DIR), { recursive: true });
  for (const [id, body] of Object.entries(BADGES)) {
    await page.setContent(`<style>*{margin:0}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" width="150" height="150" viewBox="0 0 512 512">${DEF}${body}</svg>`);
    const file = path.join(ROOT, DIR, `${id}.png`);
    fs.writeFileSync(file, await page.screenshot());
    console.log(id, fs.statSync(file).size);
  }
  await browser.close();
})();
