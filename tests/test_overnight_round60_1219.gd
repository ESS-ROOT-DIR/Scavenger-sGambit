extends SceneTree
## Round sixty (Micheal, Rook Ops 2026-12-21 04:46): mailbox
## grants from outside, server side first. "we already have a
## dev tool assets, we should look into that. let's set just
## the server side, so we can ensure we can ship to the
## mailbox from 'the outside'. then we can build the one
## that's meant to be in game."
## This pin is the outside-to-mailbox proof end to end: the
## python server tool generates an ephemeral keypair in /tmp,
## creates + ships a signed envelope to an outbox, and the
## game import seam verifies and lands it in a mail array.
## Replay, tamper, wrong account, expiry, over-cap, and
## full-mailbox refusals are pinned. No claim UI, no payout,
## no Test Unlocks: import only, caller applies later.
const Grants := preload("res://game/mailbox_grants.gd")
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func sh(args: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute("python3", args, out, true)
	return {"code": code, "out": "".join(out)}
func _init() -> void:
	var dir := "/tmp/sg_round60_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(dir + "/outbox")
	var server := ProjectSettings.globalize_path(
		"res://server/mailbox_grants/grant_server.py")
	var priv := dir + "/key.json"
	var pub := dir + "/pub.pem"
	var env_path := dir + "/envelope.json"

	var r := sh([server, "keygen", "--private", priv,
		"--public", pub])
	check("server keygen", r["code"] == 0, r["out"])
	r = sh([server, "keygen", "--private", priv, "--public", pub])
	check("keygen refuses overwrite", r["code"] != 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "currency:shards:20000",
		"--grant", "unlock:class_mage:1",
		"--days", "30", "--out", env_path])
	check("server creates at-cap envelope", r["code"] == 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "currency:shards:20001",
		"--out", dir + "/over.json"])
	check("server refuses over-cap", r["code"] != 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "unlock:god_mode:1",
		"--out", dir + "/bad.json"])
	check("server refuses off-allowlist unlock", r["code"] != 0,
		r["out"])
	r = sh([server, "ship", "--envelope", env_path,
		"--outbox", dir + "/outbox"])
	check("server ships to outbox", r["code"] == 0, r["out"])
	r = sh([server, "ship", "--envelope", env_path,
		"--outbox", dir + "/outbox"])
	check("double ship refused", r["code"] != 0, r["out"])
	r = sh([server, "verify", "--public", pub,
		"--envelope", env_path])
	check("server verify OK", r["code"] == 0, r["out"])

	var envelope: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(env_path))
	var pem := FileAccess.get_file_as_string(pub)
	var now := int(Time.get_unix_time_from_system())
	var mail: Array = []
	var seen := {}
	var verdict: Dictionary = Grants.import_to_mail(mail, envelope,
		"acct-micheal-test", now, 42, seen, pem)
	check("game imports shipped envelope", verdict["ok"], verdict)
	check("mail entry carries grant payload",
		mail.size() == 1 and str(mail[0].get("kind", "")) == "grant"
		and mail[0]["grant"]["grants"].size() == 2
		and not bool(mail[0]["grant"]["claimed"]), mail)
	verdict = Grants.import_to_mail(mail, envelope,
		"acct-micheal-test", now, 42, seen, pem)
	check("replay refused one-time", not verdict["ok"]
		and mail.size() == 1, verdict)

	var tampered := envelope.duplicate(true)
	tampered["grants"][0]["amount"] = 19999
	verdict = Grants.import_to_mail([], tampered,
		"acct-micheal-test", now, 42, {}, pem)
	check("tampered amount refused", not verdict["ok"]
		and str(verdict["reason"]) == "bad signature", verdict)
	verdict = Grants.import_to_mail([], envelope,
		"acct-someone-else", now, 42, {}, pem)
	check("wrong account refused", not verdict["ok"], verdict)
	verdict = Grants.import_to_mail([], envelope,
		"acct-micheal-test", now + 31 * 86400, 42, {}, pem)
	check("expired refused", not verdict["ok"], verdict)
	# Round sixty-one armed the real public key; the
	# unarmed refusal is pinned with an explicit empty key.
	verdict = Grants.import_to_mail([], envelope,
		"acct-micheal-test", now, 42, {}, "")
	check("unarmed public key refuses all", not verdict["ok"]
		and str(verdict["reason"]) == "outside grants not armed",
		verdict)

	var full: Array = []
	for i in 20:
		full.append({"sender": "Vex", "kind": "hate", "day": i,
			"body": "x", "read": false})
	var seen2 := {}
	verdict = Grants.import_to_mail(full, envelope,
		"acct-micheal-test", now, 42, seen2, pem)
	check("full unread mailbox refuses, claim not burned",
		not verdict["ok"] and seen2.is_empty(), verdict)
	full[0]["read"] = true
	verdict = Grants.import_to_mail(full, envelope,
		"acct-micheal-test", now, 42, seen2, pem)
	check("oldest read drops, grant lands", verdict["ok"]
		and full.size() == 20
		and str(full[19].get("kind", "")) == "grant", verdict)

	var cleaned: Array = SaveClean.mail(mail)
	check("save clean preserves grant payload",
		cleaned.size() == 1 and cleaned[0].has("grant")
		and str(cleaned[0]["grant"]["claim_id"])
			== str(envelope["claim_id"])
		and cleaned[0]["grant"]["grants"].size() == 2, cleaned)
	var junk: Array = SaveClean.mail([{"sender": "X",
		"kind": "grant", "day": 1, "body": "y", "read": false,
		"grant": {"claim_id": 7, "grants": "nope"}}])
	check("save clean drops malformed grant payload",
		junk.size() == 1 and not junk[0].has("grant"), junk)

	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	check("server folder export-excluded everywhere",
		presets.count("server/*") >= 3, presets.count("server/*"))
	check("canonical matches server byte shape",
		Grants.canonical({"b": 1, "a": [true, "x"]})
			== "{\"a\":[true,\"x\"],\"b\":1}",
		Grants.canonical({"b": 1, "a": [true, "x"]}))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
