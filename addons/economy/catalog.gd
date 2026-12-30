extends RefCounted
## Catalog validation: the honest gate over store data. The gym
## runs it when binding ShopUI and push_errors any failure; tests
## pin it too. The checks are the design rules:
## - ids unique, prices sane, at most one way to pay per offer (an
##   offer with neither a price nor a sku is a free claim and passes)
## - grants well formed, and only the six allowed kinds (no stats)
## - boosts are never competitive_safe (no paid edge in placement)
## - real-money offers grant only purchasable currency or permanent
##   things, never a consumable drip that needs rebuying to play
## - placements have a real cap, so no ad button is an endless faucet

const Grant := preload("res://addons/economy/grant.gd")

static func validate(currencies: Array, offers: Array, placements: Array) -> Array:
	var errors: Array = []
	var currency_ids: Array = []
	var purchasable := {}
	for c in currencies:
		if str(c.id) in currency_ids:
			errors.append("duplicate currency id '%s'" % c.id)
		currency_ids.append(str(c.id))
		purchasable[str(c.id)] = bool(c.purchasable)
		if bool(c.purchasable) and int(c.max_balance) > 0:
			errors.append("purchasable currency '%s' has a balance cap; a cap must never eat a purchase" % c.id)

	var offer_ids := {}
	for o in offers:
		if offer_ids.has(str(o.id)):
			errors.append("duplicate offer id '%s'" % o.id)
		offer_ids[str(o.id)] = true
		var priced := int(o.price_amount) > 0
		var real_money := str(o.iap_sku) != ""
		if priced and real_money:
			errors.append("offer '%s' is priced both ways" % o.id)
		if priced and str(o.price_currency) not in currency_ids:
			errors.append("offer '%s' priced in unknown currency '%s'" % [o.id, o.price_currency])
		if priced and purchasable.get(str(o.price_currency), false) and bool(o.competitive_safe):
			for g in o.grants:
				if str(g.get("kind", "")) in ["item", "boost"]:
					errors.append("offer '%s' sells a %s for purchasable currency but claims competitive_safe" % [o.id, g["kind"]])
		if int(o.price_amount) < 0:
			errors.append("offer '%s' has a negative price" % o.id)
		if o.grants.is_empty():
			errors.append("offer '%s' grants nothing" % o.id)
		for g in o.grants:
			var why := Grant.validate(g, currency_ids)
			if why != "":
				errors.append("offer '%s': %s" % [o.id, why])
				continue
			if str(g["kind"]) == "boost" and bool(o.competitive_safe):
				errors.append("offer '%s' grants a boost but claims competitive_safe" % o.id)
			if real_money and str(g["kind"]) == "currency" and not purchasable.get(str(g["id"]), false):
				errors.append("offer '%s' sells earnable currency '%s' for real money" % [o.id, g["id"]])
			if real_money and str(g["kind"]) in ["item", "boost"]:
				errors.append("offer '%s' sells a %s for real money; real money buys currency or permanent things" % [o.id, g["kind"]])
			# Play Billing mapping: a repeatable real-money offer is a
			# consumable (consume after granting, buyable again); a
			# one-time offer is a non-consumable (acknowledge, kept).
			# A repeatable offer granting a permanent thing breaks
			# that mapping, so it does not validate.
			if real_money and not bool(o.one_time) and str(g["kind"]) != "currency":
				errors.append("offer '%s' is repeatable real money granting a %s; repeatable means consumable, currency only" % [o.id, g["kind"]])

	var placement_ids := {}
	for p in placements:
		if placement_ids.has(str(p.id)):
			errors.append("duplicate placement id '%s'" % p.id)
		placement_ids[str(p.id)] = true
		if str(p.context) in ["live_match", "match", "combat", "death", "solo_death", "gameplay"]:
			errors.append("placement '%s' in forbidden context '%s'; ads live in calm contexts, never live match/death" % [p.id, p.context])
		elif str(p.context) not in ["farm", "results", "hub", "menu", "shop"]:
			errors.append("placement '%s' unknown context '%s'" % [p.id, p.context])
		if int(p.daily_cap) <= 0:
			errors.append("placement '%s' has no daily cap" % p.id)
		if int(p.cooldown_sec) < 0:
			errors.append("placement '%s' has a negative cooldown" % p.id)
		if not (p.grant as Dictionary).is_empty():
			var why := Grant.validate(p.grant, currency_ids)
			if why != "":
				errors.append("placement '%s': %s" % [p.id, why])
			elif str(p.grant["kind"]) == "boost" and str(p.context) not in ["menu", "results", "shop"]:
				errors.append("placement '%s' grants a boost in context '%s'" % [p.id, p.context])
	return errors
