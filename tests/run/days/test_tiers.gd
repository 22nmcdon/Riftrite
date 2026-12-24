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
	assert_eq(_run.deed_goal(_tier("Long Oaths"), deed), FixedMath.apply_bp(deed.threshold, 11000))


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
