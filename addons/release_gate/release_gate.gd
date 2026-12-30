class_name ReleaseGateToolkit
extends RefCounted
## Release gate: what a store release build may show
## before the services behind it exist. Billing,
## rewarded ads, and account sign-in start unwired
## (no SDK, internet permission off), so a release
## build hides their entry points instead of shipping
## placeholder purchase/ad/sign-in UI to a store,
## where it reads as misleading content. Debug and
## editor builds keep every surface visible.
## Flipping a WIRED flag is the wiring landing, never
## a display tweak: the same landing must add the SDK,
## the internet permission, the privacy policy, and
## the store data-safety / ads / IAP declarations.
## Round 149: entry points take Variant (typed
## bool/String args script-errored and aborted the
## caller); flags count only as explicit bool, junk
## profile text reads the shipped line, numbers
## never stringify into profile text.
## Round 188: wrapped/keyed/packed profile text
## lands; flags stay explicit bool only, numeric
## and junk text still reads the shipped line.
## One preload line per caller; delete the line and
## the call sites to uninstall. No autoload, no reach
## into game state: callers pass the one fact the
## gate needs (entitlement owned, profile texts).
const BILLING_WIRED := false
const ADS_WIRED := false
const SIGN_IN_WIRED := false
const MAX_TEXT := 240


## Caller profile text: strip, empty reads the
## shipped line, length capped. Junk never blanks
## or floods the profile line.
static func _flag(v: Variant) -> bool:
	return typeof(v) == TYPE_BOOL and v


static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## Text lands bare, single-wrapped, packed, or
## keyed; junk, numbers, and bool read empty.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "name", "label",
				"profile", "local_text", "signed_text",
				"unsigned_text"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
	return ""


static func _clean_text(text: Variant,
		fallback: String) -> String:
	var clean := _textv(text)
	if clean == "":
		return fallback
	return clean.substr(0, MAX_TEXT)
## Release template build (store bundle, release
## APK/web export). Editor/debug are not release.
static func is_release_build() -> bool:
	return not OS.is_debug_build()


## Cash offers show in release only once billing
## can actually charge and grant.
static func cash_store_visible(release_build: Variant,
		billing_wired: Variant = BILLING_WIRED) -> bool:
	return not _flag(release_build) or _flag(billing_wired)


## Rewarded-ad entry points show in release only
## once an ad SDK can actually play one, or when
## remove-ads is owned: then the claim is real
## with no ad at all, same caps.
static func ad_rewards_visible(release_build: Variant,
		remove_ads_owned: Variant = false,
		ads_wired: Variant = ADS_WIRED) -> bool:
	return not _flag(release_build) or _flag(ads_wired) \
		or _flag(remove_ads_owned)


## Profile sign-in line. Release builds must not
## imply a sign-in that does not exist; they say
## where progress actually lives. Caller texts so
## no store or game name is baked in.
static func profile_state_text(signed_in: Variant,
		release_build: Variant,
		sign_in_wired: Variant = SIGN_IN_WIRED,
		local_text: Variant = "Local profile" \
			+ " \u00b7 progress stays on this device",
		signed_text: Variant = "Online profile" \
			+ " \u00b7 Signed in",
		unsigned_text: Variant = "Online profile" \
			+ " \u00b7 Not signed in") -> String:
	if _flag(release_build) and not _flag(sign_in_wired):
		return _clean_text(local_text, "Local profile"
			+ " \u00b7 progress stays on this device")
	if _flag(signed_in):
		return _clean_text(signed_text, "Online profile"
			+ " \u00b7 Signed in")
	return _clean_text(unsigned_text, "Online profile"
		+ " \u00b7 Not signed in")


## Store data-safety answers, derived from what is
## wired so the form can never drift from the build.
## Nothing wired: nothing collected or shared, no
## account, local save only.
static func data_safety_for(billing_wired: Variant,
		ads_wired: Variant,
		sign_in_wired: Variant) -> Dictionary:
	var billing := _flag(billing_wired)
	var ads := _flag(ads_wired)
	var sign_in := _flag(sign_in_wired)
	var any_service := billing or ads or sign_in
	return {
		"collects_data": any_service,
		"shares_data": ads or sign_in,
		"account_required": false,
		"internet_required": any_service,
		"ads": ads,
		"in_app_purchases": billing,
		"local_save_only": not any_service,
		"data_deleted_on_uninstall": true,
	}


static func data_safety() -> Dictionary:
	return data_safety_for(BILLING_WIRED, ADS_WIRED,
		SIGN_IN_WIRED)


## In-app privacy summary, derived from the wired
## flags so it stays true after a flag flips: the
## no-ads/no-tracking line only ships while nothing
## is wired.
static func privacy_summary_for(billing_wired: Variant,
		ads_wired: Variant,
		sign_in_wired: Variant) -> String:
	if not (_flag(billing_wired) or _flag(ads_wired)
			or _flag(sign_in_wired)):
		return "Privacy: no account, no ads, " \
			+ "no tracking. Your progress is saved " \
			+ "only on this device and is never " \
			+ "sent anywhere. Uninstalling the " \
			+ "game deletes it."
	var wired: Array = []
	if _flag(billing_wired):
		wired.append("billing")
	if _flag(ads_wired):
		wired.append("ads")
	if _flag(sign_in_wired):
		wired.append("sign-in")
	return "Privacy: this build uses wired " \
		+ "online services (" + ", ".join(wired) \
		+ "). See the hosted privacy policy " \
		+ "for what they collect."


static func privacy_summary() -> String:
	return privacy_summary_for(BILLING_WIRED,
		ADS_WIRED, SIGN_IN_WIRED)


## Current-build conveniences for call sites.
static func cash_store_visible_now() -> bool:
	return cash_store_visible(is_release_build())


static func ad_rewards_visible_now(
		remove_ads_owned: Variant = false) -> bool:
	return ad_rewards_visible(is_release_build(),
		remove_ads_owned)


static func profile_state_text_now(
		signed_in: Variant) -> String:
	return profile_state_text(signed_in,
		is_release_build())
