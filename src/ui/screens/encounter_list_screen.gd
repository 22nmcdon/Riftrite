class_name EncounterListScreen
extends UiScreen
## Practice's list of fights (docs/plans/phases/rebuild-phase3-fight-sandbox.md,
## section 1): every encounter's name down the left, in encounters.json's
## order under its act, and beside them the one that's open: what it tests,
## its act (from Act 2) and days, and its enemies standing in the painting
## with how many, name, archetype, and threat line. Picking one goes to its
## placement.
## Under it, the team (phase 8 part 4, Decision 6): a toggle per hero,
## three on; a hero whose paths aren't built yet fights at base. And
## the shards held (phase 8 part 5, Decision 4): what Practice's fights hold
## for what reads them (Golden Aegis), from 0, in steps of 10.

signal encounter_picked(encounter_id: String)
signal back_requested

## How tall a person stands beside their fight.
const TALL: float = 300.0
## The most kinds of enemy that stand side by side.
const ACROSS: int = 4

var content: ContentDb
## Practice's session, whose team the row sets (none: no row).
var session: PracticeSession = null
## The heroes toggled on (the session's team once there are three).
var picked: Array[String] = []
var team_buttons: Dictionary[String, Button] = {}
var _team_note: Label
var shown: String = ""
var _book: SideBook
var _place: Button = null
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
	_book = SideBook.make("Practice", _open_at, func() -> void: back_requested.emit(), 1240.0)
	_book.fill(self)
	var act: int = 0
	for encounter_id: String in content.encounter_ids:
		var encounter: EncounterDef = content.encounters[encounter_id]
		if encounter.act != act:
			act = encounter.act
			_book.add_heading("Act %d" % act)
		_book.add_name(encounter.name, 20)
	if session != null:
		_team_row()
		_shards_row()
	_open_at(0)


func _open_at(index: int) -> void:
	show_encounter(content.encounter_ids[index])


## Opens `encounter_id`'s page.
func show_encounter(encounter_id: String) -> void:
	shown = encounter_id
	_book.turn_to(content.encounter_ids.find(encounter_id))
	var encounter: EncounterDef = content.encounters[encounter_id]
	var page: VBoxContainer = _book.page
	if encounter.tier != "normal":
		page.add_child(UiStyle.caps(encounter.tier.to_upper(), 17, {"elite": UiStyle.EMBER_500, "boss": UiStyle.RIFT_300}.get(encounter.tier, UiStyle.TEXT_DIM)))
	page.add_child(UiStyle.heading(encounter.name, 44, UiStyle.TEXT))
	page.add_child(UiStyle.wrapped("Tests %s · %s" % [encounter.tests, when_text(encounter)], 21, UiStyle.BONE_300))
	var stand := GridContainer.new()
	stand.add_theme_constant_override("h_separation", 26)
	stand.add_theme_constant_override("v_separation", 14)
	page.add_child(stand)
	var kinds: Array[String] = []
	for placed: EncounterDef.Placed in encounter.enemies:
		if not kinds.has(placed.enemy):
			kinds.append(placed.enemy)
	stand.columns = clampi(kinds.size(), 1, ACROSS)
	var lines: Array[String] = enemy_lines(encounter, content)
	var room: float = minf(1200.0 / stand.columns - 26.0, 420.0)
	var tall: float = TALL if kinds.size() <= ACROSS else TALL * 0.6
	for i: int in kinds.size():
		var one := VBoxContainer.new()
		one.custom_minimum_size.x = room
		one.add_theme_constant_override("separation", 4)
		stand.add_child(one)
		var figure: StandingFigure = StandingFigure.make("enemies/" + kinds[i], tall)
		# The great ones are drawn larger than a person: fit them to the room.
		var canvas: Vector2 = FigureArt.canvas(figure.key)
		figure.tall = minf(tall, minf(room / canvas.x, tall * 1.15 / canvas.y) * StandingFigure.PERSON)
		figure.custom_minimum_size = Vector2(room, tall * 1.1)
		figure.feet_at = Vector2(0.5, 0.95)
		one.add_child(figure)
		one.add_child(UiStyle.wrapped(lines[i], 18, UiStyle.ENEMY_TEXT))
	_place = UiStyle.primary(UiStyle.button("Place your heroes", func() -> void: encounter_picked.emit(encounter_id)))
	_place.add_theme_font_size_override("font_size", 25)
	_place.custom_minimum_size = Vector2(320, 70)
	_place.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_place.disabled = picked.size() != HeroTeam.SIZE
	page.add_child(_place)
	_book.ink()


func _team_row() -> void:
	_book.foot.add_child(UiStyle.over_scene(UiStyle.wrapped("Act 2's fights are built for transformed heroes, Act 3's for heroes at an apex: set them in their panels.", 17, UiStyle.TEXT_DIM), 5))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 2)
	_book.foot.add_child(row)
	var title: Label = UiStyle.label("Team:", 18, UiStyle.TEXT_DIM)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	for hero_id: String in content.hero_ids:
		var button: Button = UiStyle.button(hero_id.capitalize(), toggle_hero.bind(hero_id))
		button.toggle_mode = true
		if not HeroTeam.ready(content, hero_id):
			button.tooltip_text = "%s's paths aren't built yet: they fight at base." % hero_id.capitalize()
		# They lie on the painting, dim or not.
		button.add_theme_color_override("font_disabled_color", Color(UiStyle.BONE_300, 0.75))
		button.add_theme_color_override("font_outline_color", Color(UiStyle.UMBER_950, 0.92))
		button.add_theme_constant_override("outline_size", 6)
		team_buttons[hero_id] = button
		row.add_child(button)
	_team_note = UiStyle.label("", 16, UiStyle.TEXT_DIM)
	_team_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_team_note)
	_show_team()


func _shards_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_book.foot.add_child(row)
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
			UiStyle.quiet(UiStyle.plain(button))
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
	if _place != null:
		_place.disabled = picked.size() != HeroTeam.SIZE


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
		lines.append("%d × %s (%s): %s" % [counts[enemy_id], enemy.name, EnemyDef.ARCHETYPE_NAMES[enemy.archetype].replace("_", " "), enemy.threat])
	return lines
