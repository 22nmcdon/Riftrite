class_name EncounterListScreen
extends UiScreen
## Practice's list of fights (docs/plans/phases/rebuild-phase3-fight-sandbox.md,
## section 1): every encounter in encounters.json's order (Act 1's, then
## Act 2's since phase 8 part 3), a card each with its name, what it tests,
## its act (from Act 2) and days, and its enemies (how many, name,
## archetype, and threat line). Picking one goes to its placement.
## Above them, the team (phase 8 part 4, Decision 6): a toggle per hero,
## three on; a hero whose paths aren't built yet fights at base. Below it,
## the shards held (phase 8 part 5, Decision 4): what Practice's fights hold
## for what reads them (Golden Aegis), from 0, in steps of 10.

signal encounter_picked(encounter_id: String)
signal back_requested

const COLUMNS: int = 3
const CARD_WIDTH: int = 580

var content: ContentDb
## Practice's session, whose team the row sets (none: no row).
var session: PracticeSession = null
## The heroes toggled on (the session's team once there are three).
var picked: Array[String] = []
var team_buttons: Dictionary[String, Button] = {}
var _team_note: Label
var _place_buttons: Array[Button] = []
var shards_label: Label

const SHARDS_STEP: int = 10
const SHARDS_MAX: int = 500


static func make(content_db: ContentDb, practice: PracticeSession = null) -> EncounterListScreen:
	var screen := EncounterListScreen.new()
	screen.content = content_db
	screen.session = practice
	if practice != null:
		screen.picked = practice.team.duplicate()
	return screen


func build() -> void:
	scene = "backgrounds/practice"
	shade = "all"
	var head := HBoxContainer.new()
	add_child(head)
	var title: Label = UiStyle.over_scene(UiStyle.heading("Practice", 40))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back: Button = UiStyle.button("Back", func() -> void: back_requested.emit())
	back.custom_minimum_size = Vector2(130, 52)
	head.add_child(back)
	hint("Pick a fight. Act 2's are built for transformed heroes, Act 3's for heroes at an apex: set them in their panels. Your heroes start where you last placed them.")
	if session != null:
		_team_row()
		_shards_row()
	var act: int = 0
	var grid: GridContainer = null
	for encounter_id: String in content.encounter_ids:
		var encounter: EncounterDef = content.encounters[encounter_id]
		if encounter.act != act:
			act = encounter.act
			add_child(UiStyle.over_scene(UiStyle.heading("Act %d" % act, 30, UiStyle.TEXT)))
			grid = GridContainer.new()
			grid.columns = COLUMNS
			grid.add_theme_constant_override("h_separation", 18)
			grid.add_theme_constant_override("v_separation", 18)
			add_child(grid)
		grid.add_child(_card(encounter))


func _card(encounter: EncounterDef) -> PanelContainer:
	var card: UiStyle.CardPanel = UiStyle.card_panel({"elite": UiStyle.EMBER_500, "boss": UiStyle.RIFT_300}.get(encounter.tier, UiStyle.LINE_500))
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)
	column.add_child(UiStyle.heading(encounter.name, 24, UiStyle.HIGHLIGHT))
	var tests: Label = UiStyle.label("Tests %s · %s" % [encounter.tests, when_text(encounter)], 16, UiStyle.TEXT_DIM)
	tests.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(tests)
	for line: String in enemy_lines(encounter, content):
		var enemy: Label = UiStyle.label(line, 15, UiStyle.ENEMY_TEXT)
		enemy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(enemy)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var pick: Button = UiStyle.primary(UiStyle.button("Place your heroes", func() -> void: encounter_picked.emit(encounter.id)))
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(pick)
	_place_buttons.append(pick)
	pick.disabled = picked.size() != HeroTeam.SIZE
	return card


func _team_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var title: Label = UiStyle.label("Team:", 18, UiStyle.TEXT_DIM)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	for hero_id: String in content.hero_ids:
		var button: Button = UiStyle.button(hero_id.capitalize(), toggle_hero.bind(hero_id))
		button.toggle_mode = true
		if not HeroTeam.ready(content, hero_id):
			button.tooltip_text = "%s's paths aren't built yet: they fight at base." % hero_id.capitalize()
		team_buttons[hero_id] = button
		row.add_child(button)
	_team_note = UiStyle.label("", 16, UiStyle.TEXT_DIM)
	_team_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_team_note)
	_show_team()


func _shards_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var title: Label = UiStyle.label("Shards held:", 18, UiStyle.TEXT_DIM)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	row.add_child(UiStyle.button("-%d" % SHARDS_STEP, add_shards.bind(-SHARDS_STEP)))
	shards_label = UiStyle.strong("%d" % session.shards, 18, UiStyle.HIGHLIGHT)
	shards_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(shards_label)
	row.add_child(UiStyle.button("+%d" % SHARDS_STEP, add_shards.bind(SHARDS_STEP)))
	var note: Label = UiStyle.label("For what reads the shards a run holds (Edric's Golden Aegis).", 16, UiStyle.TEXT_DIM)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(note)


## Changes the shards Practice's fights hold by `amount` (0 to 500).
func add_shards(amount: int) -> void:
	session.shards = clampi(session.shards + amount, 0, SHARDS_MAX)
	shards_label.text = "%d" % session.shards


## Toggles `hero_id` on or off the team (on only while fewer than three are).
func toggle_hero(hero_id: String) -> void:
	if picked.has(hero_id):
		picked.erase(hero_id)
	elif picked.size() < HeroTeam.SIZE:
		picked.append(hero_id)
	if picked.size() == HeroTeam.SIZE:
		session.set_team(picked)
	_show_team()


func _show_team() -> void:
	for hero_id: String in team_buttons:
		var button: Button = team_buttons[hero_id]
		button.set_pressed_no_signal(picked.has(hero_id))
		if picked.has(hero_id):
			UiStyle.primary(button)
		else:
			UiStyle.plain(button)
		button.disabled = not picked.has(hero_id) and picked.size() >= HeroTeam.SIZE
	var at_base: Array[String] = []
	for hero_id: String in picked:
		if not HeroTeam.ready(content, hero_id):
			at_base.append(hero_id.capitalize())
	if picked.size() != HeroTeam.SIZE:
		_team_note.text = "Pick %d more." % (HeroTeam.SIZE - picked.size())
	elif not at_base.is_empty():
		_team_note.text = "%s fight%s at base: paths aren't built yet." % [" and ".join(at_base), "s" if at_base.size() == 1 else ""]
	else:
		_team_note.text = ""
	for pick: Button in _place_buttons:
		pick.disabled = picked.size() != HeroTeam.SIZE


## Its days, after its act from Act 2 on: "Days 1-3", "Act 2 · Days 1-2".
static func when_text(encounter: EncounterDef) -> String:
	return days_text(encounter.days) if encounter.act <= 1 else "Act %d · %s" % [encounter.act, days_text(encounter.days)]


## "Day 3", "Days 1-3", or "Days 1, 3" (not in a row).
static func days_text(days: Array[int]) -> String:
	if days.size() == 1:
		return "Day %d" % days[0]
	if days[-1] - days[0] == days.size() - 1:
		return "Days %d-%d" % [days[0], days[-1]]
	var parts: PackedStringArray = PackedStringArray()
	for day: int in days:
		parts.append(str(day))
	return "Days " + ", ".join(parts)


## One line per kind of enemy, in the order they're first placed:
## "3 × Rift Hound (flanker): Pounces on your weakest back-liner".
static func enemy_lines(encounter: EncounterDef, content_db: ContentDb) -> Array[String]:
	var order: Array[String] = []
	var counts: Dictionary[String, int] = {}
	for placed: EncounterDef.Placed in encounter.enemies:
		if not counts.has(placed.enemy):
			order.append(placed.enemy)
		counts[placed.enemy] = counts.get(placed.enemy, 0) + 1
	var lines: Array[String] = []
	for enemy_id: String in order:
		var enemy: EnemyDef = content_db.enemies[enemy_id]
		lines.append("%d × %s (%s): %s" % [counts[enemy_id], enemy.name, EnemyDef.ARCHETYPE_NAMES[enemy.archetype], enemy.threat])
	return lines
