extends Resource
## One .tres per item type. Add as many as you like.

@export var id := "item"
@export var title := "Item"
@export var max_stack := 99
@export var color := Color.WHITE
@export var heal := 0.0   ## health restored when used from the bag; 0 means not usable
@export var heal_percent := 0.0   ## if > 0, heals this fraction of max health instead of the flat heal
@export var heal_on_pickup := false   ## if true, heals the collector at once instead of going into the bag
@export var damage_mult := 1.0   ## > 1: using it multiplies outgoing damage for damage_seconds
@export var damage_seconds := 0.0
@export var value := 1    ## what one of these sells for. A game grants currency from the sold signal; without a currency system, selling just deletes it.
