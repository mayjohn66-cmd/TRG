# Roll success shelf v03 — 2026-12-10

Native image_gen assets: seven physical trophies and rope/tray fixtures. Previous v02 files retained. Source PNGs excluded from web export by art_source/*.

Style prompt: One isolated sprite for a cute Korean illustrated board game. Soft hand painted cel shading, warm dark brown outline, organic edges, simple readable silhouette at 60 pixels. Warm cream and mint palette, subtle brush material. Fully transparent background, no floor, no scene, no frame, no watermark, no text. Six percent safe margins.

Subjects: empty spent brass casing with hollow mouth; blank thin horizontal wooden ice cream stick; real overhand paper-knot omikuji with two unequal downward tails; scratched lottery ticket with three golden stars; opened blue aluminum can; spherical swirling pastel prize marble; two empty golden capsule halves; straw braided shrine rope; shallow honey-wood tray. Casing/stick generated separately with same hand painted brown contour style. Scratch ticket received one focused correction to remove surrounding glow.

Runtime: 256 square RGBA for trophies, aspect preserved; alpha-fringe-aware crop; 256x12 rope, 256x40 tray. Runtime compression lossy .85 + mipmaps + alpha border. convert.gd reads an external sources.json mapping asset IDs to native source PNG paths. Exact selected source/runtime SHA-256 in art.source.json. Stick text is a localized one-line Label, not baked lettering.

Motion: preserve settled nodes on append/rollback; knot follows same rope curve through resize; lighter can tilt; capsule shell rocks rather than spinning a full turn. Settle ~.30s then stop processing. Existing ink marks, game probabilities, trigger rules, counts and shelf UI bounds unchanged.
