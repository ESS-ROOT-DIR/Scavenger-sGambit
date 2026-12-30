extends Resource
## One opt-in rewarded-ad placement, as data. The rule for every
## placement in every game: the player taps a button that states the
## exact reward first ("Watch ad: +5 Gems"), the ad plays, and only
## the ad SDK's rewarded callback may call wallet.claim_reward().
## No forced interstitials, no banners in gameplay, nothing mid-stage.
##
## Caps and cooldowns live here, in data, so generosity is a tuning
## knob and never a code change. A placement with an empty grant is
## dynamic: the wallet still enforces cap and cooldown and records
## the claim, and the game pays a computed amount itself (the
## results-screen "double your haul" is the example).

@export var id := "placement"
@export var context := "menu"       ## where it may appear: farm, results, hub, menu, shop; never live match/death
@export var grant: Dictionary = {}  ## {} = dynamic amount, game pays after the claim gate
@export var reward_label := ""      ## exact reward stated before tap; required when grant is dynamic
@export var daily_cap := 3          ## claims per local day; 0 or less disables the placement in Wallet, and catalog validation rejects it
@export var cooldown_sec := 3600    ## minimum seconds between claims
