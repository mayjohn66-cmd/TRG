# File: res://core_engine/board/board_spec.gd
# Class: class_name BoardSpec
# Role: 보드 크기와 특수 타일 번호의 단일 출처. 기본은 32칸(한 변 8칸) 사각 순환 트랙이고, apply(24)로 옛 24칸(한 변 6칸) 배치로 바꿀 수 있다 (단위 테스트의 기본 이동 규칙 검증용). 모든 참가자가 같은 값을 써야 하므로 게임 중에는 바꾸지 않는다
class_name BoardSpec
extends RefCounted

const DEFAULT_TILE_COUNT: int = 32

## 총 칸 수와 한 변의 칸 수 (코너 포함하지 않는 변 길이).
static var tile_count: int = 32
static var side: int = 8
## 코너 타일 (0·변·2변·3변).
static var corner_tiles: Array[int] = [0, 8, 16, 24]
## 반환점 코너: 폰·쇼기 승급 기준이자 고스트 NPC의 소환·연행 지점.
static var halfway_tile: int = 16
static var last_tile: int = 31
static var bakery_tiles: Array[int] = [5, 13, 19, 30]
static var portal_tiles: Array[int] = [12, 22]
## 지금 판의 보드 (BoardCatalog id)와 빵집 자리·옷장 자리 칸 종류 (BoardCatalog.SHOP_KINDS·PORTAL_KINDS). 보드마다 다른 것은 모두 BoardCatalog의 데이터에서 읽는다.
static var board_id: StringName = &"classic"
static var shop_kind: StringName = &"bakery"
static var portal_kind: StringName = &"portal"
## 자판기 발판 (portal = vending 보드, 예: 모나티엄 도시): 옷장 대신 이 자리에 선다. 딱 멈추면 음료수가 나와 랜덤 버프 (워프는 없다).
static var vending_tiles: Array[int] = []
## 마녀의 가마솥 발판 (portal = cauldron 보드, 예: 벨라티엔 왕국): 옷장 대신 이 자리에 선다. 딱 멈추면 물약이 끓어 랜덤 효과 (좋은 것 3종 + 나쁜 것 2종, WitchPotions).
static var cauldron_tiles: Array[int] = []
## 정령 칸 (정령산): 빵집·옷장 자리 모두에 정령이 깃든다. 어떤 정령인지는 GameState.spirits (MountainSpirits).
static var spirit_tiles: Array[int] = []
## 차원문 (유령 늪, 1.4.0): 옷장 자리에 선다. 딱 멈추면 셰이디(혼돈) 또는 림(질서)이 나온다 (GhostSwamp). 두 차원문이 서로의 반대편이다.
static var rift_tiles: Array[int] = []
## 수인 마을 광장 (수인 숲, 1.5.0): 옷장 자리에 선다. 딱 멈추면 수인 4명 중 한 명이 나온다 (BeastForest).
static var plaza_tiles: Array[int] = []
## 옷장 포탈 일반 워프 (LAW_01 중에는 작동하지 않는다): 두 옷장은 왕복이라 12번을 밟으면 22번으로, 22번을 밟으면 12번으로 간다 / 모노폴리 비행기가 워프하는 곳.
static var portal_warp_targets: Dictionary = {12: 22, 22: 12}
static var plane_warp_targets: Dictionary = {12: 24, 22: 30}
## 점프 코너: 코너 기본 점프대는 삭제되었다 (코너는 코너 전용 함정 슬롯). 하위 호환을 위해 빈 사전으로 남긴다.
static var jump_corner_targets: Dictionary = {}
## 출발선을 뺀 코너: 각행 코너 보너스·비숍 코너 진입·코너 전용 함정 슬롯.
static var bonus_corner_tiles: Array[int] = [8, 16, 24]
## 체스 폰·쇼기 기물이 반환점 이상에 도달하거나 지나가는 순간 승진·승급하는 타일.
static var promotion_tiles: Array[int] = []
## 부스터 발판.
static var dash_tiles: Array[int] = [3, 27]


## 일반 함정을 설치할 수 없는 칸: 코너(출발선 포함)·빵집·옷장·부스터 발판. 코너는 코너 전용 함정 슬롯이다.
static func is_special_tile(index: int) -> bool:
	return corner_tiles.has(index) or bakery_tiles.has(index) or portal_tiles.has(index) or vending_tiles.has(index) or cauldron_tiles.has(index) or spirit_tiles.has(index) or rift_tiles.has(index) or plaza_tiles.has(index) or dash_tiles.has(index)


## 칸 수(24 또는 32)에 따른 특수 타일 배치. 전역 값을 바꾸지 않는 순수 함수라 보드 선택 화면·도감이 판 밖에서 각 보드의 모양을 보여 줄 때도 쓴다.
## 키: corner_tiles, halfway_tile, bakery_tiles, portal_tiles, portal_warp_targets, plane_warp_targets, bonus_corner_tiles, dash_tiles
## id: 칸 자리가 다른 보드(BoardCatalog.BOARDS의 "layout", 32칸 기준)면 그 자리로 바꾼다.
static func layout_for(count: int, portal: StringName = &"portal", shop: StringName = &"bakery", id: StringName = &"") -> Dictionary:
	var layout: Dictionary = _classic_layout(count)
	if count == DEFAULT_TILE_COUNT:
		var moved: Dictionary = BoardCatalog.layout_overrides(id)
		for spot: String in moved:
			var tiles: Array[int] = []
			tiles.assign(moved[spot])
			layout[spot] = tiles
	layout["vending_tiles"] = [] as Array[int]
	layout["cauldron_tiles"] = [] as Array[int]
	layout["spirit_tiles"] = [] as Array[int]
	layout["rift_tiles"] = [] as Array[int]
	layout["plaza_tiles"] = [] as Array[int]
	var shop_kind: Dictionary = BoardCatalog.SHOP_KINDS.get(shop, BoardCatalog.SHOP_KINDS[&"bakery"])
	var shop_key: String = str(shop_kind.get("tiles_key", "bakery_tiles"))
	if shop_key != "bakery_tiles":  # 빵집 자리에 다른 칸이 선다 (정령 칸 등): 카드 받는 빵집은 없다
		(layout[shop_key] as Array).append_array(layout["bakery_tiles"])
		layout["bakery_tiles"] = [] as Array[int]
	var kind: Dictionary = BoardCatalog.PORTAL_KINDS.get(portal, BoardCatalog.PORTAL_KINDS[&"portal"])
	var key: String = str(kind["tiles_key"])
	if key != "portal_tiles":  # 옷장(포탈) 자리에 다른 칸이 선다 (자판기·가마솥 등): 워프는 없다
		(layout[key] as Array).append_array(layout["portal_tiles"])
		(layout[key] as Array).sort()
		layout["portal_tiles"] = [] as Array[int]
	if not bool(kind["warps"]):
		layout["portal_warp_targets"] = {}
		layout["plane_warp_targets"] = {}
	return layout


static func _classic_layout(count: int) -> Dictionary:
	if count == 24:
		return {"corner_tiles": [0, 6, 12, 18] as Array[int], "halfway_tile": 12, "bakery_tiles": [4, 10, 14, 20] as Array[int], "portal_tiles": [9, 16] as Array[int],
			"portal_warp_targets": {9: 16, 16: 20}, "plane_warp_targets": {9: 18, 16: 22}, "bonus_corner_tiles": [6, 12, 18] as Array[int], "dash_tiles": [4, 11, 19] as Array[int]}
	return {"corner_tiles": [0, 8, 16, 24] as Array[int], "halfway_tile": 16, "bakery_tiles": [5, 13, 19, 30] as Array[int], "portal_tiles": [12, 22] as Array[int],
		"portal_warp_targets": {12: 22, 22: 12}, "plane_warp_targets": {12: 24, 22: 30}, "bonus_corner_tiles": [8, 16, 24] as Array[int], "dash_tiles": [3, 27] as Array[int]}


## 칸 수를 24(한 변 6칸) 또는 32(한 변 8칸)로 정한다. 특수 타일 번호도 함께 바뀐다.
## portal·shop은 BoardCatalog의 칸 종류, id는 보드 (보드를 고를 때는 BoardCatalog.apply를 쓴다. 테스트는 칸 수만 바꿀 때 apply(24)처럼 부른다).
static func apply(count: int, portal: StringName = &"portal", shop: StringName = &"bakery", id: StringName = &"classic") -> void:
	var layout: Dictionary = layout_for(count, portal, shop, id)
	board_id = id
	shop_kind = shop
	portal_kind = portal
	vending_tiles = layout["vending_tiles"]
	cauldron_tiles = layout["cauldron_tiles"]
	spirit_tiles = layout["spirit_tiles"]
	rift_tiles = layout["rift_tiles"]
	plaza_tiles = layout["plaza_tiles"]
	tile_count = count
	side = count / 4
	last_tile = count - 1
	corner_tiles = layout["corner_tiles"]
	halfway_tile = int(layout["halfway_tile"])
	bakery_tiles = layout["bakery_tiles"]
	portal_tiles = layout["portal_tiles"]
	portal_warp_targets = (layout["portal_warp_targets"] as Dictionary).duplicate()
	plane_warp_targets = (layout["plane_warp_targets"] as Dictionary).duplicate()
	jump_corner_targets = {}
	bonus_corner_tiles = layout["bonus_corner_tiles"]
	dash_tiles = layout["dash_tiles"]
	promotion_tiles = []
	for index: int in range(halfway_tile, count):
		promotion_tiles.append(index)


## 한 변이 6칸인 옛 보드인가 (타일 그림의 크기 보정에 쓴다).
static func tile_scale() -> float:
	return 6.0 / float(side)


static func _static_init() -> void:
	apply(DEFAULT_TILE_COUNT)
