class_name ArenaScreen
extends UiScreen
## Placement and the fight on one screen (docs/plans/phases/rebuild-phase3-fight-sandbox.md,
## sections 1, 3, and 4): placement (dragging heroes, the enemy panel on
## hover, Fight), then the fight played live by a FightPlayer on the same
## board.
##   - A move is tried on a copy of the formation and kept only if the sim
##     finds the result legal (PracticeSession.errors); otherwise the hex
##     flashes. Dropping a hero on another swaps them.
##   - Fight remembers the formation for the session (Decision 4) and starts
##     the fight at once, at the session's speed (Decision 2).
##   - During the fight: pause, 0.5x, 1x, 2x, skip to the end, and restart,
##     with keys Space, 1-3, and S. The player's one command is on the
##     heroes' cards (HeroBar), or Q, W, and E. Place again goes back to placement with
##     the same formation.
##   - The result (section 1), over the darkened board when the fight ends:
##     the outcome and length, how each hero came out, and the
##     fight chart (and, with the testing tools on, the seed, paths, tactics,
##     and deeds in words); Rematch fights the same placement with the next seed, and
##     Watch again replays this one. Back returns to the encounter list.
##   - The layout (docs/plans/art/painted-look.md, section 5): the painting
##     fills the screen and the fight stands on its ground, side to side
##     (ArenaView). Over it, only what matters now: the fight's name in the top
##     left corner, the heroes in the painting's near edge, and the one thing
##     to press in the bottom right. Everything else opens when it's asked
##     for: an enemy's details beside the fight while it's hovered, the fight
##     chart ("Damage", or D) and the log (L) with their buttons.
##   - The combat log opens on the left (remembered in the session; closed at
##     first). Clicking a unit filters the log to it. Banners over the board
##     for a phase, the collapse.
##   - Unit details (section 7, Decision 3): hovering an enemy fills the side
##     panel, at any time (with its numbers now, in a fight); clicking a hero
##     while the fight isn't playing (placement, paused, or over) opens its
##     popup beside it, which a click elsewhere closes, and so does the fight
##     playing on.
##   - Tactics (docs/plans/phases/rebuild-phase3b-tactics.md, section 4): while
##     placing, the hero popup's Tactic row sets the hero's tactic in the
##     session (the board shows it under the hero's name); in a fight it
##     names the one taken, and so does the result.
##   - Paths (docs/plans/phases/rebuild-phase4-paths.md, section 6): clicking a hero
##     while placing opens the hero panel (HeroPanel) instead of the popup:
##     its Path tab vows or transforms the hero, its Loadout tab sets the
##     tactic, both kept in the session. A transformed Trapper's snares are
##     dragged like heroes, and the sim decides what's legal. The result
##     names each hero's path and what the fight put into each deed (the
##     panel shows it too).

signal fight_requested(setup: FightSetup)
signal back_requested
## A run's fight is over and Continue was pressed (phase 5): Main records it.
signal run_fight_done(formation: Dictionary[String, Vector2i], result: FightResult)

## The details' and the log's widths, and the room kept round the screen.
const SIDE_WIDTH: int = 380
const LOG_WIDTH: int = 440
const EDGE: float = 44.0
const FIGHT_HINT: String = "Hover an enemy to read it. Pause to read a hero."
## How wide the result's chart is.
const RESULT_WIDTH: float = 760.0

var session: PracticeSession
## The run's session when this is a run's fight (null in Practice): the top
## bar is the run's, the result has Continue instead of Rematch, and the
## fight can't be fought again.
var run_session: RunSession = null
var encounter: EncounterDef
var formation: Dictionary[String, Vector2i] = {}
var view: ArenaView
var enemy_panel: EnemyPanel
var hero_popup: HeroPopup
var hero_panel: HeroPanel
## The hero bar along the bottom (the playtester's mock): clicking a hero's
## card opens its panel.
var hero_bar: HeroBar
var seed_label: Label
var fight_button: Button
var error_label: Label
var hint_label: Label
## Set while the fight is on screen (placement: null).
var player: FightPlayer = null
var clock_label: Label
var outcome_label: Label
## The result, shown when the fight ends in place of the controls.
var result_box: VBoxContainer
var _title_box: VBoxContainer
## A boss's name and HP, in a fight.
var boss_bar: BossBar
var result_panel: PanelContainer
var _result_heroes: HBoxContainer
var _resume_after: bool = false
var result_story: Label = null
var _result_glow: ResultGlow
var result_details: Label
var result_chart: FightChart
var _controls_box: VBoxContainer
var _result_shown: bool = false
var pause_button: Button
var speed_buttons: Array[Button] = []
var target_lines: CheckButton
## Pixel art (for testing, docs/plans/art/art-style-guide.md, Question SF):
## its toggle, and the filter laid over the painting and the fight.
var pixel_toggle: CheckButton
var pixel_filter: PixelFilter
## The combo readout (for testing only, phase 5c step 9a; part 7, section
## 7): its toggle, what it shows under the chart, and its counts.
var combo_toggle: CheckButton
var combo_readout: Label
var combo: ComboTally
var log_button: Button
## The fight chart, in its panel, and what opens it.
var chart: FightChart
var chart_panel: PanelContainer
var chart_button: Button
## The combat log's popup, on the left.
var log_popup: PanelContainer
var log_panel: LogPanel
var banners: FightBanners
var names: FightNames
var tally: FightTally
var _placement_box: VBoxContainer
var _fight_box: VBoxContainer
var _back_button: Button
var _place_again: Button


static func make(practice: PracticeSession, encounter_id: String) -> ArenaScreen:
	var screen := ArenaScreen.new()
	screen.session = practice
	screen.run_session = practice as RunSession
	screen.encounter = practice.content.encounters[encounter_id]
	screen.full_bleed = true
	screen.formation = practice.formation_for(encounter_id)
	practice.fit_snares(encounter_id, screen.formation)
	return screen


func build() -> void:
	shows_backdrop = false
	add_theme_constant_override("separation", 0)
	var ground := Control.new()
	ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	# The painting everything stands in.
	var sky := TextureRect.new()
	sky.texture = ArenaView.act_art(ArenaView.ART_DIR + "stage", encounter.act)
	if sky.texture == null:
		sky.texture = ArenaView.act_art(ArenaView.ART_DIR + "backdrop", encounter.act)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(sky)
	view = ArenaView.new()
	view.sky = sky
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.add_child(view)
	pixel_filter = PixelFilter.make()
	ground.add_child(pixel_filter)
	var dusk := TextureRect.new()
	dusk.texture = ArtFile.texture(UiStyle.FRAMES % "shade_dusk")
	dusk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dusk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dusk.stretch_mode = TextureRect.STRETCH_SCALE
	dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(dusk)
	# A soft dark in the corner the words are in, so they read on any sky.
	var corner := TextureRect.new()
	corner.texture = UiStyle.corner_shade()
	corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	corner.size = Vector2(1100, 420)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(corner)
	_title_box = _build_title()
	ground.add_child(_title_box)
	boss_bar = BossBar.make()
	boss_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_bar.position.y = 26.0
	ground.add_child(boss_bar)
	ground.add_child(_build_purse())
	ground.add_child(_build_actions())
	enemy_panel = EnemyPanel.make()
	enemy_panel.custom_minimum_size.x = SIDE_WIDTH
	enemy_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	enemy_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	enemy_panel.position += Vector2(-EDGE, 96.0)
	enemy_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_panel.z_index = 3
	ground.add_child(enemy_panel)
	chart_panel = _build_chart_panel()
	ground.add_child(chart_panel)
	result_panel = _build_result()
	view.add_child(result_panel)
	log_popup = _build_log_popup()
	ground.add_child(log_popup)
	view.resized.connect(_fit_pixels)
	banners = FightBanners.make()
	banners.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banners.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banners.position.y = 24
	banners.z_index = 3
	view.add_child(banners)
	hero_popup = HeroPopup.make()
	hero_popup.z_index = 3
	view.add_child(hero_popup)
	set_process(false)
	view.hero_dropped.connect(move_hero)
	view.unit_hovered.connect(_on_hovered)
	view.unit_unhovered.connect(_on_unhovered)
	view.unit_clicked.connect(_on_clicked)
	view.ground_clicked.connect(hero_popup.close)
	view.may_stand = func(hero_id: String, hex: Vector2i) -> bool:
		return formation.get(hero_id, Vector2i(-1, -1)) == hex or session.errors(encounter.id, PracticeSession.moved(formation, hero_id, hex)).is_empty()
	# Its wrapped lines only know their height once laid out: place it again
	# then.
	hero_popup.minimum_size_changed.connect(_place_popup, CONNECT_DEFERRED)
	view.snare_dropped.connect(move_snare)
	view.hex_clicked.connect(_place_rock)
	hero_panel = HeroPanel.make(session)
	hero_panel.z_index = 5
	hero_bar = HeroBar.make(session)
	hero_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hero_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hero_bar.position += Vector2(20.0, -10.0)
	ground.add_child(hero_bar)
	ground.add_child(hero_panel)
	hero_bar.card_clicked.connect(open_panel)
	hero_bar.command_given.connect(command)
	hero_panel.closed.connect(func() -> void: hero_bar.select(""))
	# Deferred: choosing rebuilds the panel, buttons and all, so not while
	# the pressed button is still sending its signal.
	hero_panel.path_chosen.connect(choose_path, CONNECT_DEFERRED)
	hero_panel.apex_chosen.connect(choose_apex, CONNECT_DEFERRED)
	hero_panel.tactic_chosen.connect(choose_tactic, CONNECT_DEFERRED)
	set_pixel_art(session.pixel_art)
	_show()
	tip.emit("placement")


## Escape closes what's open over the board before it opens the menu.
func escape() -> bool:
	if hero_panel.visible:
		hero_panel.close()
		return true
	if hero_popup.visible:
		hero_popup.close()
		return true
	return false


## The Escape menu over a fight: it waits, and goes on after if it was
## playing.
func paused_by_menu(paused: bool) -> void:
	if player == null or player.finished():
		return
	if paused:
		_resume_after = not player.paused
		if _resume_after:
			toggle_pause()
	elif _resume_after:
		_resume_after = false
		if player.paused:
			toggle_pause()


## Moves a hero to a hex if the result is legal. Returns true if it moved.
func placement_hint() -> String:
	if run_session != null:
		var dig_in: String = " Dig In: click a hex of your zone for your rock." if run_session.state().dig_in and run_session.state().hunt.is_empty() else ""
		return "It tests %s. Drag your heroes onto your side, then Fight.%s" % [encounter.tests, dig_in]
	return "It tests %s. Drag your heroes onto your side, then Fight. Click a hero's card below to choose their path and tactic." % encounter.tests


## Dig In (a run): a click on a hex of the heroes' zone sets the rock there.
func _place_rock(hex: Vector2i) -> void:
	if run_session == null or player != null or not run_session.state().dig_in or not run_session.state().hunt.is_empty():
		return
	if not run_session.act(run_session.flow.place_rock.bind(hex)).is_empty():
		view.flash_hex(hex)
	else:
		# Whoever stood there (or their snare) steps aside.
		session.remember(formation)
		formation = session.formation_for(encounter.id)
		session.fit_snares(encounter.id, formation)
	_show()


func move_hero(hero_id: String, hex: Vector2i) -> bool:
	if formation.get(hero_id, Vector2i(-1, -1)) == hex:
		return false
	var trial: Dictionary[String, Vector2i] = PracticeSession.moved(formation, hero_id, hex)
	if not session.errors(encounter.id, trial).is_empty():
		view.flash_hex(hex)
		return false
	formation = trial
	_show()
	return true


## Moves one of a hero's placed snares to a hex if the result is legal.
## Returns true if it moved.
func move_snare(hero_id: String, index: int, hex: Vector2i) -> bool:
	if player != null or not session.move_snare(encounter.id, formation, hero_id, index, hex):
		view.flash_hex(hex)
		return false
	_show()
	return true


func current_setup() -> FightSetup:
	return session.setup(encounter.id, formation, session.seed_value)


## Where you are, in the top left corner: the fight's name, the day under
## it, and while placing what it tests.
func _build_title() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.position = Vector2(EDGE, 26.0)
	column.custom_minimum_size = Vector2(560, 0)
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(UiStyle.over_scene(UiStyle.heading(encounter.name, 46), 6))
	var where: String = "Practice · Act %d" % encounter.act if run_session == null else RunDayScreen.when(run_session)
	column.add_child(UiStyle.over_scene(UiStyle.label(where, 20, UiStyle.BONE_300), 6))
	hint_label = UiStyle.over_scene(UiStyle.label(placement_hint(), 18, UiStyle.BONE_300), 6)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint_label)
	seed_label = UiStyle.over_scene(UiStyle.label("", 16, UiStyle.TEXT_DIM), 6)
	seed_label.visible = Settings.testing_tools()
	column.add_child(seed_label)
	pixel_toggle = CheckButton.new()
	pixel_toggle.text = "Pixel art (for testing)"
	pixel_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pixel_toggle.toggled.connect(set_pixel_art)
	pixel_toggle.visible = Settings.testing_tools()
	column.add_child(pixel_toggle)
	return column


## What the run carries, in the top right corner.
func _build_purse() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.position += Vector2(-EDGE, 34.0)
	if run_session != null:
		RunDayScreen.fill_purse(row, run_session)
	return row


## What to press, in the bottom right corner: Fight while placing, then the
## fight's controls.
func _build_actions() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_END
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.position += Vector2(-EDGE, -34.0)
	_placement_box = VBoxContainer.new()
	_placement_box.add_theme_constant_override("separation", 12)
	column.add_child(_placement_box)
	error_label = UiStyle.over_scene(UiStyle.label("", 17, UiStyle.BAD), 6)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_placement_box.add_child(error_label)
	fight_button = primary_button("Fight", _fight, 300)
	fight_button.custom_minimum_size.y = 76
	fight_button.add_theme_font_override("font", UiStyle.font(UiStyle.HEADING_FONT))
	fight_button.add_theme_font_size_override("font_size", 34)
	fight_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_placement_box.add_child(fight_button)
	_fight_box = _build_fight_box()
	_fight_box.visible = false
	column.add_child(_fight_box)
	_back_button = UiStyle.quiet(UiStyle.button("Back to the day" if run_session != null else "Back", func() -> void: back_requested.emit()))
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_back_button)
	return column


## Opens a hero's panel from its card in the hero bar (clicking it again
## closes it). In a fight it pauses first, and the panel is for reading.
func open_panel(hero_id: String) -> void:
	if hero_panel.visible and hero_panel.showing == hero_id:
		hero_panel.close()
		return
	if playing():
		toggle_pause()
	hero_popup.close()
	hero_panel.editable = player == null and run_session == null
	hero_panel.apex_editable = hero_panel.editable
	hero_panel.open(hero_id)
	hero_bar.select(hero_id)


func _show() -> void:
	view.show_setup(current_setup(), session.content)
	hero_bar.refresh()
	seed_label.text = "Seed %d" % (current_setup().seed_value if run_session != null and current_setup() != null else session.seed_value)
	var errors: Array[String] = session.errors(encounter.id, formation)
	error_label.text = errors[0] if not errors.is_empty() else ""
	fight_button.disabled = not errors.is_empty()


func _on_hovered(unit_id: String) -> void:
	var kit_id: String = _kit_of(unit_id)
	if session.content.enemies.has(kit_id):
		enemy_panel.show_enemy(unit_id, session.content.enemies[kit_id], session.content, null if _veiled() else _def_of(unit_id))
		_show_live()


## On a veiled difficulty (TierDef), what the enemies carry isn't told before
## the fight.
func _veiled() -> bool:
	return run_session != null and player == null and run_session.run.veiled(run_session.state())


## The kit a unit on the board is: from the fight when there is one (so
## summons count), else from the placement.
func _kit_of(unit_id: String) -> String:
	if player != null:
		var unit: UnitState = player.sim.unit_by_id(unit_id)
		return unit.def.id if unit != null else ""
	for placed: UnitSetup in current_setup().units():
		if placed.id == unit_id:
			return placed.def.id
	return ""


## The kit a unit on the board fights with (a specialized enemy's too), or
## null.
func _def_of(unit_id: String) -> UnitDef:
	if player != null:
		var unit: UnitState = player.sim.unit_by_id(unit_id)
		return unit.def if unit != null else null
	for placed: UnitSetup in current_setup().units():
		if placed.id == unit_id:
			return placed.def
	return null


## Whether the fight is on screen and moving (not paused, not over).
func playing() -> bool:
	return player != null and not player.paused and not player.finished()


## Opens a hero's panel while placing (as its card in the hero bar does), or
## its popup beside its token in a fight.
func open_hero(unit_id: String) -> void:
	var hero_id: String = _kit_of(unit_id)
	if player == null:
		open_panel(hero_id)
		return
	var placed: UnitSetup = null
	for hero: UnitSetup in player.setup.heroes:
		if hero.id == unit_id:
			placed = hero
	hero_popup.show_hero(session.content.heroes[hero_id], session.content, placed.def, placed.path, placed.stage)
	# The fight's tactic: it can't change mid-fight.
	hero_popup.show_tactics(session.tactics_for(hero_id), placed.tactic.id if placed.tactic != null else "")
	hero_popup.set_meta("unit_id", unit_id)
	_show_live()
	_place_popup()


## Beside its hero: to the right, or to the left near the board's right
## edge (a hero who walked there in the fight), and kept on the board.
func _place_popup() -> void:
	if not hero_popup.visible:
		return
	hero_popup.reset_size()
	var hero_token: UnitToken = view.token(hero_popup.get_meta("unit_id"))
	var beside: Rect2 = hero_token.get_rect()
	var at: Vector2 = Vector2(beside.end.x + 12.0, beside.position.y)
	if at.x + hero_popup.size.x > view.size.x:
		at.x = beside.position.x - 12.0 - hero_popup.size.x
	at.x = clampf(at.x, 0.0, maxf(view.size.x - hero_popup.size.x, 0.0))
	at.y = clampf(at.y, 0.0, maxf(view.size.y - hero_popup.size.y, 0.0))
	hero_popup.position = at


## The shown enemy's and hero's numbers now, in a fight.
func _show_live() -> void:
	if player == null:
		return
	if not enemy_panel.showing.is_empty():
		enemy_panel.show_live(player.sim.unit_by_id(enemy_panel.showing))
	if hero_popup.visible:
		var hero_id: String = hero_popup.get_meta("unit_id")
		hero_popup.show_live(player.sim.unit_by_id(hero_id), UnitInfo.recent_lines(hero_id, player.sim.combat_log, names))


func _on_unhovered(unit_id: String) -> void:
	if not enemy_panel.showing.is_empty() and view.token(unit_id) != null and not view.token(unit_id).is_hero():
		enemy_panel.clear()


## Clicking a unit during the fight filters the log to it; clicking a hero
## while the fight is paused or over opens its popup (anything else closes
## it). While placing, a hero's panel opens from the hero bar, not the board.
func _on_clicked(unit_id: String) -> void:
	if player != null:
		log_panel.filter_to(unit_id)
	if player != null and not playing() and session.content.heroes.has(_kit_of(unit_id)):
		open_hero(unit_id)
	else:
		hero_popup.close()


## Sets a hero's tactic while placing ("": none), and shows it.
func choose_tactic(hero_id: String, tactic_id: String) -> void:
	if player != null:
		return
	session.set_tactic(hero_id, tactic_id)
	_show()
	if hero_panel.visible and hero_panel.showing == hero_id:
		hero_panel.show_hero(hero_id)
		hero_bar.select(hero_id)


## Puts a hero on a path at a stage while placing (base: no path), and
## shows it.
func choose_path(hero_id: String, path_id: String, stage: PathDef.Stage) -> void:
	if player != null:
		return
	session.set_path(hero_id, path_id, stage)
	session.fit_snares(encounter.id, formation)
	_show()
	if hero_panel.visible and hero_panel.showing == hero_id:
		hero_panel.show_hero(hero_id)


## Puts a hero on one of its path's apexes while placing (phase 8 part 2).
func choose_apex(hero_id: String, apex_id: String, stage: PathDef.Stage) -> void:
	if player != null:
		return
	session.set_apex(hero_id, apex_id, stage)
	session.fit_snares(encounter.id, formation)
	_show()
	if hero_panel.visible and hero_panel.showing == hero_id:
		hero_panel.show_hero(hero_id)


func _fight() -> void:
	if fight_button.disabled:
		return
	session.remember(formation)
	var fight_setup: FightSetup = current_setup()
	fight_requested.emit(fight_setup)
	start_fight(fight_setup)


# --- the fight ------------------------------------------------------------------

func _build_fight_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	clock_label = UiStyle.over_scene(UiStyle.heading("0.0s", 40), 6)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(clock_label)
	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", 4)
	box.add_child(_controls_box)
	var speeds := HBoxContainer.new()
	speeds.alignment = BoxContainer.ALIGNMENT_END
	speeds.add_theme_constant_override("separation", 2)
	_controls_box.add_child(speeds)
	pause_button = UiStyle.quiet(UiStyle.button("Pause", toggle_pause))
	speeds.add_child(pause_button)
	for speed: float in FightPlayer.SPEEDS:
		var button: Button = UiStyle.quiet(UiStyle.button(speed_text(speed), set_speed.bind(speed)))
		button.toggle_mode = true
		speed_buttons.append(button)
		speeds.add_child(button)
	speeds.add_child(UiStyle.quiet(UiStyle.button("Skip", skip)))
	var more := HBoxContainer.new()
	more.alignment = BoxContainer.ALIGNMENT_END
	more.add_theme_constant_override("separation", 2)
	box.add_child(more)
	chart_button = UiStyle.quiet(UiStyle.button("Damage", func() -> void: pass))
	chart_button.toggle_mode = true
	chart_button.tooltip_text = "Who did what (D)"
	chart_button.toggled.connect(set_chart_open)
	more.add_child(chart_button)
	log_button = UiStyle.quiet(UiStyle.button("Log", func() -> void: pass))
	log_button.toggle_mode = true
	log_button.tooltip_text = "Everything that happened (L)"
	log_button.toggled.connect(set_log_open)
	more.add_child(log_button)
	more.add_child(UiStyle.quiet(UiStyle.button("Restart", restart)))
	_place_again = UiStyle.quiet(UiStyle.button("Place again", place_again))
	_place_again.visible = run_session == null
	more.add_child(_place_again)
	return box


## The fight chart, over the painting's right side when it's asked for, with
## the testing tools under it.
func _build_chart_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.frame("panel_plain", 22, 16))
	panel.custom_minimum_size = Vector2(SIDE_WIDTH + 44, 0)
	# Over the buttons, clear of an enemy's details at the top.
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position += Vector2(-EDGE, -236.0)
	panel.z_index = 3
	panel.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	chart = FightChart.make(null)
	column.add_child(chart)
	target_lines = CheckButton.new()
	target_lines.text = "Target lines (for testing)"
	target_lines.toggled.connect(func(on: bool) -> void: view.fx.all_targets = on)
	target_lines.visible = Settings.testing_tools()
	column.add_child(target_lines)
	combo_toggle = CheckButton.new()
	combo_toggle.text = "Combo readout (for testing)"
	combo_toggle.toggled.connect(set_combo_readout)
	combo_toggle.visible = Settings.testing_tools()
	column.add_child(combo_toggle)
	combo_readout = UiStyle.label("", 14, UiStyle.TEXT_DIM)
	combo_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combo_readout.visible = false
	column.add_child(combo_readout)
	return panel


## The result, over the darkened fight: the outcome large at the top left,
## each hero standing as they came out, the chart beside them, and the way on
## in the bottom right corner.
func _build_result() -> PanelContainer:
	var panel := PanelContainer.new()
	var dark: StyleBoxFlat = UiStyle.box(Color(UiStyle.UMBER_950, 0.84), Color(0, 0, 0, 0), 0, 0)
	dark.content_margin_left = 64
	dark.content_margin_right = 44
	dark.content_margin_top = 44
	dark.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", dark)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.z_index = 4
	panel.visible = false
	result_box = VBoxContainer.new()
	result_box.add_theme_constant_override("separation", 12)
	result_box.visible = false
	_result_glow = ResultGlow.new()
	panel.add_child(_result_glow)
	panel.add_child(result_box)
	outcome_label = UiStyle.heading("", 72, UiStyle.TEXT)
	outcome_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_box.add_child(outcome_label)
	# Why it was lost (FightStory), right under it, so the replay of the day
	# can answer it.
	result_story = UiStyle.label("", 25, UiStyle.BONE_300)
	result_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_story.custom_minimum_size.x = 1100.0
	result_story.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var under := Control.new()
	under.custom_minimum_size.y = 8.0
	result_box.add_child(under)
	result_box.add_child(result_story)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 50)
	result_box.add_child(middle)
	_result_heroes = HBoxContainer.new()
	_result_heroes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_heroes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_result_heroes.add_theme_constant_override("separation", 20)
	middle.add_child(_result_heroes)
	var told := VBoxContainer.new()
	told.custom_minimum_size.x = RESULT_WIDTH
	told.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	told.add_theme_constant_override("separation", 16)
	middle.add_child(told)
	result_details = UiStyle.label("", 16, UiStyle.TEXT)
	result_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_details.visible = Settings.testing_tools()
	told.add_child(result_details)
	result_chart = FightChart.make(null)
	told.add_child(result_chart)
	var again := HBoxContainer.new()
	again.alignment = BoxContainer.ALIGNMENT_END
	again.add_theme_constant_override("separation", 14)
	result_box.add_child(again)
	for each: Array in [["Watch again", restart.bind(true), false], ["Continue", continue_run, true] if run_session != null else ["Rematch", rematch, true]]:
		var button: Button = UiStyle.button(each[0], each[1])
		button.add_theme_font_size_override("font_size", 25 if each[2] else 21)
		if each[2]:
			button.custom_minimum_size = Vector2(320, 74)
			UiStyle.primary(button)
		else:
			UiStyle.quiet(button)
		again.add_child(button)
	return panel


## The light behind the heroes as they came out: a warm one breaking behind
## them for a win; for a loss none, and ash over the ground.
class ResultGlow:
	extends Control
	var won: bool = true

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var middle := Vector2(size.x * 0.27, size.y * 0.56)
		if won:
			draw_set_transform(middle, 0.0, Vector2(1.5, 1.0))
			for ring: int in 22:
				var near: float = ring / 21.0
				draw_circle(Vector2.ZERO, size.y * lerpf(0.56, 0.10, near), Color(1.0, lerpf(0.42, 0.80, near), lerpf(0.20, 0.55, near), 0.022))
			draw_set_transform(Vector2.ZERO)
			return
		UiStyle.drag(self, Rect2(-40.0, 100.0, size.x * 0.36, 9.0), Color(UiStyle.BAD, 0.8))


## Each hero standing in the result, with what's left of its HP and what
## the fight put into its deed.
func _fill_result_heroes() -> void:
	for child: Node in _result_heroes.get_children():
		_result_heroes.remove_child(child)
		child.queue_free()
	var amounts: Array[FightResult.Deed] = player.sim.deed_amounts()
	# The team as placed: thralls and copies join the heroes' side as they
	# fight.
	for placed: UnitSetup in player.sim.setup.heroes:
		var hero: UnitState = player.sim.unit_by_id(placed.id)
		if hero == null or not session.content.heroes.has(hero.def.id):
			continue
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 3)
		_result_heroes.add_child(column)
		var form: String = ArenaView.form_of(placed)
		var figure: StandingFigure = StandingFigure.make(FigureArt.key_for(hero.def.id, true, form), 430.0)
		figure.custom_minimum_size = Vector2(240, 470)
		figure.feet_at = Vector2(0.5, 0.96)
		figure.modulate = Color.WHITE if hero.alive else Color(0.4, 0.37, 0.35)
		column.add_child(figure)
		var hero_name: Label = UiStyle.heading(names.name_of(hero.id), 30, UiStyle.TEXT)
		hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(hero_name)
		var bar := UiStyle.bar(float(hero.hp) / maxf(hero.max_hp, 1) if hero.alive else 0.0, UiStyle.GOOD, 8)
		column.add_child(bar)
		var said: Label = UiStyle.label("%d / %d HP" % [hero.hp, hero.max_hp] if hero.alive else "Fell", 16, UiStyle.TEXT_DIM if hero.alive else UiStyle.BAD)
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(said)
		if placed.path == null:
			continue
		var deed_def: DeedDef = placed.path.deed
		var key: String = placed.path.id
		if run_session != null:
			if run_session.state().hero(hero.def.id) == null:
				continue
			deed_def = run_session.deed_now(hero.def.id)
			key = run_session.deed_key(hero.def.id)
		for deed: FightResult.Deed in amounts:
			if deed.hero == hero.id and deed.path == key and deed.amount > 0:
				var gained: Label = UiStyle.label("Deed +%s" % UnitInfo.deed_amount_text(deed_def, deed.amount), 16, UiStyle.ACCENT_TEXT)
				gained.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				column.add_child(gained)


## The combat log's popup: the log, and a button that closes it.
func _build_log_popup() -> PanelContainer:
	var popup := PanelContainer.new()
	popup.add_theme_stylebox_override("panel", UiStyle.frame("panel_plain", 14, 12))
	popup.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	popup.offset_left = 24.0
	popup.offset_right = 24.0 + LOG_WIDTH
	popup.offset_top = 150.0
	popup.offset_bottom = -210.0
	popup.z_index = 4
	popup.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	popup.add_child(column)
	log_panel = LogPanel.make()
	column.add_child(log_panel)
	var close := UiStyle.button("Close", set_log_open.bind(false))
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(close)
	return popup


## "0.5x", "1x", "2x".
static func speed_text(speed: float) -> String:
	return ("%sx" % str(speed)).replace(".0x", "x")


## Plays `fight_setup` on the board, at the session's speed.
func start_fight(fight_setup: FightSetup) -> void:
	player = FightPlayer.make(fight_setup, session.content)
	player.speed = session.speed
	player.once = run_session != null
	hero_panel.close()
	seed_label.text = "Seed %d" % fight_setup.seed_value
	view.set_mode(ArenaView.Mode.FIGHT)
	_placement_box.visible = false
	_fight_box.visible = true
	# A run's fight is fought once: no way back to placement.
	_back_button.visible = run_session == null
	set_log_open(session.log_open)
	_begin()
	set_chart_open(session.chart_open)
	_refresh_controls()
	set_process(true)
	tip.emit("fight")


## The fight from its start (a new fight, or a restart): names, the chart's
## tally, and the log start over with the lines logged so far.
func _begin() -> void:
	names = FightNames.make(player.sim, session.content)
	tally = FightTally.make(player.setup, names.names)
	chart.set_tally(tally)
	var hero_ids: Array[String] = []
	for unit: UnitSetup in player.setup.heroes:
		hero_ids.append(unit.id)
	combo = ComboTally.of_log(CombatLog.new(), session.content.tuning.chain_limit, hero_ids)
	log_panel.start(names)
	banners.clear()
	banners.speed = player.speed
	view.fx.clear()
	outcome_label.text = ""
	_result_shown = false
	player.take_new()
	var so_far: Array[LogEntry] = []
	so_far.assign(player.sim.combat_log.entries)
	_on_entries(so_far)
	_on_frame()


## Hands log entries on: to the board's effects, the chart's tally, the log,
## and the banners (after a skip, only the last banner).
func _on_entries(entries: Array[LogEntry]) -> void:
	if entries.is_empty():
		return
	names.learn(player.sim)
	view.fx.add_entries(entries, player)
	var skipped: bool = entries.size() > FightFx.MAX_ANIMATED
	var last_banner: String = ""
	combo.add_all(entries)
	for entry: LogEntry in entries:
		tally.add(entry)
		var banner: String = FightBanners.text_for(entry, names)
		if banner == FightBanners.COLLAPSE_TEXT:
			tip.emit("collapse")
		if not skipped:
			banners.push(banner)
		elif not banner.is_empty():
			last_banner = banner
	if skipped:
		banners.clear()
		banners.push(last_banner)
	log_panel.add(entries)
	if chart.is_visible_in_tree():
		chart.refresh()
	if combo_readout.visible:
		_refresh_combo()


## Draws the arena as pixel art or not (for testing): the filter over the
## board, remembered for the session's next fights. It changes no fight.
func set_pixel_art(on: bool) -> void:
	session.pixel_art = on
	pixel_toggle.set_pressed_no_signal(on)
	pixel_filter.visible = on
	_fit_pixels()


## Lays the pixel filter over the painting and the fight; the words over
## them stay sharp.
func _fit_pixels() -> void:
	if pixel_filter == null or not pixel_filter.visible:
		return
	pixel_filter.cover(view.get_global_rect())


## Shows or hides the combo readout (for testing): the engines under the
## chart, and the damage rule's notes in the log.
func set_combo_readout(on: bool) -> void:
	combo_toggle.set_pressed_no_signal(on)
	combo_readout.visible = on
	log_panel.set_show_rule(on)
	if on and combo != null:
		_refresh_combo()


func _refresh_combo() -> void:
	var tallies: Array[FightResult.Deed] = []
	if player.sim.finished:
		tallies = CombatSim.result_of(player.sim).tallies
	combo_readout.text = combo_text(combo, names, tallies, _growth_label)


## A growing card's name and step size from its tally key ("upgrade:<id>",
## "relic:<id>"), or "" for one that isn't a growing card (a run's).
func _growth_label(key: String) -> String:
	var run_session := session as RunSession
	if run_session == null:
		return ""
	var id: String = key.get_slice(":", 1)
	var grows: GrowthDef = null
	var label: String = ""
	if key.begins_with("upgrade:") and run_session.run.upgrades.has(id):
		grows = run_session.run.upgrades[id].grows
		label = run_session.run.upgrades[id].name
	elif key.begins_with("relic:") and run_session.run.relics.has(id):
		grows = run_session.run.relics[id].grows
		label = run_session.run.relics[id].name
	return "" if grows == null else "%s (a step is %d)" % [label, grows.per]


## The readout's text: the fight's chains at the limit; each hero's engines
## (fires, from chains, deepest, what they added), the most first; then,
## once it's over, each growing card's count this fight (snowball tags).
static func combo_text(combo_tally: ComboTally, fight_names: FightNames, tallies: Array[FightResult.Deed], growth_label: Callable) -> String:
	var lines: Array[String] = ["Combos (for testing): %d at the chain limit" % combo_tally.at_limit]
	for engine: ComboTally.EngineRow in combo_tally.hero_engines():
		var engine_name: String = engine.name
		if not engine.unit_id.is_empty():
			engine_name = engine_name.replace(engine.unit_id, fight_names.name_of(engine.unit_id))
		var added: Array[String] = []
		for part: Array in [[engine.damage, "dmg"], [engine.healing, "heal"], [engine.shield, "shield"]]:
			if int(part[0]) > 0:
				added.append("%d %s" % [part[0], part[1]])
		lines.append("%s: %d fires, %d from chains, deepest %d%s" % [engine_name, engine.fires, engine.from_chains, engine.deepest,
			(" · " + ", ".join(added)) if not added.is_empty() else ""])
	for tally: FightResult.Deed in tallies:
		var label: String = growth_label.call(tally.path)
		if not label.is_empty():
			lines.append("Snowball: %s, %s +%d this fight" % [fight_names.name_of(tally.hero), label, tally.amount])
	return "\n".join(lines)


## Opens or closes the combat log's popup (remembered in the session).
func set_log_open(open: bool) -> void:
	session.log_open = open
	log_popup.visible = open and player != null
	log_button.set_pressed_no_signal(open)


## Opens or closes the fight chart (remembered in the session).
func set_chart_open(open: bool) -> void:
	session.chart_open = open
	chart_panel.visible = open and player != null and not player.finished()
	chart_button.set_pressed_no_signal(open)
	if chart_panel.visible:
		chart.refresh()


func toggle_pause() -> void:
	if player == null:
		return
	player.paused = not player.paused
	_refresh_controls()


## The player's command: `hero_id` uses its signature now (Commands), as the
## fight moves on if it's paused.
func command(hero_id: String) -> void:
	if player == null or hero_id.is_empty() or not player.order(hero_id).is_empty():
		return
	_show_command()


## The command on the heroes' cards, and what it's doing under the fight's
## name.
func _show_command() -> void:
	hero_bar.show_commands(player, names)
	hint_label.text = "%s\n%s" % [command_text(player, names), FIGHT_HINT]


## How the player's command stands, in a line.
static func command_text(fight: FightPlayer, fight_names: FightNames) -> String:
	var sim: CombatSim = fight.sim
	if sim.command_spent:
		return "%s answered your command." % fight_names.name_of(sim.commanded.id)
	var called: String = HeroBar.called_now(fight)
	if not called.is_empty():
		return "%s is ready. Press Play." % fight_names.name_of(called) if fight.paused else ""
	if sim.commanded != null and sim.commanded.alive:
		return "%s is waiting for a target in reach. You can still call someone else." % fight_names.name_of(sim.commanded.id)
	if fight.once and fight.setup.heroes.all(func(hero: UnitSetup) -> bool: return fight.order_problem(hero.id) == "you've seen this part"):
		return "You've seen this part. You can call someone once it's past."
	return "Once a fight, call on a hero: they use their signature right now, free and %d%% stronger." % (fight.content.tuning.command_power_bp / 100)


func set_speed(speed: float) -> void:
	session.speed = speed
	banners.speed = speed
	if player != null:
		player.speed = speed
	_refresh_controls()


func skip() -> void:
	if player == null:
		return
	_on_entries(player.skip_to_end())
	_on_frame()


## A run's fight is over: hands its result on (it's exactly RunFlow's
## fight, played tick by tick).
func continue_run() -> void:
	if run_session == null or player == null or not player.finished():
		return
	set_process(false)
	run_fight_done.emit(formation.duplicate(), CombatSim.result_of(player.sim))


## The same placement again, with the next seed (seeds only change crits).
func rematch() -> void:
	session.seed_value += 1
	start_fight(current_setup())


## From its start: `again` to watch the same fight, or (outside a run) to try
## another command.
func restart(again: bool = false) -> void:
	if player == null:
		return
	player.restart(again)
	_begin()


## Back to placement with the same formation.
func place_again() -> void:
	player = null
	set_process(false)
	view.set_mode(ArenaView.Mode.PLACEMENT)
	hint_label.text = placement_hint()
	_fight_box.visible = false
	result_panel.visible = false
	_title_box.visible = true
	boss_bar.refresh(null)
	_placement_box.visible = true
	log_popup.visible = false
	chart_panel.visible = false
	banners.clear()
	hero_popup.close()
	hero_panel.close()
	enemy_panel.clear()
	_show()


func _process(delta: float) -> void:
	if player == null:
		return
	if not player.paused:
		banners.advance(delta)
	_on_entries(player.advance(delta))
	_on_frame()


## Draws the fight as it stands.
func _on_frame() -> void:
	view.sync_fight(player)
	hero_bar.refresh(player.sim)
	if playing():
		hero_popup.close()
		hero_panel.close()
	_show_live()
	_show_command()
	clock_label.text = "%.1fs" % player.fight_seconds()
	_controls_box.visible = not player.finished()
	result_box.visible = player.finished()
	result_panel.visible = player.finished()
	hero_bar.visible = not player.finished()
	_title_box.visible = not player.finished()
	boss_bar.refresh(player.sim if not player.finished() else null)
	_fight_box.visible = not player.finished()
	if player.finished():
		chart_panel.visible = false
	if player.finished() and not _result_shown:
		_show_result()


## Fills in the result once the fight is over.
func _show_result() -> void:
	_result_shown = true
	outcome_label.text = outcome_text(player.sim.outcome, player.fight_seconds())
	outcome_label.add_theme_color_override("font_color", UiStyle.BAD if player.sim.outcome == FightResult.Outcome.DEFEAT else UiStyle.BONE_100)
	_result_glow.won = player.sim.outcome != FightResult.Outcome.DEFEAT
	_result_glow.queue_redraw()
	result_story.text = "\n".join(FightStory.of_loss(player.sim, names.names))
	result_story.visible = not result_story.text.is_empty()
	result_details.text = result_text(player.sim, names)
	_fill_result_heroes()
	session.remember_deeds(player.sim)
	result_chart.set_tally(tally)


## "Seed 2 (it only changes crits)", then how each hero came out:
## "Brannoc 120/420 HP · Maren fell · Vell 300/300 HP", then the paths and
## tactics taken, if any: "Paths: Maren, Deadeye (vowed)", "Tactics: Maren,
## Hold your ground", then, for each hero on a path, what the fight put into
## its three deeds, the vowed path first: "Maren: Deadeye 1,240 · Trapper
## 0.0s · Volley 35" (the hero panel shows every hero's).
static func result_text(sim: CombatSim, fight_names: FightNames) -> String:
	var heroes: Array[String] = []
	var paths: Array[String] = []
	var tactics: Array[String] = []
	var deeds: Array[String] = []
	var amounts: Array[FightResult.Deed] = sim.deed_amounts()
	for placed: UnitSetup in sim.setup.heroes:
		var hero: UnitState = sim.unit_by_id(placed.id)
		if hero == null:
			continue
		var hero_name: String = fight_names.name_of(hero.id)
		heroes.append("%s %s" % [hero_name, "%d/%d HP" % [hero.hp, hero.max_hp] if hero.alive else "fell"])
		if placed.path != null:
			paths.append("%s, %s (%s)" % [hero_name, placed.path.name, PathDef.STAGE_NAMES[placed.stage]])
		if hero.tactic != null:
			tactics.append("%s, %s" % [hero_name, hero.tactic.name])
		var order: Array[PathDef] = placed.deed_paths.duplicate()
		if placed.path != null and order.has(placed.path):
			order.erase(placed.path)
			order.push_front(placed.path)
		var parts: Array[String] = []
		for path: PathDef in order:
			var amount: int = 0
			for deed: FightResult.Deed in amounts:
				if deed.hero == hero.id and deed.path == path.id:
					amount = deed.amount
			parts.append("%s %s" % [path.name, UnitInfo.deed_amount_text(path.deed, amount)])
		if placed.path != null and not parts.is_empty():
			deeds.append("%s: %s" % [hero_name, " · ".join(parts)])
	var text: String = "Seed %d (it only changes crits)\n%s" % [sim.setup.seed_value, " · ".join(heroes)]
	text += "\nPaths: %s" % " · ".join(paths) if not paths.is_empty() else ""
	text += "\nTactics: %s" % " · ".join(tactics) if not tactics.is_empty() else ""
	return text + ("\nDeeds this fight:\n%s" % "\n".join(deeds) if not deeds.is_empty() else "")


static func outcome_text(outcome: FightResult.Outcome, seconds: float) -> String:
	match outcome:
		FightResult.Outcome.VICTORY:
			return "Victory in %.1fs" % seconds
		FightResult.Outcome.DEFEAT:
			return "Defeat in %.1fs" % seconds
	return "A tie at %.1fs (it counts as a win)" % seconds


func _refresh_controls() -> void:
	pause_button.text = "Play" if player != null and player.paused else "Pause"
	for i: int in speed_buttons.size():
		speed_buttons[i].set_pressed_no_signal(is_equal_approx(FightPlayer.SPEEDS[i], session.speed))


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not event is InputEventKey or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	match (event as InputEventKey).keycode:
		KEY_SPACE:
			toggle_pause()
		KEY_1, KEY_2, KEY_3:
			set_speed(FightPlayer.SPEEDS[(event as InputEventKey).keycode - KEY_1])
		KEY_S:
			skip()
		KEY_Q, KEY_W, KEY_E:
			command(hero_bar.hero_for((event as InputEventKey).keycode))
		KEY_T:
			target_lines.button_pressed = not target_lines.button_pressed
		KEY_L:
			set_log_open(not log_popup.visible)
		KEY_D:
			set_chart_open(not chart_panel.visible)
		_:
			return
	get_viewport().set_input_as_handled()
