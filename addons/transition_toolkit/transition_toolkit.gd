extends RefCounted
## Transition orchestration toolkit (modular extraction,
## 2026-12-18): the 5s act-transition queue, countdown,
## build-budget drivers, actor freeze, and reveal gate,
## moved verbatim from main.gd, no behavior change. The
## chunked build state machines themselves (setup,
## structures, resources, spires, actors) stay with the
## caller; they arrive as step hooks keyed by queue name.
##
## State in/out (caller syncs its vars around the tick):
##   stage (int, -1 idle), left (float countdown),
##   queue (Array of step names, shared by reference),
##   pending_act (int).
## Hooks in, all optional, missing hooks render inert:
##   setup / terrain / structures / resources / spires /
##   actors / textures / cleanup () -> bool done,
##   on_tick(left) every transition tick after dispatch,
##   on_reveal() once, when countdown and queue both end.
## A step with no hook pops instead of wedging the queue.
## No autoload, no reach into game data or main state.
## Remove the caller's preload and thin dispatch to
## uninstall; transitions stop ticking.

const COUNTDOWN_SECONDS := 5.0
## Real wall-clock 5s (Micheal 2026-12-19): the timer is
## not process-gated. A build hitch eats countdown time
## exactly like real time does; reveal waits for BOTH
## the timer done AND the build queue empty, so a long
## build holds at 1 instead of revealing half-built,
## and a fast build never stretches the 5s.
## Chunked build steps run on this budget per tick, so
## the countdown label redraws between slices and no
## single tick freezes it (measured worst steps before
## chunking: spires+overlay 143 ms, resources 109 ms,
## setup 81 ms, structures ~73 ms, actors ~29 ms).
const BUILD_BUDGET_MS := 8
const TERRAIN_BUDGET_MS := 10
const STEP_NAMES := ["setup", "terrain", "structures",
	"resources", "spires", "actors", "textures", "cleanup"]


static func _hook(hooks: Dictionary, key: String) -> Callable:
	var value: Variant = hooks.get(key, null)
	return value if value is Callable else Callable()


## Fresh transition state for one act change: stage
## armed, countdown full, queue in build order.
static func begin(next_act: int) -> Dictionary:
	return {"stage": 0, "left": COUNTDOWN_SECONDS,
		"pending_act": next_act, "queue": STEP_NAMES.duplicate()}


## Countdown label text: holds at 1 while a long build
## finishes instead of skipping numbers or showing 0.
static func countdown_text(left: float) -> String:
	return str(maxi(1, int(ceil(left))))


## Transition driver: steps until the build budget is
## spent, always at least one step so the queue cannot
## wedge. True when the step reports done.
static func budgeted(step: Callable,
		budget_ms: int = BUILD_BUDGET_MS) -> bool:
	if not step.is_valid():
		return true
	var deadline := Time.get_ticks_msec() + budget_ms
	while true:
		if bool(step.call()):
			return true
		if Time.get_ticks_msec() >= deadline:
			return false
	return false


## Terrain rows driver: slices until the budget is
## spent, deadline checked before each slice.
static func terrain_budgeted(step: Callable,
		budget_ms: int = TERRAIN_BUDGET_MS) -> bool:
	if not step.is_valid():
		return true
	var deadline := Time.get_ticks_msec() + budget_ms
	var done := false
	while not done and Time.get_ticks_msec() < deadline:
		done = bool(step.call())
	return done


## Bodies built during the transition stay frozen behind
## the cover until reveal re-enables them.
static func freeze_bodies(bodies: Array) -> void:
	for body in bodies:
		if not is_instance_valid(body):
			continue
		body.velocity = Vector3.ZERO
		body.collision_layer = 0
		body.collision_mask = 0
		body.process_mode = Node.PROCESS_MODE_DISABLED
		var brain: Variant = body.get("brain")
		if brain != null:
			brain.enabled = false


## Reveal counterpart for one frozen body: pausable
## again, physics on, collision restored to the
## caller's layers. Brain/visibility stay caller-owned.
static func thaw_body(body: Node, layer: int,
		mask: int) -> void:
	if not is_instance_valid(body):
		return
	body.velocity = Vector3.ZERO
	body.collision_layer = layer
	body.collision_mask = mask
	body.process_mode = Node.PROCESS_MODE_PAUSABLE
	body.set_physics_process(true)
	body.set_process(true)


## One transition tick: countdown, one build step, then
## the reveal gate. Reveal only when the countdown
## finished AND the build queue is empty; if the build
## runs long the countdown holds at 1 (countdown_text)
## instead of revealing a half-built act. True while a
## transition owns the frame.
static func tick(delta: float, state: Dictionary,
		hooks: Dictionary) -> bool:
	if int(state.get("stage", -1)) < 0:
		return false
	state["left"] = float(state.get("left", 0.0)) - delta
	var queue: Array = state.get("queue", [])
	if not queue.is_empty():
		var step := _hook(hooks, str(queue[0]))
		if not step.is_valid() or bool(step.call()):
			queue.pop_front()
	var on_tick := _hook(hooks, "on_tick")
	if on_tick.is_valid():
		on_tick.call(float(state["left"]))
	if float(state["left"]) <= 0.0 and queue.is_empty():
		state["stage"] = -1
		var on_reveal := _hook(hooks, "on_reveal")
		if on_reveal.is_valid():
			on_reveal.call()
	return true
