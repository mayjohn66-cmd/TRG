// TRG 피드백·통계 디스코드 중계 (Cloudflare Worker).
// 2026-12-03 보안 사고: 디스코드 웹후크 주소를 게임 코드에 넣었다가 공개 저장소·웹 빌드에서 자동 스캔 봇에게 털렸다.
// 웹후크 주소는 이 Worker의 비밀값(DISCORD_WEBHOOK_URL)에만 두고, 게임에는 이 Worker 주소만 넣는다.
// 이 주소는 공개돼도 된다: 여기서 멘션을 막고(@everyone·@here 포함), 크기를 자르고, 같은 IP의 도배를 줄이고, 허용한 사이트에서 온 요청만 받는다.
// 게임은 지금과 같은 multipart/form-data 본문(payload_json + 선택 files[0])을 그대로 보낸다.

const ALLOWED_ORIGINS = [
  "https://hypereliasmarble.xyz",
  "https://mayjohn66-cmd.github.io",
  "https://html-classic.itch.zone",
  "https://html.itch.zone",
];
const MAX_BODY_BYTES = 600 * 1024;      // 첨부 txt 포함 (게임 쪽 내용 5000자 + 스냅샷)
const MAX_CONTENT = 1900;               // 디스코드 메시지 2000자 한도
const MAX_EMBEDS = 2;
const RATE_WINDOW_MS = 60 * 1000;
const RATE_MAX = 8;                     // 같은 IP가 1분에 보낼 수 있는 수 (통계 줄 포함)
const hits = new Map();                 // 인스턴스 안에서만 유지되는 가벼운 제한 (정확한 제한이 필요하면 Cloudflare Rate Limiting 규칙을 함께 건다)

function corsHeaders(origin) {
  const allowed = ALLOWED_ORIGINS.includes(origin) || /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
  return allowed ? { "Access-Control-Allow-Origin": origin, "Access-Control-Allow-Methods": "POST, OPTIONS", "Access-Control-Allow-Headers": "Content-Type", "Vary": "Origin" } : null;
}

function reply(status, text, cors) {
  return new Response(text, { status, headers: { "Content-Type": "text/plain; charset=utf-8", ...(cors || {}) } });
}

function limited(ip) {
  const now = Date.now();
  const recent = (hits.get(ip) || []).filter((t) => now - t < RATE_WINDOW_MS);
  recent.push(now);
  hits.set(ip, recent);
  if (hits.size > 5000) hits.clear();
  return recent.length > RATE_MAX;
}

// @everyone·@here·역할/사용자 멘션이 글자로만 보이게 (allowed_mentions로도 막지만 두 겹으로).
function defuse(text) {
  return String(text ?? "").replace(/@(everyone|here)/gi, "@​$1").replace(/<@[!&]?\d+>/g, "[멘션]");
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get("Origin") || "";
    const cors = corsHeaders(origin);
    if (request.method === "OPTIONS") return cors ? new Response(null, { status: 204, headers: cors }) : reply(403, "forbidden");
    if (request.method !== "POST") return reply(405, "POST only", cors);
    if (!cors) return reply(403, "origin not allowed");
    if (!env.DISCORD_WEBHOOK_URL) return reply(503, "relay not configured", cors);
    const size = Number(request.headers.get("Content-Length") || "0");
    if (size > MAX_BODY_BYTES) return reply(413, "too large", cors);
    if (limited(request.headers.get("CF-Connecting-IP") || "unknown")) return reply(429, "slow down", cors);

    let form;
    try {
      form = await request.formData();
    } catch {
      return reply(400, "multipart expected", cors);
    }
    let payload;
    try {
      payload = JSON.parse(String(form.get("payload_json") || "{}"));
    } catch {
      return reply(400, "bad payload_json", cors);
    }
    const clean = {
      username: defuse(payload.username || "TRG 건의").slice(0, 80),
      content: defuse(payload.content).slice(0, MAX_CONTENT),
      allowed_mentions: { parse: [] },
    };
    if (payload.flags === 4096) clean.flags = 4096; // 조용히 (통계)
    if (Array.isArray(payload.embeds)) {
      clean.embeds = payload.embeds.slice(0, MAX_EMBEDS).map((embed) => ({
        title: defuse(embed.title).slice(0, 256),
        description: defuse(embed.description).slice(0, 4000),
        color: Number.isInteger(embed.color) ? embed.color : undefined,
      }));
    }
    const out = new FormData();
    out.append("payload_json", JSON.stringify(clean));
    const file = form.get("files[0]");
    if (file && typeof file !== "string" && file.size <= MAX_BODY_BYTES) {
      out.append("files[0]", new Blob([await file.text()], { type: "text/plain; charset=utf-8" }), "feedback.txt");
    }
    const sent = await fetch(env.DISCORD_WEBHOOK_URL, { method: "POST", body: out });
    return reply(sent.ok ? 200 : 502, sent.ok ? "ok" : "discord error", cors);
  },
};
