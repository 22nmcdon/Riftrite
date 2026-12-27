class_name FightStory
extends RefCounted
## Why a fight was lost, in a few sentences for the player
## (docs/plans/tuning/fun-pass.md): how close it was, which enemy did the
## most of the damage and with what, and who fell first and to whom. Read
## from the fight as it ended and its log; it never changes either.


## The story of `sim`'s lost fight, a sentence a line ([]: it wasn't lost).
## `names`: display names by unit id.
static func of_loss(sim: CombatSim, names: Dictionary[String, String]) -> Array[String]:
	var lines: Array[String] = []
	if sim.outcome != FightResult.Outcome.DEFEAT:
		return lines
	lines.append(_closeness(sim))
	var team: Array[String] = []
	for hero: UnitSetup in sim.setup.heroes:
		team.append(hero.id)
	# What each enemy kind did to the heroes, and each of its abilities, in
	# the order they first did any.
	var by_kind: Dictionary[String, int] = {}
	var by_ability: Dictionary[String, int] = {}
	var total: int = 0
	var first_fall: LogEntry = null
	var last_hit: Dictionary[String, LogEntry] = {}
	for entry: LogEntry in sim.combat_log.entries:
		if not team.has(entry.target):
			continue
		if entry.kind == LogEntry.Kind.DEATH and first_fall == null:
			first_fall = entry
		if not [LogEntry.Kind.DAMAGE, LogEntry.Kind.STATUS_DAMAGE, LogEntry.Kind.COLLAPSE].has(entry.kind):
			continue
		total += entry.amount
		if first_fall == null:
			last_hit[entry.target] = entry
		var kind: String = _kind(sim, entry)
		by_kind[kind] = by_kind.get(kind, 0) + entry.amount
		var ability: String = "%s|%s" % [kind, _with(entry)]
		by_ability[ability] = by_ability.get(ability, 0) + entry.amount
	if total > 0:
		var worst: String = _most(by_kind)
		var its: Dictionary[String, int] = {}
		for key: String in by_ability:
			if key.get_slice("|", 0) == worst:
				its[key.get_slice("|", 1)] = by_ability[key]
		@warning_ignore("integer_division")
		var share: int = 100 * by_kind[worst] / total
		if worst == LogEntry.COLLAPSE_SOURCE:
			lines.append("Rift Collapse dealt %d%% of the damage you took: the fight ran too long." % share)
		else:
			lines.append("%s dealt %d%% of the damage you took, mostly with %s." % [_kind_name(sim, worst), share, _most(its)])
	if first_fall != null and last_hit.has(first_fall.target):
		var blow: LogEntry = last_hit[first_fall.target]
		var to: String = "Rift Collapse" if blow.kind == LogEntry.Kind.COLLAPSE else ("%s's %s" % [names.get(blow.source_unit, blow.source_unit), _with(blow)] if not blow.source_unit.is_empty() else _with(blow))
		@warning_ignore("integer_division")
		lines.append("%s fell first, at %ds, to %s." % [names.get(first_fall.target, first_fall.target), first_fall.tick / FixedMath.TICKS_PER_SECOND, to])
	return lines


## How much of the enemies' HP was left.
static func _closeness(sim: CombatSim) -> String:
	var left: int = 0
	var most: int = 0
	for unit: UnitState in sim.units:
		if unit.side == EffectSource.Team.ENEMIES:
			most += unit.max_hp
			left += unit.hp if unit.alive else 0
	@warning_ignore("integer_division")
	var pct: int = 100 * left / maxi(most, 1)
	if pct <= 15:
		return "So close: the enemies had %d%% of their HP left." % maxi(pct, 1)
	return "The enemies had %d%% of their HP left." % pct


## The enemy kind an entry's damage came from: its unit's kit id, the
## collapse, or the source's own name.
static func _kind(sim: CombatSim, entry: LogEntry) -> String:
	if entry.kind == LogEntry.Kind.COLLAPSE:
		return LogEntry.COLLAPSE_SOURCE
	var unit: UnitState = sim.unit_by_id(entry.source_unit)
	return unit.def.id if unit != null else _with(entry)


static func _kind_name(sim: CombatSim, kind: String) -> String:
	var count: int = 0
	var found: String = ""
	# A boss goes by its name, and some names have their own "The".
	var named: bool = false
	for unit: UnitState in sim.units:
		if unit.def.id == kind and unit.side == EffectSource.Team.ENEMIES:
			count += 1
			found = unit.def.name
			named = unit.def.rank == "boss" or found.begins_with("The ")
	if found.is_empty():
		return kind
	if named and count == 1:
		return found
	return "The %d %s%s" % [count, found, "es" if found.ends_with("ch") or found.ends_with("s") else "s"] if count > 1 else ("The " + found if not found.contains(" of ") and count == 1 else found)


static func _with(entry: LogEntry) -> String:
	if entry.kind == LogEntry.Kind.STATUS_DAMAGE and not entry.status_name.is_empty():
		return entry.status_name
	return entry.source_ability_name if not entry.source_ability_name.is_empty() else entry.source_ability


## The key with the most (the first of a tie).
static func _most(amounts: Dictionary[String, int]) -> String:
	var best: String = ""
	for key: String in amounts:
		if best.is_empty() or amounts[key] > amounts[best]:
			best = key
	return best
