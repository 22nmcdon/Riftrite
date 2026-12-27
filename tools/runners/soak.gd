extends SceneTree
## The soak (docs/plans/phases/finish-plan.md, F-7): plays whole runs looking
## for anything that breaks, not for numbers. Each run drafts three heroes at
## random from the whole roster, on the next difficulty in turn, with a bot
## playing, and after every step it checks the run's save: written as JSON,
## read back, it must be the same run. A day lost once is won by hand the
## second time (--carry), so every run sees all three acts, then --floors of
## endless.
## With --ui it runs through a real Main: the day screen, the draft, the arena
## (its fight skipped to the end), and the end, so every screen is built for
## every state the run can be in.
## Usage: godot --headless --path . -s tools/runners/soak.gd -- [--runs=6] [--first-seed=1] [--bot=random] [--no-carry] [--floors=4] [--ui]
## Fights are given the player's command (Commands) too.
## Exits 1 if anything broke.

const Report = preload("res://tools/reports/run_report.gd")
const RunPlayer = preload("res://tools/bots/run_player.gd")
const BaseBot = preload("res://tools/bots/bot.gd")
const MAX_STEPS: int = 3000

## Fights commanded so far, to vary who and when.
var _steps_seen: int = 0
var _run: RunContent
var _broken: Array[String] = []
var _main: Main = null
var _steps: int = 0


func _initialize() -> void:
	_play_all.call_deferred()


func _play_all() -> void:
	var options: Dictionary[String, String] = {"runs": "6", "first-seed": "1", "bot": "random", "floors": "4"}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.contains("="):
			options[arg.trim_prefix("--").get_slice("=", 0)] = arg.get_slice("=", 1)
	_run = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"), false)
	if args.has("--ui"):
		Settings.use("user://soak_settings.json")
		TipCard.use("user://soak_tips.json")
		TipCard.forget()
		_main = Main.new()
		_main.old_save_path = "user://soak_old.json"
		_main.run_save_path = "user://soak_run.json"
		_main.records_path = "user://soak_records.json"
		_main.codex_path = "user://soak_codex.json"
		_main._run_content = _run
		root.size = Vector2i(1920, 1080)
		root.add_child(_main)
	var first: int = options["first-seed"].to_int()
	for i: int in options["runs"].to_int():
		await _play(first + i, options["bot"], not args.has("--no-carry"), options["floors"].to_int())
	print("%d runs, %d steps, %d broken" % [options["runs"].to_int(), _steps, _broken.size()])
	for line: String in _broken:
		print("  BROKEN " + line)
	quit(1 if not _broken.is_empty() else 0)


func _play(run_seed: int, bot_name: String, carry: bool, floors: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	var roster: Array[String] = HeroTeam.draftable(_run.content)
	var vows: Dictionary[String, String] = {}
	while vows.size() < HeroTeam.SIZE:
		var hero_id: String = roster.pop_at(rng.randi_range(0, roster.size() - 1))
		vows[hero_id] = _run.content.heroes[hero_id].paths[rng.randi_range(0, 2)].id
	var tier: int = run_seed % _run.tiers.size()
	var who: String = "seed %d (%s, %s)" % [run_seed, ", ".join(vows.values()), _run.tiers[tier].name]
	var errors: Array[String] = []
	var flow: RunFlow = null
	if _main != null:
		_main.show_run_start(run_seed)
		_main.start_run(vows, run_seed, false, tier)
		flow = _main.run_session.flow if _main.run_session != null else null
	else:
		flow = RunFlow.start(_run, run_seed, vows, errors, false, tier)
		if flow != null:
			flow.offer_start_relics()
	if flow == null:
		_broken.append("%s didn't start: %s" % [who, ", ".join(errors)])
		return
	var bot: BaseBot = Report.make_bot(bot_name)
	bot.deeper = true
	bot.begin(flow)
	for step: int in MAX_STEPS:
		_steps += 1
		var state: RunState = flow.state
		if state.phase == RunState.Phase.ENDED or flow.floor_number() > floors:
			break
		var where: String = "%s act %d day %d %s %s" % [who, state.act, state.day, RunState.PHASE_NAMES[state.phase], state.node]
		var saved: String = JSON.stringify(state.to_dict())
		var back: RunState = RunState.from_dict(JSON.parse_string(saved))
		if back == null or JSON.stringify(back.to_dict()) != saved:
			_broken.append(where + ": the save doesn't come back the same")
			return
		var refused: String = ""
		if carry and state.phase == RunState.Phase.LOADOUT and state.attempt > 0:
			refused = _win(flow, bot)
		else:
			refused = RunPlayer.step(flow, bot)
		if not refused.is_empty():
			_broken.append("%s: %s" % [where, refused])
			return
		if carry and state.losses > 0 and state.phase != RunState.Phase.ENDED:
			state.losses = 0
		if _main != null:
			_main.run_session.save()
			_main.show_day()
			if state.phase == RunState.Phase.LOADOUT:
				_main.show_run_fight()
				var arena: ArenaScreen = _main.screen
				arena._fight()
				# The player's command, on whichever hero and moment come up.
				arena._process(1.0 + _steps_seen % 7)
				arena.command(arena.command_bar.hero_for(CommandBar.KEYS[_steps_seen % 3]))
				_steps_seen += 1
				arena.skip()
				_main.show_day()
			await process_frame
	if flow.state.phase != RunState.Phase.ENDED:
		flow.abandon()
	if _main != null:
		_main.run_session.save()
		_main.show_day()
		_main.end_run()
		await process_frame
	print("%s: act %d day %d, %d fights" % [who, flow.state.act, flow.state.day, flow.state.fought.size()])


## The waiting fight, won whatever happens in it.
func _win(flow: RunFlow, bot: BaseBot) -> String:
	bot.loadout(flow)
	RunPlayer._move_rock(flow, bot)
	var formation: Dictionary[String, Vector2i] = bot.formation(flow)
	var errors: Array[String] = []
	var setup: FightSetup = flow.fight_setup(formation, errors, bot.markers(flow, formation))
	if setup == null:
		return ", ".join(errors)
	var heroes: Array[String] = flow.state.hero_ids()
	setup.orders.append(Commands.Order.make(20 + 20 * (_steps_seen % 9), heroes[_steps_seen % heroes.size()]))
	_steps_seen += 1
	var result: FightResult = CombatSim.run(setup, _run.content)
	result.outcome = FightResult.Outcome.VICTORY
	flow.record(formation, result)
	return ""
