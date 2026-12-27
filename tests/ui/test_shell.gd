extends GutTest
## The shell round the run (docs/plans/phases/finish-plan.md, F-3, F-5, F-6),
## through a real Main: the Escape menu, abandoning a run, settings kept,
## tips shown once, the difficulties on the new-run screen, the Codex, How to
## play, and the words' tooltips.

const MainScript = preload("res://src/ui/app/main.gd")
const U = preload("res://tests/ui/ui_test_kit.gd")
const FILES: Array[String] = ["user://test_shell_run.json", "user://test_shell_records.json", "user://test_shell_codex.json", "user://test_shell_settings.json", "user://test_shell_tips.json"]
const TEAM: Dictionary[String, String] = {"brannoc": "hearthwall", "maren": "deadeye", "vell": "wardweaver"}

var _run: RunContent


func before_all() -> void:
	_run = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"))


func after_each() -> void:
	for file: String in FILES:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	Settings.use(FILES[3])
	TipCard.use(FILES[4])


func _main() -> Main:
	Settings.use(FILES[3])
	TipCard.use(FILES[4])
	var main: Main = MainScript.new()
	main.old_save_path = "user://test_shell_old.json"
	main.run_save_path = FILES[0]
	main.records_path = FILES[1]
	main.codex_path = FILES[2]
	main._run_content = _run
	add_child_autofree(main)
	return main


func _escape(main: Main) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	main._unhandled_key_input(key)


func test_escape_opens_the_menu_and_goes_back() -> void:
	var main: Main = _main()
	_escape(main)
	assert_null(main.pause_menu, "the title is its own menu")
	main.start_run(TEAM, 7)
	_escape(main)
	assert_not_null(main.pause_menu)
	assert_string_contains(U.text_of(main.pause_menu), "seed is 7")
	assert_true(U.press(main.pause_menu, "Settings"))
	assert_eq(main.pause_menu.page, "settings")
	_escape(main)
	assert_eq(main.pause_menu.page, "menu", "a page back first")
	_escape(main)
	assert_null(main.pause_menu)
	# An open hero panel closes before the menu opens.
	(main.screen as RunDayScreen).open_panel("maren")
	_escape(main)
	assert_null(main.pause_menu)
	assert_false((main.screen as RunDayScreen).hero_panel.visible)
	await wait_physics_frames(1)


func test_the_menu_pauses_a_fight() -> void:
	var main: Main = _main()
	main.start_run(TEAM, 7)
	main.run_session.flow.choose_fight(0)
	main.show_run_fight()
	var arena: ArenaScreen = main.screen
	arena._fight()
	_escape(main)
	assert_true(arena.player.paused)
	_escape(main)
	assert_false(arena.player.paused, "on from where it was")
	arena.toggle_pause()
	_escape(main)
	_escape(main)
	assert_true(arena.player.paused, "paused before, paused after")
	await wait_physics_frames(1)


func test_giving_a_run_up() -> void:
	var main: Main = _main()
	main.start_run(TEAM, 7)
	_escape(main)
	assert_true(U.press(main.pause_menu, "Abandon the run"))
	assert_eq(main.pause_menu.page, "abandon", "it asks once")
	assert_true(U.press(main.pause_menu, "Abandon it"))
	assert_null(main.pause_menu)
	assert_string_contains(U.text_of(main.screen), "the run is lost")
	assert_eq(Codex.open(FILES[2]).runs.size(), 1, "it counts")
	assert_true(U.press(main.screen, "Back to the title"))
	assert_false(RunSave.has_save(FILES[0]))
	await wait_physics_frames(1)


func test_settings_are_kept() -> void:
	Settings.use(FILES[3])
	assert_eq(Settings.is_on("testing_tools"), false, "off by default")
	var panel: SettingsPanel = SettingsPanel.make()
	add_child_autofree(panel)
	panel.switches["testing_tools"].button_pressed = true
	panel.speeds[2.0].pressed.emit()
	Settings.use(FILES[3])
	assert_true(Settings.testing_tools(), "read back from the file")
	assert_eq(float(Settings.value("fight_speed")), 2.0)
	var file := FileAccess.open(FILES[3], FileAccess.WRITE)
	file.store_string("not json")
	file.close()
	Settings.use(FILES[3])
	assert_eq(Settings.value("fight_speed"), 1.0, "a broken file is the defaults")


func test_a_tip_shows_once() -> void:
	var main: Main = _main()
	main.start_run(TEAM, 7)
	assert_not_null(main.tip_card)
	assert_eq(main.tip_card.tip, "route")
	assert_true(U.press(main.tip_card, "Got it"))
	assert_true(TipCard.seen("route"))
	main.show_day()
	assert_null(main.tip_card)
	TipCard.forget()
	Settings.change("tips", false)
	main.show_day()
	assert_null(main.tip_card, "turned off")
	await wait_physics_frames(1)


func test_the_difficulties() -> void:
	var main: Main = _main()
	main.show_run_start(5)
	var start: RunStartScreen = main.screen
	assert_eq(start.tier_buttons.map(func(button: Button) -> bool: return button.disabled), [false, true, true, true, true, true], "one at a time")
	var codex: Codex = Codex.open(FILES[2])
	codex.won_tier = 0
	codex.save()
	main.show_run_start(5)
	start = main.screen
	assert_true(U.press(start, "Twisted"))
	assert_true(U.press(start, "Into the rift"))
	assert_eq(main.run_session.state().tier, 1)
	assert_string_contains(U.text_of(main.screen), "Twisted", "the top bar says so")
	await wait_physics_frames(1)


func test_a_team_without_a_tank_is_told() -> void:
	var main: Main = _main()
	main.show_run_start(5)
	var start: RunStartScreen = main.screen
	assert_false(U.text_of(start).contains("No tank"))
	start.draft_hero("brannoc")
	start.draft_hero("tamsin")
	assert_string_contains(U.text_of(start), "No tank")
	await wait_physics_frames(1)


func test_a_veiled_rift_tells_nothing_before_the_fight() -> void:
	var main: Main = _main()
	main.start_run(TEAM, 7, false, _run.tiers.size() - 1)
	var flow: RunFlow = main.run_session.flow
	flow.decline_relic()
	flow.state.day = 4
	flow._start_day()
	main.show_day()
	assert_true((flow.state.today_specs[0] as Array).any(func(id: Variant) -> bool: return not str(id).is_empty()), "something is specialized")
	var text: String = U.text_of(main.screen)
	assert_string_contains(text, "veiled")
	assert_false(text.contains("Specialized:"))
	await wait_physics_frames(1)


## The Credits page names everyone CREDITS.md does, and the engine's license.
func test_the_credits() -> void:
	var sections: Array[Array] = Credits.read()
	var names: Array = sections.map(func(section: Array) -> String: return section[0])
	assert_eq(names, ["Fonts", "Figures", "Paintings", "Icons", "Engine"], "the tools aren't in the game")
	for section: Array in sections:
		assert_gt((section[1] as Array).size(), 0)
		for row: Dictionary in section[1]:
			for column: String in ["Asset", "Author", "Source", "License"]:
				assert_false(String(row.get(column, "")).is_empty(), "%s: %s" % [section[0], column])
	var main: Main = _main()
	main.show_guide(main.show_title)
	(main.screen as GuideScreen).show_page(GuideScreen.PAGES.size() + 1)
	var text: String = U.text_of(main.screen)
	for word: String in ["Kay Lousberg", "Delapouite", "CC BY 3.0", "Permission is hereby granted"]:
		assert_string_contains(text, word)
	await wait_physics_frames(1)


func test_the_codex_and_the_guide() -> void:
	var main: Main = _main()
	assert_true(U.press(main.screen, "Codex"))
	for index: int in CodexScreen.TABS.size():
		(main.screen as CodexScreen).show_tab(index)
		assert_false(U.text_of(main.screen).is_empty())
	assert_string_contains(U.text_of(main.screen), "Not found yet.")
	assert_true(U.press(main.screen, "Back"))
	assert_true(U.press(main.screen, "How to play"))
	(main.screen as GuideScreen).show_page(GuideScreen.PAGES.size())
	assert_string_contains(U.text_of(main.screen), "Rift Collapse")
	_escape(main)
	assert_true(main.screen is TitleScreen)
	await wait_physics_frames(1)


func test_the_words() -> void:
	var content: ContentDb = _run.content
	for term: Array in Glossary.TERMS:
		assert_false(Glossary.line(term, content).contains("{"), "%s's numbers are filled in" % term[0])
	assert_eq(Glossary.terms_in("Her Marks last longer.").map(func(term: Array) -> String: return term[0]), ["Marked"])
	assert_eq(Glossary.terms_in("A remarkable burning marker"), [] as Array[Array], "whole words, as cards write them")
	assert_string_contains(Glossary.about("Applies 2 Burn.", content), "damage a second for each stack")


## A tip is as tall as its words, not the window, and goes when its step does.
func test_a_tip_fits_its_words_and_its_step() -> void:
	var main: Main = _main()
	main.start_run(TEAM, 7)
	_escape(main)
	_escape(main)
	assert_eq(main.tip_card.tip, "route")
	await wait_process_frames(4)
	assert_lt(main.tip_card.size.y, 320.0)
	main.show_tip("loadout")
	assert_eq(main.tip_card.tip, "loadout")
	main.show_tip("route")
	assert_eq(main.tip_card.tip, "route", "never read, so it shows again")
	await wait_process_frames(2)


func test_every_tip_has_its_words() -> void:
	for id: String in TipCard.TIPS:
		assert_eq(TipCard.TIPS[id].size(), 2, id)
