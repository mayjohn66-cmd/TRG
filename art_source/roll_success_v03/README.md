# Roll success shelf v03 — 2026-12-10

Native image_gen assets: seven physical trophies and rope/tray fixtures. Previous v02 files retained. Source PNGs excluded from web export by art_source/*.

Style prompt: One isolated sprite for a cute Korean illustrated board game. Soft hand painted cel shading, warm dark brown outline, organic edges, simple readable silhouette at 60 pixels. Warm cream and mint palette, subtle brush material. Fully transparent background, no floor, no scene, no frame, no watermark, no text. Six percent safe margins.

Subjects: empty spent brass casing with hollow mouth; blank thin horizontal wooden ice cream stick; real overhand paper-knot omikuji with two unequal downward tails; scratched lottery ticket with three golden stars; opened blue aluminum can; spherical swirling pastel prize marble; two empty golden capsule halves; straw braided shrine rope; shallow honey-wood tray. Casing/stick generated separately with same hand painted brown contour style. Scratch ticket received one focused correction to remove surrounding glow.

Runtime: 256 square RGBA for trophies, aspect preserved; alpha-fringe-aware crop; 256x12 rope, 256x40 tray. Runtime compression lossy .85 + mipmaps + alpha border. convert.gd reads an external sources.json mapping asset IDs to native source PNG paths. Exact selected source/runtime SHA-256 in art.source.json. Stick text is a localized one-line Label, not baked lettering.

Motion: preserve settled nodes on append/rollback; knot follows same rope curve through resize; lighter can tilt; capsule shell rocks rather than spinning a full turn. Settle ~.30s then stop processing. Existing ink marks, game probabilities, trigger rules, counts and shelf UI bounds unchanged.

## Follow-up: actual 3D reuse (2026-12-10)

User explicitly chose live 3D reuse over the previous 2D-only shelf specification. Revolver casing, scratched ticket, soda can, raffle ball and capsule now use RollTrophyModels and a shared live 3D shelf viewport. Existing optimized capsule/ticket/revolver meshes and the main V140 soda/ball builders are reused. The five replacement sprite files are preserved as art history but excluded from web export. Ice cream sticks and omikuji remain 2D to match their current main presentations. Native originals and their provenance above remain unchanged.

Only the newest object moves; final frame explicitly freezes the viewport after frame_post_draw. One active shelf viewport, shared packed templates/meshes/materials, max six objects. Per six objects: casing 2304, tickets 708, cans 4248, balls 1008, capsules 9096 triangles. Scratch tickets also share one frozen print viewport. No new model files or image payloads. Existing success rules and RNG unchanged.

Validation: ROLL_SUCCESS_OK 357; ROLL_HISTORY_OK; native NATIVE_IDLE_VIEWPORTS_DISABLED; native board screenshots. Preview outside repository at output/roll-shelf-3d/trophy-shelf-3d.webp.

## Follow-up: loose drops and separate shell falls (2026-12-10)

User requested common drop origin rather than orderly stacking. Casings, sticks, tickets and prize balls now fall from the same narrow top-center area, rebound briefly and settle at irregular deterministic positions/angles. No gameplay RNG is consumed. Capsules have separate CupHalf/LidHalf nodes with independent falling paths, a 45ms lid delay and separate resting tilt; existing shell meshes remain shared. Empty cans stay upright in one vertical tower. The soda tool's actual MAX_SHAKES is four: four visible cans, total counter unchanged. Other shelf limits, bounds, clear/rewind and idle freeze remain intact.

Validation: ROLL_SUCCESS_OK 380 (common entry, independent shell movement, actual mesh bounds, four-can tower, existing filters/clear behavior); ROLL_HISTORY_OK; native NATIVE_IDLE_VIEWPORTS_DISABLED. Preview: output/roll-shelf-drop/trophy-falling.webp. No additional models, textures or sound files.

## Follow-up: opaque ticket layers and grounded props (2026-12-10)

User requested each ticket to cover the previous sheet, cans side by side, and balls/capsules fully touching the tray. Ticket source/print faces now stay parallel; the print is +0.040 in front of the paper's +0.031 face, and individual ticket depth layers do not overlap. The new paper mostly covers previous print, exposing small sheet edges. Four cans stand in one horizontal row on a shared floor line.

Ball bodies and both capsule halves are grounded independently using the lowest actual mesh vertex in world space (not an oversized rotated AABB). Unique source vertices are cached per shared mesh. Soft procedural contact shadows show the tray contact; no external image asset was added. Separate cup/lid fall timing, common drop origin, stable old instances, limits, RNG and post-settle viewport freeze are retained.

Validation: ROLL_SUCCESS_OK 407 (exact floor contact, nonintersecting ticket layers, horizontal can row, tight world-geometry screen bounds); ROLL_HISTORY_OK; native NATIVE_IDLE_VIEWPORTS_DISABLED; 1366x768 board captures. Preview: output/roll-shelf-ground/trophy-grounded.webp.
