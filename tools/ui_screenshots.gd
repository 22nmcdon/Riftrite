extends SceneTree
## Renders each screen to PNGs (for checking the layout by eye). Needs a
## display, e.g.:
##   xvfb-run godot --path . -s tools/ui_screenshots.gd -- --out=/tmp/shots
## The title, then Practice (phase 3): the encounter list, placement (and
## the hero panel's tabs, paths and snares on the board), the fight with its chart, a hero's popup, the result, an area warning, and
## (phase 8) the new heroes' team row, a panel, and fights of each, and
## Rift Collapse with the combat log's popup open, and pixel art (for
## testing) in placement and a fight. Then the run (phase 5):
## vowing, camp, the Pedlar, the route (the act map), the loadout, a run's
## fight and its result, the pick after it, a relic choice, a hero's panel,
## the Magpie, an event and an oath, Act 2's route and a fight on its water,
## Act 3's boss day (its learned picks) and the Heart's fight over the void,
## and the end.

var _main: Main
var _out: String = "user://screenshots"
var _shot: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1920, 1080)
	_main = (load("res://src/ui/app/main.gd") as GDScript).new()
	# Leave any real save file alone.
	_main.old_save_path = "user://screenshot_no_save.json"
	_main.run_save_path = "user://screenshot_run.json"
	_main.records_path = "user://screenshot_records.json"
	_main.codex_path = "user://screenshot_codex.json"
	Settings.use("user://screenshot_settings.json")
	Settings.change("tips", false)
	TipCard.use("user://screenshot_tips.json")
	TipCard.forget()
	root.add_child(_main)
	_run.call_deferred()


func _run() -> void:
	await _snap("title")
	(_main.screen as TitleScreen).toggle_settings()
	await _snap("settings")
	_main.show_guide(_main.show_title)
	await _snap("guide")
	(_main.screen as GuideScreen).show_page(GuideScreen.PAGES.size())
	await _snap("guide_words")
	_main.show_codex()
	for index: int in CodexScreen.TABS.size():
		(_main.screen as CodexScreen).show_tab(index)
		await _snap("codex_" + CodexScreen.TABS[index].to_lower())
	# Practice, through the real screens.
	_main.show_encounters()
	await _snap("practice_encounters")
	var content: ContentDb = _main.practice.content
	_main.show_arena("sentinel_gate")
	var arena: ArenaScreen = _main.screen as ArenaScreen
	arena._on_hovered("rift_worn_sentinel")
	await _snap("placement_sentinel_gate")
	# Maren's panel (phase 4): the Path tab, vowed to Deadeye; the Kit tab
	# transformed; the Loadout tab, taking Hold your ground (phase 3b).
	arena.open_panel("maren")
	arena.choose_path("maren", "deadeye", PathDef.Stage.VOWED)
	await _snap("panel_path_maren_vowed")
	arena.choose_path("maren", "deadeye", PathDef.Stage.TRANSFORMED)
	arena.hero_panel.show_tab(HeroPanel.Tab.KIT)
	await _snap("panel_kit_maren_transformed")
	arena.hero_panel.show_tab(HeroPanel.Tab.LOADOUT)
	arena.choose_tactic("maren", "hold_ground")
	await _snap("panel_loadout_maren")
	arena.choose_tactic("maren", "")
	arena.choose_path("maren", "", PathDef.Stage.BASE)
	arena.hero_panel.close()
	# A transformed Trapper's snares and a vowed Brannoc on the board.
	arena.choose_path("maren", "trapper", PathDef.Stage.TRANSFORMED)
	arena.choose_path("brannoc", "hearthwall", PathDef.Stage.VOWED)
	await _snap("placement_paths_snares")
	arena.choose_path("maren", "", PathDef.Stage.BASE)
	arena.choose_path("brannoc", "", PathDef.Stage.BASE)
	arena._fight()
	for frame: int in 8 * 30:
		arena._process(1.0 / 30.0)
	await _snap("fight_sentinel_gate_8s")
	# Paused, with Brannoc's popup open.
	arena.toggle_pause()
	arena.view.unit_clicked.emit("brannoc")
	await _snap("fight_sentinel_gate_paused_brannoc")
	arena.toggle_pause()
	arena._process(1.0 / 30.0)
	arena.skip()
	await _snap("fight_sentinel_gate_end")
	# Six pups crowding Brannoc (units are 0.2 hex wide: playtest gate 1).
	_main.show_arena("pup_warren")
	var pups: ArenaScreen = _main.screen as ArenaScreen
	pups._fight()
	pups.target_lines.button_pressed = true
	while not pups.player.finished() and pups.player.sim.tick < 4 * 20:
		pups._process(1.0 / 30.0)
	await _snap("fight_pup_warren_crowd")
	# An area warning up (Moth Cloud's Ember Dust), with every target line.
	var moths: ArenaScreen = ArenaScreen.make(PracticeSession.make(content), "moth_cloud")
	_main.show_screen(moths)
	moths._fight()
	moths.target_lines.button_pressed = true
	while not moths.player.finished() and not moths.view.fx.effects.any(func(fx: FightFx.Fx) -> bool: return fx.kind == FightFx.Kind.AREA):
		moths._process(1.0 / 30.0)
	for frame: int in 12:
		moths._process(1.0 / 30.0)
	await _snap("fight_moth_cloud_warning")
	# Rift Collapse starting (Witch Circle runs past 45s): its banner, and
	# the log's popup open, showing only Maren's lines.
	var witches: ArenaScreen = ArenaScreen.make(PracticeSession.make(content), "witch_circle")
	_main.show_screen(witches)
	witches._fight()
	witches.set_log_open(true)
	witches.view.unit_clicked.emit("maren")
	while not witches.player.finished() and witches.player.sim.tick < 91 * 10:
		witches._process(1.0 / 30.0)
	await _snap("fight_witch_circle_collapse")
	await _pixel_art(content)
	await _new_heroes(content)
	await _last_heroes(content)
	await _run_screens()
	RunSave.erase(_main.run_save_path)
	quit(0)


## Pixel art (for testing; docs/plans/art/art-style-guide.md, Question SF):
## placement and a fight with the arena drawn as pixels.
func _pixel_art(content: ContentDb) -> void:
	var pixels: ArenaScreen = ArenaScreen.make(PracticeSession.make(content), "pup_warren")
	_main.show_screen(pixels)
	pixels.set_pixel_art(true)
	await _snap("pixel_art_placement")
	pixels._fight()
	while not pixels.player.finished() and pixels.player.sim.tick < 5 * 20:
		pixels._process(1.0 / 30.0)
	await _snap("pixel_art_fight_5s")


## The new three (phase 8 part 4, 8d-5): Practice's team row with Garrow,
## Tamsin, and Aldous on, then a fight of them transformed (Chainwarden,
## Nightblade, Bellwarden), and Tamsin's panel.
func _new_heroes(content: ContentDb) -> void:
	var session: PracticeSession = PracticeSession.make(content)
	session.set_team(["garrow", "tamsin", "aldous"] as Array[String])
	_main.practice = session
	_main.show_encounters()
	await _snap("practice_team_new_three")
	_main.show_arena("witch_circle")
	var arena: ArenaScreen = _main.screen as ArenaScreen
	arena.choose_path("garrow", "chainwarden", PathDef.Stage.TRANSFORMED)
	arena.choose_path("tamsin", "nightblade", PathDef.Stage.TRANSFORMED)
	arena.choose_path("aldous", "bellwarden", PathDef.Stage.TRANSFORMED)
	arena.open_panel("tamsin")
	await _snap("panel_path_tamsin_transformed")
	arena.hero_panel.close()
	arena._fight()
	for frame: int in 4 * 30:
		arena._process(1.0 / 30.0)
	await _snap("fight_new_three_4s")
	arena.skip()
	await _snap("fight_new_three_end")


## The last seven (phase 8 part 6, 8f-7): Practice's team row with the
## thirteen, Kestra's panel (Grit beside her), and three fights covering all
## seven, transformed: Severine, Edric, and Ilse (Bloodglut, Aegis,
## Furnace); Ottilie, Kestra, and Lucan (Catalyst, Cinderhound,
## Mirrorwright); and Hob on Bounty Hunter with Garrow and Maren.
func _last_heroes(content: ContentDb) -> void:
	var teams: Array[Dictionary] = [
		{"name": "severine_edric_ilse", "encounter": "witch_circle", "paths": {"severine": "bloodglut", "edric": "aegis", "ilse": "furnace"}},
		{"name": "ottilie_kestra_lucan", "encounter": "cairn_road", "seconds": 3, "paths": {"ottilie": "catalyst", "kestra": "cinderhound", "lucan": "mirrorwright"}},
		{"name": "hob_garrow_maren", "encounter": "the_hunt", "paths": {"garrow": "chainwarden", "maren": "deadeye", "hob": "bounty_hunter"}},
	]
	for i: int in teams.size():
		var team: Dictionary = teams[i]
		var heroes: Array[String] = []
		heroes.assign(team["paths"].keys())
		var session: PracticeSession = PracticeSession.make(content)
		session.set_team(heroes)
		_main.practice = session
		_main.show_encounters()
		if i == 0:
			await _snap("practice_team_last_seven")
		_main.show_arena(team["encounter"])
		var arena: ArenaScreen = _main.screen as ArenaScreen
		for hero_id: String in team["paths"]:
			arena.choose_path(hero_id, team["paths"][hero_id], PathDef.Stage.TRANSFORMED)
		if heroes.has("kestra"):
			arena.open_panel("kestra")
			await _snap("panel_path_kestra_transformed")
			arena.hero_panel.close()
		arena._fight()
		var seconds: int = team.get("seconds", 6)
		for frame: int in seconds * 30:
			arena._process(1.0 / 30.0)
		await _snap("fight_%s_%ds" % [team["name"], seconds])


## A run from seed 7 through the real screens (phase 5), then into Act 2
## (phase 8 part 3).
func _run_screens() -> void:
	_main.show_run_start(7)
	var start: RunStartScreen = _main.screen as RunStartScreen
	start.choose("brannoc", "hearthwall")
	start.choose("maren", "deadeye")
	await _snap("run_vows")
	# The draft (phase 8 part 4): Vell out, Garrow in, then back.
	start.draft_hero("vell")
	start.draft_hero("garrow")
	await _snap("run_draft_garrow")
	start.draft_hero("garrow")
	# And one of the last seven (8f-7): Hob in.
	start.draft_hero("hob")
	await _snap("run_draft_hob")
	start.draft_hero("hob")
	start.draft_hero("vell")
	start.run_started.emit(start.vows, start.run_seed, false)
	var flow: RunFlow = _main.run_session.flow
	await _snap("run_start_relic")
	_main.run_session.flow.decline_relic()
	_main.show_day()
	await _snap("run_route")
	flow.choose_fight(0)
	flow.state.shards = 12
	_main.show_day()
	await _snap("run_loadout")
	_main.show_run_fight()
	var arena: ArenaScreen = _main.screen as ArenaScreen
	await _snap("run_placement")
	arena._fight()
	for frame: int in 6 * 30:
		arena._process(1.0 / 30.0)
	await _snap("run_fight_6s")
	arena.skip()
	await _snap("run_fight_end")
	arena.continue_run()
	var day: RunDayScreen = _main.screen as RunDayScreen
	if flow.state.pick.is_empty():
		flow.state.pick = Offers.pick(flow.run, flow.state, 0)
		day.refresh()
	flow.state.relic_choice = Offers.relics(flow.run, flow.state, RunFlow.RELIC_SHRINE, 2)
	flow.state.just_transformed.assign(["maren"])
	flow.state.hero("maren").transformed = true
	day.refresh()
	await _snap("run_transforms_light")
	for frame: int in 60:
		await process_frame
	await _snap("run_transforms")
	day.session.seen_moments.append(day._moment_key("maren", "deadeye"))
	flow.state.just_transformed.clear()
	flow.state.hero("maren").transformed = false
	day.refresh()
	await _snap("run_pick")
	flow.state.pick.clear()
	day.refresh()
	await _snap("run_relic")
	day.open_panel("maren")
	await _snap("run_panel_maren")
	day.hero_panel.close()
	# After the fight, the Pedlar; then the day's nodes.
	flow.state.pick.clear()
	flow.state.relic_choice.clear()
	flow.state.phase = RunState.Phase.AFTER
	flow.finish_day()
	day.refresh()
	await _snap("run_pedlar")
	flow.buy(0)
	flow.buy(1)
	if not flow.state.stash.is_empty():
		flow.equip("maren", 0, flow.state.stash[0])
	flow.leave_shop()
	flow.state.nodes.assign(["camp", "rift_tear", "magpie"])
	day.refresh()
	await _snap("run_nodes")
	flow.choose_node(0)
	flow.state.camp.assign(["rest", "train", "fortify"])
	day.refresh()
	await _snap("run_camp")
	# The Magpie's stall (phase 5b's shop scenes).
	flow.state.phase = RunState.Phase.NODES
	flow.state.node = ""
	flow.choose_node(2)
	day.refresh()
	await _snap("run_magpie")
	# An event's scene, and a Bloodied Oath (phase 5c step 8c).
	flow.close_shop()
	flow.state.phase = RunState.Phase.NODES
	flow.state.nodes.assign(["event:kneeling_knight", "oath"])
	flow.choose_node(0)
	day.refresh()
	await _snap("run_event")
	flow.state.phase = RunState.Phase.NODES
	flow.choose_node(1)
	day.refresh()
	await _snap("run_oath")
	# Act 2, the Glassmere (phase 8 part 3): every hero transformed, the
	# route on day 4 (its fights specialized), and a fight on the water.
	for hero: RunState.Hero in flow.state.heroes:
		hero.transformed = true
	flow.state.apex_open = true
	flow._next_act()
	for hero: RunState.Hero in flow.state.heroes:
		flow.vow_apex(hero.id, flow.run.content.paths[hero.path].apexes[0].id)
	flow.state.day = 4
	flow._start_day()
	day.refresh()
	await _snap("act2_route")
	flow.choose_fight(0)
	_main.show_day()
	_main.show_run_fight()
	var wet: ArenaScreen = _main.screen as ArenaScreen
	wet._fight()
	for frame: int in 8 * 30:
		wet._process(1.0 / 30.0)
	await _snap("act2_fight_8s")
	wet.skip()
	wet.continue_run()
	day = _main.screen as RunDayScreen
	# Act 3, the Shattered Crown (8c-6d): every hero at their apex, the boss
	# day's card (what the rift learned from the fights so far), and the
	# Heart's fight over the void.
	for hero: RunState.Hero in flow.state.heroes:
		hero.apex_earned = true
	flow._next_act()
	flow.state.day = 7
	flow._start_day()
	day.refresh()
	await _snap("act3_boss_route")
	flow.choose_fight(0)
	_main.show_day()
	_main.show_run_fight()
	var void_fight: ArenaScreen = _main.screen as ArenaScreen
	void_fight._fight()
	for frame: int in 10 * 30:
		void_fight._process(1.0 / 30.0)
	await _snap("act3_heart_10s")
	void_fight.skip()
	void_fight.continue_run()
	day = _main.screen as RunDayScreen
	flow.state.phase = RunState.Phase.ENDED
	flow.state.outcome = RunState.Outcome.WON
	day.refresh()
	await _snap("run_end")


func _snap(name: String) -> void:
	# Past a scene's fade.
	if _main._fade != null and _main._fade.is_valid():
		_main._fade.custom_step(5.0)
	for frame: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	_shot += 1
	var path: String = _out.path_join("%02d_%s.png" % [_shot, name])
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
