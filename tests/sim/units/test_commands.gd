extends GutTest
## The player's command (Commands; docs/plans/tuning/fun-pass.md, section 2):
## it fires the hero's signature free and at once, waits for a target, works
## through a Stun, goes to another hero while it waits, is spent once, changes
## nothing when it isn't used, and every hero on every path can answer it.

var _content: ContentDb


func before_all() -> void:
	_content = ContentDb.load_dir("res://data")


func _setup(orders: Array[Commands.Order] = []) -> FightSetup:
	var errors: Array[String] = []
	var setup: FightSetup = Encounters.setup(_content, "the_pack", PracticeSession.DEFAULT_FORMATION, 3, errors)
	assert_eq(errors, [] as Array[String])
	setup.orders = orders
	return setup


func _step_to(sim: CombatSim, tick: int) -> void:
	while sim.tick < tick and not sim.finished:
		sim.step()


func _answers(sim: CombatSim) -> Array[LogEntry]:
	return sim.combat_log.entries.filter(func(entry: LogEntry) -> bool: return entry.kind == LogEntry.Kind.FIRE and entry.note.begins_with(Commands.NOTE))


func test_the_hero_fires_free_and_at_once() -> void:
	var sim := CombatSim.new(_setup([Commands.Order.make(60, "maren")]), _content)
	_step_to(sim, 59)
	var maren: UnitState = sim.unit_by_id("maren")
	maren.mana = 1000
	var fires: int = maren.signature.fires
	sim.step()
	assert_eq([_answers(sim).size(), _answers(sim)[0].source_unit, _answers(sim)[0].tick], [1, "maren", 60])
	assert_eq(maren.signature.fires, fires + 1)
	assert_true(maren.mana >= 1000, "her bar isn't spent")
	assert_true(sim.command_spent)
	assert_eq(Commands.problem(sim, "vell"), "the command is spent")
	assert_true(sim.combat_log.entries.any(func(entry: LogEntry) -> bool: return entry.kind == LogEntry.Kind.ORDER and entry.target == "maren"), "logged")


func test_the_same_orders_make_the_same_fight() -> void:
	var one: String = CombatSim.run(_setup([Commands.Order.make(80, "vell")]), _content).combat_log.to_text()
	assert_eq(CombatSim.run(_setup([Commands.Order.make(80, "vell")]), _content).combat_log.to_text(), one)
	assert_ne(CombatSim.run(_setup(), _content).combat_log.to_text(), one)
	assert_string_contains(one, "is commanded to use")


func test_it_answers_while_stunned() -> void:
	var sim := CombatSim.new(_setup([Commands.Order.make(60, "maren")]), _content)
	_step_to(sim, 59)
	var maren: UnitState = sim.unit_by_id("maren")
	var id: String = ""
	for status_id: String in _content.statuses:
		if _content.statuses[status_id].kind == StatusDef.Kind.STUN:
			id = status_id
	Statuses.apply(sim, maren, id, 1, 40, sim.unit_by_id("vell").attack.source)
	assert_true(Statuses.has_kind(maren, StatusDef.Kind.STUN))
	sim.step()
	assert_eq(_answers(sim).size(), 1)


func test_it_waits_for_a_target_and_can_go_to_another() -> void:
	# Out of reach at the first tick: nobody has walked yet.
	var waiting: String = ""
	for id: String in ["brannoc", "vell", "maren"]:
		var sim := CombatSim.new(_setup([Commands.Order.make(1, id)]), _content)
		sim.step()
		if not sim.command_spent:
			waiting = id
			break
	assert_ne(waiting, "", "someone has nobody in reach at the start")
	var other: String = "maren" if waiting != "maren" else "vell"
	var sim := CombatSim.new(_setup([Commands.Order.make(1, waiting), Commands.Order.make(2, other)]), _content)
	_step_to(sim, 1)
	assert_true(sim.unit_by_id(waiting).signature.ordered)
	assert_eq(Commands.problem(sim, other), "", "it can still go to another")
	_step_to(sim, 2)
	assert_eq([sim.commanded.id, sim.unit_by_id(waiting).signature.ordered], [other, false])
	sim = CombatSim.new(_setup([Commands.Order.make(1, waiting)]), _content)
	_step_to(sim, 100000)
	assert_true(sim.command_spent, "it answers once someone is in reach")


func test_a_fallen_hero_leaves_the_command() -> void:
	var sim := CombatSim.new(_setup([Commands.Order.make(60, "maren")]), _content)
	_step_to(sim, 58)
	sim.unit_by_id("maren").hp = 0
	sim.step()
	sim.step()
	assert_false(sim.command_spent)
	assert_eq(Commands.problem(sim, "maren"), "maren has fallen")
	assert_eq(Commands.problem(sim, "vell"), "")
	assert_ne(Commands.problem(sim, sim.enemies[0].id), "", "an enemy can't be commanded")


## Every signature in the game, whatever sets it off, answers.
func test_every_hero_on_every_path_answers() -> void:
	for hero_id: String in _content.hero_ids:
		for path: PathDef in _content.heroes[hero_id].paths:
			for stage: PathDef.Stage in [PathDef.Stage.VOWED, PathDef.Stage.TRANSFORMED]:
				var practice: PracticeSession = PracticeSession.make(_content)
				var team: Array[String] = [hero_id]
				for other: String in ["brannoc", "vell", "maren", "vell"]:
					if team.size() < 3 and not team.has(other):
						team.append(other)
				practice.set_team(team)
				practice.set_path(hero_id, path.id, stage)
				var answered: bool = false
				for tick: int in [60, 100, 160]:
					var setup: FightSetup = practice.setup("the_pack", practice.formation_for("the_pack"), 3)
					assert_not_null(setup, path.id)
					if setup == null:
						break
					var order: Array[Commands.Order] = [Commands.Order.make(tick, hero_id)]
					setup.orders = order
					var sim := CombatSim.new(setup, _content)
					while not sim.finished and not sim.command_spent:
						sim.step()
					answered = answered or sim.command_spent
				assert_true(answered, "%s, %s at stage %d" % [hero_id, path.name, stage])
