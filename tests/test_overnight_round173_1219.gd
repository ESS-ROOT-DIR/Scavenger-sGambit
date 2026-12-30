extends SceneTree
## Round one hundred seventy-three (Micheal
## 2026-12-29): Scavenger alignment slice thirteen,
## first duplicate invented tools: floor_clamp,
## edge_smoke, contact_gate synced byte-identical
## from the clean catalog. Shipped numbers are the
## catalog defaults exact (sink 0.5, settle 0.05
## at vy -0.5, cooldown 1, deep 3; smoke amount
## 340 at rim +0.5, lifetime 3.2, alpha 0.34
## match / 0.55 farm; contact 0.25 orbital, 0.5
## zone). Named adapters outside the synced
## files: rival_tick reads DEFAULT_DEEP_SINK,
## orbital callers read CONTACT_INTERVAL, farm
## passes its 0.55 alpha as opts color. Catalog
## junk guards land: junk heights/clocks never
## lift, junk gates fail closed, junk extent or
## null parent builds no smoke.
# Variant loads: the pin calls catalog junk forms
# the consumer typed signatures refuse at parse.
var FloorClamp: Variant = load(
	"res://addons/floor_clamp/floor_clamp.gd")
var EdgeSmoke: Variant = load(
	"res://addons/edge_smoke/edge_smoke.gd")
var ContactGate: Variant = load(
	"res://addons/contact_gate/contact_gate.gd")

var passes := 0
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	# --- floor clamp: shipped law exact ---
	var grounded: Dictionary = FloorClamp.decide(
		0.0, 10.0, 100.0, -99.0, true)
	check("floor grounded never lifts",
		not bool(grounded["lift"]), grounded)
	var shallow: Dictionary = FloorClamp.decide(
		9.8, 10.0, 100.0, -99.0)
	check("floor shallow sink no lift",
		not bool(shallow["lift"]), shallow)
	var sunk: Dictionary = FloorClamp.decide(
		9.0, 10.0, 100.0, -99.0)
	check("floor sunk settles floor+0.05 vy-0.5",
		bool(sunk["lift"])
		and absf(float(sunk["y"]) - 10.05) < 0.001
		and absf(float(sunk["vy"]) + 0.5) < 0.001,
		sunk)
	var cooled: Dictionary = FloorClamp.decide(
		9.0, 10.0, 100.0, 99.5)
	check("floor cooldown blocks repeat lift",
		not bool(cooled["lift"]), cooled)
	var deep: Dictionary = FloorClamp.decide(
		0.0, 10.0, 100.0, 99.9)
	check("floor deep sink rescues in cooldown",
		bool(deep["lift"]), deep)
	var fc: Dictionary = FloorClamp \
		.get_script_constant_map()
	check("floor catalog defaults shipped exact",
		float(fc.get("DEFAULT_SINK_THRESHOLD", -1)) == 0.5
		and float(fc.get("DEFAULT_SETTLE_OFFSET", -1)) == 0.05
		and float(fc.get("DEFAULT_SETTLE_VY", 0)) == -0.5
		and float(fc.get("DEFAULT_COOLDOWN_SECONDS", -1)) == 1.0
		and float(fc.get("DEFAULT_DEEP_SINK", -1)) == 3.0,
		fc.keys())
	var nan_h: Dictionary = FloorClamp.decide(
		NAN, 10.0, 100.0, -99.0)
	check("floor junk height never lifts",
		not bool(nan_h["lift"]), nan_h)
	var nan_clock: Dictionary = FloorClamp.decide(
		9.0, 10.0, NAN, 99.5)
	check("floor junk clock cools down",
		not bool(nan_clock["lift"]), nan_clock)
	if fc.has("DEFAULT_DEEP_SINK"):
		var str_h: Dictionary = FloorClamp.decide(
			"9.0", "10.0", 100.0, -99.0)
		var bool_h: Dictionary = FloorClamp.decide(
			true, 10.0, 100.0, -99.0)
		check("floor string height lands, bool refused",
			bool(str_h["lift"])
			and not bool(bool_h["lift"]),
			[str_h, bool_h])
		var tuned: Dictionary = FloorClamp.decide(
			9.0, 10.0, 100.0, -99.0, false,
			0.5, 99.0, 50.0)
		check("floor junk tuning clamped, never launched",
			bool(tuned["lift"])
			and float(tuned["y"]) <= 20.0
			and float(tuned["vy"]) <= 0.0, tuned)
	else:
		check("floor string height lands, bool refused",
			false, "catalog form absent")
		check("floor junk tuning clamped, never launched",
			false, "catalog form absent")

	# --- contact gate: shipped law exact ---
	var gate := {}
	check("contact first hit lands",
		ContactGate.try_hit(gate, "k", 0.25))
	check("contact interval blocks repeat",
		not ContactGate.try_hit(gate, "k", 0.25))
	ContactGate.advance(gate, 0.24)
	var early: bool = ContactGate.try_hit(gate, "k", 0.25)
	ContactGate.advance(gate, 0.02)
	check("contact expiry reopens at 0.25",
		not early
		and ContactGate.try_hit(gate, "k", 0.25))
	var cc: Dictionary = ContactGate \
		.get_script_constant_map()
	check("contact catalog intervals shipped exact",
		float(cc.get("CONTACT_INTERVAL", -1)) == 0.25
		and float(cc.get("ZONE_INTERVAL", -1)) == 0.5,
		cc.keys())
	var gate2 := {"k": 0.2}
	ContactGate.advance(gate2, NAN)
	check("contact NaN delta moves nothing",
		absf(float(gate2.get("k", -1.0)) - 0.2) < 0.001
		and not ContactGate.try_hit(gate2, "k", 0.25),
		gate2)
	var gate3 := {"junk": "x", "nan": NAN, "inf": INF}
	ContactGate.advance(gate3, 0.1)
	check("contact junk erased, inf gate stands",
		not gate3.has("junk") and not gate3.has("nan")
		and gate3.has("inf"), gate3)
	var gate4 := {}
	check("contact NaN interval never blocks",
		ContactGate.try_hit(gate4, "k", NAN)
		and ContactGate.try_hit(gate4, "k", NAN))
	check("contact inf interval blocks for good",
		ContactGate.try_hit(gate4, "z", INF)
		and not ContactGate.try_hit(gate4, "z", 0.25))
	if cc.has("CONTACT_INTERVAL"):
		check("contact junk gate fails closed",
			not ContactGate.try_hit(null, "k", 0.25)
			and not ContactGate.try_hit("junk", "k", 0.25))
		var gate5 := {}
		ContactGate.try_hit(gate5, "k", 1.0e9)
		check("contact huge finite interval caps",
			float(gate5.get("k", -1.0)) == 3600.0,
			gate5)
	else:
		check("contact junk gate fails closed",
			false, "catalog form absent")
		check("contact huge finite interval caps",
			false, "catalog form absent")

	# --- edge smoke: shipped look exact ---
	var host := Node3D.new()
	root.add_child(host)
	var streams: Array = EdgeSmoke.build(
		host, 60.0, 340, 58.0)
	var pos: Array = []
	for p in streams:
		pos.append(p.position)
	check("smoke four streams at rim 60.5",
		streams.size() == 4
		and Vector3(0, 0.4, -60.5) in pos
		and Vector3(60.5, 0.4, 0) in pos
		and Vector3(0, 0.4, 60.5) in pos
		and Vector3(-60.5, 0.4, 0) in pos, pos)
	var p0: GPUParticles3D = streams[0]
	var pm: ParticleProcessMaterial = p0.process_material
	var quad: QuadMesh = p0.draw_pass_1
	var qmat: StandardMaterial3D = quad.material
	check("smoke amount lifetime alpha shipped",
		p0.amount == 340
		and absf(p0.lifetime - 3.2) < 0.001
		and absf(qmat.albedo_color.a - 0.34) < 0.001
		and absf(pm.color.a - 0.34) < 0.001
		and absf(p0.visibility_range_end - 58.0) < 0.001,
		[p0.amount, p0.lifetime, qmat.albedo_color])
	check("smoke velocity scale spread shipped",
		absf(pm.initial_velocity_min - 0.9) < 0.001
		and absf(pm.initial_velocity_max - 1.5) < 0.001
		and absf(pm.scale_min - 1.4) < 0.001
		and absf(pm.scale_max - 2.6) < 0.001
		and absf(pm.spread - 12.0) < 0.001
		and absf(quad.size.x - 2.0) < 0.001)
	var has_shell := FileAccess.file_exists(
		"res://addons/edge_smoke/plugin.cfg")
	if has_shell:
		var farm_host := Node3D.new()
		root.add_child(farm_host)
		var farm_streams: Array = EdgeSmoke.build(
			farm_host, 40.0, 340, 52.0,
			{"color": Color(0.6, 0.65, 0.75, 0.55)})
		var fp: GPUParticles3D = farm_streams[0]
		var fmat: StandardMaterial3D = \
			(fp.draw_pass_1 as QuadMesh).material
		check("smoke farm alpha 0.55 via opts color",
			farm_streams.size() == 4
			and absf(fmat.albedo_color.a - 0.55) < 0.001
			and absf(fp.position.z + 40.5) < 0.001,
			fmat.albedo_color)
		check("smoke junk extent builds nothing",
			EdgeSmoke.build(host, NAN).is_empty()
			and EdgeSmoke.build(host, -5.0).is_empty())
		check("smoke null parent builds nothing",
			EdgeSmoke.build(null, 60.0).is_empty())
	else:
		check("smoke farm alpha 0.55 via opts color",
			false, "catalog form absent")
		check("smoke junk extent builds nothing",
			false, "catalog form absent")
		check("smoke null parent builds nothing",
			false, "catalog form absent")

	# Farm adapter end to end: live farm streams
	# keep the brighter 0.55 alpha at rim 40.5.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var live: Array = farm.edge_smoke_refs
	var live_alpha := -1.0
	if live.size() == 4:
		var lm: StandardMaterial3D = \
			((live[0] as GPUParticles3D).draw_pass_1 \
			as QuadMesh).material
		live_alpha = lm.albedo_color.a
	check("farm live smoke alpha 0.55 rim streams",
		live.size() == 4
		and absf(live_alpha - 0.55) < 0.001,
		[live.size(), live_alpha])

	# --- shells and manifest land with the sync ---
	check("plugin shells present all three",
		FileAccess.file_exists(
			"res://addons/floor_clamp/plugin.cfg")
		and FileAccess.file_exists(
			"res://addons/edge_smoke/plugin.cfg")
		and FileAccess.file_exists(
			"res://addons/contact_gate/plugin.cfg"))
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var rows: Dictionary = manifest.get("addons", {})
	var identical := true
	for a in ["floor_clamp", "edge_smoke",
			"contact_gate"]:
		var row: Dictionary = rows.get(a, {})
		if str(row.get("status", "")) != "identical" \
				or str(row.get("vendored_from", "")) \
				!= "b1d69a3":
			identical = false
	check("manifest three identical vendored b1d69a3",
		identical, rows.get("floor_clamp", {}))

	print("ROUND173 ", passes, " PASS ", failures,
		" FAIL")
	quit(1 if failures > 0 else 0)
