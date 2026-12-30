extends RefCounted
## Audio adapter (round177 alignment slice17):
## catalog audio is caller-var form with Master
## and 30/1 spatial defaults; this named adapter
## owns shipped routing outside the synced
## files: SFX pools, Music player, spatial
## gradient 35/4, placeholders then data/sfx
## overrides. Buses ensured before add_child
## or clean_bus falls back to Master and the
## settings sliders stop touching SFX. No
## ducking exists shipped; volumes are bus
## level in settings, untouched here.

const AudioManager := preload(
	"res://addons/audio/audio_manager.gd")
const SoundBank := preload(
	"res://addons/audio/sound_bank.gd")
const Settings := preload(
	"res://addons/save/settings.gd")

static func make(parent: Node) -> Node:
	Settings.ensure_buses()
	var audio: Node = AudioManager.new()
	audio.sfx_bus = "SFX"
	audio.music_bus = "Music"
	audio.spatial_max_distance = 35.0
	audio.spatial_unit_size = 4.0
	var bank: Resource = SoundBank.new()
	bank.make_placeholders()
	bank.load_from_folder("res://data/sfx")
	audio.bank = bank
	parent.add_child(audio)
	return audio
