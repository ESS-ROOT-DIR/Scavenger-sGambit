extends RefCounted
## Cooking stations adapter (round178 alignment
## slice18): catalog cooking_stations is an
## instance kit; this named adapter holds the
## one live kit outside the synced files and
## keeps the shipped static API, titles, icons,
## numbers, and visuals exact. Tiki cooking
## yard (Micheal 2026-12-19): grill, tiki
## cauldron for elixirs, brick oven for meals
## under a grass-roof hut way back, recipes
## ungated by the forge. Caller owns panels
## and economy; explicit recipe stations stay
## in farm_recipes/foods, kind routing here.
##
## Visual law: the catalog material hook is
## wired to skins Textures, so brick, thatch,
## bark, plank, cloth, metal, stone, and scale
## keep their shipped patterns instead of the
## catalog plain-albedo fallback. The catalog
## generic GrillingFish node name is restored
## to shipped GrillingChub after build.

const Kit := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
const Textures := preload("res://addons/skins/textures.gd")

const ORDER := ["grill", "cauldron", "oven"]
const TITLES := {"grill": "Grill", "cauldron": "Tiki Cauldron",
	"oven": "Brick Oven"}
const ICONS := {"grill": "🔥", "cauldron": "🗿", "oven": "🧱"}
const ACTION_RANGE := 2.8
const SPREAD := 3.4
const ARC_BOW := 0.8
const FLAME_CORE := Color(0.92, 0.12, 0.04)
const FLAME_HEART := Color(1.0, 0.82, 0.28, 0.55)
const FLAME_OUTER := Color(1.0, 0.42, 0.06, 0.62)

static var _kit: RefCounted

static func _instance() -> RefCounted:
	if _kit == null:
		_kit = Kit.new()
		_kit.order = ORDER.duplicate()
		_kit.titles = TITLES.duplicate()
		_kit.icons = ICONS.duplicate()
		_kit.action_range = ACTION_RANGE
		_kit.spread = SPREAD
		_kit.arc_bow = ARC_BOW
		_kit.kind_to_station = {"elixir": "cauldron"}
		_kit.default_station = "oven"
		_kit.prompt_action_word = "Action"
		_kit.flame_core = FLAME_CORE
		_kit.flame_heart = FLAME_HEART
		_kit.flame_outer = FLAME_OUTER
		_kit.material_fn = func(kind: String,
				color: Color, scale: float) -> Material:
			return Textures.material(kind, color, scale)
	return _kit

static func station_for_kind(kind: String) -> String:
	return _instance().station_for_kind(kind)

static func positions(yard_at: Vector2,
		facing_dir: Vector2) -> Dictionary:
	return _instance().positions(yard_at, facing_dir)

static func nearest(at: Vector2, spots: Dictionary) -> String:
	return _instance().nearest(at, spots)

static func prompt_for(station_id: String) -> String:
	return _instance().prompt_for(station_id)

static func build(parent: Node, spots: Dictionary,
		facing_yaw: float, ground_y: Callable) -> Dictionary:
	var refs: Dictionary = _instance().build(parent, spots,
		facing_yaw, ground_y)
	var roots: Dictionary = refs.get("roots", {})
	var grill: Node = roots.get("grill")
	if grill != null:
		var fish := grill.get_node_or_null("GrillingFish")
		if fish != null:
			fish.name = "GrillingChub"
	return refs

static func animate(refs: Dictionary, t: float) -> void:
	_instance().animate(refs, t)

static func _flames(root: Node3D, at: Vector3,
		scale: float, refs: Dictionary) -> void:
	_instance()._flames(root, at, scale, refs)
