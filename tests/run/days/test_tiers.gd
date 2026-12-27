extends GutTest
## The difficulty tiers (docs/plans/phases/finish-plan.md, F-6;
## data/run/tiers.json): each changes the acts as it says on top of the ones
## below it, the normal rift changes nothing, a run keeps its tier through
## its save, and every tier's fights can be built and fought.

const Bot = preload("res://tools/bots/run_bot.gd")
const VOWS: Dictionary[String, String] = {"brannoc": "hearthwall", "maren": "deadeye", "vell": "wardweaver"}

var _run: RunContent


func before_all() -> void:
	_run = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"))


func _flow(tier: int, run_seed: int = 5) -> RunFlow:
	return RunFlow.start(_run, run_seed, VOWS, [] as Array[String], false, tier)


func _tier(named: String) -> int:
	for i: int in _run.tiers.size():
		if _run.tiers[i].name == named:
			return i
	return -1


func test_the_normal_rift_is_the_data_as_it_is() -> void:
	assert_eq(_run.errors, [] as Array[String])
	assert_eq(_run.tiers.size(), 6)
	assert_same(_flow(0).act, _run.acts[0])


func test_tiers_stack() -> void:
	var flow: RunFlow = _flow(_tier("Twisted"))
	assert_eq([flow.act.specialized_from_day, flow.act.specialized_share_pct, flow.act.elite_upgrades_max], [3, 50, 0])
	flow = _flow(_tier("Veiled"))
	assert_eq([flow.act.specialized_from_day, flow.act.elite_upgrades_min, flow.act.elite_upgrades_max], [3, 2, 2])
	assert_true(flow.act.learns_from("elite") and flow.act.learns_from("boss"))
	assert_true(_run.veiled(flow.state))
	flow.state.act = 3
	assert_eq([flow.act.specialized_from_day, flow.act.specialized_share_pct, flow.act.elite_upgrades_min, flow.act.elite_upgrades_max], [1, 75, 2, 2],
		"never easier than the act's own")
	assert_eq([_run.acts[0].specialized_from_day, _run.acts[0].learns_for], [0, [] as Array[String]], "the acts themselves are untouched")


func test_deeds_take_longer() -> void:
	var deed: DeedDef = _run.content.paths["deadeye"].deed
	assert_eq(_run.deed_goal(0, deed), deed.threshold)
	assert_eq(_run.deed_goal(_tier("Hardened"), deed), deed.threshold)
	assert_eq(_run.deed_goal(_tier("Long Oaths"), deed), FixedMath.apply_bp(deed.threshold, 12500))


func test_the_rift_modifies_a_tiers_days() -> void:
	var none: Array[String] = []
	var state: RunState = _flow(0).state
	for day: int in range(1, 8):
		assert_eq(Offers.tier_modifiers(_run, state, day), none, "the normal rift: none")
	state = _flow(1).state
	assert_eq(_run.act_of(state).rift_days, [4, 6] as Array[int])
	assert_eq([Offers.tier_modifiers(_run, state, 3), Offers.tier_modifiers(_run, state, 5)], [none, none])
	var fourth: Array[String] = Offers.tier_modifiers(_run, state, 4)
	assert_eq(fourth.size(), 1)
	assert_true(_run.camps.modifiers.has(fourth[0]))
	state.attempt = 1
	assert_eq(Offers.tier_modifiers(_run, state, 4), fourth, "the same after a loss")
	state = _flow(_run.tiers.size() - 1).state
	assert_eq(Offers.tier_modifiers(_run, state, 4)[0], fourth[0], "and on a harder tier")
	var firsts: Array[String] = []
	var counts: Array[int] = []
	for day: int in range(1, 8):
		var today: Array[String] = Offers.tier_modifiers(_run, state, day)
		counts.append(today.size())
		assert_false(firsts.has(today[0]), "a different first one every day")
		firsts.append(today[0])
		assert_eq(today.count(today.back()), 1, "never the same twice in a day")
	assert_eq(counts, [1, 1, 2, 2, 2, 2, 2] as Array[int], "every day, at the last tier")
	state.endless = true
	assert_eq(Offers.tier_modifiers(_run, state, 4), none, "endless has its own")
	assert_eq(_run.acts[0].rift_days, [] as Array[int], "the acts themselves are untouched")


func test_a_harder_tiers_boss_gives_no_loss_back() -> void:
	for tier: int in [0, _tier("Long Oaths")]:
		var flow: RunFlow = _flow(tier)
		flow.state.losses = 1
		flow._next_act()
		assert_eq([flow.state.act, flow.state.losses], [2, 0 if tier == 0 else 1])


func test_a_days_modifier_reaches_the_fight() -> void:
	for run_seed: int in range(1, 60):
		var flow: RunFlow = _flow(1, run_seed)
		flow.state.day = 4
		if Offers.tier_modifiers(_run, flow.state, 4)[0] != "early_collapse":
			continue
		flow._start_day()
		flow.choose_fight(0)
		assert_gt(flow.fight_setup(Bot.formation(), [] as Array[String]).collapse_start_ticks, 0)
		flow.state.day = 3
		flow._start_day()
		flow.choose_fight(0)
		assert_eq(flow.fight_setup(Bot.formation(), [] as Array[String]).collapse_start_ticks, 0, "not on another day")
		return
	fail_test("no seed drew it")


func test_a_tear_never_doubles_tomorrows_modifier() -> void:
	for run_seed: int in range(1, 30):
		var state: RunState = _flow(1, run_seed).state
		state.day = 3
		assert_false(Offers.rift_modifiers(_run, state).has(Offers.tier_modifiers(_run, state, 4)[0]))


func test_a_run_keeps_its_tier() -> void:
	var flow: RunFlow = _flow(3)
	assert_eq(RunState.from_dict(JSON.parse_string(JSON.stringify(flow.state.to_dict()))).tier, 3)
	var older: Dictionary = flow.state.to_dict()
	older.erase("tier")
	older["version"] = 10
	assert_eq(RunState.from_dict(older).tier, 0)


func test_the_hardest_tiers_fights_stand() -> void:
	var elites: int = 0
	for run_seed: int in range(1, 5):
		var flow: RunFlow = _flow(_run.tiers.size() - 1, run_seed)
		for act: int in [1, 2, 3]:
			flow.state.act = act
			flow.state.options = ActDraw.draw(_run, run_seed, flow.act)
			for day: int in range(1, flow.act.days.size() + 1):
				flow.state.day = day
				flow._start_day()
				for index: int in flow.state.today().size():
					flow.state.phase = RunState.Phase.ROUTE
					flow.choose_fight(index)
					var errors: Array[String] = []
					assert_not_null(flow.fight_setup(Bot.formation(), errors), "act %d day %d: %s" % [act, day, ", ".join(errors)])
					if flow.act.days[day - 1] == "elite":
						elites += 1
						assert_gt((flow.state.today_upgrades[index] as Array).size(), 0)
	assert_gt(elites, 0)


func test_giving_a_run_up() -> void:
	var flow: RunFlow = _flow(0)
	assert_eq(flow.abandon(), "")
	assert_eq([flow.state.phase, flow.state.outcome], [RunState.Phase.ENDED, RunState.Outcome.LOST])
	assert_ne(flow.abandon(), "", "only once")
