class_name Signatures
extends RefCounted
## Signatures and their triggers (docs/plans/phases/rebuild-phase1-arena-sim.md,
## section 5; the data is AbilityDef and TriggerDef).
##
## In each unit's update every tick, right after its mana regen (act;
## CombatSim calls it only when something may fire: fires queued, a cast
## under way, a full bar, or a once-a-fight trigger not yet spent):
##   - mana: a full bar fires it, and the bar empties. Not while Stunned: the
##     bar waits, full. With cast_ms, the unit first stands still for the cast
##     (CAST); a Stun cancels it (CAST_CANCELLED) and the bar stays full.
##     With recover_ms (phase 8 part 6, Elixir), a full bar also waits until
##     that long after the last fire.
##   - hp_below, fight_start, at_time: once a fight, when the condition first
##     holds.
##   - count: every Nth event (Events) queues a fire for the next tick.
## Everything but mana fires even while the unit is Stunned. A signature
## picks a fresh target each time it fires; with none in reach, it waits
## (a mana bar stays full, and other fires stay queued). A hero with a
## signature_threshold tactic also waits, full, until the ally lowest on HP
## in its reach is hurt enough (Tactics.hurt_enough).
##   - would_fall runs in the deaths step instead: the first time the unit
##     would fall, it's left at 1 HP (SAVED) and the signature fires at once.
##   - ally_falls: each ally that falls (the deaths step, ally_fell) queues a
##     fire for the unit's next update.
##   - ally_fires (once): an ally's fire of the named ability (read from the
##     log with the events, ally_fired) queues a fire at that fire's target,
##     wherever it stands (the FIRE entry notes "with <ally>").
## The player's command (Commands) fires it besides, free, once a fight.
## A sigil adds (phase 5, AbilityDef):
##   - extra triggers (also): hp_below (once) and ally_falls queue fires like
##     their own kinds, free of mana, whatever the main trigger; the FIRE
##     entry notes why ("an ally fell"). Phase 8 part 3: every (a fire every
##     so often, from the fight's start but not at it; noted "again").
##   - again_on_kill (phase 8 part 4, Sentence): a fire that leaves its
##     target at 0 HP fires once more the next tick, free, at a fresh target
##     (noted "again: it killed"); that fire doesn't fire again. With none in
##     reach, it's lost.
##   - a grip (phase 8 part 4, the Garrote): each fire grips its target
##     (Grips).
##   - an echo: echo_ticks after each fire, the echo (a weaker copy, its own
##     source, "Mend (Echo)") fires at a fresh target by the same rule and
##     reach, even while Stunned; with none, it's lost. A fire while an echo
##     waits moves the echo later.


## The signature's part of the unit's update. Returns true if the unit is
## casting, so it does nothing else this tick.
static func act(sim: CombatSim, unit: UnitState) -> bool:
	var signature: AbilityState = unit.signature
	if signature == null:
		return false
	if signature.echo_at >= 0 and sim.tick >= signature.echo_at:
		_fire_echo(sim, unit)
	if signature.again_at >= 0 and sim.tick >= signature.again_at:
		signature.again_at = -1
		var again: UnitState = pick_target(sim, unit)
		if again != null:
			_fire(sim, unit, again, "again: it killed", true)
	if signature.ordered and not signature.casting():
		Commands.fire(sim, unit)
	var stunned: bool = not unit.statuses.is_empty() and Statuses.has_kind(unit, StatusDef.Kind.STUN)
	if signature.casting():
		if stunned:
			cancel_cast(sim, unit, "stunned")
			return false
		if sim.tick < signature.cast_ends_at:
			return true
		_land_cast(sim, unit)
		return false
	if signature.also_waiting:
		_check_also(unit)
	# An extra "every" trigger (phase 8 part 3, the Gloam Hound).
	if signature.every_ticks > 0 and sim.tick % signature.every_ticks == 0:
		signature.pending += 1
		signature.pending_note = "again"
	var trigger: TriggerDef = signature.def.trigger
	match trigger.kind:
		TriggerDef.Kind.MANA:
			if not stunned and Mana.is_full(unit) and sim.tick >= signature.recovers_at:
				var target: UnitState = pick_target(sim, unit)
				if target == null:
					return false
				if unit.tactic != null and unit.tactic.kind == TacticDef.Kind.SIGNATURE_THRESHOLD and not Tactics.hurt_enough(sim, unit):
					return false
				# Wait for a crowd and Save it for the kill (phase 5c step 6c).
				if unit.tactic != null and unit.tactic.kind == TacticDef.Kind.SIGNATURE_CROWD and not Tactics.crowd_ready(sim, unit, target):
					return false
				if unit.tactic != null and unit.tactic.kind == TacticDef.Kind.SIGNATURE_FINISH and not Tactics.finish_ready(sim, unit, target):
					return false
				if signature.def.cast_ticks > 0:
					_start_cast(sim, unit, target)
					return true
				var bar: int = unit.mana
				_spend_bar(sim, unit)
				if not _fire(sim, unit, target):
					unit.mana = bar
				elif unit.mana_store > 0:
					_overcharge(sim, unit)
		TriggerDef.Kind.HP_BELOW:
			if not signature.fired and unit.hp > 0 and unit.hp * FixedMath.BP_ONE < unit.max_hp * trigger.threshold_bp:
				_queue_once(signature)
		TriggerDef.Kind.FIGHT_START:
			_queue_once(signature)
		TriggerDef.Kind.AT_TIME:
			if sim.tick >= trigger.at_ticks:
				_queue_once(signature)
		TriggerDef.Kind.HP_ABOVE:
			# While above the line, at most one fire a tick (phase 8 part 5,
			# Hemomancer); below it, nothing waits.
			if unit.hp * FixedMath.BP_ONE > unit.max_hp * trigger.threshold_bp:
				signature.pending = maxi(signature.pending, 1)
			else:
				signature.pending = 0
	while signature.pending > 0:
		var target: UnitState = signature.pending_target
		if target == null or not target.alive:
			target = pick_target(sim, unit)
		if target == null or not _fire(sim, unit, target, signature.pending_note):
			break
		signature.pending -= 1
		signature.pending_target = null
	if signature.pending == 0:
		signature.pending_note = ""
	return false


## True if the signature fires when an ally falls (its trigger or an extra).
static func fires_on_ally_falls(ability: AbilityDef) -> bool:
	if ability.trigger != null and ability.trigger.kind == TriggerDef.Kind.ALLY_FALLS:
		return true
	return ability.also.any(func(trigger: TriggerDef) -> bool: return trigger.kind == TriggerDef.Kind.ALLY_FALLS)


## The deaths step: `fallen` fell, so each standing ally whose signature
## fires when an ally falls queues a fire.
static func ally_fell(sim: CombatSim, fallen: UnitState) -> void:
	for unit: UnitState in sim.units:
		if unit == fallen or not unit.alive or unit.side != fallen.side or unit.signature == null or not fires_on_ally_falls(unit.signature.def):
			continue
		unit.signature.pending += 1
		unit.signature.pending_note = "an ally fell"


## Events read `ally` firing `ability_id` at `target`: each standing ally
## of it whose signature fires on that (ally_fires, once) queues a fire there.
static func ally_fired(sim: CombatSim, ally: UnitState, ability_id: String, target: UnitState) -> void:
	for unit: UnitState in sim.units:
		if unit == ally or not unit.alive or unit.side != ally.side or unit.signature == null:
			continue
		var trigger: TriggerDef = unit.signature.def.trigger
		if trigger.kind != TriggerDef.Kind.ALLY_FIRES or trigger.ability != ability_id or unit.signature.fired:
			continue
		unit.signature.fired = true
		unit.signature.pending += 1
		unit.signature.pending_target = target
		unit.signature.pending_note = "with %s" % ally.id


## Extra hp_below triggers: each queues one fire, the first time the unit is
## below its share.
static func _check_also(unit: UnitState) -> void:
	var signature: AbilityState = unit.signature
	signature.also_waiting = false
	for i: int in signature.def.also.size():
		var trigger: TriggerDef = signature.def.also[i]
		if trigger.kind != TriggerDef.Kind.HP_BELOW or signature.also_fired[i]:
			continue
		if unit.hp > 0 and unit.hp * FixedMath.BP_ONE < unit.max_hp * trigger.threshold_bp:
			signature.also_fired[i] = true
			signature.pending += 1
			signature.pending_note = trigger.reason()
		else:
			signature.also_waiting = true


## The echo's time: it fires at a fresh target by the signature's rule and
## reach, or is lost with none.
static func _fire_echo(sim: CombatSim, unit: UnitState) -> void:
	var signature: AbilityState = unit.signature
	signature.echo_at = -1
	var target: UnitState = pick_target(sim, unit)
	if target != null:
		EffectRunner.fire(sim, unit, signature.echo, target, signature.echo.def.reach_for(unit.stats.get_stat(UnitStats.Stat.RANGE)))


## Events counts toward a count signature. A count that reaches its "every"
## queues a fire for the next tick.
static func on_event(unit: UnitState, event: EffectDef.Trigger) -> void:
	var signature: AbilityState = unit.signature
	if signature == null or signature.def.trigger.kind != TriggerDef.Kind.COUNT or signature.def.trigger.event != event:
		return
	signature.count += 1
	if signature.count % signature.def.trigger.every == 0:
		signature.pending += 1


## The deaths step: a unit at 0 HP with an unspent would_fall signature is
## left at 1 HP, and the signature fires. Returns true if it was saved.
static func would_fall(sim: CombatSim, unit: UnitState) -> bool:
	var signature: AbilityState = unit.signature
	if signature == null or signature.fired or signature.def.trigger.kind != TriggerDef.Kind.WOULD_FALL:
		return false
	signature.fired = true
	unit.hp = 1
	var saved: LogEntry = sim.new_entry(LogEntry.Kind.SAVED, signature.source)
	saved.target = unit.id
	saved.note = "would fall"
	sim.combat_log.add(saved)
	var target: UnitState = pick_target(sim, unit)
	if target == null or not _fire(sim, unit, target):
		signature.pending += 1
	return true


## A fresh target for the signature by its rule, within its reach; null if
## nothing fits.
static func pick_target(sim: CombatSim, unit: UnitState) -> UnitState:
	var ability: AbilityDef = unit.signature.def
	var reach: int = unit.reach_of(ability)
	return Targeting.pick(sim, unit, ability.targeting, reach * reach, ability.prefer)


static func _queue_once(signature: AbilityState) -> void:
	if not signature.fired:
		signature.fired = true
		signature.pending += 1


## A fire from outside its triggers (Commands): _fire's rules.
static func fire_at(sim: CombatSim, unit: UnitState, target: UnitState, note: String) -> bool:
	return _fire(sim, unit, target, note)


## Fires the signature at `target`. False if it couldn't (a leap with no room
## to land): it waits, and the failure is logged once until it next fires.
static func _fire(sim: CombatSim, unit: UnitState, target: UnitState, note: String = "", again: bool = false) -> bool:
	var signature: AbilityState = unit.signature
	var ability: AbilityDef = signature.def
	# Growing with each cast (phase 8 part 2): the fires before this one.
	var power_before: int = unit.fire_power_bp
	unit.fire_power_bp += ability.grows_bp * signature.fires
	unit.grow_power_bp = (ability.grows_bp + ability.grows_boosts_bp) * signature.fires
	if unit.spend_overflow > 0:
		# Stronger for the mana it held past full (phase 8 part 4, Wellspring).
		@warning_ignore("integer_division")
		unit.fire_power_bp += unit.spend_overflow / Mana.SCALE * unit.aura_bp[AuraDef.Stat.OVERFLOW_POWER_BP]
		unit.spend_overflow = 0
	var boosted: int = Statuses.signature_power(unit) if not unit.statuses.is_empty() else 0
	unit.fire_power_bp += boosted
	if ability.resets_attack:
		note = "and readies its attack" if note.is_empty() else note + ", and readies its attack"
	if ability.hp_cost_bp > 0 and not _pay_hp(sim, unit, signature):
		unit.fire_power_bp = power_before
		unit.grow_power_bp = 0
		return false
	var fired: bool = EffectRunner.fire(sim, unit, signature, target, ability.reach_for(unit.stats.get_stat(UnitStats.Stat.RANGE)), not signature.failing, note)
	unit.fire_power_bp = power_before
	unit.grow_power_bp = 0
	if not fired:
		signature.failing = true
		return false
	signature.failing = false
	if ability.trigger.recover_ticks > 0:
		signature.recovers_at = sim.tick + ability.trigger.recover_ticks
	if boosted > 0:
		Statuses.spend_signature_boosts(sim, unit)
	if ability.resets_attack:
		# He can attack again at once (phase 8 part 4, Maelstrom).
		unit.attack.progress_bp = unit.attack.needed
	if ability.again_on_kill and not again and target != unit and target.hp <= 0:
		# It killed (phase 8 part 4, Sentence): once more, next tick.
		signature.again_at = sim.tick + 1
	if not ability.grip_status.is_empty():
		Grips.start(sim, unit, signature, target)
	if signature.echo != null:
		signature.echo_at = sim.tick + ability.echo_ticks
	# Wait to heal's twist (phase 5c step 6c): the heal that waited cleanses.
	if unit.tactic != null and unit.tactic.cleanse_one and unit.tactic.kind == TacticDef.Kind.SIGNATURE_THRESHOLD:
		Tactics.cleanse_one(sim, unit, target)
	return true


## Pays a signature's HP cost (phase 8 part 5): false, and nothing paid, if it
## would leave the unit below 1 HP. Logged as HP_SPENT, its amount kept for
## the fire's effects (UnitState.last_hp_spent).
static func _pay_hp(sim: CombatSim, unit: UnitState, signature: AbilityState) -> bool:
	var cost: int = FixedMath.apply_bp(unit.max_hp, signature.def.hp_cost_bp)
	if unit.hp <= cost:
		return false
	unit.hp -= cost
	unit.last_hp_spent = cost
	var entry: LogEntry = sim.new_entry(LogEntry.Kind.HP_SPENT, signature.source)
	entry.target = unit.id
	entry.amount = cost
	sim.combat_log.add(entry)
	return true


static func _start_cast(sim: CombatSim, unit: UnitState, target: UnitState) -> void:
	var signature: AbilityState = unit.signature
	signature.cast_ends_at = sim.tick + signature.def.cast_ticks
	signature.cast_target = target
	var entry: LogEntry = sim.new_entry(LogEntry.Kind.CAST, signature.source)
	entry.target = target.id
	entry.end_tick = signature.cast_ends_at
	sim.combat_log.add(entry)


## The cast is done: it lands on its target, or (if that one fell or left its
## reach) a fresh one. With none, it's cancelled and the bar stays full.
static func _land_cast(sim: CombatSim, unit: UnitState) -> void:
	var signature: AbilityState = unit.signature
	var target: UnitState = signature.cast_target
	if target == null or not target.alive or (target != unit and not _in_reach(unit, target)):
		target = pick_target(sim, unit)
	if target == null:
		cancel_cast(sim, unit, "no target")
		return
	signature.cast_ends_at = -1
	signature.cast_target = null
	var bar: int = unit.mana
	_spend_bar(sim, unit)
	if not _fire(sim, unit, target):
		unit.mana = bar
	elif unit.mana_store > 0:
		_overcharge(sim, unit)


## A mana signature fires: the bar empties, or under Overcharge (phase 5c
## step 5c) loses one full bar.
static func _spend_bar(_sim: CombatSim, unit: UnitState) -> void:
	# What it held past full (phase 8 part 4, Wellspring).
	unit.last_overflow = maxi(unit.mana - unit.mana_cap, 0)
	unit.spend_overflow = unit.last_overflow
	if unit.mana_store > 0:
		unit.mana = maxi(unit.mana - unit.mana_cap, 0)
	elif unit.aura_bp[AuraDef.Stat.SIGNATURE_COST_BP] != FixedMath.BP_ONE:
		# A cheaper signature keeps the rest (phase 8 part 6, Mana Flood).
		unit.mana = maxi(unit.mana - Mana.cost(unit), 0)
	else:
		unit.mana = 0


## Overcharge: each further full bar fires the signature again at once (a
## fresh target, no cast), each power_bp more than the last (and Chain of
## Echoes' growth), up to its steps.
static func _overcharge(sim: CombatSim, unit: UnitState) -> void:
	var rules: SideRules = sim.hero_rules
	for step: int in range(1, rules.overcharge_steps + rules.deeper_steps + 1):
		if unit.mana < unit.mana_cap:
			return
		var target: UnitState = pick_target(sim, unit)
		if target == null:
			return
		unit.mana -= unit.mana_cap
		unit.fire_power_bp = rules.overcharge_power_bp * step + (rules.growth_bp(step) - FixedMath.BP_ONE)
		var fired: bool = _fire(sim, unit, target, "Overcharge %d" % step)
		unit.fire_power_bp = 0
		if not fired:
			unit.mana += unit.mana_cap
			return


static func cancel_cast(sim: CombatSim, unit: UnitState, reason: String) -> void:
	var signature: AbilityState = unit.signature
	signature.cast_ends_at = -1
	signature.cast_target = null
	var entry: LogEntry = sim.new_entry(LogEntry.Kind.CAST_CANCELLED, signature.source)
	entry.note = reason
	sim.combat_log.add(entry)


static func _in_reach(unit: UnitState, target: UnitState) -> bool:
	var reach: int = unit.reach_of(unit.signature.def)
	return ArenaPlane.within(unit.pos, target.pos, reach)
