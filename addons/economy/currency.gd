extends Resource
## One currency, as data. A game ships two of these and gets a whole
## economy: a soft currency earned by playing (Coins: sold haul plus
## the lobby damage pool) and a hard currency bought with real money
## or earned slowly (Gems: milestones, capped rewarded ads). Every
## other game in the toolbox reuses this file and only changes the
## .tres: doubloons and pearls are Coins and Gems with new names.
##
## There is deliberately no third primitive for points. Placement
## points (addons/lobby) are not money and never spend.

@export var id := "coins"          ## stable key used in saves and the ledger; never rename after shipping
@export var title := "Coins"
@export var earnable := true       ## intent only: nothing reads it, and Wallet.earn() mints any known currency
@export var purchasable := false   ## real-money offers may grant it (hard currency)
@export var max_balance := 0       ## 0 = no cap. Paid currency should stay uncapped: a cap must never eat a purchase.
