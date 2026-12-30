# economy (shipped subset)

Shared catalog files byte-identical: catalog, currency, grant, offer,
reward_placement, wallet, plus claim_guard (wallet preloads it).
Shipped prices, offers, ad placements, and the unwired purchase
placeholder live in game/economy_adapter.gd, reading Meta/AdRewards
constants. Billing and ads stay unwired; manual selling only, no
auto-selling; shards bank instantly and are never sold.

Catalog-only modules deliberately omitted, no dead store/audit code:
economy_audit (shipped audit is store_guard/ad_rewards/release_gate;
its defaults contradict shipped ad caps), placement_payout
(placement-match gem bands/coins Scavenger does not have),
sell_policy (percent markup contradicts manual exact-value selling),
shop_ui (hub Gem Store and farm shop are the shipped UI),
store_adapter (billing/ad SDK seam, no SDK caller while unwired;
the wiring landing brings it).
