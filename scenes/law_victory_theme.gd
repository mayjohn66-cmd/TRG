## Each outcome is a composed finale, with its own headline, type and stage action.
extends RefCounted
const FONTS := "res://assets/fonts/victory/"
const THEMES: Dictionary = {
	"LAW_01":{"font":"bangers","headline":"Mochi Reality Shock","lines":"Mochi Reality Shock","ink":"211a20","accent":"d73335","tilt":-0.065},
	"LAW_02":{"font":"pacifico","headline":"SWEET VICTORY","lines":"Sweet Victory","ink":"2d1821","accent":"c27a26","tilt":-0.065},
	"LAW_03":{"font":"bungee","headline":"Unlimited Trap Works","lines":"Unlimited\nTrap Works","ink":"20102d","accent":"a63d78","tilt":-0.055},
	"LAW_04":{"font":"bungee","headline":"JACK POT","lines":"JACK\nPOT","ink":"17131d","accent":"e7b743","tilt":-0.08},
	"LAW_05":{"font":"songmyung","headline":"CIRCLE COMPLETE","lines":"CIRCLE\nCOMPLETE","ink":"211532","accent":"7950c2","tilt":-0.035},
	"LAW_06":{"font":"blackopsone","headline":"Perma Death","lines":"Perma\nDeath","ink":"211d29","accent":"9e4055","tilt":-0.045},
	"LAW_07":{"font":"bungee","headline":"ENDLESS DICE","lines":"ENDLESS\nDICE","ink":"152641","accent":"23bdcb","tilt":-0.055},
	"LAW_08":{"font":"bebasneue","headline":"Attack on Meeple","lines":"Attack on Meeple","ink":"161b23","accent":"bd3035","tilt":-0.04},
	"LAW_09":{"font":"orbitron","headline":"HURRICANE FORCE","lines":"HURRICANE\nFORCE","ink":"241b35","accent":"9767b8","tilt":-0.045,"preview_only":true},
	"LAW_10":{"font":"bungee","headline":"FIVEFOLD RASHOMON","lines":"FIVEFOLD\nRASHOMON!","ink":"181214","accent":"c92a2a","tilt":-0.05},
	"LAW_11":{"font":"bungee","headline":"GIGA DRILL BREAK","lines":"GIGA DRILL\nBREAK!","ink":"13201a","accent":"2f9e44","tilt":-0.06},
	"LAW_12":{"font":"bungee","headline":"PERFECTLY BALANCED!","lines":"PERFECTLY\nBALANCED!","ink":"2a1e08","accent":"d9981c","tilt":-0.045},
	"LAW_13":{"font":"bungee","headline":"DOUBLE BACK!","lines":"DOUBLE\nBACK!","ink":"2a0a0c","accent":"d62828","tilt":-0.06},
	"FINISH":{"font":"goldman","headline":"RACE OVER","lines":"RACE\nOVER","ink":"17131d","accent":"e33230","tilt":-0.075},
}
const PAPERS: Dictionary = {
	"LAW_01":"eee9df","LAW_02":"fff0cd","LAW_03":"f1e7f5","LAW_04":"0b493b",
	"LAW_05":"eee7f7","LAW_06":"e6dedc","LAW_07":"e6f4e9","LAW_08":"e8e1d4","FINISH":"eee9dd",
	"LAW_09":"f0eaf5",
	"LAW_10":"f2e8dc",
	"LAW_11":"eaf4dc",
	"LAW_12":"fbf1d6",
	"LAW_13":"f8e3d6",
}
## One headline palette per outcome: bright face, white second line, colored block depth.
const COMIC_TITLES: Dictionary = {
	"FINISH":{"upper":"ffdf49","lower":"ffffff","shadow":"c72835"},
	"LAW_01":{"upper":"fffaf0","lower":"ffffff","shadow":"b9203b"},
	"LAW_02":{"upper":"ffe18a","lower":"ffffff","shadow":"b7631c"},
	"LAW_03":{"upper":"ffda4a","lower":"ffffff","shadow":"9b1b5a"},
	"LAW_04":{"upper":"ffda4a","lower":"ffffff","shadow":"b42036"},
	"LAW_05":{"upper":"b4ffe0","lower":"ffffff","shadow":"7540bb"},
	"LAW_06":{"upper":"f5edf4","lower":"ffffff","shadow":"9b2847"},
	"LAW_07":{"upper":"a1f7ff","lower":"ffffff","shadow":"2367af"},
	"LAW_08":{"upper":"ffe06a","lower":"ffffff","shadow":"b62332"},
	"LAW_09":{"upper":"bdffda","lower":"ffffff","shadow":"a93a7d"},
	"LAW_10":{"upper":"ffd8a8","lower":"ffffff","shadow":"c92a2a"},
	"LAW_11":{"upper":"ffe066","lower":"ffffff","shadow":"2f9e44"},
	"LAW_12":{"upper":"ffe27a","lower":"ffffff","shadow":"b9770e"},
	"LAW_13":{"upper":"ffcf5c","lower":"ffffff","shadow":"b5121b"},
}
## 보드마다 바꿔 쓰는 특수 승리의 무대(제목·색·종이)는 BoardCatalog law_variants의 theme·paper·comic_title·geometry_key에 있다.
static var _fonts: Dictionary = {}
static func variant(id: String) -> bool:
	return VictoryLaw.variant(id).has("theme")


static func of(id: String) -> Dictionary:
	if variant(id):
		return VictoryLaw.variant(id)["theme"]
	return THEMES.get(id,{})


static func paper(id: String) -> String:
	if variant(id):
		return str(VictoryLaw.variant(id)["paper"])
	return str(PAPERS.get(id, "ffffff"))


static func comic_title(id: String) -> Dictionary:
	if variant(id):
		return VictoryLaw.variant(id)["comic_title"]
	return COMIC_TITLES.get(id, {})


## 제목 글자 윤곽 데이터(victory_title_geometry_data)의 키: 바꿔 쓰는 제목은 판의 geometry_key (예: "LAW_02:M")로 따로 찾아 원래 제목의 윤곽을 잘못 쓰지 않는다.
static func geometry_id(id: String) -> String:
	if variant(id):
		return str(VictoryLaw.variant(id)["geometry_key"])
	return id

static func headline(id: String) -> String:
	return str(of(id).get("lines",""))

static func law_label(id: String) -> String:
	if id=="LAW_09": return "방해령 허리케인 포스!!"
	return LawRegistry.create(id).law_name

static func font_for(id: String, _language: String) -> Font:
	var theme := of(id)
	if theme.is_empty(): return null
	# The poster's display phrase stays English; the winner and win condition localize below it.
	var family := str(theme["font"])
	if not _fonts.has(family): _fonts[family] = load(FONTS+"finale-"+family+".ttf")
	return _fonts[family] as Font
