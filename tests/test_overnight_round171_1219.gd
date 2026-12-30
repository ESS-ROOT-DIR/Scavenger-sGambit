extends SceneTree
## Round one hundred seventy-one (Micheal 2026-12-29):
## Scavenger alignment slice eleven, anim alone.
## Five diverged shared files two-way merged:
## frost_crystals and vfx_pool sync byte-identical
## (shipped vfx caps/lives stay at the main caller),
## class_signatures, shield_bubble and limb_anim take
## catalog junk guards and caller vars while shipped
## law stays (haptics path, class tint/fit/alpha,
## pantheon limbs, held_weapon owner), so the addon
## lands diverged-approved exact. Catalog-only
## tool_poses brought in: farm already ships it.
## Consumer-only haptics and pantheon_identity stay.
const Frost := preload(
	"res://addons/anim/frost_crystals.gd")
const Vfx := preload("res://addons/anim/vfx_pool.gd")
const Shield := preload(
	"res://addons/anim/shield_bubble.gd")
const Limb := preload("res://addons/anim/limb_anim.gd")
const Sig := preload(
	"res://addons/anim/class_signatures.gd")

class FakeBody:
	extends CharacterBody3D
	var class_id := "mage"
	var monk_spinning := false
	var gliding := false
	var spin_offset := 0.0

class FakeHealth:
	extends Node
	var shield := 0.0
	var shield_max := 0.0
	var total := 0.0
	var cap := 0.0
	func bubble_total() -> float:
		return total
	func bubble_cap() -> float:
		return cap

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	await process_frame
	# Frost: catalog guards, shipped defaults.
	var frost: Node3D = Frost.new()
	root.add_child(frost)
	check("frost caller vars shipped defaults",
		frost.get("hold_seconds") == 3.0
		and frost.get("erupt_count") == 14
		and frost.get("feet_shards") == 7,
		[frost.get("hold_seconds"),
			frost.get("erupt_count")])
	check("frost junk erupt reads defaults",
		frost.erupt(Vector3.ZERO, NAN, -5) == 14)
	check("frost missing target inert",
		frost.attach_feet(null) == 0)
	var target := Node3D.new()
	root.add_child(target)
	check("frost junk duration feet attach",
		frost.attach_feet(target, NAN) == 7
		and frost.feet_count() == 1)
	frost.tick(NAN)
	check("frost junk tick no shatter",
		frost.feet_count() == 1)
	frost.tick(10.0)
	check("frost thaw shatters",
		frost.feet_count() == 0)

	# Vfx: shipped tiers, junk guards, caller vars.
	check("vfx shipped amount tiers",
		Vfx.burst_amount(36) == 30
		and Vfx.burst_amount(80) == 48
		and Vfx.burst_amount(10) == 10)
	var vfx: Node = Vfx.new()
	root.add_child(vfx)
	check("vfx junk tiers safe",
		vfx.get("amount_min") == 4
		and Vfx.burst_amount(0) == 4,
		vfx.get("amount_min"))
	var rs: Vector3 = Vfx.ring_scale(NAN, NAN)
	check("vfx junk ring scale finite",
		is_finite(rs.x) and is_finite(rs.y))
	check("vfx caller vars exist",
		vfx.get("ring_cap") != null
		and vfx.get("burst_life") != null
		and vfx.get("particle_lifetime") != null)
	check("vfx unknown kind dropped",
		vfx.acquire("nope") == null)
	var burst: Node = vfx.burst(
		Vector3(NAN, 0, 0), Color.RED, 10, NAN)
	check("vfx junk burst spawns finite",
		burst != null
		and is_finite(burst.position.x))
	vfx.tick(NAN)
	check("vfx junk tick inert",
		int(vfx.stats()["live"]) == 1)
	vfx.tick(10.0)
	check("vfx expiry retires",
		int(vfx.stats()["live"]) == 0)

	# Shield: Wisp pool visible, tints/fit exact, junk safe.
	var body := Node3D.new()
	body.set_meta("class_id", "mage")
	root.add_child(body)
	var health := FakeHealth.new()
	health.total = 10.0
	health.cap = 20.0
	body.add_child(health)
	var bubble: Node3D = Shield.new()
	body.add_child(bubble)
	bubble.bind_health(health)
	check("shield wisp pool fraction",
		absf(bubble.shield_fraction() - 0.5) < 0.001,
		bubble.shield_fraction())
	bubble.tick(0.016)
	check("shield wisp bubble visible",
		bubble.bubble_visible())
	check("shield class tints exact",
		bubble.tint_for("mage")
			== Color(0.55, 0.95, 1.0)
		and bubble.tint_for("shield")
			== Color(1.0, 0.72, 0.20)
		and bubble.tint_for("healer")
			== Color(0.45, 1.0, 0.60))
	check("shield class fit exact",
		bubble.fit_for("mage")
			== Vector3(0.78, 1.18, 0.78)
		and bubble.fit_for("phantom")
			== Vector3(1.55, 1.15, 1.05))
	health.total = NAN
	health.shield = NAN
	health.shield_max = NAN
	check("shield junk pools read zero",
		bubble.shield_fraction() == 0.0,
		bubble.shield_fraction())
	bubble.tick(NAN)
	check("shield junk tick alpha finite",
		is_finite(bubble.bubble_alpha()))

	# Limb: gait junk, follow-through, caller vars.
	check("limb junk speed idle",
		Limb.gait_band_for(NAN) == "idle"
		and Limb.gait_band_for(-3.0) == "idle")
	check("limb shipped gait bands",
		Limb.gait_band_for(2.0) == "walk"
		and Limb.gait_band_for(4.0) == "jog"
		and Limb.gait_band_for(6.0) == "sprint")
	check("limb junk knee finite zero",
		Limb.knee_amp_for(NAN) == 0.0
		and is_finite(Limb.knee_bend_at(NAN, NAN)))
	check("limb follow through law",
		absf(Limb.follow_through(0.75) - 1.0) < 0.001
		and Limb.follow_through(0.25) == 0.0
		and Limb.follow_through(NAN) == 0.0)
	var limb: Node = Limb.new()
	root.add_child(limb)
	check("limb caller vars shipped defaults",
		limb.get("flinch_strength") == 1.0
		and limb.get("crit_flinch_strength") == 1.25
		and limb.get("flash_time") == 0.08
		and limb.get("death_fall_angle") == -1.35,
		[limb.get("flinch_strength"),
			limb.get("flash_time")])
	limb.flinch(Vector3(NAN, NAN, NAN), true)
	check("limb junk flinch finite",
		is_finite(limb.get("_flinch_pitch"))
		and is_finite(limb.get("_flinch_roll")))

	# Signatures: caller vars, capsule ghost.
	var sig_body := FakeBody.new()
	root.add_child(sig_body)
	var sig: Node = Sig.new()
	sig_body.add_child(sig)
	check("sig caller vars shipped defaults",
		sig.get("ghost_radius") == 0.27
		and sig.get("smoke_amount") == 18
		and sig.get("dust_amount") == 18
		and sig.get("wind_amount") == 12,
		[sig.get("ghost_radius"),
			sig.get("smoke_amount")])
	check("sig ghost capsule helper",
		sig.has_method("_ghost"))

	# Tool poses brought in, farm surface, README, manifest.
	var poses: Script = load(
		"res://addons/anim/tool_poses.gd")
	check("tool poses in addon valid hoe",
		poses != null and poses.valid("hoe"))
	check("tool poses game copy gone",
		not FileAccess.file_exists(
			"res://game/tool_poses.gd"))
	check("consumer only files stay",
		FileAccess.file_exists(
			"res://addons/anim/haptics.gd")
		and FileAccess.file_exists(
			"res://addons/anim/pantheon_identity.gd"))
	var readme := FileAccess.get_file_as_string(
		"res://addons/anim/README.md")
	check("readme covers shipped surface",
		readme.find("haptics") >= 0
		and readme.find("pantheon_identity") >= 0
		and readme.find("tool_poses") >= 0
		and readme.find("shield_bubble") >= 0)
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var anim_row: Dictionary = manifest.get(
		"addons", {}).get("anim", {})
	check("manifest anim approved exact",
		str(anim_row.get("status", ""))
			== "diverged-approved"
		and str(anim_row.get("reason", "")).length() > 80,
		anim_row)

	print("ROUND171 ", passes, " PASS ", failures, " FAIL")
	quit(1 if failures > 0 else 0)
