extends Node
## Child of a hero_motor_3d body with an optional "Attacker" child.
## It mostly presses the same controls a player does, so abilities apply
## to it too, but it also sets facing and the Attacker's weapon, removes
## heal items from the bag, crafts, and writes Health directly when
## healing. Steering follows the child Navigator's steer point when one
## is wired and use_nav is on; direct steering is the fallback, and it
## jumps or climbs what is in the way. Defense is per-character
## (abilities): serpentine weaves whenever a target is in sight range
## and behaviour is not idle, and a chance roll (abilities dash chance
## plus auto_dash_chance plus dash_bonus, capped at 1) sidesteps with a
## dash when the target attacks within 6 m. When dash() refuses (cannot
## dash, or still cooling down) it jumps instead if can_jump allows.

@export_enum("hunt", "flee", "idle", "gather") var behaviour := "hunt"
## How far the body can see its current target: inside this range the
## target counts as seen, last-seen is recorded, and the hunt, flee, and
## gather movement blocks run. It does not gate the finders, which use
## their own engage caps, and it does not gate resources. Default 25 m;
## the game sets the hero and peers to INF and foes from their abilities
## file (critter 30 m). A crouched target quarters it (see
## _sight_range_for).
@export var sight := 25.0
## Night sneak: the game sets this per stage (1 day, lower at
## night) and sight against the hero shrinks with the dark.
static var night_sight_factor := 1.0
## Master switch for decisions, healing, and the watchdog. See
## owns_input for what disabling still does.
var enabled := true
## Current foe target, set by the decision code or the game.
var target: Node3D
var navigator: Node   ## child "Navigator" when the body has one; null means direct steering
## When false, steering is direct even with a Navigator child.
var use_nav := true
## When true, disabling the Brain zeroes the owned move input only.
## When false, disabling leaves the input alone, so another driver
## (the player's input, on the hero) keeps working. The hero's Brain
## sets this false; a foe's Brain leaves it true. Either way a disabled
## Brain still ticks its hold and heal timers, releases a held jump,
## and crouches under a low ceiling; healing, the idle watchdog, and
## every decision wait for enabled.
var owns_input := true
## How hard this body kites, as a multiplier on its preferred range
## only; retreat speed is unchanged. The game sets it from the
## difficulty, so on Hard a ranged kiter keeps a longer preferred
## range and starts backing away sooner.
var kite_scale := 1.0
## What to gather, in preference order. Each entry is a resource id;
## the finder maps it to a node (wood to tree, stone to rock) or to a
## fleeing animal (hide). Preference is a distance bonus, not strict
## order: the first type subtracts 12 m, the second 6 m, the rest 3 m,
## then tool penalties and a guarded-by-turret penalty are added, and
## the lowest score wins. The one strict case is farm_interrupt while
## the must-have item is missing (see _nearest_resource).
var gather_types: Array = []
## The recipes this body can craft. The game sets them. _try_craft
## walks craft_priority first, then the rest of this list, crafting
## the first affordable recipe whose output the body lacks; stacking
## more of a consumable waits until it has everything on the list.
var recipes: Array = []
## Recipe ids in the order this Brain crafts them, bandage first. The
## game sets the chain bandage, dagger, rope, bow, axe, pickaxe,
## wooden_sword, sword, torch, cooked_meat, blowgun, slingshot,
## healing_potion; an archer swaps in rope and bow right after the
## bandage, before the dagger. A body with no priority falls back to
## the recipes list order. Lacking comes before stacking: see
## _try_craft.
var craft_priority: Array = []
## The item this body should always keep at least one of. The game
## sets it (this game: "bandage"). Empty means no such item. It is not
## part of the craft chain: _try_craft never reads it, and bandage
## comes first only because craft_priority lists it first. Missing it
## gates behaviour instead: with something to farm it puts the Brain
## in the gearing phase (farm first, no initiating past point blank
## unless damaged), makes farm_interrupt strict priority, lets a
## nearer interrupt target switch the farm sooner, and keeps a
## barefist farm target from being re-picked for tool reasons. The
## Brain itself knows no item names; policy is data the game
## supplies.
var must_have := ""
## Heal policy, strongest first: entries of {id, below}, where below
## is the health fraction at or under which that heal is worth using.
## The first entry the body carries and qualifies for wins. The game
## sets it to match heal sizes: healing_potion heals 80% and is used
## at or under 20% health, cooked_meat heals 40% at or under 60%,
## bandage heals 20% at or under 80%. Empty means this body never
## heals itself. Hearts are separate: 5% plus 10% overheal on
## pickup, never through this policy.
var heal_policy: Array = []
## The resource type that interrupts farming. The game sets it (this
## game: "hide", so a nearby animal beats a far-off tree). Empty
## means never interrupt. A nearer interrupt target switches the
## current farm only when the must-have item is missing or it is more
## than 8 m nearer; with no valid farm target and the must-have
## missing, the interrupt type is picked before the weighted choice
## at any distance the finder returns.
var farm_interrupt := ""
## When true, a hunting body farms (drops and resources) instead of
## only fighting, and a gather body can gather at all. The hero's
## Auto Brain, peers, and factory foes all set this; the exceptions
## are no-craft and immobile types (beast, turret), which the factory
## sets false. With nothing to farm or fight the Brain stands still;
## it does not wander.
var auto_gather := false
## The chance (0-1) this body auto-dashes when its target attacks
## within 6 m, stacked on the abilities dash chance and dash_bonus
## and capped at 1. The hero's Auto Brain sets this to 0.10.
var auto_dash_chance := 0.0
## A bonus to the dash chance, from a skill or a level-up. It stacks
## with the abilities dash chance and the auto dash chance.
var dash_bonus := 0.0
## Dead signal: declared but never emitted and never connected
## anywhere in the game. Farm XP is paid from Inventory.changed
## instead. Kept declared so nothing referencing it breaks; do not
## connect new work to it without emitting it first.
signal collected(id: String)
## A heal item landed: amount is the health actually
## gained after the max-health cap, never the item's
## face value. The game connects rival Brains to this
## for stat cards; listeners read it instead of
## diffing health themselves.
signal healed(amount: float)
## Finds the nearest resource of a type. The game sets it; it takes a
## type id (String) and returns the nearest Node3D of that type, or
## null. That is the seam for resource storage only: the Brain still
## scans the collectors, targets, and pickups groups itself and reads
## Health, Inventory, Crafting, Attacker, abilities, and body meta
## directly.
var resource_finder: Callable
## Optional: returns every resource node of a type id, nearest
## first. When wired, the Brain walks past blacklisted entries
## instead of taking the finder's single pick, so one unreachable
## critter does not hide every other critter.
var resource_candidates: Callable
var _craft_ordered_cache: Array = []
var _craft_ordered_key: Array = []
## Whether this body can see a target: a line-of-sight raycast the
## game wires in. When it is not wired, _can_see returns true
## unconditionally, at any range and through any wall. When it is
## wired, it gates the hunt primary and secondary swings and keeps
## the body moving toward a foe it cannot see; farm and gather
## swings are not checked against it.
var sees_finder: Callable
## Heal multiplier the game wires in (class passive parity);
## unwired means flat item heal. Returning junk,
## non-finite, or negative reads as neutral 1.0; zero
## is a real caller answer.
var heal_mult_finder: Callable
## Finds the nearest foe. The game sets it; it takes no arguments
## and returns the nearest Node3D to fight, or null. It is polled on
## the think interval, not every frame, and what it returns can
## still be nulled or held by the aggression roll, the blacklist,
## reaction delay, commitment, and the farm-first gate before it
## becomes the target.
var target_finder: Callable
## Optional: returns every foe candidate as raw facts (node, dist,
## rel_hp, is_animal, seen, avoid). When wired, the Brain scores
## candidates itself with the weights below instead of taking the
## finder's single pick: score is -dist*w_distance plus
## (1-rel_hp)*w_low_hp, plus w_animal, w_unseen, and w_avoid when
## those facts hold, plus w_current (and w_current_animal for an
## animal) for the current target, w_prior for the prior target, and
## recent damage taken times w_danger. The penalty weights are
## negative by default, so a cautious Brain lowers w_unseen further
## (default -10; raising it attracts unseen foes), a vengeful one
## raises w_danger, a focused one raises w_current. The game zeroes
## most of these for foes and peers and sets w_current 15, w_prior 4,
## so distance wins with stickiness.
var target_candidates: Callable
var w_distance := 1.0
var w_low_hp := 25.0
var w_animal := -20.0
var w_unseen := -10.0
var w_avoid := -50.0
## Tag-team focus: candidate on the player (main sets
## "focus" for the friendly teammate) outranks distance.
var w_focus := 30.0

## Cached aggression roll vs current aggression: at or
## past the threshold (max aggression by default, the
## predator hunt when the player is wounded) the cached
## false roll is overridden, so raising aggression
## mid-life engages instead of waiting on a coin
## flipped earlier. Below it, the cache rules.
static func aggression_allows(cached_roll: bool,
		aggression_value: float,
		threshold: float = 1.0) -> bool:
	return cached_roll or aggression_value >= threshold
var w_current := 40.0
var w_current_animal := 60.0
var w_prior := 8.0
var w_danger := 0.5
## Utility weights: personality as data for the fight-or-farm call.
## A bold Brain raises u_fight, a greedy one raises u_farm, a
## cautious one raises u_caution so low health talks it out of
## fights sooner. Some hard rules enter as large bonuses (point
## blank, damage taken, a fight already joined, near loot, gearing,
## a heal pickup, low health with no heart), but three gates sit
## outside the scores and override them: the farm-first hard gate,
## finish-off, and commitment dwell, all in _physics_process.
## Defaults are u_fight 5, u_farm 40; the game sets the hero to
## farm 70 and lobby peers to fight 60, farm 10.
var u_fight := 5.0
# Farm-first is the design, and for a spared-team body (the hero)
# or a gearing body it is a hard gate, not just a score: with a
# farm target, no damage taken from the foe, and the foe past
# point blank (3 m), it does not initiate, whatever the utility
# scores say. The exceptions are damage, point blank, and
# finish-off inside 10 m. Other bodies are only bent by the
# scores, bonuses, and dwell.
var u_farm := 40.0
var u_caution := 30.0
## Center relic portal preference (Micheal 2026-12-18): rivals
## begin to favor the center at the 1-minute-left mark, harder
## inside 15 seconds, but lively: per act some rivals are
## eager, some normal, and some reluctant and mostly do not
## come. Weighted, not a hard override: farm and fight
## utilities still compete.
var u_portal := 0.0
var portal_pos := Vector3.ZERO
var portal_radius := 3.2

## Base ramp: gentle favor 45 at 60 s, 90 at 30 s, 220 at
## 15 s, 360 at portal open. Drive scales it per rival; every
## rival begins at the 1-minute mark, reluctant at a fraction
## of the weight so farm usually outbids them.
static func portal_weight(time_left: float, drive: float = 1.0,
		start_seconds: float = 60.0) -> float:
	if time_left > start_seconds:
		return 0.0
	if time_left <= 0.0:
		return 360.0 * drive
	var base := lerpf(360.0, 220.0, time_left / 15.0) if time_left < 15.0 \
		else lerpf(220.0, 90.0, (time_left - 15.0) / 15.0) \
		if time_left < 30.0 \
		else lerpf(90.0, 45.0, (time_left - 30.0) / 30.0)
	return base * drive


## Utility weight ramp as a deadline closes: piecewise
## linear through caller knots ([seconds_left, weight]
## pairs, latest first). Zero before the first knot,
## the last knot's weight at and past the deadline,
## scaled by drive (per-body eagerness). Junk or empty
## knots read as no pull. Default knots are the portal
## ramp; games pass their own ramp as data. The portal
## utility above keeps its shipped start_seconds form.
static func deadline_weight(time_left: float,
		drive: float = 1.0,
		knots: Array = [[60.0, 45.0], [30.0, 90.0],
			[15.0, 220.0], [0.0, 360.0]]) -> float:
	var pts: Array = []
	for k in knots:
		if k is Array and k.size() >= 2 \
				and (k[0] is float or k[0] is int) \
				and (k[1] is float or k[1] is int):
			pts.append([float(k[0]), float(k[1])])
	if pts.is_empty():
		return 0.0
	pts.sort_custom(func(a, b): return a[0] > b[0])
	if time_left > pts[0][0]:
		return 0.0
	for i in range(pts.size() - 1):
		var hi: Array = pts[i]
		var lo: Array = pts[i + 1]
		if time_left >= lo[0]:
			if hi[0] <= lo[0]:
				return lo[1] * drive
			var t: float = (time_left - lo[0]) / (hi[0] - lo[0])
			return lerpf(lo[1], hi[1], t) * drive
	return pts[pts.size() - 1][1] * drive
var _last_should_fight := false
## Commitment dwell: a chosen goal holds for this long. Weights
## alone never stopped the flip-flopping (2026-12-13 videos:
## "not sticking to anything still"); a minimum dwell is the
## mechanism, scores only choose at dwell boundaries. A fight
## commitment holds through damage, point blank, and threat; only
## death, blacklist, break-off, gearing, or a retaliation attacker
## dealing over twice the committed target's recent damage breaks
## it, and finish-off overrides blacklist, gearing, and the harder
## attacker. A farm commitment yields to damage, point blank,
## break-off, gearing, a threat inside defend radius, near loot,
## and a blacklisted or dead farm target.
var commit_seconds := 4.0
var _commit_fight := false
var _commit_until := -100.0
var _escape_until := -100.0
var _escape_started := -100.0
var _commit_target: Node3D
## One prior target and one prior intent, cached. When a scan
## comes back empty the Brain holds the prior target instead of
## going blank, but only while it is visible, inside engage_range,
## and alive (or has no Health). The prior target also gets the
## w_prior scoring bonus, so returning to it is cheap.
var prior_target: Node3D
var last_intent := {}
var _prev_target_seen: Node3D
## Reaction time: a new target is noticed, then answered after a
## short varied delay, per target instance id. Instant reactions
## read robotic. The delay is skipped when the target is unchanged,
## when it has damaged this body inside the damage window, and for
## bodies on a no_roll_teams team (the game puts the player team
## there). Fleeing bodies never wait: their target is set at once.
var reaction_min := 0.15
var reaction_max := 0.45
var _react_at_by := {}  ## target instance id -> clock it may be answered
var _neighbors: Array = []
var _neighbors_at := 0.0
## Last-seen memory: where the target was when sight broke, and
## when. It is recorded whenever the target is inside sight range,
## fighting or not. The Brain searches there before giving up, but
## only while hunting, mobile, within search_seconds, and more
## than 1.5 m away.
var last_seen_pos := Vector3.ZERO
var last_seen_at := -100.0
var search_seconds := 3.0
var _searching := false   ## trace only: one line per search, not per frame
var _vel_est := Vector3.ZERO   ## smoothed target velocity for prediction
var _vel_target: Node3D
var _vel_at := -1.0  ## clock of the last smoothing step
var last_utilities := {}
## Finds the nearest pickup (a dropped item on the ground). The
## game sets it; it takes no arguments and returns the nearest
## Node3D in the "pickups" group within pickup_range, or null. A
## drop inside pickup_range overrides the farm target outright,
## even a committed one; at low health a heal pickup overrides
## other drops. A full bag blocks non-heal drops.
var pickup_finder: Callable
## How far the Brain will go for a drop. A pickup farther than this is
## not worth chasing; the Brain farms the nearby resource instead.
var pickup_range := 15.0
## Decision trace: why this Brain did what it did, in plain lines
## ("[12.4s] grunt: chose farm critter (HP 82%, 6.1 m)"). Off by
## default; the game turns it on for a body it wants to watch, and
## reads trace_log. State changes and discrete events (heal, craft,
## aggression roll, watchdog) are recorded, capped at 64 lines so a
## long run stays readable. This is the debugging surface for every
## Brain change after it: tuning without a trace is guessing.
var trace_enabled := false
var trace_log: Array[String] = []
## Structured decision trace (addons/ai/brain_trace.gd), fed
## alongside trace_log when tracing is on: repeats collapse and
## facts ride along. Nothing outside this Brain reads it back; the
## overlay reads trace_log. It exists for tests and future tooling,
## and is created lazily on the first traced event.
const BrainTrace := preload("brain_trace.gd")
var trace_buffer: RefCounted
var _trace_state := ""

func trace(event: String) -> void:
	if not trace_enabled:
		return
	var body: Node = get_parent()
	var who := str(body.get_meta("foe_type", body.name)) if body else "?"
	trace_log.append("[%.1fs] %s: %s" % [_clock, who, event])
	if trace_log.size() > 64:
		trace_log.pop_front()
	if trace_buffer == null:
		trace_buffer = BrainTrace.new()
	trace_buffer.clock = _clock
	trace_buffer.note("event", event, {"who": who})

## Record a decision state change with the context that caused it.
func _trace_decision(state: String, detail: String) -> void:
	if not trace_enabled or state == _trace_state:
		return
	_trace_state = state
	trace("chose %s (%s)" % [state, detail])
	if trace_buffer != null:
		trace_buffer.clock = _clock
		trace_buffer.note(state, detail)

## A readable name for a trace target: foe type, drop item, or node
## name. Pickup nodes auto-rename to @Node3D@..., which reads as
## noise in a trace.
func _trace_name(node: Node3D) -> String:
	if node.has_meta("foe_type"):
		return str(node.get_meta("foe_type"))
	var item: Variant = node.get("item")
	if item != null and item.get("id") != null:
		return "drop " + str(item.get("id"))
	return node.name
## How likely this Brain is to start a fight with a target it sees:
## 0 never starts one, 1 always does. The roll is cached per target
## instance id and reused until death or the table grows past 64.
## Factory values: hunter 0.5, fleeing body 0 (and fleeing bodies
## never roll at all), player-only type 0, immobile type 1.0, which
## overrides the player-only 0 when a type is both, as the turret
## is. The game currently lists no player-only types, so a turret
## targets through the normal finder and can fight non-players;
## retaliation can also retarget any Brain onto a non-player
## attacker whatever this says. A target on a spared_teams team is
## only rolled against when aggression_vs_player is set, and a body
## on a no_roll_teams team never rolls. Being hit always fights
## back through the damage path, subject to break-off and the
## low-health heart exception.
var aggression := 0.5
var _readiness := 0.5
## Supplies this body's level for the automatic readiness score
## (health, shield plus overheal bubble, and level capped at 5).
## The game wires it for the hero only; unwired, level counts as 1.
## Readiness is computed, never a slider the player touches.
var level_provider: Callable
## Whether aggression also gates engaging a spared-team target.
## Regular foes leave this off, so the hero is never rolled against.
## An enemy NPC player turns it on: the pause-menu aggression
## slider sets its aggression value, and the coin is rolled once
## per target instance id, then cached. That slider is only the
## enemy peer's initiation coin. It is not the readiness score,
## which is automatic from health, bubble, and level and applies
## to spared-team bodies such as the hero.
var aggression_vs_player := false
## Game-supplied team names. The Brain knows no team strings: a
## body on a team in `no_roll_teams` never rolls aggression and
## skips reaction delay; a target on a team in `spared_teams` is
## only rolled against when `aggression_vs_player` is set, and a
## body whose own team is spared gets the automatic readiness
## score and the farm-first hard gate; a body on a team in
## `chase_dash_teams` chase-dashes to close a gap past 3 m while
## hunting and dash-closes on fleeing farm prey. The game sets all
## three to ["player"] in its Brain policy, lobby bodies excepted
## for no_roll_teams.
var no_roll_teams: Array = []
var spared_teams: Array = []
var chase_dash_teams: Array = []
## Aggression rolls by target instance id, cached and reused
## across target changes: A, then B, then A again keeps A's first
## roll. Cleared on death, and wholesale when a new roll would be
## added past 64 entries. Instance ids can be reused after a body
## is freed, so a new body can inherit a dead body's roll.
var _aggression_rolls := {}
## Seconds until this Brain may use another healing item. Every
## heal-policy item (bandage, cooked meat, potion) shares a 1
## second cooldown for all AI, including Auto. Hearts heal on
## pickup and never touch this timer.
var _heal_wait := 0.0
## How far away an attacker can be and still pull this Brain off
## its current target by hitting it, and how far a prior target
## may be and still be held through an empty scan. A foe farther
## than this can still hurt the body, and the damage is recorded,
## but it does not make the Brain run across the map to fight it.
## The game sets foes to 30 m and the hero and peers to INF, so a
## distant hit does steal a player Brain's target. The finders
## keep their own engage cap for starting fights.
var engage_range := 30.0
## How close a foe has to get before the Brain defends the farm.
## A foe is a threat inside this radius, or inside it of the farm
## target while within twice it of the body, or closer than the
## farm target while within 1.5 times it. Recent damage makes a
## foe a threat at any distance. Turret avoidance and the unarmed
## gearing check can cancel a threat past 3 m, and threat alone
## only adds its bonus at point blank; the farm-first hard gate
## can still keep a spared or gearing body farming.
var defend_radius := 10.0

var _rng := RandomNumberGenerator.new()
## Sim clock, fed by delta. Every Brain timer reads this, never
## wall time, so pause, hitstop, tests, and replays agree.
var _clock := 0.0
var _home := Vector3.INF
var _hold := 0.0
## Stuck detection: where the body was, and how long it has been trying
## to move without getting anywhere. A body wedged under a slope or
## against geometry the wall raycast does not flag pushes forever; when
## it has barely moved in a second while trying to move, it is stuck.
var _stuck_pos := Vector3.INF
var _stuck_time := 0.0
## Progress monitor: one goal at a time, best distance to it, and
## how long since that distance improved by more than 0.5 m. No
## progress inside the caller's window means the goal is treated
## as unreachable: farm, pickup, and fight goals alike go on the
## blacklist for 10 s and the Brain sidesteps and picks something
## else, instead of pushing on a wall or staring at a ramp
## forever. The idle watchdog and the movement unstick stay as
## separate recovery actions. A farm or fight goal that itself
## moves more than 2.0 m resets the monitor, so a chase is not
## blacklisted; pickup goals get no such reset.
## Target acquisition for hunt and flee runs on this interval
## (0.1 s plus a 0 to 9 ms stagger by home hash), not every
## physics frame: the candidate scan casts a sight ray per foe.
## Movement, swings, timers, and the fight-or-farm decision still
## run every frame on the cached foe.
var think_interval := 0.1
var _decision_at := 0.0
var _decision_accum := 0.0
var _acquire_at := 0.0
var _cached_foe: Node3D = null
## Farm scan cache, same think interval as foe acquisition. The
## scan walks every gather type's candidate list (actors and
## targets, sorted) and the sticky path still scans for an
## interrupt critter; running that twice per physics frame per
## Brain was the frame hitch (measured 2026-12-14: cold scan
## ~550 us per Brain, sticky ~90 us, 38 Brains in multi). The
## cached pick is validated cheaply every call (alive, visible,
## not blacklisted), so death and blacklist still land at once;
## only a better target appearing waits out the interval, the
## same trade foe acquisition already makes.
var _farm_scan_at := -100.0
var _farm_scan_result: Node3D = null
var _farm_scan_done := false
## Pickup and heal-pickup scans run on the think interval,
## staggered by home hash; craft runs on an exact signature
## gate (see _try_craft). Each walked a full list (every
## recipe with ingredient checks, every pickup) on every
## physics frame for every Brain. A drop appearing waits
## out at most the interval, the same trade acquisition
## and farm scans make.
var _craft_sig := 0
var _craft_sig_done := false
var _pickup_scan_at := -100.0
var _pickup_cached: Node3D = null
var _heal_scan_at := -100.0
var _heal_cached: Node3D = null
var _progress := {}
var _chase_target: Node3D
var _chase_pos := Vector3.ZERO
var _blacklist := {}  ## instance id -> sim clock time it expires
var _unstick_dir := Vector3.ZERO
var _unstick_time := 0.0
var _serp_phase := 0.0
var _ambush_time := 0.0
## Shots that did no damage: the target the Brain last shot at,
## its effective health (health plus shield plus overheal) then,
## and how many projectile shots since have left it unchanged. A
## Brain shooting through a half wall sees the target over the
## wall but its projectiles hit the wall. At three no-damage
## shots spanning over 2.0 s, counted only while in reach, roughly
## level, and able to see the target, it sidesteps instead of
## shooting, so it goes around the wall or over it.
var _shot_target: Node3D = null
var _shot_target_hp := 0.0
var _shot_no_damage := 0
var _shot_since := 0.0
## Idle watchdog: how long any enabled Brain has stood still,
## Auto or foe. Past one second without moving 0.5 m it clears
## only _farm_target and target, so the Brain re-finds them;
## progress-monitor history, the blacklist, and commitment are
## deliberately kept, so a goal it keeps returning to can still
## accumulate enough no-progress time to be blacklisted.
var _idle_time := 0.0
var _idle_pos := Vector3.INF
var _target_attacker: Node3D
## How much longer the secondary's cooldown is for this Brain, as
## a multiplier inside _use_secondary. The hero's Auto Brain uses
## 3x; a foe uses 1x. The kiting secondary shot bypasses
## _use_secondary and this scale entirely.
var secondary_cooldown_scale := 1.0
var _last_secondary_at := -100000.0

func _ready() -> void:
	# Retaliation: when something hits this body, fight back against
	# whoever hit it. The hit carries its attacker in "from", so the
	# Brain targets the enemy that is actually shooting at it instead
	# of standing there while a closer enemy kills it.
	var body: Node = get_parent()
	# Stagger first scan by spawn position: every Brain
	# scanning frame one is opening lag.
	if body is Node3D:
		_acquire_at = float(abs(hash(body.global_position)) % 100) * 0.001
	var health: Node = body.get_node_or_null("Health")
	if health:
		health.damaged.connect(_on_damaged)
		if health.has_signal("died"):
			health.died.connect(_on_own_death)

## Death clears part of the combat memory: target, prior and
## cached foe, farm target, last-seen, damage records, aggression
## rolls, reaction clocks, shot tracking, progress, unstick time,
## and commitment deadline. It does not clear _commit_fight,
## the blacklist, neighbors,
## chase tracking, idle watchdog, heal wait, hold timer, escape
## timers, velocity estimate, trace state, home, clock, or RNG,
## so those carry into a respawn as-is.
func _on_own_death() -> void:
	target = null
	prior_target = null
	_prev_target_seen = null
	_cached_foe = null
	_farm_target = null
	last_seen_pos = Vector3.ZERO
	last_seen_at = -100.0
	_searching = false
	_damage_from.clear()
	_aggression_rolls.clear()
	_react_at_by.clear()
	_shot_target = null
	_shot_no_damage = 0
	_shot_since = 0.0
	_progress.clear()
	_unstick_time = 0.0
	_last_should_fight = false
	_commit_until = -100.0
	_commit_target = null

## Damage taken from each attacker, accumulated over a 4 second
## window with no decay inside it: the record expires 4 s after
## the attacker's last hit, and stale or freed attackers are
## pruned when new damage lands. The key is the attacker node,
## the value is [total_damage, last_hit_clock]. Whoever dealt the
## most inside the window is the retaliation target, subject to
## engage_range, break-off, and the low-health heart exception.
var _damage_from := {}
var _damage_window := 4.0

func _on_damaged(amount: float, hit: Dictionary) -> void:
	if amount <= 0.0:
		var _h: Node = get_parent().get_node_or_null("Health")
		if _h == null or float(_h.shield) > 0.0 or float(_h.overheal) > 0.0 or float(hit.get("damage", 0.0)) <= 0.0:
			return
		amount = 1.0
	if not enabled:
		return
	# Variant, not Node: the attacker can be freed before this runs,
	# and assigning a freed instance to a typed Node errors.
	var from: Variant = hit.get("from")
	if from == null or not is_instance_valid(from):
		return
	# Only retaliate against a living foe, not a wall or a corpse.
	var from_health: Node = from.get_node_or_null("Health")
	if not from_health or float(from_health.health) <= 0.0:
		return
	# Record the damage. The most dangerous enemy is the one that hit
	# hardest in the recent past, measured by damage actually taken.
	var now := _clock
	# Prune stale and freed attackers so the table cannot grow
	# forever over a long fight.
	for key in _damage_from.keys():
		if not is_instance_valid(key) or now - float(_damage_from[key][1]) > _damage_window:
			_damage_from.erase(key)
	var record: Array = _damage_from.get(from, [0.0, now])
	record[0] = float(record[0]) + amount
	record[1] = now
	_damage_from[from] = record
	# Switch to the attacker that hit hardest, but only if it hit
	# harder than the current target has recently. That way the Brain
	# does not switch mid-fight without a reason: a love tap from a
	# critter does not pull it off the grunt it is already fighting.
	var current_damage := 0.0
	if target != null and _damage_from.has(target):
		current_damage = float(_damage_from[target][0])
	# Only switch to the attacker when it is within engagement range.
	# A hard hit from across the map is recorded, but it must not pull
	# the Brain off a nearby fight and send it running past every nearer
	# foe to chase a distant one it was never fighting.
	var body: Node3D = get_parent()
	var attacker_d := body.global_position.distance_to(from.global_position)
	if attacker_d <= engage_range and (target == null or not is_instance_valid(target) or float(record[0]) > current_damage):
		target = from

## The living attacker that hit this body hardest inside the
## damage window and inside engage range, or null. This is the
## retaliation target: whoever hit hardest, not whoever is near.
func _retaliation_target(body: Node3D) -> Node3D:
	var best: Node3D = null
	var best_damage := 0.0
	for attacker in _damage_from.keys():
		if not is_instance_valid(attacker):
			continue
		var dealt := _damage_from_attacker(attacker)
		if dealt <= best_damage:
			continue
		var ah: Node = attacker.get_node_or_null("Health")
		if ah == null or float(ah.health) <= 0.0:
			continue
		if body.global_position.distance_to(attacker.global_position) > engage_range:
			continue
		best_damage = dealt
		best = attacker
	return best

## How much damage this body took from `attacker` in the recent window.
func _damage_from_attacker(attacker: Node) -> float:
	if not _damage_from.has(attacker):
		return 0.0
	var record: Array = _damage_from[attacker]
	if _clock - float(record[1]) > _damage_window:
		return 0.0
	return float(record[0])

## Execute one intent: the shared steps every goal needs, in one
## place, so a decision block returning early cannot skip crouch,
## hop, dash, or craft again. Intent fields: goal, flat, move,
## plus optional delta, bare, order, unstick_check, dash_far and
## dash_far_dir, attacker, tool_target, swing and swing_facing
## and swing_point. A bare intent (unstick) sets move input and
## returns, skipping crouch, hop, dash, swing, and craft. Two
## step orders exist today (farm/pickup and the main fight tail);
## intent["order"] preserves each exactly, and the main order
## ignores attacker, tool_target, and swing fields. Unifying them
## is deferred work with its own replay review.
func _execute(body: CharacterBody3D, intent: Dictionary) -> void:
	_execute_inner(body, intent)
	# The unstick sidestep runs its full time on every intent.
	# Pickup, search and bare intents used to skip the stuck
	# check, freezing the countdown, and the Brain later resumed
	# an old sidestep direction in the middle of something else.
	if _unstick_time > 0.0:
		_unstick_time -= float(intent.get("delta", 0.016))
		if not bool(intent.get("bare", false)):
			body.move_input = _to_move_input(body, _unstick_dir, 1.0)

func _execute_inner(body: CharacterBody3D, intent: Dictionary) -> void:
	# Fluidity: blend the new direction with the prior intent's
	# when the goal is the same, so scan-to-scan direction jitter
	# becomes a curve instead of a zigzag. Bare intents (dash,
	# unstick) and goal changes snap immediately.
	var flat: Vector3 = intent["flat"]
	if bool(intent.get("move", false)) and not bool(intent.get("bare", false)) and last_intent.get("goal", "") == intent.get("goal", "") and last_intent.has("flat"):
		var prior_flat: Vector3 = last_intent["flat"]
		if prior_flat.length() > 0.1 and flat.length() > 0.1:
			flat = (prior_flat * 0.4 + flat * 0.6).normalized()
			intent = intent.duplicate()
			intent["flat"] = flat
	# Separation: bodies sharing one goal formed a conga line.
	# Push away from any collector within arm's reach so a crowd
	# spreads into a ring instead of stacking in a queue.
	if bool(intent.get("move", false)):
		var push := Vector3.ZERO
		if _clock >= _neighbors_at:
			_neighbors = get_tree().get_nodes_in_group("collectors")
			_neighbors_at = _clock + 0.5
		for other in _neighbors:
			# Never separate from the body being hunted or
			# farmed: push away plus hunt in is a tangential
			# orbit, the circle dance since day one.
			if other == body or other == target or other == _farm_target or not is_instance_valid(other):
				continue
			var away: Vector3 = body.global_position - other.global_position
			away.y = 0.0
			var d := away.length()
			if d > 0.01 and d < 0.9:
				push += away.normalized() * (0.9 - d)
		if push.length() > 0.05:
			flat = (flat + push * 0.8).normalized()
	last_intent = intent.duplicate()
	var move: bool = intent["move"]
	body.move_input = _to_move_input(body, flat, 1.0) if move else Vector2.ZERO
	if intent.get("bare", false):
		return
	if intent.get("order", "farm") == "main":
		if body.has_method("dash"):
			_dash_low_hp(body)
			if intent.get("dash_far", false):
				body.dash(intent["dash_far_dir"])
		_execute_crouch(body, flat, move)
		_execute_stuck(body, flat, move, intent)
		_execute_hop(body, flat, move)
		_try_craft()
		return
	_execute_stuck(body, flat, move, intent)
	_execute_crouch(body, flat, move)
	_execute_hop(body, flat, move)
	_dash_projectile(body)
	_dash_low_hp(body)
	if intent.get("dash_far", false) and body.has_method("dash"):
		body.dash(intent["dash_far_dir"])
	var attacker: Node3D = intent.get("attacker")
	if attacker != null and intent.has("tool_target"):
		_pick_tool(intent["tool_target"], attacker)
	if attacker != null and intent.get("swing", false):
		# Last gate: a projectile never swings at a resource,
		# even if it is the only weapon the body carries.
		var tool_target: Variant = intent.get("tool_target")
		if tool_target != null and is_instance_valid(tool_target) and tool_target.has_meta("resource_kind") and attacker.weapon != null and str(attacker.weapon.get("mode")) == "projectile":
			_try_craft()
			return
		body.facing = intent["swing_facing"]
		_idle_time = 0.0
		if tool_target != null and is_instance_valid(tool_target) and tool_target.has_meta("resource_kind"):
			var at: Vector3 = tool_target.global_position + Vector3(0,
				0.55 if str(tool_target.get_meta("resource_kind")) == "herb" else 1.0, 0)
			# Farm interval rides effective cooldown, so the
			# rival -20% attack speed governs farm cleave too
			# (371 damage in seconds, Micheal 2026-12-19).
			attacker.attack_farm(attacker.lead(intent["swing_point"]),
				attacker.effective_cooldown() * 0.8, at)
		else:
			attacker.attack(attacker.lead(intent["swing_point"]))
	_try_craft()

## Stand up when clear: the top check only ever crouches, so
## without this the Brain stays crouched at half speed all the
## way to its goal.
var _crouch_cache_at := -100.0
var _crouch_cache := false
func _execute_crouch(body: CharacterBody3D, flat: Vector3, move: bool) -> void:
	if not body.has_method("set_crouch"):
		return
	if not move:
		body.set_crouch(_ambush_crouch(body))
		return
	# Crouch rays throttled (lag probe): three physics raycasts
	# per actor per physics frame, 32 actors, was a CPU root.
	# 0.15 s cache, staggered by home hash, feel unchanged.
	if _clock >= _crouch_cache_at:
		_crouch_cache = _needs_crouch(body, flat) or _low_ceiling(body)
		_crouch_cache_at = _clock + 0.15 + float(abs(hash(_home)) % 50) * 0.001
	body.set_crouch(_crouch_cache or _ambush_crouch(body))

## Feasible ambush only: target turned away, close enough to reach
## before it turns. Radius grows dusk/night, never constant creep.
func _ambush_crouch(body: CharacterBody3D) -> bool:
	if target == null or not is_instance_valid(target) or body.abilities == null:
		_ambush_time = 0.0
		return false
	if not (bool(body.abilities.get("ambush")) or bool(body.abilities.get("crouch_crit"))):
		return false
	var radius := 4.0 if night_sight_factor >= 1.0 else (6.0 if night_sight_factor > 0.5 else 8.0)
	var to_t: Vector3 = target.global_position - body.global_position
	if Vector2(to_t.x, to_t.z).length() > radius:
		return false
	var tf: Vector3 = target.facing if "facing" in target else Vector3.ZERO
	var ambush: bool = tf.length() > 0.1 and Vector3(tf.x, 0, tf.z).normalized().dot(Vector3(to_t.x, 0, to_t.z).normalized()) > 0.5
	_ambush_time = _ambush_time + 0.016 if ambush else 0.0
	return ambush and _ambush_time < 2.0

func _execute_hop(body: CharacterBody3D, flat: Vector3, move: bool) -> void:
	if move and not body.climbing and body.is_on_floor() and _hold <= 0.0 and _blocked(body, flat) and _jumpable(body, flat):
		body.press_jump()
		_hold = 0.4

## Stuck check, for goals that ask for it: barely moved in a
## second while trying to move means jump if jumpable, then back
## up when the head ray hits or sidestep otherwise. The farm
## variant skips climbable walls and never resets on idle; the
## main variant resets when not moving. Both preserved as-is.
func _execute_stuck(body: CharacterBody3D, flat: Vector3, move: bool, intent: Dictionary) -> void:
	if not intent.get("unstick_check", false):
		return
	var delta := float(intent["delta"])
	var main_variant: bool = intent.get("order", "farm") == "main"
	if move and body.move_input.length() > 0.1:
		if _stuck_pos == Vector3.INF:
			_stuck_pos = body.global_position
			_stuck_time = 0.0
		elif body.global_position.distance_to(_stuck_pos) > 0.3:
			_stuck_pos = body.global_position
			_stuck_time = 0.0
		else:
			_stuck_time += delta
			var climbable_skip := _climbable_ahead(body, flat)
			# Climbable-skip timeout (Micheal 2026-12-21
			# 09:17, Vex stuck in ground bouncing): the
			# skip trusted the motor to climb, but the
			# brain ray (0.5 below origin, 1 m) and the
			# motor wall ray (origin, 0.75 m) sample
			# different lines, and overhang/slope-above
			# refusals are motor-side only. A climber
			# pushing a wall the motor will not take
			# skipped unstick forever, step-up lifting
			# and depenetration dropping her in place.
			# Past 2.5 s stuck and not actually climbing,
			# unstick fires whatever the wall is.
			if climbable_skip and not body.climbing \
					and _stuck_time > 2.5:
				climbable_skip = false
			# Motor gate alignment (round seventy-eight):
			# brain skipped unstick for walls the motor
			# auto-climb gate refuses (tall/lipped), so
			# Lilith pushed the base for seconds. If the
			# motor will not grab it, unstick now.
			if climbable_skip and not body.climbing \
					and body.has_method("_auto_climb_ok") \
					and not body._auto_climb_ok(flat):
				climbable_skip = false
			if _stuck_time > 1.0 and _unstick_time <= 0.0 and not climbable_skip:
				if body.is_on_floor() and body.has_method("press_jump") and _jumpable(body, flat):
					body.press_jump()
				# A forehead on a lip means the top edge of a ramp:
				# the lip runs along the whole edge, so sidestepping
				# stays wedged. Back up instead.
				var head_from := body.global_position + Vector3.UP * 1.5
				var head_query := PhysicsRayQueryParameters3D.create(head_from, head_from + flat * 1.0, 1, [body.get_rid()])
				var head_hit: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(head_query)
				if not head_hit.is_empty():
					_unstick_dir = -flat
				else:
					var side := Vector3(-flat.z, 0, flat.x).normalized()
					_unstick_dir = side if _rng.randf() < 0.5 else -side
				_unstick_time = 0.8
				_stuck_time = 0.0
				_stuck_pos = body.global_position
	elif main_variant:
		_stuck_pos = Vector3.INF
		_stuck_time = 0.0

## Determinism seam: the game reseeds actor Brains from the world
## seed, salted by sorted actor order, after building a procedural
## world. Handbuilt worlds (negative seed) are not reseeded; their
## staged checks were tuned to the unreseeded stream. Without
## this the hero Brain stream carries across worlds, so the same
## seed plays differently depending on history (regression
## variance, 2026-12-13). It resets home, RNG, clock, commitment,
## reaction clocks, blacklist, damage records, progress, and
## target; aggression rolls, heal wait, farm target, prior
## target, and other timers survive it.
func reseed(world_seed: int, salt: int) -> void:
	var body: Node3D = get_parent()
	_home = body.position
	_rng.seed = hash([world_seed, _home, salt])
	_clock = 0.0
	_last_should_fight = false
	_commit_until = -100.0
	_react_at_by.clear()
	_blacklist.clear()
	_damage_from.clear()
	_progress.clear()
	target = null
	_farm_scan_done = false
	_farm_scan_result = null
	_farm_scan_at = -100.0
	_craft_sig_done = false
	_pickup_scan_at = -100.0
	_pickup_cached = null
	_heal_scan_at = -100.0
	_heal_cached = null

func _physics_process(delta: float) -> void:
	_clock += delta
	var body: CharacterBody3D = get_parent()
	# Dead means dead: no thinking, no driving an
	# invisible corpse around during respawn wait.
	var own_health: Node = body.get_node_or_null("Health")
	if own_health != null and float(own_health.health) <= 0.0:
		body.move_input = Vector2.ZERO
		return
	if navigator == null:
		navigator = get_parent().get_node_or_null("Navigator")
	if _home == Vector3.INF:
		_home = body.position
		_rng.seed = hash(_home)
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			body.release_jump()
	if _heal_wait > 0.0:
		_heal_wait = maxf(_heal_wait - delta, 0.0)
	# A ceiling overhead crouches the body every frame, whatever the
	# Brain is doing, including while it is disabled: this check runs
	# before the enabled return. The farm and pickup blocks return
	# early and never
	# reached the crouch check at the end, so a Brain chasing a
	# resource under a low overhang never crouched at all.
	if body.has_method("set_crouch") and _clock >= _crouch_cache_at:
		_crouch_cache = _low_ceiling(body)
		_crouch_cache_at = _clock + 0.15
		if _crouch_cache:
			body.set_crouch(true)
	elif enabled and body.has_method("set_crouch") and bool(body.get("crouching")) and not _ambush_crouch(body) and not _needs_crouch(body, body.facing):
		body.set_crouch(false)
	# Idle watchdog: an enabled Brain that does not move for one
	# second is stuck. Clear its targets so it re-finds them next
	# frame, the same as a manual move does. This is the "stopped
	# next to a rabbit doing nothing" bug: the Brain has a target
	# it cannot reach or cannot attack, and it never gives up.
	# Check actual movement, not move_input: a Brain pushing into
	# a wall has a non-zero move_input but the body never moves, and
	# the old check never fired for it. The Brain just stood there
	# doing nothing, period.
	if enabled:
		if _idle_pos == Vector3.INF:
			_idle_pos = body.global_position
			_idle_time = 0.0
		elif body.global_position.distance_to(_idle_pos) > 0.5:
			_idle_pos = body.global_position
			_idle_time = 0.0
		else:
			_idle_time += delta
			if _idle_time > 1.0:
				_idle_time = 0.0
				_idle_pos = Vector3.INF
				trace("watchdog: stuck 1 s, targets cleared")
				_farm_target = null
				_commit_target = null
				_commit_until = 0.0
				_unstick_dir = -body.facing
				_unstick_time = 0.8
				# The progress monitor keeps its history across a
				# watchdog clear: resetting it here meant a goal
				# the Brain kept returning to never accumulated
				# enough no-progress time to get blacklisted.
				target = null
	if not enabled:
		# Off means off. When this Brain owns the input, it stops the
		# body, so a stale move direction does not keep driving it after
		# it is disabled (that would fight a knockback). When it does not
		# own the input (the hero's Brain, when Auto is off), it leaves
		# the input alone, so the player's own input keeps working.
		if owns_input:
			body.move_input = Vector2.ZERO
		return
	# Heal when hurt, if this body carries a heal. This runs every
	# frame the Brain is enabled, whatever it is doing, so a stalled
	# Brain still heals instead of sitting low on health. When the
	# Brain is off (Auto off), the player heals by hand.
	_use_heal_if_hurt()
	# Far decision cadence (Micheal 2026-12-21 09:17,
	# Act 2 lag final boss returned): LOD already sets
	# think_interval 0.5 past 38 m, but the full
	# fight-or-farm decision still ran every physics
	# frame for every far body; only acquisition and
	# farm scans were gated. Far bodies now decide on
	# their think interval, staggered by home hash so
	# the room never decides on one frame. Heal,
	# watchdog, hold, and crouch above stay per-frame;
	# move_input persists between decisions so the
	# motor keeps driving; accumulated delta keeps
	# progress and unstick timers honest. Near bodies
	# (0.1) decide every frame exactly as before.
	if think_interval > 0.2:
		_decision_accum += delta
		if _clock < _decision_at:
			return
		delta = _decision_accum
		_decision_accum = 0.0
		_decision_at = _clock + think_interval \
			+ float(abs(hash(_home)) % 100) * 0.001
	var attacker: Node3D = body.get_node_or_null("Attacker")
	# We prefer to farm. The fight-or-farm call below is utility
	# scores plus bonuses, overridden by the farm-first hard gate
	# for spared-team and gearing bodies, by finish-off, and by
	# commitment dwell. Retaliation and point blank still defend,
	# subject to break-off and the low-health heart exception.
	# Otherwise it farms: near drops override, then resources by
	# weighted preference. "In the way of the farm" is one threat
	# shape among several; see defend_radius.
	var nearest_foe: Node3D = null
	if behaviour == "hunt" or behaviour == "flee":
		if _clock >= _acquire_at:
			# Stagger by home hash so a room full of Brains does
			# not all scan on the same frame.
			_acquire_at = _clock + think_interval + float(abs(hash(_home)) % 100) * 0.001
			if target_candidates.is_valid():
				_cached_foe = _pick_candidate(target_candidates.call())
			elif target_finder.is_valid():
				_cached_foe = target_finder.call()
		if is_instance_valid(_cached_foe):
			nearest_foe = _cached_foe
		elif is_instance_valid(prior_target) and prior_target.visible and body.global_position.distance_to(prior_target.global_position) <= engage_range:
			# Hold the prior target through an empty scan, but
			# never an invisible one: a spectating body held as
			# prior target makes the Brain circle nothing.
			var ph: Node = prior_target.get_node_or_null("Health")
			if ph == null or float(ph.health) > 0.0:
				nearest_foe = prior_target
	# Aggression: a target is only a fight if this Brain wants one.
	# The roll is cached per target instance id and reused across
	# target changes. Spared-team targets are not rolled against
	# unless aggression_vs_player is set, no_roll_teams bodies and
	# fleeing bodies never roll, and the current target is not
	# re-rolled. A hit fights back through the damage path.
	# The hero's Brain never rolls: it always fights foes. The old
	# code rolled for the hero too, and half the time it decided not
	# to fight, set nearest_foe to null, and stood still frozen with
	# no target even though a live foe was 67 m away. That was the
	# stall: one foe left, a coin flip said no, and the Brain did
	# nothing until the coin came up heads again.
	var body_team := ""
	var body_health: Node = body.get_node_or_null("Health")
	if body_health:
		body_team = str(body_health.team)
	# A fleeing body never rolls: aggression decides whether to
	# START a fight, and prey is not starting anything. Rolling
	# here nulled the rabbit's nearest threat whenever that threat
	# was a foe, so it stood still while the hero walked up.
	if behaviour != "flee" and nearest_foe != null and is_instance_valid(nearest_foe) and nearest_foe != target and not body_team in no_roll_teams:
		var foe_health: Node = nearest_foe.get_node_or_null("Health")
		var foe_team := str(foe_health.team) if foe_health else ""
		if (not foe_team in spared_teams or aggression_vs_player) and body.global_position.distance_to(nearest_foe.global_position) > 3.0:
			var foe_id := nearest_foe.get_instance_id()
			if not _aggression_rolls.has(foe_id):
				if _aggression_rolls.size() > 64:
					_aggression_rolls.clear()
				_aggression_rolls[foe_id] = _rng.randf() < aggression
				trace("aggression roll vs %s: %s (aggression %.2f)" % [str(nearest_foe.get_meta("foe_type", nearest_foe.name)), "fight" if _aggression_rolls[foe_id] else "leave it", aggression])
			if not aggression_allows(
					bool(_aggression_rolls[foe_id]), aggression):
				nearest_foe = null
	var farm_target: Node3D = null
	var loot_nearby := false
	# A full bag cannot farm: the Brain stands next to a drop or a
	# rabbit trying to collect what it cannot carry, and never moves.
	# When the bag is full, no farm target is chosen here, so the
	# Brain fights instead. The exception is a low-health heart,
	# which needs no bag space and is set as the farm target below.
	var bag_full := false
	var inv: Node = body.get_node_or_null("Inventory")
	if inv and inv.has_method("space_left"):
		bag_full = int(inv.space_left()) <= 0
	var early_pickup: Node3D = null
	if behaviour == "hunt" and auto_gather and pickup_finder.is_valid():
		early_pickup = _nearest_pickup_cached()
		if early_pickup != null and _blacklisted(early_pickup):
			early_pickup = null
	var pickup_collectable := early_pickup != null and inv != null and int(inv.space_left()) == 0 and _pickup_collectable(body, early_pickup)
	if behaviour == "hunt" and auto_gather and (not bag_full or pickup_collectable):
		# A drop is free loot, a resource is the farm. Either one counts
		# as "something to farm", but the nearer one wins: an animal
		# right next to you beats a drop across the map, so the Brain
		# does not run past a critter to chase a drop.
		var resource: Node3D = null
		var farm_committed := _clock < _commit_until and not _commit_fight and _farm_target != null and is_instance_valid(_farm_target) and not _blacklisted(_farm_target) and not _guarded_by_immobile(_farm_target, body)
		if farm_committed and not bag_full:
			resource = _farm_target
		elif not bag_full and not gather_types.is_empty() and resource_finder.is_valid():
			resource = _nearest_resource()
		var pickup: Node3D = early_pickup if (not bag_full or pickup_collectable) else null
		var committed_alive := false
		if _farm_target != null and is_instance_valid(_farm_target):
			var fh: Node = _farm_target.get_node_or_null("Health")
			committed_alive = fh == null or float(fh.health) > 0.0
		var loot_near := pickup != null and body.global_position.distance_to(pickup.global_position) < pickup_range
		loot_nearby = loot_near and farm_target == null
		if _clock < _commit_until and not _commit_fight and committed_alive and (not bag_full or (_farm_target != null and _farm_target.is_in_group("pickups") and _pickup_collectable(body, _farm_target))) and (not loot_near or _farm_target == pickup) and not _blacklisted(_farm_target):
			# Committed farm target holds through the dwell:
			# a nearer drop appearing mid-walk does not steal
			# the walk. Hearts still override later.
			farm_target = _farm_target
		elif resource and pickup:
			var rd := body.global_position.distance_to(resource.global_position)
			var pd := body.global_position.distance_to(pickup.global_position)
			# Drop bonus: free loot beats a resource walk
			# unless the resource is clearly nearer. Passing
			# dropped wood for a tree he punches (2026-12-13)
			# is the pendulum past center from G1-33.
			farm_target = pickup if pd < rd + 6.0 else resource
		elif resource:
			farm_target = resource
		elif pickup:
			farm_target = pickup
		# Near loot overrides committed farm and new target:
		# found a new target, decided not to pick up loot
		# (Micheal 2026-12-13).
		if farm_target != null and farm_target.is_in_group("pickups") and body.global_position.distance_to(farm_target.global_position) < 8.0:
			_farm_target = farm_target
			loot_nearby = body.global_position.distance_to(farm_target.global_position) < pickup_range
		if pickup != null and (body.global_position.distance_to(pickup.global_position) < 4.0 or (pickup.get("item") != null and pickup.item.heal_on_pickup and float(body.get_node("Health").health) < float(body.get_node("Health").max_health) * 0.5)):
			farm_target = pickup
			_farm_target = pickup
			loot_nearby = true
	# Decide: fight or farm, by the utility scores, bonuses, hard
	# gate, finish-off, and dwell below. Threat shapes are computed
	# first because several of them feed those scores.
	var foe_is_threat := false
	if nearest_foe and is_instance_valid(nearest_foe):
		var foe_d := body.global_position.distance_to(nearest_foe.global_position)
		# A turret is not a threat to rush with melee while there is
		# still farming to do: the Brain farms for a bow first, and
		# only dives a turret with melee when nothing is left to farm.
		# A turret that is the only foe left, or when the body already
		# has a ranged weapon, is a threat like any other foe.
		var foe_is_turret2: bool = _is_immobile(nearest_foe)
		# A turret right next to the body is a threat no matter what:
		# it is shooting at point blank, and the body can hit it back
		# with melee. The avoidance only applies at range, where the
		# body would have to walk across the map to reach it while
		# there is still farming to do.
		var turret_melee_avoid := foe_is_turret2 and not _has_ranged_weapon(body) and farm_target != null and foe_d > 3.0
		foe_is_threat = foe_d <= defend_radius and not turret_melee_avoid
		# A foe in the way of the farm: it is near the resource the
		# Brain is about to farm, so clear it out first.
		if farm_target and not foe_is_threat:
			var foe_to_farm := nearest_foe.global_position.distance_to(farm_target.global_position)
			# Capped by foe distance too: a foe guarding a farm
			# forty metres away is not a reason to run across
			# the map and fight before gearing up. Early hero
			# went after players at spawn this way (2026-12-13).
			foe_is_threat = foe_to_farm <= defend_radius and foe_d <= defend_radius * 2.0 and not turret_melee_avoid
		# A foe closer than the farm is a threat too: the Brain should
		# turn and fight it instead of walking past it to a far-off
		# resource and only noticing it when it gets hit, which is a
		# last resort. The checks run every frame, so a foe that walks
		# into range is noticed at once, not after it attacks.
		if farm_target and not foe_is_threat:
			var farm_d := body.global_position.distance_to(farm_target.global_position)
			# A turret is not a "closer than farm" threat when this body
			# has no ranged weapon: it cannot chase, and the body cannot
			# hurt it, so farming the drops (to craft a bow) comes first.
			var foe_is_turret: bool = _is_immobile(nearest_foe)
			foe_is_threat = foe_d < farm_d and foe_d <= defend_radius * 1.5 and not (foe_is_turret and not _has_ranged_weapon(body) and foe_d > 3.0)
		# An unarmed body farms for a weapon before it engages, the
		# same as the player: with only fists and something to farm, a
		# foe at range is not a threat worth rushing. Point blank
		# still defends, and being hit still retaliates through the
		# damage path, so it is never helpless. Without this, clustered
		# enemies were always inside each other's defend radius and
		# brawled with fists forever instead of gearing up.
		# No team exemption: an unarmed hero gears first too.
		# Exempting the player sent Auto after peers at spawn
		# with fists (2026-12-13 retest). Point blank and
		# damage still defend through the checks around this.
		if foe_is_threat and farm_target != null and foe_d > 3.0 and _is_unarmed(body) and _damage_from_attacker(nearest_foe) <= 0.0:
			foe_is_threat = false
		# Being hit is a threat, period: a ranged attacker plinking
		# an unarmed hero must get retaliated against, not farmed
		# through.
		if nearest_foe != null and _damage_from_attacker(nearest_foe) > 0.0:
			foe_is_threat = true
	# Low on health: a heal pickup beats fighting. If a heart is
	# nearby, farm it instead of fighting, so the Brain retargets for
	# something that might get it HP instead of standing in the fight.
	var health_node: Node = body.get_node_or_null("Health")
	var low_hp := false
	if health_node:
		low_hp = float(health_node.health) < float(health_node.max_health) * 0.35
	var heal_pickup: Node3D = null
	if low_hp:
		heal_pickup = _nearest_heal_pickup(body)
		if heal_pickup:
			farm_target = heal_pickup
	# Retaliation outranks proximity: the foe that hit hardest
	# recently is the fight, even when another foe stands closer.
	# The decision below used to replace the retaliation target
	# with the nearest foe, and the +300 bonus only checked that
	# nearest foe, so a foe shot from range by a non-nearest
	# attacker kept farming. Low health with a heart in reach is
	# the one exception: run for the heal first.
	# Break off: unarmed and low on health or recently damaged,
	# retaliation is a
	# death sentence, not a defense. The hero fist-fought a
	# peer to death at spawn this way (2026-12-13 video).
	# Farming away is the retreat; point blank still fights
	# through the threat check, and a heart still wins.
	var break_off := (_is_unarmed(body) or _readiness < 0.6) and (low_hp or (nearest_foe != null and is_instance_valid(nearest_foe) and _damage_from_attacker(nearest_foe) > 0.0))
	# Cornered: attacker point blank and still hitting,
	# escape failed. Fight back instead of standing to die
	# in a corner (Micheal 2026-12-13 video).
	if break_off and nearest_foe != null and is_instance_valid(nearest_foe) and body.global_position.distance_to(nearest_foe.global_position) < 2.5 and _damage_from_attacker(nearest_foe) > 0.0:
		break_off = false
	var retaliation := _retaliation_target(body)
	if retaliation != null and not break_off and not (low_hp and heal_pickup != null):
		nearest_foe = retaliation
		foe_is_threat = true
	var in_fight := is_instance_valid(target) and not _target_is_dead()
	# Utility scoring: fight and farm each get a number, highest
	# wins before the gates below. Distance discounts both, low
	# health discounts fighting through u_caution, and several hard
	# rules enter as bonuses. The farm-first hard gate, finish-off,
	# and commitment dwell then override the winner.
	var u_hp := 1.0
	if health_node:
		u_hp = float(health_node.health) / maxf(float(health_node.max_health), 1.0)
	var fight_score := u_fight - (1.0 - u_hp) * u_caution
	# Automatic readiness, spared-team bodies only (the hero): the
	# average of health fraction, shield plus overheal bubble
	# fraction, and level capped at 5 over 5, mapped to a fight
	# bonus of (readiness - 0.5) * 200. Computed from the body, not
	# a slider. Low or no bubble farms; full and high fights.
	if body_team in spared_teams:
		var bubble := 0.0
		if health_node:
			bubble = clampf((float(health_node.shield) + float(health_node.overheal)) / maxf(float(health_node.max_health), 1.0), 0.0, 1.0)
		var lvl := 1.0
		if level_provider.is_valid():
			lvl = clampf(float(level_provider.call()), 1.0, 5.0)
		_readiness = (u_hp + bubble + lvl / 5.0) / 3.0
		fight_score += (_readiness - 0.5) * 200.0
	if nearest_foe and is_instance_valid(nearest_foe):
		fight_score -= body.global_position.distance_to(nearest_foe.global_position) * 0.1
	else:
		fight_score = -INF
	# Gearing phase: must-have missing or unarmed, with something
	# to farm, the foe past point blank, and no damage taken from
	# it.
	# Threat alone does not start a fight; point blank or
	# damage taken does. Crafting a wooden sword at spawn
	# flipped Auto into peer fights with an empty bag and no
	# bandage (2026-12-13 video). Farm first, gear, then hunt.
	var foe_dist := INF
	if nearest_foe != null and is_instance_valid(nearest_foe):
		foe_dist = body.global_position.distance_to(nearest_foe.global_position)
	var gearing := auto_gather and (_must_have_missing(body) or _is_unarmed(body)) and farm_target != null and foe_dist > 3.0 and (nearest_foe == null or _damage_from_attacker(nearest_foe) <= 0.0)
	if foe_is_threat and not break_off and not gearing and foe_dist <= 6.0:
		# Point blank only. Threat bonus made peers attack
		# hero at spawn and hero retaliate, reading as hero
		# attacking NPC straight out gate.
		fight_score += 150.0 * clampf((6.0 - foe_dist) / 3.0, 0.0, 1.0)
	if nearest_foe != null and _damage_from_attacker(nearest_foe) > 0.0 and not break_off and not (low_hp and heal_pickup != null):
		# Being stabbed while walking: retaliation is immediate
		# and outbids every farm bonus. The one exception is low
		# health with a heal in reach: run for the heart first.
		fight_score += 300.0
	if in_fight and not gearing and (foe_is_threat or (nearest_foe != null and _damage_from_attacker(nearest_foe) > 0.0)):
		fight_score += 80.0
	var farm_score := u_farm
	if farm_target and is_instance_valid(farm_target):
		farm_score -= body.global_position.distance_to(farm_target.global_position) * 0.1
	else:
		farm_score = -INF
	if loot_nearby and foe_dist > 3.0:
		# Near loot is free: grab it before hunting on.
		farm_score += 100.0
	if gearing:
		# Gearing outbids base fight utility too: lobby peers
		# fight 60 farm 10 came straight for the hero at spawn
		# instead of farming (2026-12-13, after tool gate).
		farm_score += 100.0
	if heal_pickup:
		farm_score += 80.0
	if low_hp and heal_pickup == null and farm_target != null:
		# Low health, no heart in reach: farming away from the
		# fight is the retreat. Retaliation still fires when
		# hit, but the walk-away wins between hits.
		farm_score += 500.0
	var portal_score := -INF
	if u_portal > 0.0:
		portal_score = u_portal - Vector2(
			body.global_position.x - portal_pos.x,
			body.global_position.z - portal_pos.z).length() * 0.1
	last_utilities = {"fight": fight_score, "farm": farm_score,
		"portal": portal_score}
	# Hysteresis: the current decision gets a margin, so near-ties
	# do not flip the Brain back and forth every scan. Changing
	# its mind has to be earned by a clear score gap.
	if _last_should_fight:
		fight_score += 40.0
	else:
		farm_score += 40.0
	var should_fight := behaviour == "hunt" and fight_score > farm_score
	# Portal wins only by outscoring both utilities. Damage and
	# point blank already inflate fight_score past it; break-off
	# and a heal run keep their own paths below.
	var should_portal := behaviour == "hunt" and u_portal > 0.0 \
		and portal_score > farm_score and portal_score > fight_score \
		and not break_off and heal_pickup == null
	# Finish-off any low non-fleeing foe, not only the committed
	# target: at or under max(15 HP, 25% max), inside 10 m or
	# already in a fight, and not breaking off, it forces a fight
	# and extends commitment by 2 s. Three live one-hit
	# walk-aways after the commit-only rule.
	if behaviour == "hunt" and _readiness >= 0.399 and nearest_foe != null and is_instance_valid(nearest_foe) and not break_off and (foe_dist < 10.0 or in_fight):
		var nf_brain: Node = nearest_foe.get_node_or_null("Brain")
		var nf_health: Node = nearest_foe.get_node_or_null("Health") if nf_brain == null or str(nf_brain.behaviour) != "flee" else null
		if nf_health and float(nf_health.health) > 0.0 and float(nf_health.health) <= maxf(15.0, float(nf_health.max_health) * 0.25):
			should_fight = true
			_commit_fight = true
			_commit_target = nearest_foe
			_commit_until = maxf(_commit_until, _clock + 2.0)
	if _commit_fight and _commit_target != null and is_instance_valid(_commit_target):
		var cl_h: Node = _commit_target.get_node_or_null("Health")
		if cl_h and float(cl_h.health) > 0.0 and float(cl_h.health) <= maxf(15.0, float(cl_h.max_health) * 0.25) and not break_off:
			should_fight = true
			nearest_foe = _commit_target
			foe_dist = body.global_position.distance_to(_commit_target.global_position)
			_commit_until = maxf(_commit_until, _clock + 2.0)
	var damaged_now := nearest_foe != null and is_instance_valid(nearest_foe) and _damage_from_attacker(nearest_foe) > 0.0
	# Farm-first hard gate, spared-team or gearing bodies: farm
	# exists, untouched by this foe, foe beyond point blank, no
	# initiating. As coded the finish-off exception here does not
	# exclude fleeing foes or break-off the way the finish-off
	# rule above does.
	if (body_team in spared_teams or gearing) and farm_target != null and not damaged_now and foe_dist > 3.0:
		var nf_h: Node = nearest_foe.get_node_or_null("Health") if nearest_foe != null and is_instance_valid(nearest_foe) else null
		var finishing: bool = not gearing and _readiness >= 0.399 and foe_dist < 10.0 and nf_h != null and float(nf_h.health) > 0.0 and float(nf_h.health) <= maxf(15.0, float(nf_h.max_health) * 0.25)
		if not finishing:
			should_fight = false
	# Fight commitment holds target identity through damage,
	# point blank, and threat: those bypasses fired every scan
	# in a group fight and switching stuttered (Micheal
	# 2026-12-13). Only death, blacklist, break-off, gearing,
	# or a harder retaliation attacker breaks it.
	# Finish-off: committed target one hit from death extends
	# commitment. Walking away at 1 HP is the dumbass move
	# Micheal keeps seeing (2026-12-13).
	if _commit_fight and _commit_target != null and is_instance_valid(_commit_target):
		var fo_health: Node = _commit_target.get_node_or_null("Health")
		if fo_health and float(fo_health.health) > 0.0 and float(fo_health.health) <= maxf(15.0, float(fo_health.max_health) * 0.25):
			_commit_until = maxf(_commit_until, _clock + 2.0)
	var finish_lock := false
	if _commit_fight and _commit_target != null and is_instance_valid(_commit_target):
		var fl_health: Node = _commit_target.get_node_or_null("Health")
		finish_lock = fl_health != null and float(fl_health.health) > 0.0 and float(fl_health.health) <= maxf(15.0, float(fl_health.max_health) * 0.25)
	if behaviour == "hunt" and _clock < _commit_until and _commit_fight and not break_off and not low_hp and (not gearing or finish_lock) and _commit_target != null and is_instance_valid(_commit_target) and (not _blacklisted(_commit_target) or finish_lock):
		var ct_health: Node = _commit_target.get_node_or_null("Health")
		var harder: bool = retaliation != null and retaliation != _commit_target and _damage_from_attacker(retaliation) > _damage_from_attacker(_commit_target) * 2.0
		if (ct_health == null or float(ct_health.health) > 0.0) and (not harder or finish_lock):
			should_fight = true
			nearest_foe = _commit_target
	elif behaviour == "hunt" and _clock < _commit_until and not _commit_fight and not damaged_now and foe_dist > 3.0 and not break_off and not gearing and not (foe_is_threat and foe_dist <= defend_radius):
		if farm_target != null:
			should_fight = false
	if should_fight and nearest_foe != null and nearest_foe == _commit_target:
		_commit_until = _clock + commit_seconds
	if should_fight != _commit_fight or _clock >= _commit_until:
		_commit_fight = should_fight
		_commit_until = _clock + commit_seconds
		_commit_target = nearest_foe if should_fight else farm_target
	_last_should_fight = should_fight
	# Target acquisition is cached for one think interval (10 Hz
	# staggered) and the prior target is held through an empty scan
	# inside engage range, but there is no long-lived target cache:
	# caching the target and only switching on distance or HP meant
	# a stale target (unreachable, but not dead, not far enough to
	# trigger a switch) stuck the Brain forever, standing still
	# frozen. Candidates are re-scored every scan.
	# A blacklisted foe is ignored until the entry expires, unless
	# it is actively hurting this body: defense outranks the list.
	# Fleeing bodies are exempt: prey never ignores its threat.
	if behaviour != "flee" and nearest_foe != null and is_instance_valid(nearest_foe) and _blacklisted(nearest_foe) and not _damage_from_attacker(nearest_foe) > 0.0 and not _finish_lock(nearest_foe):
		nearest_foe = null
	if behaviour == "flee" and nearest_foe and is_instance_valid(nearest_foe):
		target = nearest_foe
	elif (should_fight or behaviour == "gather") and nearest_foe and is_instance_valid(nearest_foe):
		# A dead current target is dropped now, not after the
		# reaction delay for its replacement: otherwise the Brain
		# swings at the corpse and refreshes last-seen on it.
		if is_instance_valid(target) and _target_is_dead():
			target = null
			last_seen_at = -100.0
		if nearest_foe != target and _damage_from_attacker(nearest_foe) <= 0.0 and not body_team in no_roll_teams:
			# Per-target delay: a second foe does not inherit the
			# first one's remaining reaction time, and returning
			# to the first foe resumes its own clock.
			var react_id := nearest_foe.get_instance_id()
			if not _react_at_by.has(react_id):
				if _react_at_by.size() > 64:
					_react_at_by.clear()
				_react_at_by[react_id] = _clock + _rng.randf_range(reaction_min, reaction_max)
			if _clock >= float(_react_at_by[react_id]):
				target = nearest_foe
		else:
			target = nearest_foe
	elif _target_is_dead():
		# _target_is_dead() is also true for "no target at all", so only
		# a target that really existed and died cancels the search.
		if is_instance_valid(target):
			last_seen_at = -100.0   # dead, not lost: nothing to search for
		target = null
	# When farming, clear the foe target so the sees check below is
	# false and the farm blocks (pickup, then resource) run. The farm
	# target itself is re-found by those blocks.
	if not should_fight and behaviour == "hunt":
		target = null
		last_seen_at = -100.0
	if target != _prev_target_seen:
		if is_instance_valid(_prev_target_seen):
			prior_target = _prev_target_seen
		_prev_target_seen = target
	if trace_enabled:
		var hp_pct := 100
		if health_node:
			hp_pct = int(100.0 * float(health_node.health) / maxf(float(health_node.max_health), 1.0))
		if behaviour == "flee" and is_instance_valid(target):
			_trace_decision("flee " + _trace_name(target), "HP %d%%, %.1f m" % [hp_pct, body.global_position.distance_to(target.global_position)])
		elif should_fight and is_instance_valid(target):
			_trace_decision("fight " + _trace_name(target), "HP %d%%, %.1f m, threat=%s" % [hp_pct, body.global_position.distance_to(target.global_position), str(foe_is_threat)])
		elif should_portal:
			_trace_decision("portal", "%.1f m, weight %.0f" % [
				Vector2(body.global_position.x - portal_pos.x,
					body.global_position.z - portal_pos.z).length(),
				u_portal])
		elif farm_target != null and is_instance_valid(farm_target):
			_trace_decision("farm " + _trace_name(farm_target), "HP %d%%, %.1f m" % [hp_pct, body.global_position.distance_to(farm_target.global_position)])
		else:
			_trace_decision("idle", "HP %d%%, nothing to farm or fight" % hp_pct)
	var sees := is_instance_valid(target) and body.global_position.distance_to(target.global_position) < _sight_range_for(target)
	if sees:
		last_seen_pos = target.global_position
		last_seen_at = _clock
	# Lost sight of the target (a wall, a corner, a crouch): go to
	# where it was last seen instead of dropping the fight and
	# standing still. Last-seen is recorded whenever the target is
	# inside sight range, fighting or not, so a fresh entry means
	# "just out of sight range", and the search outranks farming
	# for search_seconds while hunting, mobile, and over 1.5 m
	# away. Arriving with nobody there, or running out of time,
	# gives up. Immobile bodies never search.
	if not sees and behaviour == "hunt" and not _is_immobile(body) and _clock - last_seen_at < search_seconds:
		var to_seen: Vector3 = last_seen_pos - body.global_position
		if Vector2(to_seen.x, to_seen.z).length() > 1.5:
			if navigator != null and use_nav and not _can_see(target):
				to_seen = navigator.steer_point(body.global_position, last_seen_pos) - body.global_position
			if not _searching:
				_searching = true
				trace("searching where the foe was last seen (%.1f s ago)" % (_clock - last_seen_at))
			_execute(body, {
				"goal": "search",
				"flat": Vector3(to_seen.x, 0, to_seen.z).normalized(),
				"move": true,
				"delta": delta,
							})
			return
		last_seen_at = -100.0   # got there, nobody home: give up
	_searching = false
	# Break-off escape: unarmed and hurt or recently damaged, with
	# the attacker still inside defend radius, farming away is not
	# enough when the farm is next to the attacker. Run for up to
	# 2 s in a 4 s cycle, requesting a dash the motor may refuse
	# on cooldown; then farming resumes by itself.
	# A heart target outranks escape: run to the heal instead.
	# Escape only when farm is next to attacker; otherwise
	# farming away is retreat. Blind away-run ended in a
	# corner for no reason (Micheal 2026-12-13).
	if break_off and _clock >= _escape_until and _clock - _escape_started > 4.0:
		_escape_started = _clock
		_escape_until = _clock + 2.0
	if break_off and _clock < _escape_until and behaviour == "hunt" and nearest_foe != null and is_instance_valid(nearest_foe) and heal_pickup == null and body.global_position.distance_to(nearest_foe.global_position) < defend_radius:
		var away: Vector3 = body.global_position - nearest_foe.global_position
		away.y = 0.0
		if away.length_squared() < 0.001:
			away = Vector3.FORWARD
		var escape := _escape_vector(body, away.normalized())
		_execute(body, {
			"goal": "flee",
			"flat": escape,
			"move": true,
			"delta": delta,
			"dash_far": true,
			"dash_far_dir": escape,
		})
		return
	# Portal preference won the utility call: head for the center
	# shrine, stop inside the rune ring, dash when far so the
	# last stretch is not a walk. Separation in _execute spreads
	# the converging rivals into a ring instead of a stack.
	if should_portal and not sees:
		var to_portal: Vector3 = portal_pos - body.global_position
		to_portal.y = 0.0
		var portal_dist := to_portal.length()
		var steer := to_portal
		if navigator != null and use_nav and portal_dist > 4.0:
			steer = navigator.steer_point(
				body.global_position, portal_pos) - body.global_position
			steer.y = 0.0
		_execute(body, {
			"goal": "portal",
			"flat": steer.normalized() if steer.length() > 0.01 else Vector3.FORWARD,
			"move": portal_dist > portal_radius,
			"delta": delta,
			"unstick_check": true,
			"dash_far": portal_dist > 12.0,
			"dash_far_dir": to_portal.normalized(),
		})
		return
	# Not fighting, or near loot overriding: go after the drop that
	# is the farm target. The vacuum only kicks in when close (the
	# pickup's magnet radius), so the Brain walks to the drop and
	# the pickup flies to it once it is near, to the nearest
	# collector. Pickup is not parity for the first 5 s: the
	# hero-grace window lets only the hero collect.
	if (not sees or loot_nearby) and not should_fight and behaviour == "hunt" and auto_gather and pickup_finder.is_valid():
		var pickup: Node3D = farm_target if farm_target != null and farm_target.is_in_group("pickups") else _nearest_pickup_cached()
		# Low on health: a heal pickup beats any other drop. A heart
		# 10 m off wins over a wood drop 3 m off, because the heart is
		# what keeps the body alive.
		var _hp: Node = body.get_node_or_null("Health")
		if _hp and float(_hp.health) < float(_hp.max_health) * 0.35:
			var _heal: Node3D = _nearest_heal_pickup(body)
			if _heal:
				pickup = _heal
				farm_target = _heal
		# Only chase the drop when it is the farm target: when the farm
		# target is a resource, the resource wins and this block is
		# skipped, so the Brain farms instead of detouring for a drop.
		if pickup and is_instance_valid(pickup) and farm_target == pickup and not _blacklisted(pickup) and not (bag_full and not (pickup.get("item") != null and bool(pickup.get("item").get("heal_on_pickup")))):
			var to_pickup: Vector3 = pickup.global_position - body.global_position
			# Stall guard: an unreachable drop gets blacklisted
			# like an unreachable resource, instead of being
			# re-picked every second until it despawns.
			if to_pickup.length() > 1.1 and _progress_tick(pickup, to_pickup.length(), delta, 1.0):
				_blacklist_for(pickup, 10.0)
				var pfwd := Vector3(to_pickup.x, 0, to_pickup.z)
				if pfwd.length_squared() < 0.001:
					pfwd = Vector3.FORWARD
				pfwd = pfwd.normalized()
				var pside := Vector3(-pfwd.z, 0, pfwd.x).normalized()
				_unstick_dir = pside if _rng.randf() < 0.5 else -pside
				_unstick_time = 0.8
				_execute(body, {"goal": "unstick", "flat": _unstick_dir, "move": true, "bare": true, "delta": delta})
				return
			var to_p := to_pickup
			if navigator != null and use_nav:
				to_p = navigator.steer_point(body.global_position, pickup.global_position) - body.global_position
			# Decide, then execute: the decision is a plain intent,
			# the shared execute step does move, crouch, hop, dash,
			# and craft, so no early return can skip them again.
			_execute(body, {
				"goal": "pickup",
				"flat": Vector3(to_p.x, 0, to_p.z).normalized(),
				"move": Vector2(to_p.x, to_p.z).length() > 0.5,
				"delta": delta,
							})
			return
	# Not fighting, or no foe in sight, with auto-gather on: gather
	# by weighted type preference, so an auto body keeps working
	# instead of standing still. A body with auto-gather off and
	# nothing to fight stands still; it does not wander.
	if (not sees or not should_fight) and behaviour in ["hunt", "gather"] and auto_gather and not gather_types.is_empty() and resource_finder.is_valid():
		var resource: Node3D = _nearest_resource()
		if resource:
			var to_resource: Vector3 = resource.global_position - body.global_position
			# Move toward the intercept, so a fleeing critter is cut off
			# instead of trailed in circles. The reach check below still
			# uses the real distance to the resource.
			var to_r := _intercept_point(body, resource) - body.global_position
			if navigator != null and use_nav:
				to_r = navigator.steer_point(body.global_position, _intercept_point(body, resource)) - body.global_position
			# Keep moving when the target is below or above: a rabbit
			# under a wall the Brain is standing on is close horizontally
			# but out of reach vertically, and standing still to swing at
			# it does no damage. Walking toward it drops off the wall.
			# Give up on an unreachable farm target: if the Brain is
				# trying to move toward it but is not getting closer
				# in 3 seconds, the target is behind a wall or in a
				# corner it cannot reach. Track the distance to the
				# target, not just movement: a Brain walking in circles
				# moves a lot but never gets closer, and the old check
				# reset on movement alone, so it never gave up.
			var _farm_dist := body.global_position.distance_to(resource.global_position)
			# A fleeing animal is a chase, not an unreachable
			# node: same-speed pursuit never improves distance
			# and blacklisting it is the abandoned rabbit chase
			# in the 2026-12-13 videos.
			if _chase_target != resource:
				_chase_target = resource
				_chase_pos = resource.global_position
			elif resource.global_position.distance_to(_chase_pos) > 2.0:
				_chase_pos = resource.global_position
				_progress[resource.get_instance_id()] = [_farm_dist, 0.0]
			if (Vector2(to_r.x, to_r.z).length() > 1.5 or absf(to_resource.y) > 0.5) and _progress_tick(resource, _farm_dist, delta, 1.0):
				if true:
					_blacklist_for(resource, 10.0)
					_farm_target = null
					# Sidestep off the stuck spot instead of standing
					# still and re-picking the same unreachable target
					# from the same spot, which is how a Brain ends up
					# staring at a rabbit on a ramp forever.
					var fwd := Vector3(to_r.x, 0, to_r.z)
					if fwd.length_squared() < 0.001:
						fwd = Vector3.FORWARD
					fwd = fwd.normalized()
					var side := Vector3(-fwd.z, 0, fwd.x).normalized()
					_unstick_dir = side if _rng.randf() < 0.5 else -side
					_unstick_time = 0.8
					_execute(body, {"goal": "unstick", "flat": _unstick_dir, "move": true, "bare": true, "delta": delta})
					return
			# Pick the tool before the swing check below, so the
			# reach tested is the reach of the weapon that will
			# actually swing, not the previous one.
			if attacker != null:
				_pick_tool(resource, attacker)
			var move_r := Vector2(to_r.x, to_r.z).length() > 1.5 or absf(to_resource.y) > 0.5
			# Decide, then execute. One speed, the fast one: a tree,
			# a rock, or a fleeing critter all get chased at full
			# speed. The swing only happens when the target is
			# roughly level: the attack sphere is centred at chest
			# height, so a rabbit below a wall the Brain stands on
			# is out of the sphere even when the body-origin
			# distance says it is in reach.
			_execute(body, {
				"goal": "farm",
				"flat": Vector3(to_r.x, 0, to_r.z).normalized(),
				"move": move_r,
								"delta": delta,
				"unstick_check": true,
				"dash_far": move_r and to_resource.length() > 3.0 and _is_hero(body) and _is_prey(resource),
				"dash_far_dir": Vector3(to_r.x, 0, to_r.z).normalized(),
				"attacker": attacker,
				"tool_target": resource,
				"swing": attacker != null and attacker.weapon != null and to_resource.length() <= attacker.weapon.reach and absf(to_resource.y) <= 0.5 and not body.climbing,
				"swing_facing": Vector3(to_resource.x, 0, to_resource.z).normalized(),
				"swing_point": resource.global_position,
			})
			return
	var to := Vector3.ZERO
	var move := false
	var steering := false  # following a path waypoint, not the target itself
	if sees:
		var to_target: Vector3 = target.global_position - body.global_position
		# Move toward the intercept, not where the target is now. The
		# reach and kiting checks below still use the real distance.
		to = _intercept_point(body, target) - body.global_position
		var armed: bool = attacker != null and attacker.weapon != null and (body.abilities == null or body.abilities.can_attack)
		if behaviour == "flee":
			to = -to_target
			move = true
			# Wall avoidance: straight away from the threat is into
			# a wall half the time in a dense world, and prey
			# pushing on a wall looks stopped. Probe rotated escape
			# directions and take the first clear one; rotations go
			# to 150 degrees with no distance-gain check, so a clear
			# direction can still run toward the threat's side.
			to = _escape_vector(body, to)
		elif behaviour == "hunt" and armed:
			# Switch weapons for the target first, then use the picked
			# weapon's reach for everything after it.
			_pick_weapon(target, to_target.length(), attacker)
			var weapon: Resource = attacker.weapon
			var wanted: float = weapon.reach * (0.7 if weapon.mode == "projectile" else 0.8)
			var kiting := false
			if body.abilities and bool(body.abilities.get("kite")) and weapon.mode == "projectile":
				# A kiter keeps its distance: the preferred range grows
				# with the difficulty, and when the target gets too close
				# it retreats instead of closing in.
				wanted *= kite_scale
				kiting = true
			if navigator != null and use_nav and body.global_position.distance_to(target.global_position) > 4.0:
				to = navigator.steer_point(body.global_position, _intercept_point(body, target)) - body.global_position
				steering = navigator.has_path()
			if kiting and to_target.length() < wanted * 0.8:
				# Too close: back away, keeping the shot lined up,
				# probing around walls the way fleeing prey does
				# instead of backing straight into one.
				to = _escape_vector(body, -to_target)
				move = true
			else:
				# Keep moving when the foe is above or below: a foe
				# on the ground while the Brain stands on a platform
				# is close horizontally but out of reach vertically,
				# and standing still to swing at it does no damage.
				# Walking toward it drops off the platform.
				# Keep moving when the Brain cannot see the target,
				# even in range: a low wall between them blocks the
				# shot, and standing still in range never attacks.
				# Moving gets a clear line of sight.
				# Stacked on the target's head: horizontal to is
				# near zero, move_input normalizes to nothing,
				# swing blocked by vertical gap, peer dances on
				# the hero forever (A-14 probe: 20 s, no hit).
				# Step sideways off the stack, then fall level.
				if absf(to_target.y) > 0.5 and Vector2(to.x, to.z).length() < 0.5:
					var fwd2: Vector3 = body.facing if "facing" in body and body.facing.length() > 0.1 else Vector3.FORWARD
					to = Vector3(-fwd2.z, 0, fwd2.x)
					if body.has_method("dash"):
						body.dash(to)
				move = true if steering else Vector2(to.x, to.z).length() > wanted or absf(to_target.y) > 0.5 or not _can_see(target)
			# Melee reach is horizontal with vertical tolerance: a beast
			# on a ridge above/below its target has 3D distance past
			# reach while standing in biting range, and never swung.
			var horiz := Vector2(to_target.x, to_target.z).length()
			var in_reach: bool = horiz <= weapon.reach + 0.4 and absf(to_target.y) <= 3.2 if weapon.mode == "melee" else to_target.length() <= weapon.reach
			if in_reach and absf(to_target.y) <= (4.0 if not auto_gather else (1.8 if target.has_meta("flight_height") else 0.5)) and not body.climbing and _can_see(target):
				# Face the target before swinging: the Motor only turns
				# the body when move_input is non-zero, and in range
				# the Brain sets move_input to zero, so a target
				# behind the body stayed behind it and every melee
				# swing missed outside the arc. The Brain stood still
				# attacking air forever.
				if body.has_method("get") and "facing" in body:
					var to_flat := to_target
					to_flat.y = 0.0
					if to_flat.length() > 0.1:
						body.facing = to_flat.normalized()
				# Shots that do no damage mean the projectiles are
				# hitting a half wall, not the target. Count actual
				# shots fired, not frames in range, and read
				# effective HP (health + shield + overheal): a hit
				# soaked by the bubble or overheal is a hit that
				# landed, not a wall eating the shot.
				var target_health: Node = target.get_node_or_null("Health")
				var target_hp := 0.0
				if target_health:
					target_hp = float(target_health.health) + float(target_health.get("shield")) + float(target_health.get("overheal"))
				if _shot_target != target or not is_instance_valid(_shot_target):
					_shot_target = target
					_shot_target_hp = target_hp
					_shot_no_damage = 0
					_shot_since = 0.0
				elif target_hp < _shot_target_hp - 0.001:
					_shot_target_hp = target_hp
					_shot_no_damage = 0
					_shot_since = 0.0
				if _shot_no_damage > 0:
					_shot_since += delta
				# Three shots over two seconds with no effective
				# damage means the wall is eating them: sidestep
				# to go around it or over it instead of shooting
				# to oblivion. A projectile takes time to fly, so
				# the two seconds run from the first counted shot.
				if _shot_no_damage >= 3 and _shot_since > 2.0 and weapon.mode == "projectile":
					_shot_no_damage = 0
					_shot_since = 0.0
					_shot_target_hp = target_hp
					var side := Vector3(-to_target.z, 0, to_target.x).normalized()
					if side.length_squared() < 0.001:
						side = Vector3(1, 0, 0)
					_unstick_dir = side if _rng.randf() < 0.5 else -side
					_unstick_time = 0.8
					_execute(body, {"goal": "unstick", "flat": _unstick_dir, "move": true, "bare": true, "delta": delta})
					return
				body.facing = Vector3(to_target.x, 0, to_target.z).normalized()
				_idle_time = 0.0
				if attacker.attack(attacker.lead(_aim_point(attacker, target, weapon))) and weapon.mode == "projectile":
					_shot_no_damage += 1
				# Spend the secondary when it is worth it: the primary
				# is cooling down, or the target is close enough for the
				# heavy hit. A kiter spends it more readily when the
				# target closes in.
				# A kiter spends the secondary more readily when the
				# target closes in, but only inside the SECONDARY's own
				# reach, not the primary's: firing the sling from
				# beyond its 9 m reach is a guaranteed miss, however
				# still the target stands.
				if kiting and attacker.secondary_weapon and to_target.length() < attacker.secondary_weapon.reach * 0.4:
					attacker.attack_secondary(attacker.lead(_aim_point(attacker, target, attacker.secondary_weapon), attacker.secondary_weapon))
				else:
					_use_secondary(target, to_target.length(), attacker)
			elif attacker.secondary_weapon != null and (Vector2(to_target.x, to_target.z).length() <= attacker.secondary_weapon.reach + 0.4 if attacker.secondary_weapon.mode == "melee" else to_target.length() <= attacker.secondary_weapon.reach) and absf(to_target.y) <= (4.0 if not auto_gather else (1.8 if target.has_meta("flight_height") else 0.5)) and not body.climbing and _can_see(target):
				# Secondary at range: a sling behind a dagger
				# primary never fired beyond dagger reach
				# (G1-08). Its own reach gates it now.
				_use_secondary(target, to_target.length(), attacker)
		elif behaviour == "gather":
			# Seek a resource by weighted type preference (distance
			# bonus by list order, tool and guard penalties). The
			# body steers by Navigator when wired, direct otherwise,
			# and harvests in reach; the gather swing has no
			# line-of-sight check.
			var resource: Node3D = _nearest_resource()
			if resource:
				var to_resource: Vector3 = resource.global_position - body.global_position
				to = to_resource
				if navigator != null and use_nav:
					to = navigator.steer_point(body.global_position, resource.global_position) - body.global_position
					steering = navigator.has_path()
				move = true if steering else Vector2(to.x, to.z).length() > 1.5
				# The right tool for the resource: the axe for wood, the
				# pickaxe for stone. The kind the resource is weak to
				# decides, not the range. Pick it before the reach check,
				# so the check uses the tool that will actually swing.
				_pick_tool(resource, attacker)
				if armed and str(attacker.weapon.get("mode")) != "projectile" and to_resource.length() <= attacker.weapon.reach and not body.climbing:
					body.facing = Vector3(to_resource.x, 0, to_resource.z).normalized()
					_idle_time = 0.0
					var at := resource.global_position + Vector3(0,
						0.55 if resource.has_meta("resource_kind") and str(resource.get_meta("resource_kind")) == "herb" else 1.0, 0)
					attacker.attack_farm(attacker.lead(resource.global_position),
						attacker.effective_cooldown() * 0.8, at)
			else:
				# Nothing to gather: stand still, apart from climbing,
				# serpentine, and defense reactions below. A roam goal
				# walks the Brain into a corner and it dances there in
				# a circle, re-picking unreachable goals.
				to = Vector3.ZERO
				move = false
		elif behaviour == "hunt":
			if navigator != null and use_nav and body.global_position.distance_to(target.global_position) > 4.0:
				to = navigator.steer_point(body.global_position, _intercept_point(body, target)) - body.global_position
				steering = navigator.has_path()
			move = true if steering else Vector2(to.x, to.z).length() > 1.5
	else:
		# Nothing to do: stand still, apart from climbing,
		# serpentine, and defense reactions below. Wandering near
		# home is the same dance in miniature.
		to = Vector3.ZERO
		move = false
	var flat := Vector3(to.x, 0, to.z).normalized()
	if gearing and nearest_foe != null and is_instance_valid(nearest_foe) and foe_dist < 10.0 and not body.climbing:
		var away_foe := (body.global_position - nearest_foe.global_position)
		away_foe.y = 0.0
		if away_foe.length() > 0.1:
			flat = (flat + away_foe.normalized() * 1.5).normalized()
	if body.climbing:
		# keep pushing into the wall to go up
		flat = body.facing
		move = true
	# Serpentine: weave side to side whenever a target is in sight
	# range and behaviour is not idle, fleeing included, so the
	# body is harder to lead. The weave is perpendicular to the
	# movement direction.
	var serpentine := 0.0
	if body.abilities:
		serpentine = float(body.abilities.get("serpentine"))
	if sees and foe_dist < 8.0 and behaviour != "idle" and serpentine > 0.0 and not body.climbing:
		_serp_phase += delta * 3.0
		var side := Vector3(-flat.z, 0, flat.x)
		flat = (flat + side * sin(_serp_phase) * serpentine).normalized()
	# Defense: when the target attacks within 6 m, this body may
	# sidestep-dash or jump. The roll stacks abilities.dash_chance,
	# auto_dash_chance, and dash_bonus, capped at 1. It only fires
	# on an actual attack. When dash() refuses, for cannot-dash or
	# cooldown alike, it jumps if can_jump allows.
	if sees and is_instance_valid(target):
		var current_attacker: Node3D = target.get_node_or_null("Attacker")
		if current_attacker != _target_attacker:
			if _target_attacker != null and is_instance_valid(_target_attacker) and _target_attacker.attacked.is_connected(_on_target_attacked):
				_target_attacker.attacked.disconnect(_on_target_attacked)
			_target_attacker = current_attacker
			if _target_attacker:
				_target_attacker.attacked.connect(_on_target_attacked)
	# Decide, then execute. One speed, the fast one: no slow mode
	# when it does not see a target. Chase dash has no upper range
	# cap: past 3 m, at or above 35% health, moving, target in
	# sight range, and on a chase_dash_teams team, it dashes to
	# close the gap. The motor still enforces its dash cooldown.
	# Dash along flat, the movement direction, which is the nav
	# steer point when the navigator is active, not straight at
	# the target, or a Brain steering around a wall dashes into it.
	# Fight progress: closing on a target for 3 s without getting
	# closer means it is unreachable from here. Blacklist it and
	# sidestep, same as an unreachable farm target. Kiting away
	# is not closing, so it never trips this.
	if sees and behaviour == "hunt" and move and is_instance_valid(target) and not _is_immobile(body):
		var to_t2: Vector3 = target.global_position - body.global_position
		# Steering by nav around a wall, the straight-line distance
		# grows for most of the detour and the heading points away
		# from the target: judged on either, a working route reads
		# as unreachable and the target is blacklisted mid-detour
		# (the nav-around-the-wall failure). Judge the route: the
		# path length left, which the detour does shrink. The two
		# distances are not comparable, so they never share a best;
		# _progress_tick resets when the kind changes.
		var route_steering: bool = steering and navigator != null and navigator.has_path() and not body.climbing
		var progress_dist: float = navigator.remaining_length(body.global_position) if route_steering else to_t2.length()
		var closing := route_steering or flat.dot(Vector3(to_t2.x, 0, to_t2.z).normalized()) > 0.5
		# A target that itself moves more than 2.0 m from the
		# recorded chase position resets the progress monitor: it
		# is a chase, not an unreachable goal, and blacklisting it
		# after 3 s is the abandoned chase in the 2026-12-13
		# playtest video. A target moving less than that while we
		# fail to close is treated as behind something.
		if _chase_target != target:
			_chase_target = target
			_chase_pos = target.global_position
		elif target.global_position.distance_to(_chase_pos) > 2.0:
			_chase_pos = target.global_position
			_progress[target.get_instance_id()] = [to_t2.length(), 0.0]
		var t_health: Node = target.get_node_or_null("Health") if is_instance_valid(target) else null
		var finish_off: bool = t_health != null and float(t_health.health) > 0.0 and float(t_health.health) <= maxf(15.0, float(t_health.max_health) * 0.25)
		if closing and not finish_off and to_t2.length() > 2.0 and _progress_tick(target, progress_dist, delta, 3.0, "route" if route_steering else "direct"):
			_blacklist_for(target, 10.0)
			target = null
			var side2 := Vector3(-flat.z, 0, flat.x).normalized()
			_unstick_dir = side2 if _rng.randf() < 0.5 else -side2
			_unstick_time = 0.8
			_execute(body, {"goal": "unstick", "flat": _unstick_dir, "move": true, "bare": true, "delta": delta})
			return
	var chase_dash := false
	if move and sees and is_instance_valid(target):
		var health: Node = body.get_node_or_null("Health")
		var hp_frac := 1.0
		if health:
			hp_frac = float(health.health) / maxf(float(health.max_health), 1.0)
		var to_t: Vector3 = target.global_position - body.global_position
		chase_dash = hp_frac >= 0.35 and to_t.length() > 3.0 and _is_hero(body)
	_execute(body, {
		"goal": behaviour,
		"order": "main",
		"flat": flat,
		"move": move,
				"delta": delta,
		"unstick_check": true,
		"dash_far": chase_dash,
		"dash_far_dir": flat,
	})

## True while a goal is blacklisted: no progress was made on it,
## so the Brain ignores it until the entry expires. Fleeing
## bodies and foes actively hurting this body are exempt at the
## call sites, not here.
func _blacklisted(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	return float(_blacklist.get(node.get_instance_id(), 0.0)) > _clock

func _blacklist_for(node: Node3D, seconds: float) -> void:
	_blacklist[node.get_instance_id()] = _clock + seconds
	trace("blacklisted %s for %.0f s, no progress" % [str(node.get_meta("foe_type", node.name)), seconds])

## Feed the monitor one frame of chasing a goal. Returns true
## when the window ran out with no distance improvement: the
## caller blacklists the goal and moves on. `kind` names what
## the distance measures (direct, route); a slot recorded under
## another kind resets instead of comparing incomparable metres.
func _finish_lock(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	var h: Node = node.get_node_or_null("Health")
	return h != null and float(h.health) > 0.0 and float(h.health) <= maxf(15.0, float(h.max_health) * 0.25)

func _progress_tick(goal: Node3D, dist: float, delta: float, window: float, kind := "") -> bool:
	var id := goal.get_instance_id()
	var slot: Array = _progress.get(id, [INF, 0.0])
	var slot_kind: String = str(slot[2]) if slot.size() > 2 else ""
	if slot_kind != kind:
		_progress[id] = [dist, 0.0, kind]
		return false
	if dist < float(slot[0]) - 0.5:
		_progress[id] = [dist, 0.0, kind]
		return false
	slot[1] = float(slot[1]) + delta
	_progress[id] = slot
	if float(slot[1]) > window:
		_progress.erase(id)
		return true
	return false

## Score foe candidates with this Brain's weights and return the
## best. Blacklisted candidates are skipped unless they are
## actively hurting this body. The current target gets a bonus,
## so near-equal candidates do not flip-flop every frame.
func _pick_candidate(candidates: Array) -> Node3D:
	var best: Node3D = null
	var best_score := -INF
	for c in candidates:
		var node: Node3D = c["node"]
		if node == null or not is_instance_valid(node):
			continue
		if _blacklisted(node) and not _damage_from_attacker(node) > 0.0:
			continue
		var score := -float(c["dist"]) * w_distance
		score += (1.0 - float(c["rel_hp"])) * w_low_hp
		if c["is_animal"]:
			score += w_animal
		if not c["seen"]:
			score += w_unseen
		if c["avoid"]:
			score += w_avoid
		if bool(c.get("focus", false)):
			score += w_focus
		if node == target:
			score += w_current
			if bool(c.get("is_animal", false)):
				score += w_current_animal
		if node == prior_target:
			score += w_prior
		score += _damage_from_attacker(node) * w_danger
		if score > best_score:
			best_score = score
			best = node
	return best

func _target_is_dead() -> bool:
	if not is_instance_valid(target):
		return true
	if target.global_position.y < -2.0:
		return true
	var health: Node = target.get_node_or_null("Health")
	return health != null and health.health <= 0.0

## The resource this Brain is currently farming. It sticks with
## it while it is visible and alive, instead of abandoning a
## half-beaten rock the moment a tree respawns. Stickiness breaks
## on blacklist, a tool-penalty re-pick, a turret guard, a nearer
## interrupt target under the farm_interrupt conditions, death,
## or invisibility.
var _farm_target: Node3D

## The farm resource to work now: the sticky _farm_target when it
## survives the checks above, else the weighted choice over
## gather_types (distance minus 12, 6, or 3 m by list position,
## plus tool and guard penalties), with farm_interrupt strict
## while the must-have item is missing.

func _nearest_resource() -> Node3D:
	if _farm_scan_done and _clock < _farm_scan_at:
		var cached: Node3D = _farm_scan_result
		# An external farm assignment (pickup commit, watchdog
		# clear) outranks the cache; a dead, hidden, or
		# blacklisted pick rescans at once.
		if _farm_target == cached or (_farm_target == null and cached == null):
			if cached == null:
				return null
			if is_instance_valid(cached) and cached.visible and not _blacklisted(cached):
				var ch: Node = cached.get_node_or_null("Health")
				if ch == null or float(ch.health) > 0.0:
					return cached
	var result := _nearest_resource_scan()
	_farm_scan_result = result
	_farm_scan_done = true
	_farm_scan_at = _clock + think_interval + float(abs(hash(_home)) % 100) * 0.001
	return result

func _nearest_resource_scan() -> Node3D:
	if not resource_finder.is_valid():
		return null
	# Stick with the current farm target while it is still there
	# and still has health left, subject to the blacklist, tool,
	# and guard re-picks above. A nearby interrupt animal switches
	# it only when nearer and either the must-have item is missing
	# or it is more than 8 m nearer.
	if _farm_target != null and _blacklisted(_farm_target):
		_farm_target = null
	if _farm_target != null and is_instance_valid(_farm_target) and _tool_penalty(_farm_target, get_parent()) > 0.0 and not _must_have_missing(get_parent()):
		# Barefist on a tree or stone while other work exists:
		# re-pick instead of punching forever (G1-32).
		_farm_target = null
	if _farm_target != null and is_instance_valid(_farm_target) and _guarded_by_immobile(_farm_target, get_parent()):
		# The trees are guarded now (or always were): re-pick
		# instead of walking into turret range to finish them.
		_farm_target = null
	if _farm_target != null and is_instance_valid(_farm_target) and _farm_target.visible:
		var farm_health: Node = _farm_target.get_node_or_null("Health")
		if farm_health == null or float(farm_health.health) > 0.0:
			var farm_brain: Node = _farm_target.get_node_or_null("Brain")
			var is_animal := farm_brain != null and str(farm_brain.behaviour) == "flee"
			if not is_animal and farm_interrupt != "":
				var body: CharacterBody3D = get_parent()
				var critter: Node3D = _resource_pick(farm_interrupt)
				if critter != null and is_instance_valid(critter):
					var critter_d := body.global_position.distance_to(critter.global_position)
					var farm_d := body.global_position.distance_to(_farm_target.global_position)
					if critter_d < farm_d and (_must_have_missing(body) or critter_d < farm_d - 8.0):
						_farm_target = critter
						return critter
			return _farm_target
		_farm_target = null
	# Type choice is distance-aware, not strict order. Strict
	# order meant any critter anywhere on the map beat a tree
	# ten metres away, and the hero ran twenty seconds across
	# snow for edge rabbits with Wood still 0/4 (playtest video
	# 2026-12-13). Preference is a distance bonus by list order;
	# the interrupt type keeps strict priority only while the
	# must-have item is missing, which is what the priority was
	# for: hide first until a bandage exists, then nearest work.
	var body2: CharacterBody3D = get_parent()
	if farm_interrupt != "" and _must_have_missing(body2):
		var urgent: Node3D = _resource_pick(farm_interrupt)
		if urgent and not _guarded_by_immobile(urgent, body2):
			_farm_target = urgent
			return urgent
	var best_node: Node3D = null
	var best_score := INF
	for i in gather_types.size():
		var node: Node3D = _resource_pick(str(gather_types[i]), true)
		if node == null:
			continue
		var bonus := 12.0 if i == 0 else (6.0 if i == 1 else 3.0)
		var score := body2.global_position.distance_to(node.global_position) - bonus
		score += _tool_penalty(node, body2)
		if _guarded_by_immobile(node, body2):
			# Deprioritize, never forbid: if every tree is
			# guarded, the nearest guarded tree still wins
			# over standing still.
			score += 1000.0
		if score < best_score:
			best_score = score
			best_node = node
	if best_node:
		_farm_target = best_node
	return best_node

## Tool gate penalty: a node weak to chop or mine needs the
## matching tool kind owned. Barefist or wrong tool pays
## 10000: exhaust everything else first (Micheal
## 2026-12-13). Nothing else to farm still punches,
## must-have emergency still punches.
func _tool_penalty(node: Node3D, body: Node) -> float:
	if node == null or not is_instance_valid(node):
		return 0.0
	var nb: Node = node.get_node_or_null("Brain")
	if nb != null and str(nb.behaviour) == "flee":
		return 0.0
	var health: Node = node.get_node_or_null("Health")
	if health == null:
		return 0.0
	var mults: Dictionary = health.multipliers
	var needs_tool := false
	for kind in ["chop", "mine"]:
		if float(mults.get(kind, 0.0)) >= 1.0:
			needs_tool = true
	if not needs_tool:
		return 0.0
	if body == null or body.get("abilities") == null:
		return 10000.0
	for w in body.abilities.weapons:
		if float(mults.get(str(w.kind), 0.0)) >= 1.0:
			return 0.0
	return INF if node.has_meta("highest_tier") else 25.0  # barefist penalty, not a wall: eco-race must start

## True when the must-have item is set and the bag holds none.
func _must_have_missing(body: Node) -> bool:
	if must_have == "":
		return false
	var bag: Node = body.get_node_or_null("Inventory")
	if bag == null or not bag.has_method("count"):
		return false
	return int(bag.count(must_have)) <= 0

## The nearest resource of one type that is not blacklisted. With
## a candidate list wired, a blacklisted nearest entry is skipped
## for the next one; without it, the single pick stands or falls
## on the blacklist alone. With skip_gated, entries this body
## cannot damage at all (INF tool penalty: elder/ore without the
## tool) are also skipped, so one gated nearest tree or rock no
## longer poisons its whole gather type while a plain one stands
## behind it. If every entry is gated the type yields nothing,
## which is what the INF score already meant.
func _resource_pick(type_id: String, skip_gated := false) -> Node3D:
	if resource_candidates.is_valid():
		for node in resource_candidates.call(type_id):
			if node != null and is_instance_valid(node) and not _blacklisted(node):
				if skip_gated and _tool_penalty(node, get_parent()) == INF:
					continue
				return node
		return null
	if resource_finder.is_valid():
		var node: Node3D = resource_finder.call(type_id)
		if node and not _blacklisted(node):
			if skip_gated and _tool_penalty(node, get_parent()) == INF:
				return null
			return node
	return null

## Everything _try_craft's outcome depends on, hashed: bag
## counts, owned weapons, secondary weapon, recipe and
## priority lists, and the skill gates the recipes name
## (a level-up flipping a gate with no loot change still
## retries craft next frame).
func _craft_signature(bag: Node, body: CharacterBody3D) -> int:
	var abilities: Resource = body.get("abilities")
	var weapons: Array = abilities.weapons if abilities != null else []
	var attacker: Node = body.get_node_or_null("Attacker")
	var secondary: Resource = attacker.secondary_weapon if attacker != null else null
	var gates: Array = []
	for recipe in recipes:
		if recipe != null:
			var gate: String = str(recipe.get("requires_skill"))
			if gate != "":
				gates.append([gate, abilities != null \
					and bool(abilities.get(gate))])
	return hash([bag.counts, weapons, secondary,
		recipes.size(), craft_priority, gates])

## Craft one recipe: the first affordable one, in craft_priority
## order then recipes order, whose output the body lacks. Stacking
## a consumable waits until the body has every listed output and
## weapon. The body needs a Crafting child and an Inventory
## child, and the game sets `recipes`. must_have is not read
## here.
func _try_craft() -> void:
	var body: CharacterBody3D = get_parent()
	var crafting: Node = body.get_node_or_null("Crafting")
	var bag: Node = body.get_node_or_null("Inventory")
	if crafting == null or bag == null or recipes.is_empty():
		return
	# Exact gate, not a timer: the craft outcome only changes
	# when the bag, owned weapons, secondary slot, recipe
	# list, or a named skill gate changes. Walking every
	# recipe with ingredient checks every physics frame for
	# every Brain was pure repeat work; loot landing changes
	# the signature and crafting still fires next frame.
	var sig := _craft_signature(bag, body)
	if _craft_sig_done and sig == _craft_sig:
		return
	_craft_sig = sig
	_craft_sig_done = true
	# Walk the priority list for what the body LACKS first: has a
	# bandage, check the next thing, and the next. Ingredients are
	# saved for things it does not have yet, instead of stacking
	# more bandages while a bow goes unbuilt. Only when it has
	# everything on the list does it start over and stack
	# consumables. A weapon is only crafted once (can_craft says
	# no when owned), so weapons never enter the stacking pass.
	var craft_key := [hash(craft_priority), recipes.size(), hash(recipes)]
	var ordered: Array
	if craft_key == _craft_ordered_key and not _craft_ordered_cache.is_empty():
		ordered = _craft_ordered_cache
	else:
		ordered = []
		for id in craft_priority:
			for recipe in recipes:
				if recipe != null and str(recipe.id) == id:
					ordered.append(recipe)
		for recipe in recipes:
			if recipe != null and recipe not in ordered:
				ordered.append(recipe)
		_craft_ordered_key = craft_key
		_craft_ordered_cache = ordered
	for recipe in ordered:
		if recipe == null or not crafting.can_craft(recipe, bag, body):
			continue
		if recipe.output != null and bag.count(str(recipe.output.id)) > 0:
			continue
		crafting.craft(recipe, bag, body)
		trace("crafted " + str(recipe.id))
		return
	# Stacking only when it has EVERYTHING on the list. Lacking a
	# rope it cannot afford yet still means save the hide for the
	# rope, not spend it on another bandage.
	for recipe in ordered:
		if recipe != null and recipe.output != null and bag.count(str(recipe.output.id)) == 0:
			return
		if recipe != null and recipe.output_weapon != null:
			var owned: bool = body.abilities != null and recipe.output_weapon in body.abilities.weapons
			var attacker: Node = body.get_node_or_null("Attacker")
			if attacker != null and attacker.secondary_weapon == recipe.output_weapon:
				owned = true
			if not owned:
				return
	for recipe in ordered:
		if recipe != null and recipe.output != null and crafting.can_craft(recipe, bag, body):
			crafting.craft(recipe, bag, body)
			trace("crafted " + str(recipe.id) + " (stacking)")
			return

## Heal when hurt, by the heal policy the game supplied. The body
## needs an Inventory child carrying a policy item. Called every
## enabled frame; it only acts when health is low enough for a
## carried heal. The policy is strongest first, so the strongest
## fitting heal wins: at 40% health the 40% cooked meat (used at
## or under 60%) beats the 20% bandage, and the 80% potion stays
## saved for at or under 20%. If the chosen item has no resource
## in the bag, it returns with no fallback to a weaker heal. All
## heal items share a 1 second cooldown for all AI, including
## Auto; hearts never touch it.
func _use_heal_if_hurt() -> void:
	var body: CharacterBody3D = get_parent()
	var health: Node = body.get_node_or_null("Health")
	var bag: Node = body.get_node_or_null("Inventory")
	if health == null or bag == null:
		return
	if _heal_wait > 0.0:
		return
	var hp_frac := float(health.health) / float(health.max_health)
	var heal_id := ""
	for entry in heal_policy:
		if hp_frac <= float(entry.get("below", 0.0)) and bag.count(str(entry.get("id", ""))) > 0:
			heal_id = str(entry.get("id", ""))
			break
	if heal_id == "":
		return
	var item: Resource = bag.items.get(heal_id)
	if item == null:
		return
	if bag.remove(heal_id, 1):
		var heal_amount := float(item.get("heal"))
		var heal_pct := float(item.get("heal_percent"))
		if heal_pct > 0.0:
			heal_amount = health.max_health * heal_pct
		if heal_mult_finder.is_valid():
			var mult_v: Variant = heal_mult_finder.call()
			if (mult_v is float or mult_v is int) \
					and is_finite(float(mult_v)) \
					and float(mult_v) >= 0.0:
				heal_amount *= float(mult_v)
		var before_heal := float(health.health)
		health.health = minf(health.health + heal_amount, health.max_health)
		if float(health.health) > before_heal:
			healed.emit(float(health.health) - before_heal)
		# One second between healing items. Hearts are not items
		# and never touch this timer.
		_heal_wait = 1.0
		trace("healed with %s at HP %d%%" % [heal_id, int(100.0 * hp_frac)])

## Pick the best weapon for a fight target: kind multiplier times
## DPS, plus range bonuses (projectile favored past 3 m and 6 m,
## cut to a fifth inside 3 m; melee favored inside its reach), a
## fleeing-target penalty for slow projectiles, and a small reach
## tiebreak. A challenger must beat the weapon in hand by 15% plus
## 1 to switch. Resource tool choice is _pick_tool, not this.
func _pick_weapon(target: Node3D, distance: float, attacker: Node3D) -> void:
	var body: CharacterBody3D = get_parent()
	if body.abilities == null or attacker == null:
		return
	var weapons: Array = body.abilities.weapons
	if weapons.is_empty():
		return
	# What the target is weak to, from its Health multipliers. A kind
	# the target lists hits for full damage; anything else uses the
	# fallback, so the matching tool is worth far more than the rest.
	var multipliers := {}
	var fallback := 1.0
	var health: Node = target.get_node_or_null("Health") if is_instance_valid(target) else null
	if health:
		multipliers = health.multipliers
		fallback = float(health.default_multiplier)
	if float(multipliers.get("chop", 0.0)) >= 1.0 or float(multipliers.get("mine", 0.0)) >= 1.0:
		_pick_tool(target, attacker)
		return
	var best: Resource = attacker.weapon
	var best_score := -INF
	var current_score := -INF
	for w in weapons:
		var reach: float = w.reach
		var kind_mult: float = float(multipliers.get(w.kind, fallback))
		# DPS is the score, not raw damage: raw damage meant the axe
		# (10) always beat the wooden sword (8) and the bow (12)
		# always beat the blowgun (4), so two crafted weapons were
		# never pulled out. By DPS the dagger and blowgun win their
		# ranges and the sword is competitive.
		var dps := float(w.get("damage")) / maxf(float(w.get("cooldown")), 0.05)
		var score := kind_mult * dps
		if w.mode == "projectile":
			# A ranged weapon is best when the target is far, and poor
			# when it is right on top of the body.
			score += 25.0 if distance > 6.0 else (12.0 if distance > 3.0 else 0.0)
			if distance <= 3.0:
				score *= 0.2
			# A fleeing target weaves. A body whose abilities lack
			# predicts_shots (the player file, so Auto too) does not
			# lead shots, so a slow projectile almost never lands
			# on a rabbit; foe files carry predicts_shots and do
			# lead. Rapid fire is the exception either way: volume
			# beats aim, which is why the blowgun stays good
			# against the serpentine.
			var tb: Node = target.get_node_or_null("Brain") if is_instance_valid(target) else null
			if tb != null and str(tb.behaviour) == "flee" and float(w.get("cooldown")) > 0.25:
				score *= 0.05
		else:
			# A melee weapon is best when the target is in reach.
			score += 10.0 if distance <= reach else (5.0 if distance <= reach * 2.0 else -15.0)
		# Prefer a longer reach among equals, so a bow beats a sling at range.
		score += reach * 0.1
		if bool(w.get("preferred")):
			score += 20.0
		if w == attacker.weapon:
			current_score = score
		if score > best_score:
			best_score = score
			best = w
	# Hysteresis: a challenger must beat the weapon in hand by a
	# clear margin, or a target hovering near the 3 m / 6 m range
	# thresholds flips the weapon every frame.
	if best != null and best != attacker.weapon and best_score > current_score * 1.15 + 1.0:
		attacker.weapon = best

## Low on health (below 35%): dash toward a heal pickup if there
## is one to run to, else away from the target or the foe
## finder's pick. Called through _execute on the farm, pickup,
## search, escape, and main intents; a bare unstick intent
## returns before it, so that frame skips the dash. The Motor
## enforces the dash cooldown, so calling it every frame is safe:
## it just no-ops while the dash is cooling down.
func _dash_low_hp(body: CharacterBody3D) -> void:
	if not body.has_method("dash"):
		return
	var health: Node = body.get_node_or_null("Health")
	if health == null:
		return
	if float(health.health) >= float(health.max_health) * 0.35:
		return
	var heal: Node3D = _nearest_heal_pickup(body)
	if heal:
		var to_heal: Vector3 = heal.global_position - body.global_position
		to_heal.y = 0.0
		if to_heal.length() > 0.1:
			body.dash(to_heal.normalized())
		return
	var foe: Node3D = target if is_instance_valid(target) else null
	if foe == null and target_finder.is_valid():
		foe = target_finder.call()
	if foe != null and is_instance_valid(foe):
		var away := body.global_position - foe.global_position
		away.y = 0.0
		if away.length() > 0.1:
			body.dash(away.normalized())

## The nearest pickup that heals on pickup (a heart), strictly
## inside 30 m and not blacklisted. Low on health, this is what
## the Brain retargets for: a heal it can walk to, instead of a
## fight it cannot win hurt.
func _pickup_collectable(body: CharacterBody3D, pickup: Node3D) -> bool:
	if pickup == null or not is_instance_valid(pickup):
		return false
	var item: Variant = pickup.get("item")
	if item != null and bool(item.get("heal_on_pickup")):
		return true
	var inv: Node = body.get_node_or_null("Inventory")
	if inv == null or item == null:
		return true
	if inv.has_method("can_fit"):
		return bool(inv.can_fit(item, 1))
	return true

## Nearest pickup through the game finder, cached on the think
## interval. The finder walks every pickup; calling it twice a
## frame per Brain (early loot check plus the pickup branch)
## was pure repeat work between scans. A cached drop that was
## collected or freed reads as no drop until the next scan.
func _nearest_pickup_cached() -> Node3D:
	if _clock < _pickup_scan_at:
		return _pickup_cached if is_instance_valid(_pickup_cached) and _pickup_cached.visible else null
	_pickup_scan_at = _clock + think_interval + float(abs(hash(_home)) % 100) * 0.001
	_pickup_cached = pickup_finder.call() if pickup_finder.is_valid() else null
	return _pickup_cached

func _nearest_heal_pickup(body: CharacterBody3D) -> Node3D:
	if _clock < _heal_scan_at:
		return _heal_cached if is_instance_valid(_heal_cached) and _heal_cached.visible and not _blacklisted(_heal_cached) else null
	_heal_scan_at = _clock + think_interval + float(abs(hash(_home)) % 100) * 0.001
	var best: Node3D = null
	var best_d := 30.0
	for n in get_tree().get_nodes_in_group("pickups"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		if _blacklisted(n):
			continue
		var item: Resource = n.get("item")
		if item == null or not bool(item.get("heal_on_pickup")):
			continue
		var d: float = (n as Node3D).global_position.distance_to(body.global_position)
		if d < best_d:
			best_d = d
			best = n
	_heal_cached = best
	return best

## True when this body's team is in `chase_dash_teams` (the game
## sets the player team). It gates both the hunt chase dash and
## the farm dash-close on fleeing prey; the name is historical,
## the check is team membership, not hero identity.
func _is_hero(body: CharacterBody3D) -> bool:
	var health: Node = body.get_node_or_null("Health")
	return health != null and String(health.get("team")) in chase_dash_teams

## True when the node carries the game's "immobile" meta: it cannot
## chase, so a body with no ranged weapon farms first instead of
## rushing it. The game sets the meta; the Brain names no foe type.
func _is_immobile(node: Node) -> bool:
	return bool(node.get_meta("immobile", false))

## True when a farm node sits inside a visible, living, other-team
## immobile enemy's range (a turret guarding the trees) and this
## body cannot answer at range. Farming there is walking into a
## one-shot. The range is the guard's weapon reach plus 1 m, or
## 14 m with no weapon. It only deprioritizes or re-picks the
## node; a guarded node can still win when nothing else exists.
func _guarded_by_immobile(node: Node3D, body: CharacterBody3D) -> bool:
	if _has_ranged_weapon(body):
		return false
	var my_health: Node = body.get_node_or_null("Health")
	var my_team := str(my_health.team) if my_health else ""
	# Distance is checked before any child lookup: no weapon
	# in the data reaches past 20 m, so a guard farther than
	# 24 m cannot guard, and most targets are farther.
	for other in get_tree().get_nodes_in_group("targets"):
		if other == body or not is_instance_valid(other) or not (other is Node3D):
			continue
		if not other.visible:
			continue
		if node.global_position.distance_squared_to(other.global_position) > 576.0:
			continue
		var immobile := _is_immobile(other)
		if not immobile and _readiness >= 0.6:
			continue
		var oh: Node = other.get_node_or_null("Health")
		if oh == null or float(oh.health) <= 0.0 or str(oh.team) == my_team:
			continue
		var reach := 14.0 if immobile else 6.0
		var attacker: Node = other.get_node_or_null("Attacker")
		if attacker != null and attacker.weapon != null:
			reach = float(attacker.weapon.reach) + 1.0
		if node.global_position.distance_squared_to(other.global_position) <= reach * reach:
			return true
	return false

## True when the node has a Brain in flee behaviour: farm prey
## for the dash-close and tool-penalty exemptions.
func _is_prey(node: Node) -> bool:
	var nb: Node = node.get_node_or_null("Brain") if node != null and is_instance_valid(node) else null
	return nb != null and str(nb.behaviour) == "flee"

## True when the body carries any projectile-mode weapon: the
## thing that lets it fight a turret at range instead of rushing
## it.
func _has_ranged_weapon(body: CharacterBody3D) -> bool:
	if body.abilities == null:
		return false
	for w in body.abilities.weapons:
		if String(w.get("mode")) == "projectile":
			return true
	return false

## Whether the body has only fists: no crafted weapon yet. An unarmed
## body farms for a weapon before it engages, the same as the player
## does, instead of rushing a fight with bare hands while wood and
## stone are right there.
func _is_unarmed(body: CharacterBody3D) -> bool:
	if body.abilities == null:
		return true
	for w in body.abilities.weapons:
		if not bool(w.get("natural")):
			return false
	return true

## Pick the best tool for a resource: kind multiplier times DPS,
## no range term, so a bow never out-ranges the axe for a tree.
## The axe wins wood and the pickaxe stone at any distance; the
## body walks to the resource and swings in reach. Projectiles
## are excluded outright for every resource, herbs included:
## no projectile farms anything (Micheal).
func _pick_tool(target: Node3D, attacker: Node3D) -> void:
	var body: CharacterBody3D = get_parent()
	if body.abilities == null or attacker == null:
		return
	var weapons: Array = body.abilities.weapons
	if weapons.is_empty():
		return
	var multipliers := {}
	var fallback := 1.0
	var health: Node = target.get_node_or_null("Health") if is_instance_valid(target) else null
	if health:
		multipliers = health.multipliers
		fallback = float(health.default_multiplier)
	var best: Resource = attacker.weapon
	var best_score := -INF
	# A node weak to chop/mine with no matching tool owned:
	# melee or fists, never a projectile. Blowgun DPS beat
	# fists on paper and Auto shot trees (Micheal 2026-12-13).
	var needs_tool := float(multipliers.get("chop", 0.0)) >= 1.0 or float(multipliers.get("mine", 0.0)) >= 1.0
	var has_tool := false
	for w0 in weapons:
		if str(w0.get("mode")) != "projectile" and float(multipliers.get(w0.kind, 0.0)) >= 1.0:
			has_tool = true
	if needs_tool and attacker.secondary_weapon != null and str(attacker.secondary_weapon.get("mode")) != "projectile" and float(multipliers.get(attacker.secondary_weapon.kind, 0.0)) >= 1.0:
		attacker.weapon = attacker.secondary_weapon
		return
	for w in weapons:
		if str(w.get("mode")) == "projectile":
			continue
		if needs_tool and has_tool and float(multipliers.get(w.kind, 0.0)) < 1.0:
			continue
		var kind_mult: float = float(multipliers.get(w.kind, fallback))
		# Kind times DPS: the axe still wins the tree outright
		# (chop 1.0), and fast weapons beat slow ones of a kind.
		var dps := float(w.get("damage")) / maxf(float(w.get("cooldown")), 0.05)
		var score := kind_mult * dps * (3.0 if kind_mult >= 1.0 and needs_tool else 1.0)
		if score > best_score:
			best_score = score
			best = w
	if best != null and best != attacker.weapon:
		attacker.weapon = best

## Use the secondary weapon. It fires when the primary is on
## cooldown and the secondary is ready, at any distance the
## caller allowed (inside primary reach, or inside secondary
## reach on the at-range call), or when the target is inside 40%
## of secondary reach. secondary_cooldown_scale stretches the
## wait between shots; the kiting secondary call bypasses this
## function and its scale.
func _use_secondary(target: Node3D, distance: float, attacker: Node3D) -> void:
	if attacker == null or attacker.secondary_weapon == null:
		return
	if target != null and target.has_meta("resource_kind") and str(attacker.secondary_weapon.get("mode")) == "projectile":
		return
	if not attacker.ready_to_attack_secondary():
		return
	# The secondary's cooldown is scaled for this Brain: the hero's
	# Auto Brain waits 3x the weapon's cooldown between heavy hits, so
	# it spends the secondary sparingly and intelligently instead of
	# firing it every chance it gets.
	var wait := float(attacker.secondary_weapon.cooldown) * secondary_cooldown_scale
	if _clock - _last_secondary_at < wait:
		return
	var use := false
	if not attacker.ready_to_attack():
		# The primary is cooling down: spend the secondary instead of
		# standing there waiting.
		use = true
	elif distance < attacker.secondary_weapon.reach * 0.4:
		# Close enough that the heavy hit is worth it.
		use = true
	if use:
		_last_secondary_at = _clock
		attacker.attack_secondary(attacker.lead(_aim_point(attacker, target, attacker.secondary_weapon), attacker.secondary_weapon))

## The target attacked. Inside 6 m, sidestep when the stacked
## dash chance roll passes; when dash() refuses, jump if can_jump
## allows. Disabled Brains and a dead or freed target skip it.
func _on_target_attacked(_weapon: Resource) -> void:
	var body: CharacterBody3D = get_parent()
	if not enabled or not is_instance_valid(target):
		return
	if body.global_position.distance_to(target.global_position) > 6.0:
		return
	var chance := 0.0
	if body.abilities:
		chance = float(body.abilities.get("dash_chance"))
	# The auto dash chance and the dash bonus stack on top, so a body
	# can dash a little even with no dash chance in its abilities, and
	# a skill or a level-up can raise it.
	chance = minf(chance + auto_dash_chance + dash_bonus, 1.0)
	if chance <= 0.0 or _rng.randf() >= chance:
		return
	var away := body.global_position - target.global_position
	away.y = 0.0
	if away.length() < 0.1:
		away = body.facing
	var side_dir := Vector3(-away.z, 0, away.x).normalized()
	if _rng.randf() < 0.5:
		side_dir = -side_dir
	if not body.dash(side_dir):
		if body.abilities == null or bool(body.abilities.get("can_jump")):
			body.press_jump()

## An escape direction that tries not to run into a wall:
## straight away when clear, else the first clear rotation among
## 50, -50, 100, -100, 150, and -150 degrees, with no check that
## it still gains distance. When every rotation is blocked it
## returns straight away, into the wall. Fleeing, kiting, and
## break-off share it.
func _escape_vector(body: CharacterBody3D, away_full: Vector3) -> Vector3:
	var away := Vector3(away_full.x, 0, away_full.z).normalized()
	if absf(body.global_position.x) > 44.0 and signf(away.x) == signf(body.global_position.x):
		away.x = -signf(body.global_position.x) * 0.7
	if absf(body.global_position.z) > 44.0 and signf(away.z) == signf(body.global_position.z):
		away.z = -signf(body.global_position.z) * 0.7
	away = away.normalized()
	if away.length_squared() > 0.001 and _blocked(body, away):
		for angle in [50.0, -50.0, 100.0, -100.0, 150.0, -150.0]:
			var rotated := away.rotated(Vector3.UP, deg_to_rad(angle))
			if not _blocked(body, rotated):
				return rotated * away_full.length()
	return away * away_full.length()

## Something solid 0.5 m below the body origin, 1 m ahead, that
## we should hop. Climbable walls are left to the motor when the
## body can climb.
func _blocked(body: CharacterBody3D, direction: Vector3) -> bool:
	var from := body.global_position + Vector3.DOWN * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 1.0, 1, [body.get_rid()])
	var found := body.get_world_3d().direct_space_state.intersect_ray(query)
	# Slope faces up to the rival motor max (75 deg,
	# normal.y about 0.26) are walkable, not hop walls
	# (Micheal 2026-12-20 08:57 hopping Acts 3/4): the
	# old 0.5 gate hopped at every 60-degree face.
	if not found or absf(found.normal.y) > 0.25:
		return false
	var may_climb: bool = body.abilities == null or body.abilities.can_climb
	return not (may_climb and found.collider.is_in_group("climbable"))

## True when the wall straight ahead is climbable and has no
## overhang lip above, so the body should push into it and climb
## instead of jumping at it or stepping away. The ray starts
## 0.5 m below the body origin and reaches 1 m; the Motor's own
## wall check starts at the origin and reaches 0.75 m, so the
## two do not sample the same line.
func _climbable_ahead(body: CharacterBody3D, direction: Vector3) -> bool:
	var from := body.global_position + Vector3.DOWN * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from + direction.normalized() * 1.0, 1, [body.get_rid()])
	var found := body.get_world_3d().direct_space_state.intersect_ray(query)
	if not found:
		return false
	if not found.collider.is_in_group("climbable"):
		return false
	# Overhang lip above: climb cannot clear, unstick must
	# fire instead of pushing into edge forever.
	var up_from := body.global_position + Vector3.UP * 1.5
	var up_query := PhysicsRayQueryParameters3D.create(up_from, up_from + direction * 1.2 + Vector3.UP * 2.5, 1, [body.get_rid()])
	var up_found := body.get_world_3d().direct_space_state.intersect_ray(up_query)
	return up_found.is_empty() or up_found.normal.y >= -0.3

## True when a ray 1.8 m above the body origin, 1 m ahead, hits
## nothing: the obstacle ahead is below that line and the jump
## is assumed to clear it. A hit means the wall runs past the
## line and no jump clears it, so the Brain lets nav route
## around instead of jumping at it forever.
func _jumpable(body: CharacterBody3D, direction: Vector3) -> bool:
	var from := body.global_position + Vector3.UP * 1.8
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 1.0, 1, [body.get_rid()])
	var found := body.get_world_3d().direct_space_state.intersect_ray(query)
	return not found

## True when a ray from 0.5 m above the body origin straight up
## 1.2 m hits something. The Brain crouches under it, including
## while disabled, not only when the way ahead is low.
func _low_ceiling(body: CharacterBody3D) -> bool:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var from := body.global_position + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 1.2, 1, [body.get_rid()])
	return not space.intersect_ray(query).is_empty()

## True when the way ahead is low: a ray 1.5 m above the body
## origin hits 1 m ahead, but a ray at 0.9 m is clear. The body
## crouches to go under it while moving. When the high ray is
## clear, or the body stops, it stands back up unless a ceiling
## holds it down.
func _needs_crouch(body: CharacterBody3D, direction: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var dir := Vector3(direction.x, 0, direction.z)
	if dir.length() < 0.1:
		dir = body.facing
	dir = dir.normalized()
	var high := body.global_position + Vector3.UP * 1.5
	var q_high := PhysicsRayQueryParameters3D.create(high, high + dir * 1.6, 1, [body.get_rid()])
	var hit_high := space.intersect_ray(q_high)
	if hit_high.is_empty():
		return false
	var low := body.global_position + Vector3.UP * 0.9
	var q_low := PhysicsRayQueryParameters3D.create(low, low + dir * 1.6, 1, [body.get_rid()])
	var hit_low := space.intersect_ray(q_low)
	if hit_low.is_empty():
		return true
	return high.distance_to(hit_high.position) + 0.25 < low.distance_to(hit_low.position)

## A world-space direction as the move_input the motor expects. The
## motor rotates move_input by view_yaw, so the Brain has to un-rotate
## its world direction first, or the body walks the wrong way whenever
## the player looks around with the right finger.
func _to_move_input(body: CharacterBody3D, world_dir: Vector3, pace: float) -> Vector2:
	var yaw: float = float(body.get("view_yaw")) if body.get("view_yaw") != null else 0.0
	var cam_dir := world_dir.rotated(Vector3.UP, -yaw)
	return Vector2(cam_dir.x, cam_dir.z) * pace

## Where to steer to catch a moving target: its position plus
## its smoothed velocity scaled by the time it takes this body
## to reach it, capped at one second of lead. Pure pursuit
## trails a fleeing critter in circles; intercepting cuts the
## corner. Speeds are not equal: fleeing bodies get a speed
## scale above base, so interception is not a guaranteed catch.
func _intercept_point(body: CharacterBody3D, target: Node3D) -> Vector3:
	var to_target: Vector3 = target.global_position - body.global_position
	var dist := to_target.length()
	var my_speed := 6.0
	if body.get("speed_scale") != null and body.get("feel") != null:
		my_speed = float(body.feel.run_speed) * float(body.speed_scale)
	var target_vel := Vector3.ZERO
	if target.get("velocity") != null:
		target_vel = target.velocity
	# Smoothed velocity estimate: raw velocity spikes on dash,
	# knockback, and wall slides, and prediction off a spike
	# overshoots. The estimate follows the trend, not the noise.
	if _vel_target != target:
		_vel_target = target
		_vel_est = target_vel
		_vel_at = _clock
	elif _vel_at != _clock:
		# Once per frame: the intercept is asked for twice in a
		# frame (steering and nav), and smoothing on both calls
		# doubled the lerp and made prediction chase spikes.
		_vel_at = _clock
		_vel_est = _vel_est.lerp(target_vel, 0.25)
	var lead := minf(dist / maxf(my_speed, 0.1), 1.0)
	return target.global_position + Vector3(_vel_est.x, 0, _vel_est.z) * lead

## Where a predicting body aims a projectile: where the target
## will be when the shot arrives, not where it is now. Who
## predicts is an ability flag (predicts_shots), not a team
## check: foe ability files carry it, the player file does not,
## so Auto aims at the current position and a game can hand the
## flag to anyone. Melee never predicts, because a swing is
## instant. Horizontal velocity only, because a jump is a guess
## and a dash is the counterplay.
func _aim_point(attacker: Node3D, target: Node3D, weapon: Resource) -> Vector3:
	if weapon == null or str(weapon.get("mode")) != "projectile":
		return target.global_position
	var shooter: Node = attacker.get_parent()
	var shooter_abilities: Resource = shooter.get("abilities") if shooter else null
	if shooter_abilities == null or not bool(shooter_abilities.get("predicts_shots")):
		return target.global_position
	var target_vel := Vector3.ZERO
	if target.get("velocity") != null:
		target_vel = target.velocity
	var dist := target.global_position.distance_to(attacker.global_position)
	var flight := dist / maxf(float(weapon.get("speed")), 0.1)
	return target.global_position + Vector3(target_vel.x, 0, target_vel.z) * flight

## How far this body can see a target. A crouched target drops
## the range to a quarter of sight; a crouched target with the
## ambush ability is capped at min(quarter sight, 8 m), which
## only binds when sight exceeds 32 m. A target without a
## crouching flag counts as standing. This is range only; line
## of sight is _can_see.
func _sight_range_for(target: Node3D) -> float:
	var th: Node = target.get_node_or_null("Health") if target != null else null
	if th != null and (str(th.team) in spared_teams or str(th.team) in no_roll_teams):
		var base := sight * night_sight_factor
		if "crouching" in target and bool(target.get("crouching")):
			var ab2: Resource = target.get("abilities")
			if ab2 != null and bool(ab2.get("ambush")):
				return minf(base * 0.25, 8.0)
			return base * 0.25
		return base
	if target != null and "crouching" in target and bool(target.get("crouching")):
		var ab: Resource = target.get("abilities")
		if ab != null and bool(ab.get("ambush")):
			return minf(sight * 0.25, 8.0)
		return sight * 0.25
	return sight

## True when this body can see the target. When the game wired
## a line-of-sight callable, that decides; when it did not, this
## returns true unconditionally, with no range or wall check.
func _can_see(target: Variant) -> bool:
	if not is_instance_valid(target):
		return false
	if not sees_finder.is_valid():
		return true
	return bool(sees_finder.call(target))


## Ballistics L17: dash-dodge incoming projectiles.
func _dash_projectile(body: CharacterBody3D) -> void:
	if body.abilities == null or float(body.abilities.get("projectile_speed_scale")) <= 1.0 or not body.has_method("dash"):
		return
	for shot in get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(shot) and shot.global_position.distance_to(body.global_position) < 3.0:
			var side := Vector3(-body.facing.z, 0, body.facing.x)
			body.dash(side)
			return
