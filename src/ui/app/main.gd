class_name Main
extends Control
## The game's root: the scene behind the screen (UiScreen.scene, one fading
## into the next, with a dark over it so words read), the current screen in
## the middle, and the hover card, a toast, and the Escape menu (PauseMenu)
## floating over everything. After the rebuild's
## gut (docs/plans/rebuild-build-order.md, phase 0) the screens are the
## title and Practice (phase 3: the encounter list, then placement and the
## fight on ArenaScreen), and the run (phase 5: the new-run screen, then day
## by day on RunDayScreen, and each fight on ArenaScreen).
## Main moves between screens on their signals. Practice's session (the
## remembered formation, speed, and seed) lives here while the game is open;
## the run's session is saved after every action (RunSave), and Continue on
## the title loads it.

## Where scenes and the darks over them are.
const SCENES: String = "res://art/ui/%s"
const SHADES: String = "res://art/ui/frames/shade_%s"
## How long one scene takes to fade into the next, in seconds.
const SCENE_FADE: float = 0.35
## Where the old game kept its run. Saves from before the rebuild can't be
## loaded, so the title drops one quietly (decided in the build order).
const OLD_SAVE_PATH: String = "user://run.json"

## Tests point this somewhere harmless.
var old_save_path: String = OLD_SAVE_PATH
var screen: UiScreen = null
## Made the first time Practice opens (it loads the content then).
var practice: PracticeSession = null
## The run under way (null: none open).
var run_session: RunSession = null
## Where the run is saved (tests point it somewhere harmless).
var run_save_path: String = RunSave.PATH
## Endless's records (phase 8 part 1; tests point it elsewhere).
var records_path: String = RunRecords.PATH
## What's been met and unlocked (Codex; tests point it elsewhere).
var codex_path: String = Codex.PATH
var _run_content: RunContent = null
var hover_card: HoverCard
var backdrop: TextureRect
## The Escape menu while it's open (null: closed).
var pause_menu: PauseMenu = null
## The tip showing (null: none), and those waiting, its own first.
var tip_card: TipCard = null
var _tips: Array[String] = []
## The last scene, fading out over the new one, and the dark over both.
var _leaving: TextureRect
var _shade: TextureRect
var _fade: Tween = null
var _screen_slot: ScrollContainer
var _margin: MarginContainer
var _toast: Toast


func _ready() -> void:
	RunSave.erase(old_save_path)
	theme = UiStyle.make_theme()
	get_window().title = TitleScreen.GAME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = UiStyle.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	backdrop = _picture()
	_leaving = _picture()
	_shade = _picture()
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	Settings.apply_window()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin = margin
	add_child(margin)
	_screen_slot = ScrollContainer.new()
	_screen_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen_slot.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(_screen_slot)
	hover_card = HoverCard.make()
	add_child(hover_card)
	_toast = Toast.new()
	_toast.visible = false
	_toast.add_theme_font_size_override("font_size", 20)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y += 64
	_toast.add_theme_color_override("font_outline_color", UiStyle.UMBER_900)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	resized.connect(_fit_pictures)
	show_title()


func _picture() -> TextureRect:
	var rect := TextureRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func show_title() -> void:
	var title := TitleScreen.new()
	title.can_continue = RunSave.has_save(run_save_path)
	title.continue_line = saved_line()
	title.codex_requested.connect(show_codex)
	title.guide_requested.connect(show_guide.bind(show_title))
	title.practice_requested.connect(show_encounters)
	title.run_requested.connect(show_run_start)
	title.continue_requested.connect(continue_run)
	show_screen(title)


## Where the saved run stands: "Act 2, day 3 · Brannoc, Maren, and Vell".
func saved_line() -> String:
	var state: RunState = RunSave.load_state(run_save_path) if RunSave.has_save(run_save_path) else null
	if state == null:
		return ""
	var names: PackedStringArray = PackedStringArray()
	for hero: RunState.Hero in state.heroes:
		names.append(hero.id.capitalize())
	return "Act %d, %s · %s" % [state.act, "endless" if state.endless else "day %d" % state.day, ", ".join(names)]


## The run's content, loaded the first time a run opens.
func run_content() -> RunContent:
	if _run_content == null:
		_run_content = RunContent.load_dir("res://data", ContentDb.load_dir("res://data"), false)
	return _run_content


## Vowing the heroes for a new run, with a seed drawn now (the only thing
## the clock decides; the run itself is its seed's).
func show_run_start(run_seed: int = 0) -> void:
	if run_seed <= 0:
		run_seed = int(Time.get_ticks_usec() % 1000000) + 1
	var start: RunStartScreen = RunStartScreen.make(run_content(), run_seed, Codex.open(codex_path).open_tier(run_content()))
	start.run_started.connect(start_run)
	start.back_requested.connect(show_title)
	show_screen(start)


func start_run(vows: Dictionary[String, String], run_seed: int, testing: bool = false, tier: int = 0) -> void:
	var errors: Array[String] = []
	run_session = RunSession.begin(run_content(), run_seed, vows, errors, run_save_path, testing, tier)
	if run_session != null:
		run_session.records_path = records_path
	if run_session == null:
		toast(errors[0] if not errors.is_empty() else "The run couldn't start")
		return
	run_session.flow.offer_start_relics()
	_open_session()
	run_session.save()
	show_day()


## A run's session as the player has it set, with their Codex.
func _open_session() -> void:
	run_session.speed = float(Settings.value("fight_speed"))
	run_session.codex = Codex.open(codex_path)


## Loads the saved run and goes on from it.
func continue_run() -> void:
	var state: RunState = RunSave.load_state(run_save_path)
	if state == null:
		RunSave.erase(run_save_path)
		toast("That run was saved by another version, so it can't be loaded.")
		show_title()
		return
	run_session = RunSession.over(run_content(), RunFlow.resume(run_content(), state), run_save_path)
	run_session.records_path = records_path
	_open_session()
	show_day()


## The run's day between fights.
func show_day() -> void:
	var day: RunDayScreen = RunDayScreen.make(run_session)
	day.fight_requested.connect(show_run_fight)
	day.finished.connect(end_run)
	show_screen(day)


## The waiting fight (the day's, or a Hunt), placed and played on the arena.
func show_run_fight() -> void:
	var arena: ArenaScreen = ArenaScreen.make(run_session, run_session.flow.fight_encounter())
	arena.back_requested.connect(show_day)
	arena.run_fight_done.connect(finish_run_fight)
	show_screen(arena)


## Records the fight the arena played (exactly RunFlow's), saves, and goes
## back to the day.
func finish_run_fight(formation: Dictionary[String, Vector2i], result: FightResult) -> void:
	run_session.remember(formation)
	run_session.flow.record(formation, result)
	run_session.save()
	show_day()


## The run is over: its save goes, and the title comes back.
func end_run() -> void:
	RunSave.erase(run_save_path)
	run_session = null
	show_title()


## Practice's list of encounters.
func show_encounters() -> void:
	if practice == null:
		practice = PracticeSession.make(ContentDb.load_dir("res://data"))
		practice.speed = float(Settings.value("fight_speed"))
	var list: EncounterListScreen = EncounterListScreen.make(practice.content, practice)
	list.encounter_picked.connect(show_arena)
	list.back_requested.connect(show_title)
	show_screen(list)


## Placement, then the fight, for one encounter.
func show_arena(encounter_id: String) -> void:
	var arena: ArenaScreen = ArenaScreen.make(practice, encounter_id)
	arena.back_requested.connect(show_encounters)
	show_screen(arena)


## The Codex: what the rift holds, and what's been found of it.
func show_codex() -> void:
	var codex: CodexScreen = CodexScreen.make(run_content(), Codex.open(codex_path))
	codex.back_requested.connect(show_title)
	show_screen(codex)


## How to play; `back` is where it goes back to.
func show_guide(back: Callable) -> void:
	var guide := GuideScreen.new()
	guide.back_requested.connect(back)
	show_screen(guide)


# --- the Escape menu ----------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if pause_menu != null:
		pause_menu.back()
	elif screen != null and not screen.escape():
		open_menu()


## Opens the Escape menu over the screen (a fight under it pauses).
func open_menu() -> void:
	if pause_menu != null:
		return
	var in_run: bool = run_session != null and run_session.state().phase != RunState.Phase.ENDED
	pause_menu = PauseMenu.make(in_run, "This run's seed is %d (put it in a bug report)." % run_session.state().seed_value if in_run else "")
	pause_menu.resumed.connect(close_menu)
	pause_menu.guide_requested.connect(_guide_over)
	pause_menu.abandon_requested.connect(abandon_run)
	pause_menu.title_requested.connect(func() -> void:
		close_menu()
		run_session = null
		show_title())
	pause_menu.quit_requested.connect(func() -> void: get_tree().quit())
	add_child(pause_menu)
	screen.paused_by_menu(true)


func close_menu() -> void:
	if pause_menu == null:
		return
	remove_child(pause_menu)
	pause_menu.queue_free()
	pause_menu = null
	screen.paused_by_menu(false)


## How to play, laid over the screen so nothing under it is lost.
func _guide_over() -> void:
	var over := Control.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.z_index = 60
	var back := ColorRect.new()
	back.color = Color(UiStyle.UMBER_950, 0.97)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(back)
	var guide := GuideScreen.new()
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(guide)
	guide.setup()
	guide.back_requested.connect(over.queue_free)
	add_child(over)


## Gives the run up: it ends lost, and its end screen shows.
func abandon_run() -> void:
	close_menu()
	if run_session != null:
		run_session.act(run_session.flow.abandon)
		show_day()


## Shows a tip, once ever, after any already up (F-5). A new step's puts away
## the last step's, read or not (one never read shows again another time).
func show_tip(id: String) -> void:
	if id in TipCard.STEPS:
		_tips.assign(_tips.filter(func(other: String) -> bool: return other == id or not other in TipCard.STEPS))
		if tip_card != null and not _tips.has(tip_card.tip):
			tip_card.queue_free()
			tip_card = null
			_next_tip()
	if not Settings.is_on("tips") or TipCard.seen(id) or _tips.has(id):
		return
	_tips.append(id)
	if tip_card == null:
		_next_tip()


func _next_tip() -> void:
	if tip_card != null:
		TipCard.mark(tip_card.tip)
		_tips.erase(tip_card.tip)
		tip_card.queue_free()
		tip_card = null
	if _tips.is_empty() or not Settings.is_on("tips"):
		return
	tip_card = TipCard.make(_tips[0])
	tip_card.closed.connect(_next_tip)
	add_child(tip_card)
	tip_card.position = TipCard.PLACES.get(tip_card.tip, TipCard.PLACE)


## A screen's tips go with it (one never read shows again another time).
func _close_tips() -> void:
	_tips.clear()
	if tip_card != null:
		tip_card.queue_free()
		tip_card = null


## Replaces the current screen.
func show_screen(next: UiScreen) -> void:
	if screen != null:
		_screen_slot.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen_slot.add_child(screen)
	for side: String in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, 0 if screen.full_bleed else 16)
	_close_tips()
	screen.tip.connect(show_tip)
	screen.setup()
	screen.scene_changed.connect(_show_scene)
	_show_scene()


## A map starts at the window's left edge, whatever the window's shape
## (ActMap lays its days out the same way); other scenes are centered.
func _fit_pictures() -> void:
	for picture: TextureRect in [backdrop, _leaving]:
		var from_left: bool = picture.texture != null and picture.texture.resource_path.contains("/ui/map/")
		picture.offset_right = maxf(size.y * picture.texture.get_width() / picture.texture.get_height() - size.x, 0.0) if from_left else 0.0


## The scene to show for `scene`: itself, or while the look over its picture
## hasn't painted it yet, the act's own view.
static func scene_shown(scene: String, act: int) -> String:
	var view: String = "arena/backdrop" + ("_act%d" % act if act > 1 else "")
	return view if ArtPath.is_under(SCENES % scene, SCENES % view) else scene


## The current screen's scene, fading in over the last one.
func _show_scene() -> void:
	backdrop.visible = screen.shows_backdrop
	_shade.visible = screen.shows_backdrop and not screen.shade.is_empty()
	_leaving.visible = false
	if not screen.shows_backdrop:
		return
	if _shade.visible:
		_shade.texture = ArtFile.texture(SHADES % screen.shade)
	var next: Texture2D = ArtFile.texture(SCENES % Main.scene_shown(screen.scene, run_session.state().act if run_session != null else 1))
	if next == backdrop.texture or next == null:
		return
	_leaving.texture = backdrop.texture
	backdrop.texture = next
	_fit_pictures()
	if _leaving.texture == null or not is_inside_tree():
		return
	_leaving.visible = true
	_leaving.modulate.a = 1.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_leaving, "modulate:a", 0.0, SCENE_FADE)
	_fade.tween_callback(_leaving.hide)


## A short message over everything.
func toast(message: String) -> void:
	_toast.show_message(message)
