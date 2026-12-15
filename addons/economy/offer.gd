extends Resource
## One store listing, as data. A bundle is not a new system, it is an
## offer with more than one grant. A cosmetic set, a consumable
## refill, a supporter pack, and a gem pack are all this one shape.
##
## An offer is priced at most one way: in a currency (price_amount
## of price_currency), or with real money (iap_sku). price_amount 0
## with no sku is a free claim, for daily gifts. Catalog validation
## rejects an offer priced both ways, but it runs in tests only,
## and Wallet.grant_paid() never checks iap_sku, so the store
## confirmation is entirely the (not yet wired) caller's job.
##
## No loot boxes: grants are listed in full in the data. Grant
## describe() is a summary, not an exact receipt (see grant.gd).

@export var id := "offer"
@export var title := "Offer"
@export var category := "consumables"  ## shop tab label, unvalidated: consumables, cosmetics, unlocks, gems, supporter, boosts all ship in data
@export var price_currency := "coins"  ## "" when priced by iap_sku or free
@export var price_amount := 0
@export var iap_sku := ""              ## Play Console product id; "" = not real money. Display price is read from Play at runtime, never hardcoded here: Play policy requires in-app pricing to match the billing interface.
@export var grants: Array[Dictionary] = []
@export var one_time := false          ## unlocks and supporter packs: owned once, never sold twice
## May this be active in a placement match against other players?
## Cosmetics yes. Anything that changes earning or power, no: boosts
## must set this false and catalog validation enforces it.
@export var competitive_safe := true
