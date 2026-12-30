extends SceneTree
## Round 127 (Micheal 2026-12-22): mailbox package of
## 63 premium, then buy the extra save slots and start
## a new save to prove the wiring.
const Grants := preload("res://game/mailbox_grants.gd")
const Meta := preload("res://game/meta.gd")
const PremiumCatalog := preload(
	"res://addons/premium_catalog/premium_catalog.gd")
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	var env: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://data/mail_grants/03-micheal-test-plus63-premium.json"))
	check("package is 63 premium gems",
		str(env.get("account_id", "")) == "micheal-test"
		and env.get("grants", []).size() == 1
		and str(env.grants[0].get("kind", "")) == "currency"
		and str(env.grants[0].get("id", "")) == "gems"
		and int(env.grants[0].get("amount", 0)) == 63, env)
	var m = Meta.new()
	m.season_week = m.week_key_now()
	m.gems = 737
	var now := int(Time.get_unix_time_from_system())
	var imported: Dictionary = Grants.import_to_mail(
		m.mail, env, "micheal-test", now, 42,
		m.grant_seen_claim_ids)
	check("signed package imports", bool(imported.get("ok", false)),
		imported)
	var outcome: Dictionary = m.claim_mail_grant(m.mail[0]) \
		if not m.mail.is_empty() else {}
	check("claim pays exactly 63 premium",
		bool(outcome.get("ok", false)) and m.gems == 800,
		[outcome, m.gems])
	var premium = PremiumCatalog.new()
	var registry := {"extra_slots": 0, "active": 0}
	var prices: Array = []
	for i in premium.max_extra_profile_slots:
		var bought: Dictionary = premium.buy_profile_slot(
			registry, m.gems)
		check("extra slot %d buys" % (i + 1),
			bool(bought.get("ok", false)), bought)
		prices.append(int(bought.get("price", -1)))
		registry = bought.get("registry", registry)
		m.gems = int(bought.get("gems_after", m.gems))
	check("slot prices total the 800",
		prices == [150, 250, 400] and m.gems == 0,
		[prices, m.gems])
	check("four profiles total, fourth slot refused",
		premium.profile_capacity(
			int(registry["extra_slots"])) == 4
		and premium.profile_slot_price(
			int(registry["extra_slots"])) == -1, registry)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
