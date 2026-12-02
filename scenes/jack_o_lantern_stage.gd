## 유령 늪 LAW_02 「잭 오 랜턴 (JACK-O'-LANTERN!)」 도입 무대 (1.4.0, V1_4_UPDATE_PLAN 2.3·9.1).
## 늪지 밤안개 속으로 여섯 방향에서 호박이 모여 거대 잭 오 랜턴이 6단계로 커지고, 눈·입에 주황·보라 도깨비불이 붙은 뒤
## 섬광 폭발로 만화 제목에 넘긴다. spirit_bomb_stage와 같은 결정론적 Seekable 2D 무대: setup + seek(time, view) + _draw (Timer·_process·randf 없음).
## One native painted pumpkin carries through gathering, ignition and the same-pose print.
extends Control

const LANTERN_PATH := "res://assets/fx/jack_o_lantern/v01/lantern.png"
const INK_SHADER = preload("res://scenes/jack_o_lantern_print.gdshader")

const COUNT := 6
const GATHER_START := 0.22
const GATHER_INTERVAL := 0.22
const FLIGHT := 0.26
const IGNITE_AT := 1.72
const IMPACT_AT := 2.18
const INTRO_SECONDS := 2.78
## 이 무대가 도는 동안 배경을 어둡게 하는 정도 (LawVictoryPrelude가 읽는다).
const DIM_TARGET := 0.80
const DIM_RAMP_END := 0.40  ## 어두워지기를 마치는 시각 (0~0.40초 밤안개 암전)
const FADE_SECONDS := 0.40
## 랜턴이 떠 있는 높이 (초점 위, 1366×768 기준 px)와 합류 단계별 반지름 (28 → 148px).
const HOVER := 150.0
const RADII: Array[float] = [28.0, 52.0, 76.0, 100.0, 124.0, 148.0]
const WISP_ORANGE := Color("ffb347")
const WISP_PURPLE := Color("a678ff")
const SOURCES: Array[Vector2] = [
	Vector2(-520, -240), Vector2(520, -240), Vector2(-610, 50),
	Vector2(610, 50), Vector2(-470, 300), Vector2(470, 300),
]

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0
var _hero: TextureRect
var _flying: Array[TextureRect] = []


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "JackOLanternStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view
	if _hero == null:
		for index: int in COUNT:
			var pumpkin := _picture()
			pumpkin.name = "GatherPumpkin%d"%index
			_flying.append(pumpkin)
			add_child(pumpkin)
		_hero = _picture()
		_hero.name = "CarriedLanternPrint"
		add_child(_hero)

func _picture() -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = TextureCache.fetch(LANTERN_PATH)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = INK_SHADER
	picture.material = ink
	return picture


## i번째 호박이 출발하는 시각 (효과음 큐도 이 시각을 쓴다).
static func gather_at(index: int) -> float:
	return GATHER_START + GATHER_INTERVAL * index


static func merge_at(index: int) -> float:
	return gather_at(index) + FLIGHT


static func merged(time: float) -> int:
	var count := 0
	for index: int in COUNT:
		if time >= merge_at(index):
			count += 1
	return count


## 시각 t의 랜턴 반지름: 합류마다 다음 단계로 탄성 있게 부푼다.
static func lantern_radius(time: float) -> float:
	var count := merged(time)
	if count == 0:
		return 0.0
	var from: float = 0.0 if count == 1 else RADII[count - 2]
	var to: float = RADII[count - 1]
	var settle := clampf((time - merge_at(count - 1)) / 0.20, 0.0, 1.0)
	var overshoot := sin(settle * PI) * (to - from) * 0.2 * (1.0 - settle)
	return lerpf(from, to, 1.0 - pow(1.0 - settle, 3.0)) + overshoot


## 눈·입 불빛 (0 = 꺼짐, 1 = 활활): 1.54초부터 눈, IGNITE_AT부터 입.
static func eye_glow(time: float) -> float:
	return smoothstep(1.54, IGNITE_AT, time)


static func mouth_glow(time: float) -> float:
	return smoothstep(IGNITE_AT, IMPACT_AT, time)


func seek(time: float, view: Vector2) -> void:
	if time == _time and view == size:
		return
	_time = time
	size = view
	if _hero != null:
		var frame := hero_frame(time,view,_focus*view/_source_view)
		_hero.position = frame.position
		_hero.size = frame.size
		_hero.visible = merged(time)>0
		_hero.modulate.a = lerpf(1.0,.48,smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,time))
		var ink := _hero.material as ShaderMaterial
		ink.set_shader_parameter("eyes",eye_glow(time))
		ink.set_shader_parameter("mouth",mouth_glow(time))
		ink.set_shader_parameter("printed",smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,time))
		ink.set_shader_parameter("print_scale",_ratio())
		for index: int in COUNT:
			var pumpkin := _flying[index]
			var t := clampf((time-gather_at(index))/FLIGHT,0,1)
			pumpkin.visible = time>=gather_at(index) and time<merge_at(index)
			var extent := Vector2.ONE*44*_ratio()
			pumpkin.size = extent
			pumpkin.pivot_offset = extent*.5
			pumpkin.position = flying_center(index,time,view,_focus*view/_source_view)-extent*.5
			pumpkin.rotation = sin(t*PI)*(-.3 if index%2==0 else .3)
	queue_redraw()

## Freeze the final enlarged pose while its ink palette replaces the painted surface.
static func hero_frame(time: float, view: Vector2, target: Vector2) -> Rect2:
	var ratio := minf(view.x/1366.0,view.y/768.0)
	var grow := smoothstep(IMPACT_AT,INTRO_SECONDS,time)
	var radius := lerpf(lantern_radius(time),215.0,grow)*ratio
	var center := target-Vector2(0,HOVER)*ratio
	center.y = maxf(center.y,radius+16*ratio)
	if time>=IGNITE_AT and time<IMPACT_AT:
		center += Vector2(sin(time*63),cos(time*47))*2*ratio
	return Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2)

static func flying_center(index: int, time: float, view: Vector2, target: Vector2) -> Vector2:
	var ratio := minf(view.x/1366.0,view.y/768.0)
	var center := hero_frame(time,view,target).get_center()
	var source := center+SOURCES[index]*ratio
	var bend := Vector2(-SOURCES[index].y,SOURCES[index].x).normalized()*120*ratio*(1.0 if index%2==0 else -1.0)
	var control := source.lerp(center,.5)+bend
	var t := smoothstep(0,1,clampf((time-gather_at(index))/FLIGHT,0,1))
	return source.lerp(control,t).lerp(control.lerp(center,t),t)

func _ratio() -> float:
	return minf(size.x / 1366.0, size.y / 768.0)


func _target() -> Vector2:
	return _focus * size / _source_view


func lantern_center() -> Vector2:
	return hero_frame(_time,size,_target()).get_center()


func _draw() -> void:
	var ratio := _ratio()
	var handoff := 1.0-smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,_time)
	if handoff<=0: return
	# Small painted will-o'-wisps establish the swamp, instead of floating circles.
	for wisp: int in 8:
		var lit := smoothstep(.04*wisp,.04*wisp+.2,_time)
		var at := Vector2(size.x*(.08+.12*wisp),size.y*(.90+.025*sin(wisp*1.7)))
		at.y += sin(_time*3+wisp)*6*ratio
		PaintedFx.flame(self,at,Vector2.UP,34*ratio,10*ratio,Color(WISP_PURPLE if wisp%2==0 else Color("52e5b7"),.7*lit*handoff),_time*3+wisp)
	if _time>=IMPACT_AT: _draw_burst(_time-IMPACT_AT,ratio,handoff)

func _draw_burst(impact: float, ratio: float, alpha: float) -> void:
	var t := clampf(impact/(INTRO_SECONDS-IMPACT_AT),0,1)
	var frame := hero_frame(_time,size,_target())
	var center := frame.get_center()
	var flash := 1.0-smoothstep(0,.12,impact)
	draw_rect(Rect2(Vector2.ZERO,size),Color(1,.72,.30,flash*.45*alpha))
	# All three beams start inside the painted face, not on the outer pumpkin rim.
	for beam: int in 3:
		var uv := Vector2(.33,.48) if beam==0 else (Vector2(.67,.50) if beam==1 else Vector2(.50,.76))
		var origin := frame.position+frame.size*uv
		var direction := Vector2(-1,-.6) if beam==0 else (Vector2(1,-.6) if beam==1 else Vector2(0,1))
		PaintedFx.streak(self,origin,origin+direction.normalized()*(100+430*t)*ratio,(24*(1-t)+3)*ratio,Color(1,.78,.30,(1-t)*alpha))
	# A restrained ring of irregular flame tongues belongs to the lantern burst.
	for spark: int in 12:
		var angle := spark*TAU/12+.13*sin(spark*2.3)
		var direction := Vector2(cos(angle),sin(angle)*.7)
		var at := center+direction*(120+210*t)*ratio
		PaintedFx.flame(self,at,direction,lerpf(34,12,t)*ratio,lerpf(13,4,t)*ratio,Color(WISP_PURPLE if spark%2==0 else WISP_ORANGE,(1-t)*alpha),impact*7+spark)
