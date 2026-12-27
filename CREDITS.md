# 크레딧 (외부 소재 출처)

## 1.4 카드·아이콘 생성 아트 (2026-12-03)

후속 카드 사용 연출의 역주행 나무 표지판과 이세계 트럭 기물은 위 카드의 승인 그림에서 각각 소품만 별도로 native 생성했습니다. 출처·프롬프트·해시는 같은 `v140_cards_icons_v01.json`에 추가했으며, 두 소품 모두 투명 원본을 보존하고 게임에서는 256px로 임포트합니다.

카드 16종과 증강·도구·법전·설치 아이콘 12종은 built-in `image_gen`으로 제작한 팬게임용 그림입니다. 원작 캐릭터 디자인의 권리는 에피드게임즈에 있습니다. 참조한 공개 원작 이미지는 게임 저장소에 복사하지 않았으며, 적용 경로·원본 해시는 `tools/art/v140_cards_icons_v01.json`에 기록했습니다.

- 기본 캐릭터 외형: [가게더 캐릭터 도감](https://gagether.wiki/ko/games/trickcal/characters?region=kr)의 스피키·페스타·모모·레이지·힐데·벨벳·셀리네 항목 및 [마에스트로 2호 도감](https://wiki.cheeky.tsuncloud.com/korea/apostles/maestromk2). 도감 연결 원본은 `cheeky.tsuncloud.com`의 공개 `heroicons` 이미지입니다.
- 에루 외형: [공식 일본 계정 우이 소개](https://x.com/trickcal_jp/status/2044672139840696809). 미믹 카드와 설치 아이콘은 에루의 입 지퍼·분홍 볼·노란 옷을 참고했습니다.
- 일기토 캐릭터: [루포 기본 외형](https://wikiwiki.jp/thetrickal/%E3%83%AB%E3%83%9D), [베니 외형](https://gamewith.jp/trickcal/517602), [공식 일본 계정](https://x.com/trickcal_jp)의 티그 소개 그림(`HMxH1N2agAA4lfK.jpg`). 루포의 도둑 카드 전용 눈가 장식은 기본 외형에 적용하지 않습니다.
- 사용자가 제공한 에루 장면은 미믹 카드의 자세 참고이며, 셀리네 한 명이 반쯤 삼켜진 장면으로 새로 그렸습니다. ‘계획대로’는 데스노트의 유명 장면을 힐데로 패러디한 표정 연출입니다.

## 오디오

| 파일 | 출처 | 제작자 | 라이선스 |
|---|---|---|---|
| `assets/sfx/*.ogg` (ui_click, hop, slam, launch, thud, dice_*, card_*, augment_*, law*, good, bad ...) | Kenney **Casino Audio**, **Interface Sounds**, **Impact Sounds**, **Digital Audio** (https://kenney.nl) | Kenney Vleugels (Kenney.nl) | CC0 1.0 (표기 의무 없음, 라이선스 원문은 `assets/sfx/licenses/`) |
| `assets/sfx/curated/*.ogg` (rocket, launch, dash, shot, charge, good, warp, trap_set, slam 재선정) | Kenney **Sci-fi Sounds**, **Digital Audio**, **Interface Sounds**, **Impact Sounds**, **RPG Audio** (https://kenney.nl). 원본·가공 기록은 `assets/sfx/curated/manifest.json`, 재생성은 `tools/audio/retune_sfx.py` | Kenney Vleugels (Kenney.nl) | CC0 1.0 (라이선스 원문은 `assets/sfx/curated/licenses/`) |
| `assets/sfx/curated/*.ogg` (launch 바람 소리, shot, warp, yut_toss, promote) | OpenGameArt: qubodup "Swish - bamboo stick weapon swhoshes", Ogrebane "Teleport Spell", rubberduck "25 CC0 bang / firework SFX", wobbleboxx "Level up, power up, Coin get" | 각 제작자 | CC0 1.0 (`assets/sfx/curated/licenses/OpenGameArt-CC0.txt`) |
| `assets/bgm/lobby_daylife.ogg` — DayLife | EPIDGames 공식 영상 [트릭컬 BGM 맛보기 10탄 - 로비화면 테마](https://www.youtube.com/watch?v=pfsosJ1xPqk), 사용자가 지정한 곡의 반복 구간 | Warak / EPIDGames | 원작 음악, 저작권은 원권리자에게 있음 |
| `assets/bgm/battle_monatium_night.ogg` — 모나티엄의 밤 (Monatium Night) | EPIDGames 공식 영상 [트릭컬 BGM 맛보기 8탄 - 모나티엄의 밤](https://www.youtube.com/watch?v=8Y-wY2kZmZ0), 사용자가 지정한 곡의 반복 구간 | Warak / EPIDGames | 원작 음악, 저작권은 원권리자에게 있음 |

## 캐릭터 전투·증강 보이스

원작은 EPIDGames의 《트릭컬 리바이브》입니다. Trickcal Wiki의 한국어 Voice lines 항목을 사용했습니다. Godot 재생용 Ogg Vorbis(24 kHz 모노)로 변환했습니다. 공격 컷신은 등장·스테이지 진입 대사, 사출은 퇴장 대사, 필살기는 스킬 강화 대사를 사용합니다. 녹음과 실연에 대한 권리는 각 권리자에게 있습니다.

| 게임 파일 | 참고 페이지 | 원본 대사 및 음원 |
|---|---|---|
| `content_trickcal/avatars/avatar_01/opening_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_Spawn1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_spawn1/Voice_Erpin_Spawn1.ogg) · 등장 대사 1 |
| `content_trickcal/avatars/avatar_01/victory_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_victory1/Voice_Erpin_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_01/special_victory_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_victory2/Voice_Erpin_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_01/augment_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_LevelUp](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_levelup/Voice_Erpin_LevelUp.ogg) · 레벨업 |
| `content_trickcal/avatars/avatar_02/opening_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_Spawn1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_spawn1/Voice_Butter_Spawn1.ogg) · 등장 대사 1 |
| `content_trickcal/avatars/avatar_02/victory_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_victory2/Voice_Butter_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_02/special_victory_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_victory1/Voice_Butter_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_02/augment_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_DeckSetting2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_decksetting2/Voice_Butter_DeckSetting2.ogg) · 덱편성 2 |
| `content_trickcal/avatars/avatar_03/opening_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_Spawn1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_spawn1/Voice_Elena_Spawn1.ogg) · 등장 대사 1 |
| `content_trickcal/avatars/avatar_03/victory_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_victory1/Voice_Elena_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_03/special_victory_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_victory2/Voice_Elena_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_03/augment_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_DeckSetting1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_decksetting1/Voice_Elena_DeckSetting1.ogg) · 덱편성 1 |
| `content_trickcal/avatars/avatar_04/opening_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_Spawn2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_spawn2/Voice_Sylla_Spawn2.ogg) · 등장 대사 2 |
| `content_trickcal/avatars/avatar_04/victory_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_victory2/Voice_Sylla_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_04/special_victory_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_victory1/Voice_Sylla_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_04/augment_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_DeckSetting1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_decksetting1/Voice_Sylla_DeckSetting1.ogg) · 덱편성 1 |
| `content_trickcal/avatars/avatar_05/opening_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_Spawn1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_spawn1/Voice_Shady_Spawn1.ogg) · 등장 대사 1 |
| `content_trickcal/avatars/avatar_05/victory_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_victory1/Voice_Shady_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_05/special_victory_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_victory2/Voice_Shady_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_05/augment_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_LevelUp](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_levelup/Voice_Shady_LevelUp.ogg) · 레벨업 |
| `content_trickcal/avatars/avatar_06/opening_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_Spawn1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_spawn1/Voice_Daya_Spawn1.ogg) · 등장 대사 1 |
| `content_trickcal/avatars/avatar_06/victory_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_victory1/Voice_Daya_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_06/special_victory_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_victory2/Voice_Daya_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_06/augment_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_LevelUp](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_levelup/Voice_Daya_LevelUp.ogg) · 레벨업 |
| `content_trickcal/avatars/avatar_07/opening_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_Spawn2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_spawn2/Voice_Belita_Spawn2.ogg) · 등장 대사 2 |
| `content_trickcal/avatars/avatar_07/victory_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_victory1/Voice_Belita_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_07/special_victory_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_victory2/Voice_Belita_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_07/augment_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_DeckSetting1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_decksetting1/Voice_Belita_DeckSetting1.ogg) · 덱편성 1 |
| `content_trickcal/avatars/avatar_08/opening_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_Spawn1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_spawn1/Voice_Joanne_Spawn1.ogg) · 등장 대사 1 |
| `content_trickcal/avatars/avatar_08/victory_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_Victory1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_victory1/Voice_Joanne_Victory1.ogg) · 승리 대사 1 |
| `content_trickcal/avatars/avatar_08/special_victory_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_Victory2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_victory2/Voice_Joanne_Victory2.ogg) · 승리 대사 2 |
| `content_trickcal/avatars/avatar_08/augment_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_Equipment](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_equipment/Voice_Joanne_Equipment.ogg) · 장비 |
| `content_trickcal/avatars/avatar_01/attack_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_Spawn2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_spawn2/Voice_Erpin_Spawn2.ogg) · 등장 대사 2 |
| `content_trickcal/avatars/avatar_01/hit_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_Die2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_die2/Voice_Erpin_Die2.ogg) · 퇴장 대사 2 |
| `content_trickcal/avatars/avatar_01/skill_voice.ogg` | [erpin](https://wiki.cheeky.tsuncloud.com/korea/apostles/erpin) | [Erpin_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/erpin/voice_erpin_heroskill/Voice_Erpin_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_02/attack_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_Spawn2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_spawn2/Voice_Butter_Spawn2.ogg) · 등장 대사 2 |
| `content_trickcal/avatars/avatar_02/hit_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_Die2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_die2/Voice_Butter_Die2.ogg) · 퇴장 대사 2 |
| `content_trickcal/avatars/avatar_02/skill_voice.ogg` | [butter](https://wiki.cheeky.tsuncloud.com/korea/apostles/butter) | [Butter_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/butter/voice_butter_heroskill/Voice_Butter_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_03/attack_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_Stage](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_stage/Voice_Elena_Stage.ogg) · 스테이지 진입 |
| `content_trickcal/avatars/avatar_03/hit_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_Die2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_die2/Voice_Elena_Die2.ogg) · 퇴장 대사 2 |
| `content_trickcal/avatars/avatar_03/skill_voice.ogg` | [elena](https://wiki.cheeky.tsuncloud.com/korea/apostles/elena) | [Elena_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/elena/voice_elena_heroskill/Voice_Elena_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_04/attack_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_Stage](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_stage/Voice_Sylla_Stage.ogg) · 스테이지 진입 |
| `content_trickcal/avatars/avatar_04/hit_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_Die2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_die2/Voice_Sylla_Die2.ogg) · 퇴장 대사 2 |
| `content_trickcal/avatars/avatar_04/skill_voice.ogg` | [sylla](https://wiki.cheeky.tsuncloud.com/korea/apostles/sylla) | [Sylla_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/sylla/voice_sylla_heroskill/Voice_Sylla_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_05/attack_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_Stage](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_stage/Voice_Shady_Stage.ogg) · 스테이지 진입 |
| `content_trickcal/avatars/avatar_05/hit_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_Die1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_die1/Voice_Shady_Die1.ogg) · 퇴장 대사 1 |
| `content_trickcal/avatars/avatar_05/skill_voice.ogg` | [shady](https://wiki.cheeky.tsuncloud.com/korea/apostles/shady) | [Shady_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/shady/voice_shady_heroskill/Voice_Shady_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_06/attack_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_Stage](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_stage/Voice_Daya_Stage.ogg) · 스테이지 진입 |
| `content_trickcal/avatars/avatar_06/hit_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_Die2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_die2/Voice_Daya_Die2.ogg) · 퇴장 대사 2 |
| `content_trickcal/avatars/avatar_06/skill_voice.ogg` | [daya](https://wiki.cheeky.tsuncloud.com/korea/apostles/daya) | [Daya_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/daya/voice_daya_heroskill/Voice_Daya_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_07/attack_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_Stage](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_stage/Voice_Belita_Stage.ogg) · 스테이지 진입 |
| `content_trickcal/avatars/avatar_07/hit_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_Die2](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_die2/Voice_Belita_Die2.ogg) · 퇴장 대사 2 |
| `content_trickcal/avatars/avatar_07/skill_voice.ogg` | [belita](https://wiki.cheeky.tsuncloud.com/korea/apostles/belita) | [Belita_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/belita/voice_belita_heroskill/Voice_Belita_HeroSkill.ogg) · 스킬 강화 |
| `content_trickcal/avatars/avatar_08/attack_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_Stage](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_stage/Voice_Joanne_Stage.ogg) · 스테이지 진입 |
| `content_trickcal/avatars/avatar_08/hit_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_Die1](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_die1/Voice_Joanne_Die1.ogg) · 퇴장 대사 1 |
| `content_trickcal/avatars/avatar_08/skill_voice.ogg` | [joanne](https://wiki.cheeky.tsuncloud.com/korea/apostles/joanne) | [Joanne_HeroSkill](https://cheeky.tsuncloud.com/deploy/com.epidgames.trickcalrevive/audio/audio/kor/voice/hero/joanne/voice_joanne_heroskill/Voice_Joanne_HeroSkill.ogg) · 스킬 강화 |

## 비공식 팬 제작 안내

- 이 게임은 원작 게임의 제작사(에피드)와 무관한 **비공식 팬 제작 게임**이며 공식 저작물이 아닙니다.
- 개인이 **비영리 목적**으로 **무료 배포**하는 2차 창작물입니다. 광고·후원·판매 등 수익 활동을 하지 않습니다.
- 공식 로고·게임 로고는 사용하지 않습니다.
- 아바타에 쓰는 원작 캐릭터 이미지의 저작권은 원작 제작사(에피드)에 있으며, 원작의 2차 창작 가이드라인 범위 안에서 사용합니다. **정식 공개된 캐릭터만** 쓰고, 아직 공개되지 않은 자료는 쓰지 않습니다.
- 제작사가 삭제를 요청하면 즉시 내립니다 (`content_trickcal/avatars/` 폴더 삭제만으로 도형 아바타로 돌아갑니다).

## 아바타 이미지

| 폴더 | 캐릭터 | 출처 |
|---|---|---|
| `content_trickcal/avatars/avatar_01` ~ `avatar_08` | 에르핀, 버터, 엘레나, 실라, 셰이디, 다야, 벨리타, 죠안 | 트릭컬 리바이브(에피드)의 캐릭터 일러스트. 팬이 만든 스파인 뷰어(`viewer.dclnslde.com`)에서 재생 화면을 캡처해 감정별 프레임(`idle·happy·angry·surprised·sad·cheer`, 초당 10프레임, 256px 상반신 크롭, 큰 화면용 정지 이미지는 512px)으로 사용. 저작권은 원작 제작사에 있음 |

에르핀의 큰 로비 대기 동작은 뷰어의 1536px PNG 내보내기로 다시 확보한 43장 프레임(`avatar_01/idle_hq/`)을 사용한다. 해당 PNG를 1024px·무손실로 임포트하며 출처·추출 설정·파일 해시는 폴더의 README와 manifest에 기록했다.
# 1.4 신규 증강 동작 소품 (2026-12-04)

전원 공용 손패·핑거 스냅·리로딩·총동원령의 기존 증강 아이콘을 유지하고, 핑거 스냅의 보라·금색 건틀릿과 총동원령의 금색 나팔만 built-in `image_gen`으로 별도 제작했습니다. 투명 PNG 원본과 생성 식별자·SHA-256은 `assets/fx/augment_v140/provenance.json`에 보존합니다. 런타임은 최대 512px·손실 0.85·밉맵으로 두 소품 합계 79,236B입니다. 카드 앞면은 기존 승인 카드 일러스트를 직접 사용하며, 비공개 손패는 앞면을 불러오지 않습니다.
## 1.4 신규 도구 조작 안내 그림 (2026-12-04)

악어 이빨 누르기·후쿠비키 손잡이 돌리기·탄산캔 흔들기·노래방 마이크의 안내 픽토그램 4종은 built-in `image_gen`으로 제작한 미채택 시안입니다. 사용자 피드백에 따라 게임에서 제거했으며, 원본과 해시는 `tools/art/proposals/tool_controls_v01/manifest.json`에 보존합니다. 게임의 기존 `UI_RULE_FAIR_ROLL.png`를 화풍 참고로 사용했습니다. 이 시안 폴더는 런타임 내보내기에서 제외합니다.

## 공통 이동·닫기 UI 원화 정리 (2026-12-04)

도감의 뒤로·페이지 이동·닫기 그림은 기존 v06 원화를 참고해 built-in `image_gen`으로 정리했습니다. 원본 PNG와 생성 식별자·해시는 `assets/ui/trickcal/rulebook/v08_navigation/manifest.json`에 보존합니다. 최대256px·손실0.85·밉맵으로 런타임 합계44,732B이며, 좌우 페이지는 동일 그림을 반전합니다. 원형 버튼의 잔여 외곽 픽셀은 표시 단계의 원형 커버리지 셰이더로 제외하며 PNG 원본을 수정하지 않습니다.

## 공통 굴리기 버튼 원화 v02 (2026-12-04)

기존 골드·크림 버튼의 팔레트와 두 상태 배치를 참고해 built-in `image_gen`으로 정상/눌림 시트를 다시 그렸습니다. 거친 종이 결·깨진 반사광·불규칙한 테두리를 줄였으며, 원본과 SHA-256은 `assets/ui/trickcal/roll_button_gold_v02/manifest.json`에 보존합니다. 시트 최대512px·손실0.85·밉맵, runtime31,424B입니다. 글자·호버·눌림 동작은 실제 UI입니다. 이전 원화는 보존하되 Web 내보내기에서 제외합니다. 설정 스위치와 손잡이는 기존 코드 기반 UI 방식의 SVG/캐시 텍스처이며, 리벤지의 불꽃은 기존 EmojiText 그림을 사용합니다.

## 1.4 유령 늪·스톱워치 마감 보강 (2026-12-05)

스피키 단독 팝업과 빈 LCD 스톱워치 외형은 built-in `image_gen`으로 제작했습니다. 스피키는 기존 승인 `petit-speaki-angry` 시트를 참고했습니다. 셰이디는 이미 본체에 포함된 `avatar_05/fullbody.png`를 재사용합니다(선택 다운로드용 idle 시트에 의존하지 않음). 림은 Epid Games의 트릭컬 리바이브 캐릭터 원화이며, [일본어 위키의 림 항목](https://wikiwiki.jp/thetrickal/リム)에 공개된 원화를 사용했습니다. 정확한 원본 URL·AI 생성 식별자·SHA-256·압축 용량은 `assets/fx/swamp_v140/provenance.json`에 기록합니다. 새 그림3개는 원본 픽셀을 보존하고 최대512px·손실0.85·밉맵으로 임포트합니다.

도전과제 전용 차임은 `tools/audio/build_achievement_chime.py`로 만든 프로젝트 독자 합성음(CC0-1.0)입니다. 외부 녹음 없이 세 음의 짧은 차임을 합성해 24kHz 모노 OGG로 압축했습니다(0.78초, 4,692B). 원본/결과 해시와 음량 설정은 오디오 manifest에 기록합니다.

## 1.4 도전과제 배지 31종 · 공통 테두리 (2026-12-05)

`ACH_01~30`과 `ACH_HIDDEN_LOCK`은 built-in `image_gen`으로 각 한 장씩 제작했습니다. 최초 배지는 승인 도감 `rulebook/v05/lawbook.png`를, 나머지와 빈 테두리는 최초 배지를 화풍 참고로 사용했습니다. 용암 왕관의 배경만 같은 생성 도구로 색상 수정했습니다. 네이티브 원본 픽셀은 `assets/ui/trickcal/achievements/`에 보존하며 웹에서는 제외합니다. 원본·생성 식별자·프롬프트·SHA-256과 컴파일 결과는 해당 폴더 manifest에 기록합니다. 같은 테두리를31번 싣지 않도록 공통256px테두리 + 개별150px중앙(최종256px캔버스 비율)로 기술적으로 컴파일하며,72px목록·58px토스트에서 동일 그림을 표시합니다. 손실0.85·밉맵·알파 경계 보정으로 이미지 전체494,290B입니다. 미달성은 공용 흑백 셰이더, 미달성 히든은 봉인 그림만 읽습니다(히든끼리도 공용 아틀라스에 넣지 않음).

1.4 효과음 추가정리는 기존 프로젝트 독자 합성음을 `tools/audio/export_v140_synth.gd`로 무음 추출하고 `master_v140_synth.py`로24kHz모노OGG화한15종입니다. 외부 샘플 없는 CC0-1.0이며 이름·원본/결과해시·음량은 curated manifest를 참조합니다.

## 1.4 동작별 효과음 추가 (2026-12-05)

악어 이빨·물기, 후쿠비키 회전·구슬·종, 탄산캔 흔들림·개봉·분출, 노래방 짧은 독자 멜로디·점수·성공/실패, 펀치 충격·전기 고장, 복사·롤백·분신·표지판·전자기파·조준·트럭·미믹의 22종은 `scenes/sfx.gd`에서 만든 프로젝트 독자 합성음(CC0-1.0)입니다. 외부 음원·기존 노래는 사용하지 않았습니다. 기존 합성 폴백 30종도 같은 파형을 OGG로 옮겼습니다. 전체 52종 목록은 `tools/audio/v140_polish_events.json`, 재현 절차는 `tools/audio/README_v140_polish.md`, 원본/결과 SHA-256과 음량은 `assets/sfx/curated/manifest.json`에 기록했습니다.

## 1.4 실제 녹음 효과음 교체 (2026-12-05)

위 합성음 중 물리적 동작 12종은 아래 Freesound의 **CC0-1.0 녹음/폴리 자료 11개**로 교체했습니다. 공개 HQ MP3 미리듣기 파일에서 필요한 구간을 잘라 레이어링·필터·페이드·음량 조정하고 24kHz 모노 OGG q2로 압축했습니다. 총 18클립 96,981B이며 원본 대용량 파일은 게임에 싣지 않습니다. 정확한 획득 URL·원본/결과 SHA-256·편집 구간·레이어는 `tools/audio/v140_recorded_recipe.json`과 curated manifest에 있습니다. 아래 목록은 현재 교체분의 출처이며, 카드 마법음·노래방 독자 짧은 멜로디 등 남은 합성음은 이전 항목을 따릅니다.

| 적용 | 자료 · 제작자 · CC0 출처 |
|---|---|
| 탄산캔 개봉·분출의 탭 소리 | [Can Opening fizzy drink soda pop high quality — CADSoundDesignEmporium](https://freesound.org/people/CADSoundDesignEmporium/sounds/513823/) |
| 탄산 분출 거품 | [Soda Fizz — lukabea](https://freesound.org/people/lukabea/sounds/660476/) |
| 캔 내부 액체 흔들림·분출 물소리 | [w_c_oo_05.wav — sandome](https://freesound.org/people/sandome/sounds/68325/) (손으로 물을 흔든 녹음을 폴리로 사용) |
| 후쿠비키 크랭크 | [Ratchet.wav — KenRT](https://freesound.org/people/KenRT/sounds/319996/) |
| 후쿠비키 내부 덜컥거림·야추 컵 | [Shaking Dice.flac — qubodup](https://freesound.org/people/qubodup/sounds/189320/) |
| 후쿠비키 작은 공 배출 | [Ping Pong - Ball on Table — el_boss](https://freesound.org/people/el_boss/sounds/628637/) |
| 당첨 핸드벨 | [handbell_c.flac — Faranta](https://freesound.org/people/Faranta/sounds/448504/). 상위 녹음: [Sleigh Bells — Zott820](https://freesound.org/people/Zott820/sounds/261006/), [Chromatic handbells — radwoc](https://freesound.org/people/radwoc/packs/20825/) ([C1 CC0 원음](https://freesound.org/people/radwoc/sounds/370002/)) |
| 악어 이빨 클릭·입 닫힘 | [Plastic Snap Snapping — deleted_user_7146007](https://freesound.org/people/deleted_user_7146007/sounds/383862/) |
| 펀치 충격 | [Fist Punch or kick — rcroller](https://freesound.org/people/rcroller/sounds/424144/) |
| 고장난 펀치 머신의 불규칙 스파크 | [Electric Sparks.wav — kev_durr](https://freesound.org/people/kev_durr/sounds/396470/) |
| 아이스크림 비닐 포장 | [Crumpling Plastic Bag Crackle — Solar01](https://freesound.org/people/Solar01/sounds/663672/) |

## 유령 늪 보드판 원화·전체 판 미리보기 (2026-12-05)

유령 심볼은 사용자가 제공한 트릭컬 리바이브 진영 문양(Epid Games)을 기준으로 합니다. 기존 정령산·유령 늪 임시 판면의 테두리 형식과 회청색 기획을 참고해 built-in `image_gen`으로 새 판 바닥 `assets/board/ghost_swamp/board_surface_v2.png`를 제작했습니다. 중앙과 모서리의 둥근 머리·두 눈구멍·세 돌기는 같은 유령 심볼이며 원본 PNG 픽셀은 보존합니다. 출처 파일 해시·도구 생성 식별자·검수 결과는 `assets/board/ghost_swamp/provenance_v2.json`에 기록했습니다.

선택 화면·도감의 `board_preview/ghost_swamp.webp`는 AI로 발판을 추정해 그린 이미지가 아니라 이 원화를 얹은 **실제 BoardSkin/32칸 배치의 무음 렌더 캡처**입니다. 기존 `wooden_study.webp`를 배경으로 사용하며 2배 해상도에서 캡처 후 888×572로 축소합니다. 재현 스크립트는 `tools/art/capture_ghost_board_preview.gd`입니다. 판면은 최대1024px·손실0.85, 미리보기는888px·손실0.9 및 밉맵으로 임포트합니다.

## 유령 심볼 원형 보존 수정 v3 (2026-12-05)

v2의 AI 재해석 심볼에는 원본에 없는 윗부분 곡선과 달라진 하단 형태가 들어가 채택을 철회했습니다. 사용자 제공 최신 유령 심볼은 `assets/board/ghost_swamp/ghost_emblem_original.webp`에 **원본 바이트 그대로** 보존했습니다(SHA-256 `9295e297edd136067a9d17f328f7385218fa1fc9460cf4cd4e559ab13f7d7642`). 심볼을 새로 그리지 않고 보드 재질이 이 원본의 크림색 영역을 읽어 단색으로 표시합니다. 원본 파일 수정 없이 배경색 제외·비율 유지·가장자리 표시 필터만 적용합니다.

`board_surface_v3.png`는 built-in `image_gen`으로 v2의 다섯 심볼만 제거한 빈 판면입니다. 중앙과 모서리에는 모두 같은 원본 심볼을 얹으며, 다른 보드의 렌더 방식은 유지합니다. 빈 판면 생성 파일·원본/결과 해시·크롭 좌표·표시 방식은 `provenance_v3.json`에 기록했습니다. 전체 보드 미리보기는 실제 BoardSkin 렌더로 다시 캡처했습니다. v2와 이전 임시 판면은 이력 보존용이며 현재 보드에서 사용하지 않습니다.

## 잭 오 랜턴 법전 아이콘 교체 (2026-12-06)

기존 도형 임시 그림은 이력 보존하고, built-in image_gen으로 기존 LAW_11 화풍을 참고한 조각 호박 일러스트 LAW_02_JACK_O_LANTERN_V02.png를 제작했습니다. 주황 껍질·안쪽 촛불·청록/보라 잔광, 글자 없는 정방형 아이콘입니다. 원본1254px 보존, 도감 상세보기까지 공유하므로 기존 고해상도 법전과 같은512px·손실0.85·밉맵으로 임포트합니다. 생성 식별자/원본 해시/검수는 tools/art/jack_o_lantern_icon_v02.json. 별도 실제 캐릭터 원화나 음원은 사용하지 않았으며, 트릭컬 리바이브 팬게임의 유령 늪 법전 표현에 사용합니다.

## 1.5 수인 숲 임시 그림·효과음 (2026-12-26)

`assets/board/beast_forest/`, `assets/board/decals/BOARD_FEAST.png`·`BOARD_PLAZA.png`, `assets/fx/beast_v150/`, `content_trickcal/illustrations/laws/LAW_02_BEAST_FEAST.png`는 `tools/art/build_beast_forest_placeholders.py`가 도형으로 그린 프로젝트 자체 임시 그림입니다. 정식 그림이 오면 같은 경로에서 교체합니다. 효과음 5종은 프로젝트 독자 합성음(CC0-1.0)이며 `assets/sfx/curated/CREDITS.md`를 참조합니다.

## 1.5 판정 도구 3종 임시 그림 (2026-12-26)

`content_trickcal/illustrations/dice/DICE_PENCIL.png`·`DICE_CLAW.png`·`DICE_FISHING.png`와 `assets/ui/trickcal/roll_success_v02/golden_fish.webp`는 `scenes/v150_tool_view.gd`의 자체 3D 모델을 찍은 그림이고, `exam_100.webp`는 코드로 그린 자체 도형입니다. 외부 그림은 쓰지 않았습니다. 정식 그림이 나오면 같은 경로에 덮어씁니다.

## 1.5 문방구·캠핑 기물 8종 그림 (2026-12-26)

`content_trickcal/illustrations/pawns/STATION_*_V01.png`·`CAMP_*_V01.png` 8장과 `PAWN_STATIONERY.png`·`PAWN_CAMPING.png`는 `tools/art/v150_pawns/build.js`가 직접 그린 벡터(SVG)를 투명 PNG로 구운 프로젝트 자체 그림입니다. 외부 그림이나 AI 생성 그림은 쓰지 않았습니다. 정식 원화가 나오면 같은 경로에 덮어씁니다. 효과음은 기존 등록 소리만 다시 씁니다.

## 1.5 특수 승리·카드·초증강 그림 (2026-12-26)

`assets/cards/ACT_29.png`·`ACT_30.png`·`ACT_34.png`, `content_trickcal/illustrations/laws/LAW_12.png`·`LAW_13.png`, `content_trickcal/illustrations/augments/SUPER_22.png`·`SUPER_23.png`, `assets/fx/balance_v150/`, `assets/fx/double_back_v150/`는 `tools/art/v150_m4/build.js`가 직접 그린 벡터(SVG)를 구운 프로젝트 자체 그림입니다. 외부 그림이나 AI 생성 그림은 쓰지 않았습니다.

## 1.5 도전과제 배지 10장 (2026-12-27)

`assets/ui/trickcal/achievement_runtime/ACH_31.png`~`ACH_40.png`는 `tools/art/v150_m5/build.js`가 직접 그린 벡터(SVG)를 150px로 구운 프로젝트 자체 그림입니다. 바깥 프레임은 1.4의 공유 프레임을 그대로 씁니다. 외부 그림이나 AI 생성 그림은 쓰지 않았습니다.
