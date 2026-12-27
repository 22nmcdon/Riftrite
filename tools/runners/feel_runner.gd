extends SceneTree
## The feel report (docs/plans/tuning/fun-pass.md): what a run feels like to
## the player, from bots' runs over every team: how long fights last and how
## close they are, how one hero carries, when a run's build comes together,
## what offers do for the team, and which kinds of decision move Act 1
## (--without=picks|items|relics|placement plays without one; orders: no
## tactics or gambits), and what the player's command is worth (--command).
## A report, not a gate. Same seeds, same report.
## Usage: godot --headless --path . -s tools/runners/feel_runner.gd -- [--runs=40] [--first-seed=1] [--acts=1] [--without=] [--bot=simple-peek] [--team=a,b,c] [--tier=0] [--command=random|best]

const Report = preload("res://tools/reports/run_report.gd")
const RunPlayer = preload("res://tools/bots/run_player.gd")
const BaseBot = preload("res://tools/bots/bot.gd")


## The simple bot, going without one kind of decision.
class LesserBot:
	extends "res://tools/bots/bot.gd"
	var without: String = ""
	## "" none; "random": some hero, some moment; "best": one that wins a
	## fight that would be lost, if any does (a player with perfect timing).
	var command: String = ""

	func pick(flow: RunFlow) -> int:
		return -1 if without == "picks" else super(flow)

	func relic(flow: RunFlow) -> int:
		return -1 if without == "relics" else super(flow)

	func shop(flow: RunFlow) -> bool:
		if without == "items":
			return _relics_only(flow)
		if without == "relics":
			return _no_relics(flow)
		if without == "orders":
			return _no_orders(flow)
		return super(flow)

	## Shops without the tactics and gambits: they change how a hero fights,
	## and this bot can't tell when that hurts.
	func _no_orders(flow: RunFlow) -> bool:
		for i: int in flow.state.wares.size():
			var id: String = flow.state.wares[i]
			if not id.is_empty() and [ItemDef.Kind.TACTIC, ItemDef.Kind.GAMBIT].has(flow.run.items[id].kind):
				flow.state.wares[i] = ""
		return super.shop(flow)

	func formation(flow: RunFlow) -> Dictionary[String, Vector2i]:
		if without == "placement":
			return Simple.formation("guarded", Simple.team_of(flow), flow.run.content)
		return super(flow)

	func orders(flow: RunFlow, hexes: Dictionary[String, Vector2i]) -> Array[Commands.Order]:
		var given: Array[Commands.Order] = []
		if command.is_empty():
			return given
		var errors: Array[String] = []
		var setup: FightSetup = flow.fight_setup(hexes, errors, markers(flow, hexes))
		if setup == null:
			return given
		var ids: Array[String] = flow.state.hero_ids()
		if command == "random":
			var rng := SimRng.new(flow.fight_seed())
			given.append(Commands.Order.make(40 + rng.range_int(200), ids[rng.range_int(ids.size())]))
			return given
		if CombatSim.run(setup, flow.run.content).outcome != FightResult.Outcome.DEFEAT:
			return given
		for tick: int in [60, 120, 180, 240]:
			for id: String in ids:
				var tried: Array[Commands.Order] = [Commands.Order.make(tick, id)]
				setup.orders = tried
				if CombatSim.run(setup, flow.run.content).outcome != FightResult.Outcome.DEFEAT:
					return tried
		return given

	func _relics_only(flow: RunFlow) -> bool:
		for i: int in flow.state.shop_relics.size():
			if not flow.state.shop_relics[i].is_empty() and flow.relic_price(i) <= flow.state.shards:
				return flow.buy_relic(i) == ""
		return false

	func _no_relics(flow: RunFlow) -> bool:
		var kept: Array[String] = flow.state.shop_relics.duplicate()
		for i: int in kept.size():
			flow.state.shop_relics[i] = ""
		var done: bool = super.shop(flow)
		if flow.state.shop_relics.size() == kept.size():
			flow.state.shop_relics.assign(kept)
		return done


func _init() -> void:
	var options: Dictionary[String, String] = {"runs": "40", "first-seed": "1", "acts": "1", "without": "", "bot": "simple-peek", "team": "", "json": "", "tier": "0", "command": ""}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var pair: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			if options.has(pair[0]):
				options[pair[0]] = pair[1]
	var run: RunContent = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"))
	run.test_tier = options["tier"].to_int()
	if not run.is_valid():
		printerr("\n".join(run.errors))
		quit(1)
		return
	var team: Array[String] = []
	team.assign(options["team"].split(",", false))
	var combos: Array[Dictionary] = Report.vow_combinations(run.content, team)
	var rows: Array[Dictionary] = []
	var runs: Array[Dictionary] = []
	for i: int in options["runs"].to_int():
		runs.append(_play(run, options["first-seed"].to_int() + i, combos, options, rows))
	var out: FileAccess = FileAccess.open(options["json"], FileAccess.WRITE) if not options["json"].is_empty() else null
	if out != null:
		out.store_string(JSON.stringify({"runs": runs, "fights": rows}))
		out.close()
	var won: int = runs.filter(func(line: Dictionary) -> bool: return line["act1"]).size()
	print("without=%s runs=%d act1=%d (%d%%)" % [options["without"], runs.size(), won, 100 * won / maxi(runs.size(), 1)])
	quit()


func _play(run: RunContent, run_seed: int, combos: Array[Dictionary], options: Dictionary[String, String], rows: Array[Dictionary]) -> Dictionary:
	var bot: BaseBot
	if options["bot"] == "simple-peek":
		var lesser := LesserBot.new()
		lesser.without = options["without"]
		lesser.peek = true
		lesser.command = options["command"]
		bot = lesser
	else:
		bot = Report.make_bot(options["bot"])
	var vows: Dictionary[String, String] = {}
	vows.assign(combos[run_seed * 37 % combos.size()])
	var errors: Array[String] = []
	var flow: RunFlow = RunFlow.start(run, run_seed, vows, errors)
	flow.offer_start_relics()
	bot.begin(flow)
	var state: RunState = flow.state
	var fought: int = 0
	var line: Dictionary = {"seed": run_seed, "vows": vows, "act1": false, "transformed": {}, "steps": 0, "screens": 0, "wares": 0, "wares_dead": 0, "first_relic": 0}
	var last_shop: String = ""
	for step: int in RunPlayer.MAX_STEPS:
		if state.phase == RunState.Phase.ENDED or state.act > options["acts"].to_int() or state.endless:
			break
		var act: int = state.act
		if state.phase == RunState.Phase.SHOP or not state.shop.is_empty():
			var key: String = "%d-%d-%d-%d-%s" % [state.act, state.day, state.attempt, state.rerolls, state.shop]
			if key != last_shop:
				last_shop = key
				for id: String in state.wares:
					if id.is_empty():
						continue
					line["wares"] += 1
					var item: ItemDef = run.items[id]
					if not state.heroes.any(func(hero: RunState.Hero) -> bool: return BaseBot.Simple.suits(flow, item, hero)):
						line["wares_dead"] += 1
		var refused: String = RunPlayer.step(flow, bot)
		line["steps"] += 1
		if not refused.is_empty():
			line["error"] = refused
			break
		if not state.relics.is_empty() and line["first_relic"] == 0:
			line["first_relic"] = state.day
		if state.act > 1 or state.outcome == RunState.Outcome.WON:
			line["act1"] = true
		if state.fought.size() > fought:
			fought = state.fought.size()
			var last: RunState.Fought = state.fought.back()
			for id: String in state.just_transformed:
				line["transformed"][id] = [last.act, last.day]
			if flow.last_result != null:
				rows.append(_fight(run, flow, last, run_seed))
	line["ended"] = [state.act, state.day, RunState.OUTCOME_NAMES[state.outcome]]
	line["relics"] = state.relics.size()
	return line


## One fight, as the player saw it.
func _fight(run: RunContent, flow: RunFlow, last: RunState.Fought, run_seed: int) -> Dictionary:
	var result: FightResult = flow.last_result
	var setup: FightSetup = flow.last_setup
	var tally: FightTally = FightTally.of_fight(setup, result.combat_log)
	var damage: Array[int] = []
	var total: int = 0
	for bar: FightTally.Bar in tally.bars[FightTally.Tab.DAMAGE]:
		damage.append(bar.total())
		total += bar.total()
	var ids: Array[String] = []
	for hero: UnitSetup in setup.heroes:
		ids.append(hero.id)
	var hero_deaths: int = 0
	var enemy_deaths: int = 0
	var first_blood: int = -1
	var signatures: int = 0
	for entry: LogEntry in result.combat_log.entries:
		if entry.kind == LogEntry.Kind.DEATH:
			if ids.has(entry.target):
				hero_deaths += 1
			else:
				enemy_deaths += 1
				if first_blood < 0:
					first_blood = entry.tick
		elif entry.kind == LogEntry.Kind.FIRE and ids.has(entry.source_unit):
			signatures += 1
	return {"seed": run_seed, "act": last.act, "day": last.day, "attempt": last.attempt, "id": last.encounter, "tier": run.content.encounters[last.encounter].tier,
		"won": last.outcome != FightResult.Outcome.DEFEAT, "s": result.end_tick / 20.0, "down": result.down_at_end().filter(func(id: String) -> bool: return ids.has(id)).size(),
		"top": 100 * damage.max() / maxi(total, 1), "damage": damage, "first_blood": first_blood / 20.0, "signatures": signatures, "ids": ids}
