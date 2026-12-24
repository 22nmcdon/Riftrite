class_name RunStartScreen
extends UiScreen
## A new run (docs/plans/phases/rebuild-phase5-run.md, section 11; laid out in
## docs/plans/art/painted-look.md, section 5): one hero at a time, painted
## large on a ledge at the left (`looked_at`), and beside them who they are
## and their three paths (the taste, the cost, and the deed that fills it),
## set down straight on the rock. Taking a path drafts them; "Send back" puts
## them back. Along the bottom, everyone who can go, head and shoulders: a
## click looks at them, and those drafted stand lit with their path under
## their name. Beside them, the difficulty (TierDef; those won open the next)
## and Into the rift. A word on a team with no tank, or a bond between two
## vowed paths ("a bond stirs"), goes over them. With the testing tools on
## (Settings): the run's seed, and Act 1's endless.

signal run_started(vows: Dictionary[String, String], run_seed: int, testing: bool, tier: int)
signal back_requested

## A hero in the row along the bottom, and the one looked at.
const BUST := Vector2(98, 112)
const BUST_NEAR := Vector2(122, 138)
## How tall the hero looked at stands, where (on the painting's ledge), and
## where the words beside them start.
const STANDS: float = 650.0
const LEDGE := Vector2(385.0, 772.0)
const WORDS_FROM: float = 760.0
const PATH_NAME_WIDTH: float = 250.0
const ROLE_COLORS: Array[Color] = [UiStyle.MOSS_400, UiStyle.EMBER_500, UiStyle.CLAY_500, UiStyle.RIFT_300]

var run: RunContent
## The drafted heroes' vows (hero id -> path id), in the order drafted.
var vows: Dictionary[String, String] = {}
## Each hero's last chosen path, kept while it's off the team.
var _chosen: Dictionary[String, String] = {}
## The hero shown large.
var looked_at: String = ""
## Everyone in the row along the bottom (hero id -> its button).
var draft_buttons: Dictionary[String, Button] = {}
## The looked-at hero's paths (path id -> its button), and Send back.
var path_buttons: Dictionary[String, Button] = {}
var send_back: Button
var _figure: StandingFigure
var _who: VBoxContainer
var _paths: VBoxContainer
var _draft: HBoxContainer
var _draft_note: Label
var _go: Button
var run_seed: int = 1
## Offer Act 1's endless (phase 8 part 3: a testing option, off by default).
var testing: bool = false
## The difficulty chosen, and the hardest open.
var tier: int = 0
var open_tier: int = 0
var tier_buttons: Array[Button] = []
var _tier_line: Label
var _note: Label


static func make(run_content: RunContent, seed_value: int, hardest: int = 0) -> RunStartScreen:
	var screen := RunStartScreen.new()
	screen.run = run_content
	screen.run_seed = seed_value
	screen.open_tier = hardest
	var content: ContentDb = run_content.content
	for hero_id: String in HeroTeam.draftable(content):
		screen._chosen[hero_id] = content.heroes[hero_id].paths[0].id
	# The first team: the old three if they can all be drafted, else the
	# first three that can.
	var team: Array[String] = HeroTeam.DEFAULT.duplicate() if HeroTeam.problem(content, HeroTeam.DEFAULT).is_empty() else HeroTeam.draftable(content).slice(0, HeroTeam.SIZE)
	for hero_id: String in team:
		screen.vows[hero_id] = screen._chosen[hero_id]
	screen.looked_at = team[0] if not team.is_empty() else content.hero_ids[0]
	return screen


func build() -> void:
	scene = "backgrounds/draft"
	shade = "draft"
	full_bleed = true
	add_theme_constant_override("separation", 0)
	var ground := Control.new()
	ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	_figure = StandingFigure.make("", STANDS)
	_figure.position = LEDGE
	ground.add_child(_figure)
	# The way out, and what to do, in the top left corner.
	var corner := HBoxContainer.new()
	corner.position = Vector2(30, 24)
	corner.add_theme_constant_override("separation", 10)
	ground.add_child(corner)
	var back: Button = UiStyle.quiet(UiStyle.button("Back", func() -> void: back_requested.emit()))
	corner.add_child(back)
	_draft_note = UiStyle.over_scene(UiStyle.label("", 20, UiStyle.BONE_300), 6)
	_draft_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	corner.add_child(_draft_note)
	# Who they are and what they could vow, on the rock beside them.
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = WORDS_FROM
	words.offset_right = -70.0
	words.offset_top = 64.0
	words.offset_bottom = -236.0
	words.add_theme_constant_override("separation", 14)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(words)
	_who = VBoxContainer.new()
	_who.add_theme_constant_override("separation", 0)
	words.add_child(_who)
	_paths = VBoxContainer.new()
	_paths.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_paths.add_theme_constant_override("separation", 10)
	words.add_child(_paths)
	var foot := HBoxContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.offset_left = 26.0
	foot.offset_right = -44.0
	foot.offset_bottom = -18.0
	foot.add_theme_constant_override("separation", 20)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(foot)
	_draft = HBoxContainer.new()
	_draft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft.size_flags_vertical = Control.SIZE_SHRINK_END
	_draft.add_theme_constant_override("separation", 6)
	foot.add_child(_draft)
	foot.add_child(_build_go())
	_note = UiStyle.over_scene(UiStyle.wrapped("", 18, UiStyle.HIGHLIGHT), 6)
	words.add_child(_note)
	_fill()
	tip.emit("draft")


## In the bottom right corner: the difficulties, the testing options, and
## Into the rift.
func _build_go() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_END
	column.custom_minimum_size.x = 380.0
	column.add_theme_constant_override("separation", 4)
	if Settings.testing_tools():
		column.add_child(UiStyle.over_scene(UiStyle.label("Seed %d" % run_seed, 15, UiStyle.TEXT_DIM), 5))
		# The testing option (phase 8 part 3, Decision 15): Act 1's endless.
		var check := CheckBox.new()
		check.text = "Endless after Act 1 (for testing)"
		check.button_pressed = testing
		check.toggled.connect(func(on: bool) -> void: testing = on)
		column.add_child(check)
	var picks := HBoxContainer.new()
	picks.alignment = BoxContainer.ALIGNMENT_CENTER
	picks.add_theme_constant_override("separation", 0)
	column.add_child(picks)
	for i: int in run.tiers.size():
		var button: Button = UiStyle.quiet(UiStyle.button(run.tiers[i].name, choose_tier.bind(i)))
		button.add_theme_font_size_override("font_size", 17)
		button.disabled = i > open_tier
		button.tooltip_text = run.tiers[i].text if i <= open_tier else "%s\nOpens when %s is won." % [run.tiers[i].text, run.tiers[i - 1].name]
		tier_buttons.append(button)
		picks.add_child(button)
	_tier_line = UiStyle.over_scene(UiStyle.wrapped("", 15, UiStyle.BONE_300), 5)
	_tier_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_tier_line)
	_go = primary_button("Into the rift", func() -> void: run_started.emit(vows, run_seed, testing, tier))
	_go.custom_minimum_size.y = 74
	_go.size_flags_horizontal = Control.SIZE_FILL
	_go.add_theme_font_size_override("font_size", 27)
	column.add_child(_go)
	choose_tier(tier)
	return column


func choose_tier(index: int) -> void:
	if index > open_tier:
		return
	tier = index
	for i: int in tier_buttons.size():
		tier_buttons[i].add_theme_color_override("font_color", UiStyle.HIGHLIGHT if i == tier else UiStyle.TEXT_DIM)
	if run.tiers.is_empty():
		return
	var line: String = run.tiers[tier].text
	if tier > 1:
		line += " And everything before it."
	_tier_line.text = line


## Vows `hero_id` to `path_id`, which drafts them (a fourth sends back the
## one drafted first).
func choose(hero_id: String, path_id: String) -> void:
	if not HeroTeam.ready(run.content, hero_id):
		return
	_chosen[hero_id] = path_id
	if not vows.has(hero_id) and vows.size() >= HeroTeam.SIZE:
		vows.erase(vows.keys()[0])
	vows[hero_id] = path_id
	looked_at = hero_id
	_fill()


## Shows `hero_id` large.
func look_at_hero(hero_id: String) -> void:
	looked_at = hero_id
	_fill()


## Drafts `hero_id`, vowed to the path it last had, or sends it back.
func draft_hero(hero_id: String) -> void:
	looked_at = hero_id
	if vows.has(hero_id):
		vows.erase(hero_id)
		_fill()
	elif HeroTeam.ready(run.content, hero_id):
		choose(hero_id, _chosen[hero_id])
	else:
		_fill()


func _fill() -> void:
	for holder: Node in [_who, _paths, _draft]:
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	var content: ContentDb = run.content
	draft_buttons.clear()
	path_buttons.clear()
	for hero_id: String in content.hero_ids:
		_bust(hero_id)
	_draft_note.text = "Draft %d more." % (HeroTeam.SIZE - vows.size()) if vows.size() < HeroTeam.SIZE else "Your three are drafted."
	_go.disabled = vows.size() != HeroTeam.SIZE
	_figure.key = FigureArt.key_for(looked_at, true, "base")
	_show_hero(content.heroes[looked_at], looked_at)
	Glossary.explain_cards(_paths, content)
	_note.text = _words()
	_note.visible = not _note.text.is_empty()


## What to know about the team: no tank, and the bonds that stir.
func _words() -> String:
	var content: ContentDb = run.content
	var lines: Array[String] = []
	var tanks: Array[String] = []
	for hero_id: String in content.hero_ids:
		if content.heroes[hero_id].role == HeroDef.Role.TANK:
			tanks.append(hero_id.capitalize())
	if vows.size() == HeroTeam.SIZE and not tanks.is_empty() and not vows.keys().any(func(hero_id: String) -> bool: return content.heroes[hero_id].role == HeroDef.Role.TANK):
		lines.append("No tank: enemies will reach your back line quickly. It can win, but it's harder. %s %s." % [" and ".join(tanks), "are the tanks" if tanks.size() > 1 else "is the tank"])
	var stirring: Array[String] = []
	for id: String in run.bond_ids:
		var bond: BondDef = run.bonds[id]
		if bond.paths.all(func(path_id: String) -> bool: return vows.values().has(path_id)):
			stirring.append("%s and %s" % [content.paths[bond.paths[0]].name, content.paths[bond.paths[1]].name])
	if not stirring.is_empty():
		lines.append("A bond stirs between %s: it wakes when both transform." % " and between ".join(stirring))
	return "\n".join(lines)


## The hero looked at: who it is, and its three paths.
func _show_hero(hero: HeroDef, hero_id: String) -> void:
	_who.add_child(UiStyle.over_scene(UiStyle.heading(hero.name, 84, UiStyle.TEXT), 6))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	_who.add_child(line)
	line.add_child(UiStyle.over_scene(UiStyle.label("%s · %s" % [hero.title.capitalize(), HeroDef.ROLE_NAMES[hero.role].capitalize()], 22, ROLE_COLORS[hero.role]), 6))
	send_back = UiStyle.quiet(UiStyle.button("Send back", draft_hero.bind(hero_id)))
	send_back.visible = vows.has(hero_id)
	line.add_child(send_back)
	if not HeroTeam.ready(run.content, hero_id):
		_paths.add_child(UiStyle.over_scene(UiStyle.wrapped("Paths aren't built yet.", 20, UiStyle.TEXT_DIM), 6))
		return
	_who.add_child(UiStyle.over_scene(UiStyle.wrapped("Vow to a path: a taste of it now, at a cost, until its deed is filled.", 18, UiStyle.BONE_300), 6))
	for path: PathDef in hero.paths:
		_path_row(hero_id, path)


## A path, as words on the rock: its name, and beside it what vowing to it
## means. All of it is the button. The one vowed lies on a slab of its own.
func _path_row(hero_id: String, path: PathDef) -> void:
	var chosen: bool = vows.get(hero_id, "") == path.id
	var button := Button.new()
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.pressed.connect(choose.bind(hero_id, path.id))
	for state: String in ["normal", "pressed", "hover", "hover_pressed"]:
		button.add_theme_stylebox_override(state, UiStyle.frame("stroke_lit" if chosen else ("stroke_under" if state != "normal" else "stroke"), 26.0, 12.0))
	_paths.add_child(button)
	path_buttons[path.id] = button
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 28.0
	row.offset_right = -24.0
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var name_box := VBoxContainer.new()
	name_box.custom_minimum_size.x = PATH_NAME_WIDTH
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.add_theme_constant_override("separation", 0)
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_box)
	name_box.add_child(UiStyle.over_scene(UiStyle.heading(path.name, 34, UiStyle.HIGHLIGHT if chosen else UiStyle.TEXT), 5))
	var state_line: String = "Vowed" if chosen else ("Vow to this instead" if vows.has(hero_id) else "Draft and vow")
	name_box.add_child(UiStyle.over_scene(UiStyle.strong(state_line, 16, UiStyle.EMBER_500 if chosen else UiStyle.TEXT_DIM), 5))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 3)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	words.add_child(UiStyle.over_scene(UiStyle.wrapped("Taste: " + path.taste, 18, UiStyle.ACCENT_TEXT), 5))
	words.add_child(UiStyle.over_scene(UiStyle.wrapped("Cost: " + path.vowed_cost, 18, UiStyle.BAD), 5))
	words.add_child(UiStyle.over_scene(UiStyle.wrapped("Deed: %s (%s)" % [path.deed.text, UnitInfo.deed_amount_text(path.deed, run.deed_goal(tier, path.deed))], 18, UiStyle.BONE_300), 5))


## A hero in the row along the bottom: head and shoulders, its name, and its
## path once drafted.
func _bust(hero_id: String) -> void:
	var hero: HeroDef = run.content.heroes[hero_id]
	var drafted: bool = vows.has(hero_id)
	var near: bool = hero_id == looked_at
	var button := Button.new()
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	button.pressed.connect(look_at_hero.bind(hero_id))
	button.disabled = not HeroTeam.ready(run.content, hero_id)
	for state: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, UiStyle.frame("bust_lit" if drafted else ("stroke_under" if near or state.begins_with("hover") else "stroke"), 0.0, 0.0))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", -4)
	column.alignment = BoxContainer.ALIGNMENT_END
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var side: Vector2 = BUST_NEAR if near else BUST
	button.custom_minimum_size = side + Vector2(0, 42)
	var portrait: Portrait = Portrait.make(FigureArt.key_for(hero_id, true, "base"), side, 0.45)
	portrait.fill = Color(0, 0, 0, 0)
	portrait.modulate = Color.WHITE if drafted or near else Color(0.62, 0.58, 0.56)
	column.add_child(portrait)
	var name_label: Label = UiStyle.over_scene(UiStyle.heading(hero_id.capitalize(), 20, UiStyle.TEXT if drafted or near else UiStyle.BONE_300), 5)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var under: Label = UiStyle.over_scene(UiStyle.label("", 13, UiStyle.EMBER_500 if drafted else ROLE_COLORS[hero.role]), 4)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	under.text = run.content.paths[vows[hero_id]].name if drafted else HeroDef.ROLE_NAMES[hero.role].capitalize()
	column.add_child(under)
	var paths: Array[String] = []
	for path: PathDef in hero.paths:
		paths.append(path.name)
	button.tooltip_text = "%s, %s\nPaths: %s" % [hero.name, hero.title, ", ".join(paths)]
	_draft.add_child(button)
	draft_buttons[hero_id] = button
