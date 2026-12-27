extends GutTest
## What the fun pass added to a run (docs/plans/tuning/fun-pass.md): threads
## and the offers that lean toward them, the relic a run starts with, the
## vanguard, each day's strength, and the loss a boss gives back.

var _run: RunContent


func before_all() -> void:
	_run = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"))


func _flow(vows: Dictionary[String, String], run_seed: int = 5) -> RunFlow:
	var errors: Array[String] = []
	var flow: RunFlow = RunFlow.start(_run, run_seed, vows, errors)
	assert_eq(errors, [] as Array[String])
	return flow


func _burners(run_seed: int = 5) -> RunFlow:
	return _flow({"ilse": "furnace", "ottilie": "catalyst", "brannoc": "hearthwall"}, run_seed)


func test_every_path_has_threads_and_every_name_is_real() -> void:
	for path_id: String in _run.content.paths:
		assert_true(_run.threads.paths.has(path_id) and not _run.threads.paths[path_id].is_empty(), path_id)
	for id: String in _run.threads.paths:
		assert_true(_run.content.paths.has(id), "path " + id)
	for id: String in _run.threads.offers:
		assert_true(_run.items.has(id) or _run.relics.has(id), "offer " + id)
	for thread: String in _run.threads.ids:
		assert_true(_run.threads.offers.values().any(func(its: PackedStringArray) -> bool: return its.has(thread)) or thread == "pack" or thread == "poison", "something feeds " + thread)


func test_the_teams_threads_are_its_paths_and_what_it_holds_twice() -> void:
	var state: RunState = _burners().state
	assert_eq(_run.threads.of_team(state), ["burn", "poison", "shield", "mana"] as Array[String])
	state.relics.assign(["keen_edge"])
	assert_false(_run.threads.of_team(state).has("crit"), "one crit relic isn't a build")
	state.relics.append("splinter_shot")
	assert_true(_run.threads.of_team(state).has("crit"), "two are")
	assert_eq(_run.threads.shared(state, "ember_heart"), ["burn"] as Array[String])
	assert_eq(_run.threads.heroes_on(state, "burn"), ["ilse", "ottilie"] as Array[String])


func test_shops_lean_toward_the_team_and_rule_nothing_out() -> void:
	var shared: int = 0
	var foreign: int = 0
	var wares: int = 0
	for run_seed: int in 60:
		var state: RunState = _burners(run_seed).state
		for id: String in Offers.pedlar(_run, state, 0):
			wares += 1
			if not _run.threads.shared(state, id).is_empty():
				shared += 1
			elif _run.threads.offers.has(id):
				foreign += 1
	assert_gt(shared * 2, wares, "over half of what's laid out goes with the team (%d of %d)" % [shared, wares])
	assert_gt(foreign, 0, "and now and then something new")


func test_a_run_starts_with_three_rares_that_suit_it() -> void:
	for run_seed: int in 20:
		var flow: RunFlow = _burners(run_seed)
		assert_true(flow.state.relic_choice.is_empty(), "only when it's asked for")
		flow.offer_start_relics()
		assert_eq(flow.state.relic_choice.size(), 3)
		for id: String in flow.state.relic_choice:
			assert_eq(_run.relics[id].tier, RelicDef.Tier.RARE)
			assert_false(_run.threads.shared(flow.state, id).is_empty(), id)
	var taken: RunFlow = _burners()
	taken.offer_start_relics()
	var first: String = taken.state.relic_choice[0]
	assert_eq(taken.take_relic(0), "")
	assert_eq(taken.state.relics, [first] as Array[String])
	var passed: RunFlow = _burners()
	passed.offer_start_relics()
	assert_eq(passed.choose_fight(0), "")
	assert_true(passed.state.relic_choice.is_empty() and passed.state.relics.is_empty(), "choosing a fight leaves it behind")


func test_the_vanguard_is_whoever_stands_farthest_forward() -> void:
	var content: ContentDb = _run.content
	assert_eq(Vanguard.holder(content, {"maren": Vector2i(3, 2), "brannoc": Vector2i(3, 1), "vell": Vector2i(4, 0)}), "maren")
	assert_eq(Vanguard.holder(content, {"maren": Vector2i(3, 2), "brannoc": Vector2i(5, 2), "vell": Vector2i(4, 0)}), "brannoc", "the tougher of two in one row")
	var flow: RunFlow = _flow({"maren": "deadeye", "vell": "wardweaver", "aldous": "chorister"})
	flow.choose_fight(0)
	var gains: Vector2i = content.tuning.vanguard_for_act(1)
	for front: String in ["maren", "vell", "aldous"]:
		var hexes: Dictionary[String, Vector2i] = {}
		for hero: RunState.Hero in flow.state.heroes:
			hexes[hero.id] = Vector2i(1 + 2 * hexes.size(), 2 if hero.id == front else 0)
		var errors: Array[String] = []
		var setup: FightSetup = flow.fight_setup(hexes, errors)
		assert_eq(errors, [] as Array[String])
		for hero: UnitSetup in setup.heroes:
			var plain: UnitStats = flow.kit_of(hero.id).stats
			var added: Vector2i = Vector2i(hero.def.stats.get_stat(UnitStats.Stat.HP) - plain.get_stat(UnitStats.Stat.HP), hero.def.stats.get_stat(UnitStats.Stat.DEF) - plain.get_stat(UnitStats.Stat.DEF))
			assert_eq(added, gains if hero.id == front else Vector2i.ZERO, "%s with %s in front" % [hero.id, front])


func test_each_day_has_its_strength() -> void:
	var flow: RunFlow = _burners()
	flow.state.day = 6
	flow.state.options[5] = ["sentinel_gate"]
	assert_eq(flow.choose_fight(0), "")
	var errors: Array[String] = []
	var setup: FightSetup = flow.fight_setup({"brannoc": Vector2i(3, 2), "ilse": Vector2i(1, 0), "ottilie": Vector2i(6, 0)}, errors)
	assert_eq(errors, [] as Array[String])
	var encounter: EncounterDef = _run.content.encounters["sentinel_gate"]
	var base: UnitStats = Encounters.scaled(_run.content.enemies[encounter.enemies[0].enemy].kit, encounter.scale_bp).stats
	assert_eq(setup.enemies[0].def.stats.get_stat(UnitStats.Stat.HP), FixedMath.apply_bp(base.get_stat(UnitStats.Stat.HP), flow.act.day_strength_bp[5]))


func test_a_boss_gives_a_loss_back() -> void:
	var flow: RunFlow = _burners()
	flow.state.losses = 1
	flow._next_act()
	assert_eq(flow.state.losses, 0)
	flow._next_act()
	assert_eq(flow.state.losses, 0, "never below none")


func test_most_of_a_heros_own_cards_are_its_paths() -> void:
	var own: int = 0
	var cards: int = 0
	for run_seed: int in 60:
		var state: RunState = _burners(run_seed).state
		for hero: RunState.Hero in state.heroes:
			hero.transformed = true
		for id: String in Offers.pick(_run, state, 0):
			cards += 1
			own += 1 if _run.upgrades[id].layer == UpgradeDef.Layer.PATH else 0
	assert_gt(own * 100, cards * 60, "%d of %d" % [own, cards])
