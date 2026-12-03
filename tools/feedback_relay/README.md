# 피드백·통계 디스코드 중계 (Cloudflare Worker)

디스코드 웹후크 주소는 **게임 코드에 절대 넣지 않는다.** 웹 빌드는 누구나 내려받아 볼 수 있고, 공개 저장소는 자동 스캔 봇이 몇 분 안에 훑는다
(2026-12-03: 예전 주소가 `scenes/feedback_modal.gd`에서 털려 `#웹게임-건의사항`에 @everyone 스팸이 올라왔다).

## 설치 (한 번만)
1. 디스코드: 채널 설정 → 연동 → 웹후크에서 **옛 웹후크를 삭제**하고 새 웹후크를 만든다. 새 주소는 아무 데도 붙여 넣지 않는다.
2. Cloudflare 대시보드 → Workers & Pages → Create → Worker → 이름 예: `trg-feedback-relay` → `worker.js` 내용을 붙여 넣고 Deploy.
3. 그 Worker → Settings → Variables and Secrets → **Secret** `DISCORD_WEBHOOK_URL` = 새 웹후크 주소.
4. (권장) Security → WAF → Rate limiting rules로 Worker 주소에 IP당 분당 10회 제한을 하나 더 건다.
5. 게임: `scenes/feedback_modal.gd`의 `DISCORD_RELAY_URL`에 Worker 주소(예: `https://trg-feedback-relay.<계정>.workers.dev`)를 넣는다. 이 주소는 공개돼도 된다.

## Worker가 하는 일
- 허용한 사이트(Origin)에서 온 POST만 받는다 (`ALLOWED_ORIGINS`).
- 멘션을 모두 막는다 (`allowed_mentions.parse = []` + 본문의 @everyone/@here/역할 멘션을 글자로 바꿈).
- 본문 600KB · 메시지 1900자 · embed 2개로 자르고, 같은 IP의 분당 8회를 넘으면 429.
- 웹후크 주소는 Worker 비밀값에만 있어 응답·코드 어디에도 나오지 않는다.
