extends Resource
const AtomicJson := preload("res://addons/save/atomic_json.gd")
## Player settings, persisted to user://settings.json. A corrupt
## or missing file makes load_settings() return false and leaves
## current values untouched; defaults only hold on a fresh resource
## nobody changed. Volumes, sensitivity, quality, camera distance,
## and locale are loaded unclamped and unvalidated; difficulty,
## lobby_stages, and ui_scheme are clamped or checked.

const PATH := "user://settings.json"

@export var sfx_volume := 0.8
@export var music_volume := 0.6
@export var sensitivity := 1.0
@export var quality := 1  ## 0 best, 1 ultra, 2 maximum (SettingsUI order)
@export var reduce_motion := false
@export var camera_distance := 9.0  ## pinned match zoom default  ## orbit camera distance; 0.3 is first person
@export var locale := "en"
@export var difficulty := 1  ## 0 Easy to 4 Nightmare; see addons/difficulty/difficulty.gd
@export var lobby_stages := 5  ## lobby match length: 5, 10, or 25 stages
@export var ui_scheme := 0  ## 0 default, 1 high contrast, 2 warm, 3 cool
@export var frame_cap := 30  ## 30, 60, or 0 = Max (uncapped); Micheal plays 30
var ui_layout := {}  ## element name -> {x, y, scale} fractions of viewport

var last_error := ""

## Restore every setting to its default, and save it. The defaults
## are duplicated as literals in reset(), not read from the @export
## values, so changing a default means changing it in both places.
func reset() -> void:
	sfx_volume = 0.8
	music_volume = 0.6
	sensitivity = 1.0
	quality = 1
	reduce_motion = false
	camera_distance = 9.0
	locale = "en"
	difficulty = 1
	lobby_stages = 5
	ui_scheme = 0
	frame_cap = 30
	ui_layout = {}
	save()

func save(path: String = PATH) -> bool:
	var data := {
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"sensitivity": sensitivity,
		"quality": quality,
		"reduce_motion": reduce_motion,
		"camera_distance": camera_distance,
		"locale": locale,
		"difficulty": difficulty,
		"lobby_stages": lobby_stages,
		"ui_scheme": ui_scheme,
		"frame_cap": frame_cap,
		"ui_layout": ui_layout,
	}
	if not AtomicJson.write(path, data):
		last_error = "cannot write " + path
		return false
	return true

func load_settings(path: String = PATH) -> bool:
	if not FileAccess.file_exists(path):
		last_error = "no settings file"
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "cannot read " + path
		return false
	var text := file.get_as_text()
	if not text.strip_edges().begins_with("{"):
		last_error = "not JSON"
		return false
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		last_error = "bad JSON"
		return false
	var data: Dictionary = parsed
	sfx_volume = float(data.get("sfx_volume", sfx_volume))
	music_volume = float(data.get("music_volume", music_volume))
	sensitivity = float(data.get("sensitivity", sensitivity))
	quality = int(data.get("quality", quality))
	reduce_motion = bool(data.get("reduce_motion", reduce_motion))
	camera_distance = float(data.get("camera_distance", camera_distance))
	locale = str(data.get("locale", locale))
	difficulty = clampi(int(data.get("difficulty", difficulty)), 0, 4)
	lobby_stages = int(data.get("lobby_stages", lobby_stages))
	if lobby_stages not in [5, 10, 25]:
		lobby_stages = 5
	ui_scheme = clampi(int(data.get("ui_scheme", ui_scheme)), 0, 3)
	frame_cap = int(data.get("frame_cap", frame_cap))
	if frame_cap not in [30, 60, 0]:
		frame_cap = 30
	ui_layout = data.get("ui_layout", {}) if data.get("ui_layout", {}) is Dictionary else {}
	return true

## Apply live: frame cap to Engine, volumes to the Music/SFX
## buses (created here if absent; players route to them).
## Called at boot (title), on settings save/close, and reset.
static func ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func apply() -> void:
	ensure_buses()
	Engine.max_fps = frame_cap
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"),
		linear_to_db(clampf(music_volume, 0.001, 1.0)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"),
		linear_to_db(clampf(sfx_volume, 0.001, 1.0)))

static func load_and_apply() -> Resource:
	var s = load("res://addons/save/settings.gd").new()
	s.load_settings()
	s.apply()
	return s
