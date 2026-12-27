class_name Commands
extends RefCounted
## The player's command (docs/plans/tuning/fun-pass.md, section 2): once a
## fight, one hero uses its signature at the player's word.
##
## A command is an input to the fight, like a placement: an Order in
## FightSetup.orders (a tick and a hero), so the same setup and the same
## orders give the same fight. FightPlayer adds one as the player gives it.
##   - From its tick on, the ordered hero fires its signature in its own
##     update (Signatures.act): free (no mana, its bar and its own trigger
##     untouched), at once (no cast), even Stunned, whatever its tactic waits
##     for, at tuning's command_power_bp.
##   - With no target in reach (or a fire that can't happen) it waits, and
##     a later order may name another hero. If the ordered hero falls first,
##     the command isn't spent.
##   - Once one has fired, the side's command is spent.
## Logged as ORDER when it's given; the FIRE entry notes "on your command".

const NOTE: String = "on your command"


class Order:
	extends RefCounted
	var tick: int = 0
	var hero: String = ""

	static func make(at_tick: int, hero_id: String) -> Order:
		var order := Order.new()
		order.tick = at_tick
		order.hero = hero_id
		return order


## Why `hero_id` can't be ordered now ("" if it can).
static func problem(sim: CombatSim, hero_id: String) -> String:
	if sim.finished:
		return "the fight is over"
	if sim.command_spent:
		return "the command is spent"
	var unit: UnitState = sim.unit_by_id(hero_id)
	if unit == null or not _is_hero(sim, hero_id):
		return "\"%s\" isn't one of the heroes" % hero_id
	if not unit.alive or unit.fell:
		return "%s has fallen" % hero_id
	if unit.signature == null:
		return "%s has no signature to use" % hero_id
	return ""


## The orders due this tick, before anyone acts.
static func tick(sim: CombatSim) -> void:
	var orders: Array[Order] = sim.setup.orders
	while sim.orders_read < orders.size() and orders[sim.orders_read].tick <= sim.tick:
		var order: Order = orders[sim.orders_read]
		sim.orders_read += 1
		if not problem(sim, order.hero).is_empty():
			continue
		if sim.commanded != null and sim.commanded.signature != null:
			sim.commanded.signature.ordered = false
		sim.commanded = sim.unit_by_id(order.hero)
		sim.commanded.signature.ordered = true
		var entry: LogEntry = sim.new_entry(LogEntry.Kind.ORDER, sim.commanded.signature.source)
		entry.target = sim.commanded.id
		sim.combat_log.add(entry)


## The ordered unit's fire. Returns true if it fired.
static func fire(sim: CombatSim, unit: UnitState) -> bool:
	var target: UnitState = Signatures.pick_target(sim, unit)
	if target == null:
		return false
	var power_before: int = unit.fire_power_bp
	unit.fire_power_bp += sim.tuning.command_power_bp
	var fired: bool = Signatures.fire_at(sim, unit, target, NOTE)
	unit.fire_power_bp = power_before
	if not fired:
		return false
	unit.signature.ordered = false
	sim.command_spent = true
	return true


static func _is_hero(sim: CombatSim, id: String) -> bool:
	return sim.setup.heroes.any(func(hero: UnitSetup) -> bool: return hero.id == id)
