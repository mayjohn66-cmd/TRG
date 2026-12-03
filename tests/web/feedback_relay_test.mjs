// 피드백·통계 디스코드 중계(tools/feedback_relay/worker.js) 검사: 허용 사이트만, 멘션 차단, 첨부 유지, 비밀값 없으면 거절, 도배 제한.
// 그리고 게임 코드에 디스코드 웹후크 주소가 다시 들어가지 않았는지 (2026-12-03 보안 사고).
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import worker from "../../tools/feedback_relay/worker.js";

let failures = 0;
const check = (ok, message) => { if (!ok) { failures++; console.error("FEEDBACK_RELAY_FAIL", message); } };
let captured = null;
globalThis.fetch = async (url, init) => { captured = { url, form: init.body }; return new Response(null, { status: 204 }); };
const env = { DISCORD_WEBHOOK_URL: "https://discord.example/hook" };
const request = (origin, payload, file) => {
  const form = new FormData();
  form.append("payload_json", JSON.stringify(payload));
  if (file) form.append("files[0]", new Blob([file], { type: "text/plain" }), "feedback.txt");
  return new Request("https://relay.example/", { method: "POST", body: form, headers: origin ? { Origin: origin } : {} });
};

check((await worker.fetch(request("https://evil.example", { content: "x" }), env)).status === 403, "다른 사이트는 거절");
const ok = await worker.fetch(request("https://hypereliasmarble.xyz", { content: "hi @everyone @here <@&123>", allowed_mentions: { parse: ["everyone"] } }, "full text"), env);
check(ok.status === 200 && ok.headers.get("Access-Control-Allow-Origin") === "https://hypereliasmarble.xyz", "게임 사이트는 보내고 CORS 허용");
const sent = JSON.parse(captured.form.get("payload_json"));
check(captured.url === env.DISCORD_WEBHOOK_URL, "비밀값의 웹후크로 보낸다");
check(JSON.stringify(sent.allowed_mentions) === '{"parse":[]}' && !/@(everyone|here)/.test(sent.content) && !sent.content.includes("<@&"), "멘션을 모두 막는다");
check((await captured.form.get("files[0]").text()) === "full text", "첨부 전문 유지");
check((await worker.fetch(request("https://hypereliasmarble.xyz", { content: "x" }), {})).status === 503, "비밀값이 없으면 보내지 않는다");
let last = null;
for (let i = 0; i < 12; i++) last = await worker.fetch(request("https://hypereliasmarble.xyz", { content: "spam" }), env);
check(last.status === 429, "같은 IP 도배는 429");

const walk = (dir) => readdirSync(dir).flatMap((name) => {
  const path = join(dir, name);
  return statSync(path).isDirectory() ? walk(path) : path.endsWith(".gd") ? [path] : [];
});
for (const file of [...walk("scenes"), ...walk("core_engine")]) {
  check(!/discord(app)?\.com\/api\/webhooks\/\d+\//.test(readFileSync(file, "utf8")), `${file}: 디스코드 웹후크 주소를 코드에 넣지 않는다 (tools/feedback_relay 사용)`);
}
if (failures === 0) console.log("FEEDBACK_RELAY_OK");
process.exit(failures === 0 ? 0 : 1);
