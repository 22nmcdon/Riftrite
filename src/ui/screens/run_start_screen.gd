class_name RunStartScreen
extends UiScreen
## A new run (docs/plans/phases/rebuild-phase5-run.md, section 11; laid out in
## finish-plan.md, F-4): the roster (phase 8 part 4, Decision 5: a tile a
## hero; a click drafts it or sends it back), then a column for each of the
## three drafted, vowed to one of its paths (the taste, the cost, and the
## deed that fills it). Under them, the difficulty (TierDef; those won open
## the next), a word on a team with no tank, a bond between two vowed paths
## ("a bond stirs"), and Into the rift. With the testing tools on (Settings):
## the run's seed, and Act 1's endless.

signal run_started(vows: Dictionary[String, String], run_seed: int, testing: bool, tier: int)
signal back_requested

const TILE := Vector2(130, 172)
const ROLE_COLORS: Array[Color] = [UiStyle.TEAL_400, UiStyle.EMBER_500, UiStyle.GOLD_500, UiStyle.RIFT_300]

var run: RunContent
## The drafted heroes' vows (hero id -> path id), in the order drafted.
var vows: Dictionary[String, String] = {}
## Each hero's last chosen path, kept while it's off the team.
var _chosen: Dictionary[String, String] = {}
var draft_buttons: Dictionary[String, Button] = {}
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
var _cards: HBoxContainer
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
	return screen


func build() -> void:
	scene = "backgrounds/draft"
	shade = "all"
	full_bleed = true
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 48], ["right", 48], ["top", 22], ["bottom", 22]]:
		margin.add_theme_constant_override("margin_" + String(side[0]), int(side[1]))
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 22)
	column.add_child(head)
	head.add_child(UiStyle.over_scene(UiStyle.heading("Draft three heroes", 36)))
	_draft_note = UiStyle.over_scene(UiStyle.label("", 20, UiStyle.TEAL_200), 7)
	_draft_note.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_draft_note)
	# One row whatever happens: a row that wraps makes the page scroll, and the
	# scroll bar takes the width that would unwrap it.
	_draft = HBoxContainer.new()
	_draft.alignment = BoxContainer.ALIGNMENT_CENTER
	_draft.add_theme_constant_override("separation", 8)
	column.add_child(_draft)
	_cards = HBoxContainer.new()
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation", 20)
	column.add_child(_cards)
	_note = UiStyle.over_scene(UiStyle.wrapped("", 19, UiStyle.HIGHLIGHT), 7)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	column.add_child(_build_foot())
	_fill()
	tip.emit("draft")


## The row under the vows: Back, the difficulties, the testing options, and
## Into the rift.
func _build_foot() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var back: Button = UiStyle.button("Back", func() -> void: back_requested.emit())
	back.custom_minimum_size = Vector2(150, 58)
	row.add_child(back)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 4)
	row.add_child(middle)
	var picks := HBoxContainer.new()
	picks.alignment = BoxContainer.ALIGNMENT_CENTER
	picks.add_theme_constant_override("separation", 8)
	middle.add_child(picks)
	for i: int in run.tiers.size():
		var button: Button = UiStyle.button(run.tiers[i].name, choose_tier.bind(i))
		button.disabled = i > open_tier
		button.tooltip_text = run.tiers[i].text if i <= open_tier else "%s\nOpens when %s is won." % [run.tiers[i].text, run.tiers[i - 1].name]
		tier_buttons.append(button)
		picks.add_child(button)
	_tier_line = UiStyle.over_scene(UiStyle.label("", 17, UiStyle.CREAM_300), 6)
	_tier_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(_tier_line)
	if Settings.testing_tools():
		var tools := VBoxContainer.new()
		row.add_child(tools)
		tools.add_child(UiStyle.label("Seed %d" % run_seed, 16, UiStyle.TEXT_DIM))
		# The testing option (phase 8 part 3, Decision 15): Act 1's endless.
		var check := CheckBox.new()
		check.text = "Endless after Act 1 (for testing)"
		check.button_pressed = testing
		check.toggled.connect(func(on: bool) -> void: testing = on)
		tools.add_child(check)
	_go = primary_button("Into the rift", func() -> void: run_started.emit(vows, run_seed, testing, tier))
	_go.custom_minimum_size.y = 58
	row.add_child(_go)
	choose_tier(tier)
	return row


func choose_tier(index: int) -> void:
	if index > open_tier:
		return
	tier = index
	for i: int in tier_buttons.size():
		if i == tier:
			UiStyle.primary(tier_buttons[i])
		else:
			UiStyle.plain(tier_buttons[i])
	if run.tiers.is_empty():
		return
	var line: String = run.tiers[tier].text
	if tier > 1:
		line += " And everything before it."
	_tier_line.text = line


func choose(hero_id: String, path_id: String) -> void:
	vows[hero_id] = path_id
	_chosen[hero_id] = path_id
	_fill()


## Drafts `hero_id` or sends it back (only a hero whose paths are built; a
## fourth sends back the one drafted first).
func draft_hero(hero_id: String) -> void:
	if vows.has(hero_id):
		vows.erase(hero_id)
	elif HeroTeam.ready(run.content, hero_id):
		if vows.size() >= HeroTeam.SIZE:
			vows.erase(vows.keys()[0])
		vows[hero_id] = _chosen[hero_id]
	_fill()


func _fill() -> void:
	for holder: Node in [_cards, _draft]:
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	var content: ContentDb = run.content
	draft_buttons.clear()
	for hero_id: String in content.hero_ids:
		_draft_tile(hero_id)
	_draft_note.text = "Draft %d more." % (HeroTeam.SIZE - vows.size()) if vows.size() < HeroTeam.SIZE else "Each vows to one path: a taste of it now, at a cost, until its deed is filled."
	_go.disabled = vows.size() != HeroTeam.SIZE
	for hero_id: String in HeroTeam.ordered(content, vows.keys()):
		_vow_column(content.heroes[hero_id], hero_id)
	for i: int in HeroTeam.SIZE - vows.size():
		var empty: UiStyle.CardPanel = UiStyle.card_panel()
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.modulate.a = 0.6
		_cards.add_child(empty)
		var line: Label = UiStyle.label("Click a hero above", 20, UiStyle.TEXT_DIM)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(line)
	Glossary.explain_cards(_cards, content)
	_note.text = _words()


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


## A drafted hero's column: who it is, and its three paths, one vowed.
func _vow_column(hero: HeroDef, hero_id: String) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	column.add_theme_constant_override("separation", 8)
	_cards.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	head.add_child(UiStyle.over_scene(UiStyle.heading(hero.name, 26, UiStyle.TEXT)))
	var title: Label = UiStyle.over_scene(UiStyle.label("%s · %s" % [hero.title.capitalize(), HeroDef.ROLE_NAMES[hero.role].capitalize()], 17, UiStyle.CREAM_300), 6)
	title.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(title)
	for path: PathDef in hero.paths:
		var chosen: bool = vows[hero_id] == path.id
		var panel: UiStyle.CardPanel = UiStyle.card_panel(UiStyle.GOLD_500 if chosen else UiStyle.LINE_500, chosen)
		panel.add_theme_stylebox_override("panel", UiStyle.card_frame(panel.rim, chosen, 20.0, 10.0))
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		panel.add_child(row)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_theme_constant_override("separation", 1)
		row.add_child(words)
		words.add_child(UiStyle.heading(path.name, 21, UiStyle.HIGHLIGHT if chosen else UiStyle.TEXT))
		words.add_child(UiStyle.wrapped("Taste: " + path.taste, 15, UiStyle.ACCENT_TEXT))
		words.add_child(UiStyle.wrapped("Cost: " + path.vowed_cost, 15, UiStyle.BAD))
		words.add_child(UiStyle.wrapped("Deed: %s (%s)" % [path.deed.text, UnitInfo.deed_amount_text(path.deed, run.deed_goal(tier, path.deed))], 15, UiStyle.TEXT_DIM))
		var button: Button = UiStyle.button("Vowed" if chosen else "Vow", choose.bind(hero_id, path.id))
		button.custom_minimum_size = Vector2(104, 44)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if chosen:
			UiStyle.primary(button)
		row.add_child(button)


## A hero's tile in the roster: its portrait, name, role, and Draft (or why
## it can't be drafted yet).
func _draft_tile(hero_id: String) -> void:
	var hero: HeroDef = run.content.heroes[hero_id]
	var drafted: bool = vows.has(hero_id)
	var ready: bool = HeroTeam.ready(run.content, hero_id)
	var panel: UiStyle.CardPanel = UiStyle.card_panel(UiStyle.GOLD_500 if drafted else UiStyle.LINE_500, drafted)
	panel.add_theme_stylebox_override("panel", UiStyle.card_frame(panel.rim, drafted, 8.0, 8.0))
	_draft.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	var portrait: Portrait = Portrait.make(FigureArt.key_for(hero_id, true, "base"), Vector2(TILE.x - 16.0, 84), 0.45)
	portrait.fill = UiStyle.NAVY_700
	column.add_child(portrait)
	var name_label: Label = UiStyle.heading(hero_id.capitalize(), 19, UiStyle.TEXT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var role: Label = UiStyle.caps(HeroDef.ROLE_NAMES[hero.role].to_upper(), 12, ROLE_COLORS[hero.role])
	role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(role)
	var paths: Array[String] = []
	for path: PathDef in hero.paths:
		paths.append(path.name)
	panel.tooltip_text = "%s, %s\nPaths: %s" % [hero.name, hero.title, ", ".join(paths)]
	if not ready:
		column.add_child(UiStyle.wrapped("Paths aren't built yet.", 13, UiStyle.TEXT_DIM))
	var button: Button = UiStyle.button("Drafted" if drafted else "Draft", draft_hero.bind(hero_id))
	button.tooltip_text = panel.tooltip_text
	button.disabled = not ready
	if drafted:
		UiStyle.primary(button)
	button.add_theme_font_size_override("font_size", 17)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var tight: StyleBox = (button.get_theme_stylebox(state) as StyleBox).duplicate()
		tight.content_margin_left = 6
		tight.content_margin_right = 6
		tight.content_margin_top = 5
		tight.content_margin_bottom = 5
		button.add_theme_stylebox_override(state, tight)
	button.size_flags_horizontal = Control.SIZE_FILL
	column.add_child(button)
	draft_buttons[hero_id] = button
