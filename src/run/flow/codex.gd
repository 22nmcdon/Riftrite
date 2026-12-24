class_name Codex
extends RefCounted
## What the player has met and won over every run (docs/plans/phases/
## finish-plan.md, F-6; docs/plans/design/rebuild-run.md, section 11), in
## user://codex.json: ids by kind, the hardest difficulty won, and a short
## history of runs. It opens difficulties and remembers; it never makes a
## hero stronger (CLAUDE.md, rule 5).

const PATH: String = "user://codex.json"
## The kinds of thing it keeps, each a list of ids: paths transformed into,
## apexes reached, duo bonds woken, relics and items held, enemies fought,
## and the specializations and enemy upgrades met.
const KINDS: Array[String] = ["paths", "apexes", "bonds", "relics", "items", "enemies", "specializations", "upgrades"]
## How many finished runs the history keeps, the newest first.
const HISTORY: int = 40

var path: String = PATH
var met: Dictionary[String, Array] = {}
## The hardest difficulty won (-1: none yet).
var won_tier: int = -1
## Finished runs, newest first: {"seed", "tier", "act", "day", "floor",
## "won", "heroes": [{"id", "path", "apex"}], "relics", "fights"}.
var runs: Array[Dictionary] = []


## The Codex in `file` (an empty one if there's none, or it won't parse).
static func open(file: String = PATH) -> Codex:
	var codex := Codex.new()
	codex.path = file
	for kind: String in KINDS:
		codex.met[kind] = []
	var data: Variant = JsonFile.read(file)
	if data is Dictionary:
		for kind: String in KINDS:
			var ids: Variant = (data as Dictionary).get(kind, [])
			if ids is Array:
				for id: Variant in ids:
					codex._add(kind, str(id))
		codex.won_tier = int((data as Dictionary).get("won_tier", -1))
		var kept: Variant = (data as Dictionary).get("runs", [])
		if kept is Array:
			for run: Variant in kept:
				if run is Dictionary:
					codex.runs.append(run)
	return codex


func has(kind: String, id: String) -> bool:
	return (met[kind] as Array).has(id)


## The hardest difficulty that may be chosen: the one after the hardest won.
func open_tier(run: RunContent) -> int:
	return clampi(won_tier + 1, 0, maxi(run.tiers.size() - 1, 0))


## Notes everything `state` shows that's new, and a finished run in the
## history; writes the file if anything changed. Returns the difficulty this
## opened (0: none).
func note(run: RunContent, state: RunState) -> int:
	var changed: bool = false
	for hero: RunState.Hero in state.heroes:
		if hero.transformed:
			changed = _add("paths", hero.path) or changed
		if hero.apex_earned:
			changed = _add("apexes", hero.apex) or changed
	for id: String in state.bonds_found:
		changed = _add("bonds", id) or changed
	for id: String in state.relics:
		changed = _add("relics", id) or changed
	for id: String in state.item_ranks:
		changed = _add("items", id) or changed
	if not state.fought.is_empty():
		var last: RunState.Fought = state.fought.back()
		if run.content.encounters.has(last.encounter) and last.seconds > 0:
			for placed: EncounterDef.Placed in run.content.encounters[last.encounter].enemies:
				changed = _add("enemies", placed.enemy) or changed
	# A fight chosen is a fight seen: what its enemies carried.
	if not state.chosen.is_empty():
		var index: int = state.today().find(state.chosen)
		if index >= 0 and index < state.today_specs.size():
			for id: Variant in state.today_specs[index]:
				if not str(id).is_empty():
					changed = _add("specializations", str(id)) or changed
		if index >= 0 and index < state.today_upgrades.size():
			for id: Variant in state.today_upgrades[index]:
				changed = _add("upgrades", str(id)) or changed
	var opened: int = 0
	if Codex.beat_the_rift(run, state) and state.tier > won_tier:
		won_tier = state.tier
		changed = true
		if won_tier + 1 < run.tiers.size():
			opened = won_tier + 1
	if state.phase == RunState.Phase.ENDED and not _is_noted(state):
		runs.push_front(_entry(run, state))
		runs.resize(mini(runs.size(), HISTORY))
		changed = true
	if changed:
		save()
	return opened


## Whether this run has beaten the last act: won, waiting at the choice after
## it, or gone deeper from it.
static func beat_the_rift(run: RunContent, state: RunState) -> bool:
	return state.act >= run.acts.size() and (state.outcome == RunState.Outcome.WON or state.phase == RunState.Phase.CHOICE or state.endless)


## A run already in the history isn't noted twice (its end screen reopened).
func _is_noted(state: RunState) -> bool:
	return not runs.is_empty() and int(runs[0].get("seed", -1)) == state.seed_value and int(runs[0].get("fights", -1)) == state.fought.size()


func _entry(run: RunContent, state: RunState) -> Dictionary:
	var heroes: Array[Dictionary] = []
	for hero: RunState.Hero in state.heroes:
		heroes.append({"id": hero.id, "path": hero.path if hero.transformed else "", "apex": hero.apex if hero.apex_earned else ""})
	return {"seed": state.seed_value, "tier": state.tier, "act": state.act, "day": state.day, "floor": run.floor_of(state, state.day),
		"won": Codex.beat_the_rift(run, state), "heroes": heroes, "relics": state.relics.size(), "fights": state.fought.size()}


func save() -> void:
	var data: Dictionary = {"won_tier": won_tier, "runs": runs}
	for kind: String in KINDS:
		data[kind] = met[kind]
	JsonFile.write(path, data)


func _add(kind: String, id: String) -> bool:
	if id.is_empty() or has(kind, id):
		return false
	(met[kind] as Array).append(id)
	return true
