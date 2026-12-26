## Cues follow a visible presentation clock. Static poses never call advance().
## Every player belongs to its scene and is stopped on cancellation or hiding.
class_name PresentationAudio
extends RefCounted

const MONATIUM_CASH = preload("res://scenes/monatium_cash_stage.gd")
const BAD_CARROT = preload("res://scenes/bad_carrot_stage.gd")
const SPIRIT_BOMB = preload("res://scenes/spirit_bomb_stage.gd")
const JACK_O_LANTERN = preload("res://scenes/jack_o_lantern_stage.gd")
const BEAST_FEAST = preload("res://scenes/beast_feast_stage.gd")
const PERFECT_BALANCE = preload("res://scenes/perfect_balance_stage.gd")
const DOUBLE_BACK = preload("res://scenes/double_back_stage.gd")
const RASHOMON = preload("res://scenes/rashomon_stage.gd")
const GIGA_DRILL = preload("res://scenes/giga_drill_stage.gd")
var _owner:WeakRef
var _cues:Array[Dictionary]=[]
var _seen:Dictionary={}
var _players:Array[Dictionary]=[]

func start(owner:CanvasItem,cues:Array[Dictionary]=[]) -> void:
	cancel();_owner=weakref(owner);_cues=cues.duplicate(true);_seen.clear()

static func cue(at:float,event:StringName,db:float=0.0,until:float=-1.0,pitch:float=1.0) -> Dictionary:
	return {"at":at,"event":event,"db":db,"until":until,"pitch":pitch}

func fire(event:StringName,db:float=0.0,loop:bool=false,pitch:float=1.0) -> AudioStreamPlayer:
	var owner:CanvasItem=_owner.get_ref() as CanvasItem if _owner!=null else null
	if owner==null or not owner.is_inside_tree() or not owner.is_visible_in_tree():return null
	Sfx.observe_request(event, db)
	if not Sfx.enabled() or GameSession.audio_muted or GameSession.sfx_muted:return null
	var now:int=Time.get_ticks_msec()
	if Sfx.MIN_INTERVAL_MS.has(event) and now-int(Sfx._last_play_ms.get(event,-10000))<int(Sfx.MIN_INTERVAL_MS[event]):return null
	var stream:AudioStream=Sfx._stream_for(event)
	if stream==null:return null
	if loop:
		stream=stream.duplicate() as AudioStream
		if stream is AudioStreamOggVorbis:stream.loop=true
	Sfx.apply_settings()
	var player:=AudioStreamPlayer.new();player.name="Cue_"+String(event)
	player.pitch_scale=clampf(pitch,0.5,2.0)
	player.bus=Sfx.BUS_SFX;player.stream=stream;player.volume_db=db
	owner.add_child(player);player.play()
	Sfx._last_play_ms[event]=now
	_players.append({"player":player,"until":-1.0,"db":db})
	if not loop:player.finished.connect(player.queue_free,CONNECT_ONE_SHOT)
	return player

static func tail(plan:Array[Dictionary],pace:float=1.0) -> float:
	var end := 0.0
	for entry:Dictionary in plan:
		# Inspect every variant without consuming the audio RNG / last-played choice.
		for path:String in Sfx._files_for(entry.event):
			var stream := load(path) as AudioStream
			if stream != null:
				end=maxf(end,float(entry.at)*pace+stream.get_length()/clampf(float(entry.get("pitch",1.0)),0.5,2.0))
	return end + 0.05  # Allow one frame between cue scheduling and actual playback.

static func one_shot(owner:CanvasItem,event:StringName,db:float=0.0) -> void:
	var audio:=PresentationAudio.new();audio.start(owner);audio.fire(event,db)

static func stop_tree(owner:Node) -> void:
	for node:Node in owner.find_children("Cue_*","AudioStreamPlayer",true,false):
		var player:=node as AudioStreamPlayer;player.stop();player.queue_free()

func advance(seconds:float) -> void:
	var owner:CanvasItem=_owner.get_ref() as CanvasItem if _owner!=null else null
	if owner==null or not owner.is_visible_in_tree():cancel();return
	for voice:Dictionary in _players:
		if is_instance_valid(voice.player) and float(voice.until)>0.0:
			voice.player.volume_db=float(voice.db)+linear_to_db(clampf((float(voice.until)-seconds)/0.18,0.0001,1.0))
		if is_instance_valid(voice.player) and float(voice.until)>=0.0 and seconds>=float(voice.until):
			voice.player.stop();voice.player.queue_free()
	for i:int in _cues.size():
		var entry:Dictionary=_cues[i]
		if _seen.has(i) or seconds<float(entry.at):continue
		_seen[i]=true
		# A jump/skip never dumps all missed impacts into a single frame.
		if seconds-float(entry.at)>0.25:continue
		var player:=fire(entry.event,float(entry.db),float(entry.until)>float(entry.at),float(entry.get("pitch",1.0)))
		if player!=null:_players[-1].until=entry.until

func cancel() -> void:
	for voice:Dictionary in _players:
		if is_instance_valid(voice.player):voice.player.stop();voice.player.queue_free()
	_players.clear();_cues.clear();_seen.clear()

static func victory_plan(id:String,offset:float,finale:float,confirm:bool) -> Array[Dictionary]:
	var cues:Array[Dictionary]=[]
	if confirm:cues.append(cue(0.28,&"law_confirm"))
	match id:
		"LAW_01":cues.append(cue(offset+0.54,&"sword_plant"))
		"LAW_02":
			var stage: StringName = StringName(str(VictoryLaw.variant(id).get("stage", "")))  # 보드별 판의 무대 (BoardCatalog law_variants)
			if stage == &"bad_carrot":
				for index: int in BAD_CARROT.COUNT:
					cues.append(cue(offset + BAD_CARROT.drop_at(index), &"hop", -9.0))
				cues.append(cue(offset + BAD_CARROT.FLIGHT_AT + 0.15, &"dash", -5.0))
				cues.append(cue(offset + BAD_CARROT.IMPACT_AT, &"hero_impact", -4.0))
			elif stage == &"spirit_bomb":
				for index: int in SPIRIT_BOMB.COUNT:
					cues.append(cue(offset + SPIRIT_BOMB.gather_at(index), &"spirit_orb_gather", -6.0 + index * 0.6))
				cues.append(cue(offset + SPIRIT_BOMB.DROP_START_AT, &"dash", -4.0))
				cues.append(cue(offset + SPIRIT_BOMB.IMPACT_AT, &"hero_impact", -3.0))
				cues.append(cue(offset + SPIRIT_BOMB.IMPACT_AT, &"spirit_bomb_burst", -4.0))
			elif stage == &"jack_o_lantern":  # User: carve one face, pause, then ignite. No gather/burst cues.
				for at: float in JACK_O_LANTERN.CARVE_AT:
					cues.append(cue(offset + at, &"lantern_carve", -8.0))
				cues.append(cue(offset + JACK_O_LANTERN.IGNITE_AT, &"lantern_ignite", -7.0))
			elif stage == &"beast_feast":
				for index: int in BEAST_FEAST.COUNT:
					cues.append(cue(offset + BEAST_FEAST.drop_at(index), &"feast_meat", -7.0))
				cues.append(cue(offset + BEAST_FEAST.IMPACT_AT, &"feast_jackpot", -4.0))
			elif stage == &"monatium_cash":
				for index: int in MONATIUM_CASH.COUNT:
					cues.append(cue(offset + MONATIUM_CASH.drop_at(index), &"monatium_cash_drop", -7.0))
				cues.append(cue(offset + MONATIUM_CASH.IMPACT_AT + 0.04, &"monatium_cash_reward", -6.0))
			else:
				for i:int in 6:cues.append(cue(offset+0.18+i*0.34,&"ticket_rustle"))
				cues.append(cue(offset+3.20,&"ticket_join"))
		"LAW_03":
			for i:int in 5:cues.append(cue(offset+0.82+i*0.21,&"trap_embed",-2.0))
			cues.append(cue(offset+3.08,&"hero_impact"))
		"LAW_04":cues.append(cue(offset+0.54,&"casino_win"))
		"LAW_05":
			cues.append(cue(offset+0.08,&"magic_draw"))
			cues.append(cue(offset+1.10,&"magic_complete"))
		"LAW_06":cues.append(cue(offset+1.58,&"pawn_fall"))
		"LAW_07":
			for i:int in 3:cues.append(cue(offset+0.3+i*0.45,&"die_rain",-2.0))
			cues.append(cue(offset+2.05,&"magic_complete",-4.0))
		"LAW_08":
			for i:int in 3:cues.append(cue(offset+0.54+i*0.24,&"sword_cut"))
			cues.append(cue(offset+1.95,&"hero_impact"))
		"LAW_10":  # 5중 나생문 (1.4.0 M5, V1_4 9.6): 철문 5겹 강하마다 쿵 · 1.92초 광선 반사·파쇄
			for index: int in RASHOMON.COUNT:
				cues.append(cue(offset + RASHOMON.slam_at(index), &"rashomon_slam", -9.0 + index * 0.6))
			cues.append(cue(offset + RASHOMON.IMPACT_AT, &"hero_impact", -8.0))
			cues.append(cue(offset + RASHOMON.IMPACT_AT, &"rashomon_deflect", -7.0))
		"LAW_11":  # 천원돌파 (1.4.0 M6, V1_4 9.7): 중앙 진동 → 보드 돌파 → 로켓 상승 → 섬광 퇴장
			cues.append(cue(offset + 0.10, &"giga_drill_charge", -9.0))
			cues.append(cue(offset + GIGA_DRILL.ROCKET_AT, &"giga_drill_rise", -8.0))
			cues.append(cue(offset + GIGA_DRILL.IMPACT_AT, &"hero_impact", -8.0))
			cues.append(cue(offset + GIGA_DRILL.IMPACT_AT, &"giga_drill_break", -7.0))
		"LAW_12":  # 완벽한 균형 (1.5.0 M4): 말 두 개가 접시에 툭툭 → 수평이 맞는 순간 맑은 한 방
			for land: float in PERFECT_BALANCE.DROP_AT:
				cues.append(cue(offset + land, &"toy_click", -3.0))
			cues.append(cue(offset + PERFECT_BALANCE.IMPACT_AT, &"magic_complete", -4.0))
		"LAW_13":  # 배로 갚아준다! (1.5.0 M4): 불길 → 손가락 → 대사 도장 쾅
			cues.append(cue(offset + 0.10, &"revenge_ignite", -5.0))
			cues.append(cue(offset + DOUBLE_BACK.POINT_AT, &"dash", -4.0))
			cues.append(cue(offset + DOUBLE_BACK.IMPACT_AT, &"hero_impact", -3.0))
		"LAW_09":
			cues.append(cue(offset+0.02,&"hurricane_wind",-2.0,offset+2.55))
			cues.append(cue(offset+0.66,&"hero_impact",-2.0))
		"FINISH":cues.append(cue(offset+1.95,&"race_skid"))
	if finale>=0.0:cues.append(cue(offset+finale,&"magic_complete",-7.0))
	return cues
