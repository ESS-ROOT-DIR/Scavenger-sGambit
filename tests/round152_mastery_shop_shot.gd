extends SceneTree
## Round one hundred fifty-two eyes: farm Shop as
## Relic Mastery workstation. Seal ready, one ready
## relic to Own, one climbing, one Owned vault relic
## equipped with dormant synergy named.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round152_mastery_shop_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm: Node = load(
		"res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var GearAffixes: GDScript = load(
		"res://game/gear_affixes.gd")
	farm.meta.shop_unlocked = true
	farm.meta.last_class = "mage"
	farm.meta.gems = 250
	farm.meta.mastery_seal_ready = true
	farm.meta.class_relics = {"mage": [
		"static_core", "blood_pact"]}
	farm.meta.relic_mastery = {"mage": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": [
				GearAffixes.affix_of("green",
					"of_the_bulwark"),
				GearAffixes.affix_of("purple",
					"of_ruin"),
				GearAffixes.affix_of("legendary",
					"stormheart")]},
		"blood_pact": {"level": 2, "xp": 120,
			"affixes": [GearAffixes.affix_of(
				"green", "of_the_hearth")]}}}
	farm.meta.vault_relics = [{
		"uid": "gravity_vortex_shot", "id": "gravity_vortex",
		"level": 5, "origin": "shield",
		"equipped": "mage",
		"affixes": [
			GearAffixes.affix_of("green", "of_the_ward"),
			GearAffixes.affix_of("purple",
				"of_swiftness"),
			GearAffixes.affix_of("legendary",
				"windstep")]}]
	farm.meta.last_mastery_settlement = [
		"Blood Pact +120 XP  ▓▓░░░ Lv2 120/250 XP"]
	farm._refresh_hud()
	farm._show_bag("shop", true)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round152_mastery_shop.png")
	print("SHOT round152_mastery_shop")
	quit(0)
