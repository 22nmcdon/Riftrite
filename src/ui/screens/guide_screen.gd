class_name GuideScreen
extends UiScreen
## How to play (docs/plans/phases/finish-plan.md, F-5), from the title and the
## Escape menu: the game in six short pages, then every word cards use
## (Glossary), with the content's own numbers, and the credits.

signal back_requested

## Each page: its name, then its paragraphs (a bold lead, and a line).
const PAGES: Array[Array] = [
	["The run", [
		["Draft three heroes.", "Each vows to one of three paths. A vow gives a taste of the path now, at a cost."],
		["Fight a day at a time.", "Seven days make an act. Days 3 and 5 are elites, and day 7 is the boss. There are three acts."],
		["You can lose once.", "A lost fight plays its day again. The second loss ends the run. Beating an act's boss gives one loss back, until the harder difficulties."],
		["After the last boss,", "end the run as a win, or go deeper into the endless rift."]]],
	["The fight", [
		["Placing is your move.", "Drag heroes onto the hexes on your side, then press Fight. They fight by themselves from there."],
		["Your command.", "Once a fight, call on a hero and they use their signature at once, free and stronger, even while stunned. Save a hero about to fall, or finish the one that's about to win it. If nobody's in reach, they wait, and you can call someone else."],
		["The vanguard.", "Whoever stands farthest forward holds the line, with much more max HP and some DEF. Any hero can, so choose who takes the blows."],
		["Hover an enemy to read it.", "Each one makes a different trouble: hounds jump your back line, sentinels hold you in place, archers shoot from far off."],
		["Watch the clock.", "After a while the rift starts eating the board from its edge inward, so a fight can't last forever. If both sides last to the end, it's a tie, and a tie counts as a win."],
		["Keys:", "Q, W, and E command your heroes, Space pauses, 1 to 3 set the speed, S skips to the end, L opens the log, and Escape opens the menu."]]],
	["Heroes and paths", [
		["Fill the deed.", "Every path asks its hero to do one thing in fights. Lost fights count too."],
		["Then the hero transforms:", "a new form, a new signature, and new upgrades to draw. Until then you can switch the vow for free between fights, from the hero's panel."],
		["The apex.", "After the first act's boss, a transformed hero can vow to one of its path's two apexes and transform once more."],
		["Bonds.", "Some pairs of paths change each other. A bond stirs at the vows, and wakes when both heroes have transformed."]]],
	["Growing stronger", [
		["Upgrades", "come after every won fight: pick one card, or take shards. They last the whole run."],
		["The Pedlar", "comes after every fight. Charms, tactics, sigils, and gambits go in any hero's slots, and rank up as you use them."],
		["Relics", "change the whole team's rules. You start with one of three, and elites, rift tears, and bosses give them."],
		["Look for engines.", "Cards often start one another: a Mark that sets off a shot, a Shield that burns. Breaking the game with one is a fine way to win."]]],
	["Between days", [
		["Camp", "offers one thing: train, rest, hunt, scout, fortify, dig in, or bargain at a shrine."],
		["A Rift Tear", "makes tomorrow's fight harder, for relics. You choose how deep."],
		["The Magpie", "sells rare things once, buys relics, and swaps one a visit."],
		["Events and oaths", "give something for a price. You can always walk away."]]],
	["Wounds and losing", [
		["A hero who falls is wounded:", "less max HP until it heals. A won fight heals one wound on everyone. Camp's rest clears them all, and the Pedlar treats them."],
		["Nothing carries over in strength.", "A run starts fresh. Winning opens a harder rift, and the Codex keeps what you've found."]]],
]

var page: int = 0
var _tabs: Array[Button] = []
var _page: VBoxContainer


func build() -> void:
	scene = "backgrounds/codex"
	shade = "all"
	full_bleed = true
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 120], ["right", 120], ["top", 48], ["bottom", 40]]:
		margin.add_theme_constant_override("margin_" + String(side[0]), int(side[1]))
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	margin.add_child(column)
	column.add_child(UiStyle.over_scene(UiStyle.heading("How to play", 44)))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 32)
	column.add_child(row)
	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(300, 0)
	tabs.add_theme_constant_override("separation", 10)
	row.add_child(tabs)
	for i: int in PAGES.size() + 2:
		var tab: Button = UiStyle.button(PAGES[i][0] if i < PAGES.size() else ["Words", "Credits"][i - PAGES.size()], show_page.bind(i))
		tab.size_flags_horizontal = Control.SIZE_FILL
		tab.custom_minimum_size = Vector2(0, 54)
		_tabs.append(tab)
		tabs.add_child(tab)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(gap)
	var back: Button = UiStyle.button("Back", func() -> void: back_requested.emit())
	back.size_flags_horizontal = Control.SIZE_FILL
	back.custom_minimum_size = Vector2(0, 54)
	tabs.add_child(back)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UiStyle.frame("panel", 44, 34))
	row.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 18)
	scroll.add_child(_page)
	show_page(page)


func show_page(index: int) -> void:
	page = index
	for i: int in _tabs.size():
		if i == index:
			UiStyle.primary(_tabs[i])
		else:
			UiStyle.plain(_tabs[i])
	for child: Node in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	if index == PAGES.size():
		_words()
		return
	if index > PAGES.size():
		_credits()
		return
	_page.add_child(UiStyle.heading(PAGES[index][0], 34))
	for part: Array in PAGES[index][1]:
		_page.add_child(UiStyle.strong(part[0], 23, UiStyle.TEXT))
		_page.add_child(UiStyle.wrapped((part[1] as String).left(1).to_upper() + (part[1] as String).substr(1), 21, UiStyle.TEXT_DIM))


## Every word cards use.
func _words() -> void:
	_page.add_child(UiStyle.heading("The words on the cards", 34))
	_page.add_child(UiStyle.wrapped("Hover over any card to read the words it uses.", 19, UiStyle.TEXT_DIM))
	var content: ContentDb = ContentDb.load_dir("res://data")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 16)
	_page.add_child(grid)
	for term: Array in Glossary.TERMS:
		var entry := VBoxContainer.new()
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.add_theme_constant_override("separation", 0)
		grid.add_child(entry)
		entry.add_child(UiStyle.strong(term[0], 20, UiStyle.HIGHLIGHT))
		entry.add_child(UiStyle.wrapped(Glossary.line(term, content), 18, UiStyle.TEXT))


## Whose work the game is built from (CREDITS.md, shipped with the game), and
## the engine's own license.
func _credits() -> void:
	_page.add_child(UiStyle.heading("Credits", 34))
	_page.add_child(UiStyle.wrapped("Riftrite is built with these people's work, freely given.", 19, UiStyle.TEXT_DIM))
	for section: Array in Credits.read():
		_page.add_child(UiStyle.strong(section[0], 23, UiStyle.HIGHLIGHT))
		for row: Dictionary in section[1]:
			var entry := VBoxContainer.new()
			entry.add_theme_constant_override("separation", 0)
			_page.add_child(entry)
			entry.add_child(UiStyle.wrapped("%s, by %s" % [row["Asset"], row["Author"]], 19, UiStyle.TEXT))
			entry.add_child(UiStyle.wrapped("%s   %s" % [row["License"], row["Source"]], 16, UiStyle.TEXT_DIM))
	_page.add_child(UiStyle.strong("Godot Engine's license", 23, UiStyle.HIGHLIGHT))
	_page.add_child(UiStyle.wrapped(Engine.get_license_text(), 15, UiStyle.TEXT_DIM))


func escape() -> bool:
	back_requested.emit()
	return true
