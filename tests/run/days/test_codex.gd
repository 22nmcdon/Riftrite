extends GutTest
## The Codex (docs/plans/phases/finish-plan.md, F-6): it keeps what runs met,
## opens a difficulty when the one before it is won, keeps a history of
## finished runs, and survives a file that isn't one.

const FILE: String = "user://test_codex.json"
const VOWS: Dictionary[String, String] = {"brannoc": "hearthwall", "maren": "deadeye", "vell": "wardweaver"}

var _run: RunContent


func before_all() -> void:
	_run = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"))


func after_each() -> void:
	if FileAccess.file_exists(FILE):
		DirAccess.remove_absolute(FILE)


func _flow(tier: int = 0) -> RunFlow:
	return RunFlow.start(_run, 9, VOWS, [] as Array[String], false, tier)


func test_it_keeps_what_a_run_met() -> void:
	var codex: Codex = Codex.open(FILE)
	var flow: RunFlow = _flow()
	codex.note(_run, flow.state)
	assert_false(codex.has("paths", "deadeye"), "a vow isn't a transformation")
	flow.state.hero("maren").transformed = true
	flow.state.relics.append(_run.relic_ids[0])
	flow.state.item_ranks[_run.item_ids[0]] = 1
	codex.note(_run, flow.state)
	var again: Codex = Codex.open(FILE)
	assert_true(again.has("paths", "deadeye"))
	assert_true(again.has("relics", _run.relic_ids[0]))
	assert_true(again.has("items", _run.item_ids[0]))
	assert_eq(again.runs, [] as Array[Dictionary], "a run still going isn't history")


func test_winning_opens_the_next_difficulty() -> void:
	var codex: Codex = Codex.open(FILE)
	assert_eq(codex.open_tier(_run), 0)
	var flow: RunFlow = _flow()
	flow.state.phase = RunState.Phase.ENDED
	flow.state.outcome = RunState.Outcome.LOST
	assert_eq(codex.note(_run, flow.state), 0)
	flow = _flow()
	flow.state.act = 3
	flow.state.phase = RunState.Phase.CHOICE
	assert_eq(codex.note(_run, flow.state), 1, "beaten once the last boss is")
	assert_eq(codex.note(_run, flow.state), 0, "once")
	assert_eq(Codex.open(FILE).open_tier(_run), 1)
	flow = _flow(_run.tiers.size() - 1)
	flow.state.act = 3
	flow.state.outcome = RunState.Outcome.WON
	assert_eq(codex.note(_run, flow.state), 0, "nothing past the last")
	assert_eq(codex.open_tier(_run), _run.tiers.size() - 1)


func test_the_history_keeps_finished_runs() -> void:
	var codex: Codex = Codex.open(FILE)
	for i: int in Codex.HISTORY + 3:
		var flow: RunFlow = _flow()
		flow.state.seed_value = i
		flow.abandon()
		codex.note(_run, flow.state)
		codex.note(_run, flow.state)
	assert_eq(codex.runs.size(), Codex.HISTORY)
	assert_eq(int(codex.runs[0]["seed"]), Codex.HISTORY + 2, "the newest first, each once")
	assert_eq(codex.runs[0]["won"], false)


func test_a_broken_file_is_an_empty_codex() -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string("not json")
	file.close()
	assert_eq(Codex.open(FILE).won_tier, -1)
