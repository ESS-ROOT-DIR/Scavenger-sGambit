extends RefCounted
## Landmark lore lines as pure data, keyed exactly as
## world_landmarks rows emit: landmark.<biome>.<kind>.
## One line per biome+kind the landmark module can produce,
## plus a plain fallback. No nodes, no toast wiring here.
## Call site: main lore toast on first approach,
## _show_toast(LandmarkLore.line(row.lore_key)).

const WorldLandmarks := preload("res://game/world_landmarks.gd")

const FALLBACK := "Something old stands here. The scavengers left it be."
const LINES := {
	"landmark.meadow.hut": "A hut with the door still hung. Someone meant to come back.",
	"landmark.meadow.camp": "Cold ashes, neat stones. Rivals camped here and cleaned up.",
	"landmark.meadow.windmill": "The mill turns for nobody now. Grain dust in the seams.",
	"landmark.meadow.silo": "Empty silo, pigeons in the cap. It rings when you knock.",
	"landmark.meadow.treehouse": "A treehouse built by careful hands. The ladder still holds.",
	"landmark.forest.hut": "Moss took the roof first. The rest is negotiating.",
	"landmark.forest.camp": "A camp under the pines, long cold, still tidy.",
	"landmark.forest.windmill": "Sails creak over the treeline, grinding wind.",
	"landmark.forest.silo": "A silo in the woods makes no sense, which is why it survived.",
	"landmark.forest.watchtower": "The watchtower sees the whole act. So did whoever left.",
	"landmark.desert.ruin": "Sand fills the doorways level. Walk on the roofs of rooms.",
	"landmark.desert.pillars": "Pillars with nothing left to hold. They hold it anyway.",
	"landmark.desert.temple": "A temple the desert is slowly unbuilding, grain by grain.",
	"landmark.desert.graveyard": "Stones in rows, names worn smooth. The wind reads them.",
	"landmark.desert.pyramid": "Too big to loot, too old to fear. Shade on the north side.",
	"landmark.snow.temple": "Snow on the altar, candles long out. Still feels listened to.",
	"landmark.snow.shrine": "A shrine under ice. Offerings frozen mid-gift.",
	"landmark.snow.observatory": "They watched the sky from here. The sky watched back.",
	"landmark.snow.chapel": "A chapel with one bell. It tolls when the wind is right.",
	"landmark.snow.igloo": "An igloo, warm inside by somebody's old trick.",
	"landmark.ruin.ruin": "Sunken stone, drowned stairs. The ruin keeps its basement.",
	"landmark.ruin.pillars": "Broken pillars, standing in the order they fell.",
	"landmark.ruin.temple": "The temple drowned standing up. Fish in the font, once.",
	"landmark.ruin.graveyard": "Graves above the waterline. The careful dead.",
	"landmark.ruin.observatory": "A drowned observatory. The lens still points up.",
	"landmark.wastes.pyramid": "Ash drifts against the pyramid like grey snow.",
	"landmark.wastes.graveyard": "Ash graves. Nobody carved names here, on purpose.",
	"landmark.wastes.forge": "A forge gone cold in the wastes. The anvil remembers.",
	"landmark.wastes.ruin": "Ruins the ash could not finish. It is patient.",
	"landmark.wastes.mine": "A mine mouth, timbered and dark. Something glints, maybe.",
	"landmark.sanctum.temple": "The sanctum temple hums at the edge of hearing.",
	"landmark.sanctum.shrine": "A shrine that wakes when the portal does. Almost.",
	"landmark.sanctum.observatory": "From here the eclipse looks planned.",
	"landmark.sanctum.chapel": "A chapel at the top of the world. Prayers optional.",
	"landmark.sanctum.tower": "The tower predates the sanctum. The sanctum knows.",
}

static func line(lore_key: String) -> String:
	return LINES.get(lore_key, FALLBACK)

static func has_line(lore_key: String) -> bool:
	return LINES.has(lore_key)

## Every key world_landmarks can emit, derived from its kinds.
static func expected_keys() -> Array:
	var out: Array = []
	# Act biomes plus endless band variants (act_biomes BANDS).
	for biome in ["meadow", "ruin", "forest", "wastes",
			"desert", "sanctum", "snow"]:
		for kind in WorldLandmarks.kinds_for(biome):
			out.append("landmark." + biome + "." + kind)
	return out

static func missing_keys() -> Array:
	var out: Array = []
	for key in expected_keys():
		if not LINES.has(key):
			out.append(key)
	return out
