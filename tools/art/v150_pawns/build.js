// 1.5.0 M3 문방구·캠핑 기물 8종 그림: 저장소 안에서 직접 그린 벡터(SVG)를 투명 PNG 512px로 굽는다.
// 실행: node tools/art/v150_pawns/build.js (Playwright/Chromium 필요). 같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다.
const fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const OUT = path.resolve(__dirname, '../../../content_trickcal/illustrations/pawns');
const INK = '#2b1511';
const g = (id, a, b, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
const line = (d, w = 14, c = INK) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
const shape = (d, fill, w = 14) => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round"/>`;
const shine = (d, o = .85, c = '#fff') => `<path d="${d}" fill="${c}" opacity="${o}"/>`;

const ART = {
  // 지우개: 비스듬한 점보 지우개 + 파란 종이 띠 + 가루
  STATION_ERASER: `${g('w', '#ffffff', '#dfe6f2')}${g('b', '#3fa9ff', '#1767d6')}
    <g transform="rotate(-24 256 256)">
      ${shape('M70 214 Q70 192 92 180 L150 146 Q162 140 178 140 L424 140 Q448 140 446 164 L446 262 Q446 278 432 288 L372 330 Q360 338 344 338 L94 338 Q70 338 70 314 Z', 'url(#w)', 18)}
      <path d="M190 140 L446 140 L446 262 Q446 278 432 288 L372 330 Q360 338 344 338 L190 338 Z" fill="url(#b)"/>
      <path d="M190 205 L372 205 L446 150 L446 140 L250 140 Z" fill="#7cc8ff"/>
      <path d="M372 205 L446 150 L446 262 Q446 278 432 288 L372 330 Z" fill="#0f4fae"/>
      <path d="M190 245 L372 245 L446 192 L446 226 L372 284 L190 284 Z" fill="#fff"/>
      <path d="M70 214 Q70 205 82 205 L190 205 L250 140 L178 140 Q162 140 150 146 L92 180 Q70 192 70 214 Z" fill="#fff"/>
      <path d="M70 300 L190 300 L190 338 L94 338 Q70 338 70 314 Z" fill="#b9c4d8"/>
      ${line('M190 205 L190 338', 9)}${line('M190 205 L250 142', 9)}${line('M78 205 L372 205 L444 150', 7)}${line('M372 205 L372 330', 7)}
      ${shine('M92 222 h42 q8 0 8 8 v24 q0 8 -8 8 h-42 q-8 0 -8 -8 v-24 q0 -8 8 -8Z', .95)}
      ${shine('M212 158 h92 l-24 24 h-92Z', .45)}
      ${shape('M70 214 Q70 192 92 180 L150 146 Q162 140 178 140 L424 140 Q448 140 446 164 L446 262 Q446 278 432 288 L372 330 Q360 338 344 338 L94 338 Q70 338 70 314 Z', 'none', 16)}
    </g>
    ${shape('M84 430 q14 -22 34 -8 q20 16 -2 26 q-28 8 -32 -18Z', '#8fb6e8', 10)}${shape('M150 452 q10 -16 26 -6 q14 14 -4 20 q-20 4 -22 -14Z', '#c5d7f2', 9)}${shape('M44 372 q8 -14 22 -6 q12 10 -2 18 q-18 4 -20 -12Z', '#c5d7f2', 9)}`,

  // 딱지: 네 귀를 바람개비로 접은 두툼한 종이 딱지
  STATION_DDAKJI: `${g('r', '#ff6a5e', '#d92c2c')}${g('y', '#ffe066', '#f7a81b')}${g('bl', '#5bb8ff', '#1e6fe0')}${g('gr', '#7ee06a', '#2c9c42')}
    <g transform="rotate(-11 256 256)">
      ${shape('M80 120 L432 120 L432 404 Q432 428 408 428 L104 428 Q80 428 80 404 Z', '#9a5a1e', 18)}
      <path d="M80 384 H432 V404 Q432 428 408 428 L104 428 Q80 428 80 404Z" fill="#c98438"/>
      ${line('M86 408 H426', 5, '#7a4314')}
      <g stroke="${INK}" stroke-width="10" stroke-linejoin="round">
        <path d="M80 80 H432 V390 H80 Z" fill="#f3d6a2"/>
        <path d="M80 80 H432 L256 236 Z" fill="url(#r)"/>
        <path d="M432 80 V390 L256 236 Z" fill="url(#y)"/>
        <path d="M432 390 H80 L256 236 Z" fill="url(#bl)"/>
        <path d="M80 390 V80 L256 236 Z" fill="url(#gr)"/>
        <path d="M80 80 H300 L256 236 Z" fill="url(#r)"/>
      </g>
      ${shine('M112 96 H262 L240 128 H148 Z', .55)}${shine('M414 116 V230 L386 208 V146 Z', .5)}
      ${shine('M118 376 L176 326 L212 326 L160 376 Z', .35)}${shine('M94 330 V180 L112 198 V312 Z', .35)}
      <circle cx="256" cy="236" r="40" fill="#fff6dc" stroke="${INK}" stroke-width="10"/>
      <path d="M256 208 l9 18 20 3 -14.500 14 3.500 20 -18 -9.500 -18 9.500 3.500 -20 -14.500 -14 20 -3Z" fill="#ff5a4e"/>
      <path d="M80 80 H432 V404 Q432 428 408 428 L104 428 Q80 428 80 404 Z" fill="none" stroke="${INK}" stroke-width="18" stroke-linejoin="round"/>
    </g>`,

  // 말굽 자석: 빨간 몸 + 은색 극 + 번쩍
  STATION_MAGNET: `${g('m', '#ff6b62', '#c81e2c')}${g('s', '#ffffff', '#a9b6c8')}
    <g transform="rotate(14 256 262)">
      ${shape('M86 146 V262 C86 366 160 440 256 440 C352 440 426 366 426 262 V146 H318 V262 C318 300 292 328 256 328 C220 328 194 300 194 262 V146 Z', 'url(#m)', 18)}
      <path d="M86 146 H194 V222 H86 Z M318 146 H426 V222 H318 Z" fill="url(#s)"/>
      <path d="M396 230 V262 C396 356 340 412 256 424 C352 440 418 366 418 262 V230 Z" fill="#8d1220" opacity=".55"/>
      ${shine('M106 240 h26 v28 c0 50 24 88 60 108 q-6 16 -20 8 c-42 -24 -66 -68 -66 -120Z', .6)}
      ${shine('M104 160 h24 v48 h-24Z M336 160 h24 v48 h-24Z', .95)}
      ${line('M86 222 H194 M318 222 H426', 11)}
      ${shape('M86 146 V262 C86 366 160 440 256 440 C352 440 426 366 426 262 V146 H318 V262 C318 300 292 328 256 328 C220 328 194 300 194 262 V146 Z', 'none', 18)}
      ${shape('M140 40 L112 86 H136 L122 122 L168 70 H142 L160 40Z', '#ffe24a', 10)}
      ${shape('M372 40 L344 86 H368 L354 122 L400 70 H374 L392 40Z', '#ffe24a', 10)}
    </g>`,

  // 압정: 노란 손잡이 푸시핀이 비스듬히 꽂힌 모양
  STATION_TACK: `${g('h', '#ffd84d', '#f29a12', 1, 1)}${g('n', '#ffffff', '#8d9bb0', 1, 0)}
    <g transform="rotate(32 256 256)">
      ${shape('M242 318 H270 L262 452 Q256 474 250 452 Z', 'url(#n)', 13)}
      ${shape('M150 290 C150 262 190 250 206 236 L212 158 H300 L306 236 C322 250 362 262 362 290 C362 324 312 336 256 336 C200 336 150 324 150 290 Z', 'url(#h)', 18)}
      <path d="M300 160 L306 236 C322 250 356 264 356 290 C356 320 310 330 262 330 C300 312 300 262 280 236 L276 160Z" fill="#c9690a" opacity=".55"/>
      ${line('M206 238 C222 254 290 254 306 238', 9)}
      ${shine('M178 292 C182 276 204 270 216 260 L228 270 C212 282 200 290 196 304Z', .8)}${shine('M222 172 h18 l-5 56 h-17Z', .75)}
      ${shape('M166 118 C166 84 206 66 256 66 C306 66 346 84 346 118 C346 152 306 170 256 170 C206 170 166 152 166 118Z', 'url(#h)', 18)}
      <ellipse cx="256" cy="108" rx="66" ry="26" fill="#ffe98a"/>${shine('M204 100 C212 86 236 80 256 82 C244 92 224 98 216 110Z', .95)}
    </g>
    ${shape('M96 404 q28 -20 58 -8 M70 440 q24 -18 52 -10', 'none', 11)}`,

  // 캠프파이어: 엇갈린 통나무 + 세 겹 불꽃
  CAMP_FIRE: `${g('f1', '#ff7a2b', '#e4311f')}${g('f2', '#ffd33d', '#ff8d1f')}${g('f3', '#fffbe0', '#ffe169')}${g('lg', '#b8743a', '#7a441d')}
    ${shape('M256 34 C274 92 352 128 372 204 C384 178 382 160 374 138 C428 190 444 262 418 320 C396 372 330 398 256 398 C182 398 116 372 94 320 C70 262 96 196 142 158 C142 186 148 206 162 218 C158 142 232 108 256 34Z', 'url(#f1)', 18)}
    <path d="M262 148 C270 198 340 222 342 294 C344 352 304 384 256 384 C208 384 168 352 170 296 C172 262 192 244 206 224 C208 244 214 254 226 260 C222 214 256 196 262 148Z" fill="url(#f2)"/>
    <path d="M258 258 C264 288 300 300 300 338 C300 368 280 384 256 384 C232 384 212 368 212 338 C212 304 250 294 258 258Z" fill="url(#f3)"/>
    ${shine('M124 250 C120 286 130 318 150 338 C140 300 142 274 150 246Z', .5, '#ffd0a0')}
    <g transform="rotate(14 256 410)">${shape('M96 378 H416 Q436 378 436 408 Q436 438 416 438 H96 Q76 438 76 408 Q76 378 96 378Z', 'url(#lg)', 16)}<ellipse cx="418" cy="408" rx="18" ry="28" fill="#f0c48a" stroke="${INK}" stroke-width="10"/></g>
    <g transform="rotate(-14 256 410)">${shape('M96 378 H416 Q436 378 436 408 Q436 438 416 438 H96 Q76 438 76 408 Q76 378 96 378Z', 'url(#lg)', 16)}<path d="M130 394 H360" stroke="#d99a5c" stroke-width="10" stroke-linecap="round"/><path d="M190 420 H290" stroke="#5d3012" stroke-width="7" stroke-linecap="round"/><ellipse cx="94" cy="408" rx="18" ry="28" fill="#f0c48a" stroke="${INK}" stroke-width="10"/><ellipse cx="94" cy="408" rx="7" ry="12" fill="none" stroke="#a5672e" stroke-width="5"/></g>`,

  // 도토리 주머니: 초록 주머니에서 도토리 셋이 얼굴을 내민다
  CAMP_ACORN: `${g('p', '#7ccf5b', '#2f8a3e')}${g('nut', '#f0a04a', '#b35f1c')}${g('cap', '#9a6032', '#623614')}
    ${[[158, 150, -18], [354, 150, 18], [256, 112, 0]].map(([x, y, r]) => `<g transform="translate(${x} ${y}) rotate(${r})">${shape('M-56 -6 C-56 60 -24 98 0 112 C24 98 56 60 56 -6Z', 'url(#nut)', 14)}${shine('M-36 16 C-34 48 -20 70 -8 82 C-14 56 -18 40 -18 16Z', .55)}${shape('M-66 0 C-70 -46 -34 -66 0 -66 C34 -66 70 -46 66 0 C44 14 -44 14 -66 0Z', 'url(#cap)', 14)}${line('M-40 -30 L-24 -8 M-14 -50 L6 -8 M20 -50 L38 -10 M40 -34 L22 -8 M12 -52 L-8 -8 M-20 -48 L-44 -10', 5, '#4a280e')}${line('M0 -66 q2 -16 14 -20', 13)}</g>`).join('')}
    ${shape('M126 236 C160 256 352 256 386 236 C402 262 456 316 448 380 C440 446 350 470 256 470 C162 470 72 446 64 380 C56 316 110 262 126 236Z', 'url(#p)', 18)}
    <path d="M386 262 C416 296 446 336 440 380 C432 436 350 460 270 462 C370 430 404 350 386 262Z" fill="#1d5f2c" opacity=".55"/>
    ${shape('M118 216 C150 196 362 196 394 216 C408 226 404 250 390 256 C340 276 172 276 122 256 C108 250 104 226 118 216Z', '#ffd45c', 14)}
    ${shine('M104 338 C112 312 128 294 146 282 C138 310 132 344 138 376 C120 376 102 364 104 338Z', .6)}${shine('M140 222 C166 214 200 212 230 212 L228 226 C196 226 166 230 146 236Z', .7)}
    <g transform="translate(256 372) scale(.62)">${shape('M-56 -6 C-56 60 -24 98 0 112 C24 98 56 60 56 -6Z', '#ffe7b0', 16)}${shape('M-66 0 C-70 -46 -34 -66 0 -66 C34 -66 70 -46 66 0 C44 14 -44 14 -66 0Z', '#f3b653', 16)}</g>`,

  // 캠핑 텐트: 주황 삼각 텐트 + 열린 문 + 깃발
  CAMP_TENT: `${g('t', '#ffb03b', '#ee6a1b')}${g('sd', '#ffd68a', '#f59a2c')}${g('in', '#3d2a52', '#6d4a7c')}
    ${line('M210 96 L196 58 M210 96 L236 60', 16)}
    ${shape('M210 92 L384 118 L474 398 L336 430 Z', 'url(#sd)', 18)}
    ${shape('M210 92 L336 430 L44 430 Z', 'url(#t)', 18)}
    <path d="M384 118 L474 398 L420 410 L330 110Z" fill="#fff" opacity=".28"/>
    ${line('M300 106 L404 414', 8, '#c65b12')}
    ${shape('M206 196 L262 430 L124 430 Z', 'url(#in)', 11)}
    ${shape('M206 196 L262 430 L304 430 C276 360 240 270 206 196Z', '#ffd68a', 10)}
    ${shape('M206 196 L124 430 L92 430 C124 350 166 270 206 196Z', '#ffd68a', 10)}
    ${shine('M196 140 L158 224 L184 196 L206 150Z', .65)}${shine('M136 268 L98 354 L118 336 L150 276Z', .45)}
    ${line('M32 432 H342 L484 400', 18)}
    ${shape('M150 424 q44 -36 92 0 q-20 26 -46 26 q-28 0 -46 -26Z', '#ffe98a', 9)}
    ${line('M474 398 L492 436 M44 430 L22 458', 12)}`,

  // 사냥 부메랑: 나무 부메랑 + 빨강·하양 띠 + 회전 자국
  CAMP_BOOMERANG: `${g('wd', '#f0b060', '#b0641f', 1, 1)}
    ${line('M66 214 C74 140 120 84 184 62', 14, '#8fd3ff')}${line('M452 318 C440 384 398 432 338 454', 14, '#8fd3ff')}
    ${shape('M118 446 C82 446 70 410 86 380 L190 150 C206 114 236 96 268 104 L432 146 C468 156 474 204 440 218 C430 222 420 222 410 220 L300 210 C288 210 280 214 274 226 L170 420 C158 440 140 448 118 446Z', 'url(#wd)', 18)}
    <path d="M420 218 L300 208 C284 208 276 214 270 226 L166 416 C156 432 142 440 124 440 C196 330 232 250 258 200 C300 178 380 196 420 218Z" fill="#8a4a12" opacity=".45"/>
    <path d="M122 300 L148 242 L236 288 L206 344Z" fill="#e8372c"/><path d="M112 322 L122 300 L206 344 L194 366Z" fill="#fff"/><path d="M148 242 L158 220 L246 268 L236 288Z" fill="#fff"/>
    <path d="M330 120 L372 131 L364 215 L322 212Z" fill="#e8372c"/><path d="M306 114 L330 120 L322 212 L300 210Z" fill="#fff"/><path d="M372 131 L396 137 L386 217 L364 215Z" fill="#fff"/>
    ${shine('M204 168 C216 138 238 120 266 124 L300 132 L296 146 C262 142 238 154 222 184 L212 206 L192 196Z', .65)}${shine('M100 392 L112 366 L128 374 L112 406 C104 412 98 402 100 392Z', .6)}
    ${shape('M118 446 C82 446 70 410 86 380 L190 150 C206 114 236 96 268 104 L432 146 C468 156 474 204 440 218 C430 222 420 222 410 220 L300 210 C288 210 280 214 274 226 L170 420 C158 440 140 448 118 446Z', 'none', 18)}`,
};

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 512, height: 512 } });
  for (const [name, body] of Object.entries(ART)) {
    await page.setContent(`<style>*{margin:0}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">${body}</svg>`);
    await page.screenshot({ path: path.join(OUT, `${name}_V01.png`), omitBackground: true });
    console.log(name, fs.statSync(path.join(OUT, `${name}_V01.png`)).size);
  }
  // 세트 대표 그림 (그림이 빠졌을 때의 마지막 후보): 첫 기물을 256px로
  await page.setViewportSize({ width: 256, height: 256 });
  for (const [name, source] of [['PAWN_STATIONERY', 'STATION_ERASER'], ['PAWN_CAMPING', 'CAMP_FIRE']]) {
    await page.setContent(`<style>*{margin:0}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 512 512">${ART[source]}</svg>`);
    await page.screenshot({ path: path.join(OUT, `${name}.png`), omitBackground: true });
  }
  await browser.close();
})();
