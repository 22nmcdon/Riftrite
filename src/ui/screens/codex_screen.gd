class_name CodexScreen
extends UiScreen
## The Codex (docs/plans/phases/finish-plan.md, F-6): what the rift holds and
## what the player has met of it, by kind: heroes with their paths and
## apexes, bonds, relics, items, and enemies with what they can carry; then
## the runs finished. What hasn't been met shows as "?", with a word on how
## it's found. It only reads (Codex, RunContent).

signal back_requested

const TABS: Array[String] = ["Runs", "Heroes", "Bonds", "Relics", "Items", "Enemies"]
const UNKNOWN: String = "?"

var run: RunContent
var codex: Codex
var tab: int = 0
var _book: SideBook
var _page: VBoxContainer


static func make(run_content: RunContent, kept: Codex) -> CodexScreen:
	var screen := CodexScreen.new()
	screen.run = run_content
	screen.codex = kept
	return screen


func build() -> void:
	scene = "backgrounds/codex"
	_book = SideBook.make("Codex", show_tab, func() -> void: back_requested.emit(), 1240.0)
	_book.fill(self, true)
	for name_of: String in TABS:
		_book.add_name(name_of, 27)
	_page = _book.page
	show_tab(tab)


func escape() -> bool:
	back_requested.emit()
	return true


func show_tab(index: int) -> void:
	tab = index
	_book.turn_to(index)
	match TABS[index]:
		"Runs":
			_fill_runs()
		"Heroes":
			_fill_heroes()
		"Bonds":
			_fill_bonds()
		"Relics":
			_fill_relics()
		"Items":
			_fill_items()
		"Enemies":
			_fill_enemies()
	_book.ink()
	Glossary.explain_cards(_page, run.content)


## "12 of 40 found", under a tab's cards' heading.
func _count(kind: String, all: int, word: String) -> void:
	var found: int = mini((codex.met[kind] as Array).size(), all)
	_page.add_child(UiStyle.over_scene(UiStyle.label("%d of %d %s" % [found, all, word], 20, UiStyle.BONE_300), 6))


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_page.add_child(grid)
	return grid


## One thing kept, straight on the painting.
func _card(grid: Container, rim: Color = UiStyle.LINE_500) -> VBoxContainer:
	var line := ChoiceRow.new()
	line.rim = rim
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_child(line)
	return line.words


## A kind's page: what's been met in full, then the signs of what hasn't, in
## the dark. `all` is each thing's [known, sign (or null), name, kind, text,
## color].
func _entries(all: Array[Array]) -> void:
	var grid: GridContainer = _grid(2)
	var unmet := HFlowContainer.new()
	unmet.add_theme_constant_override("h_separation", 10)
	unmet.add_theme_constant_override("v_separation", 10)
	for one: Array in all:
		var icon: Control = one[1]
		if one[0]:
			_entry(grid, icon, one[2], one[3], one[4], one[5])
			continue
		if icon == null:
			unmet.add_child(UiStyle.heading(UNKNOWN, 30, UiStyle.TEXT_DIM))
			continue
		icon.modulate = Color(0.16, 0.13, 0.12)
		unmet.add_child(icon)
	grid.visible = grid.get_child_count() > 0
	if unmet.get_child_count() == 0:
		unmet.free()
		return
	_page.add_child(UiStyle.heading("Not found yet.", 26, UiStyle.TEXT_DIM))
	_page.add_child(unmet)


func _entry(grid: Container, icon: Control, title: String, kind: String, text: String, rim: Color) -> void:
	var words: VBoxContainer = _card(grid, rim)
	if icon != null:
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		(words.get_meta("row") as ChoiceRow).put_sign(icon)
	words.add_child(UiStyle.heading(title, 24, UiStyle.TEXT))
	if not kind.is_empty():
		words.add_child(UiStyle.caps(kind.to_upper(), 13, rim))
	words.add_child(UiStyle.wrapped(text, 17, UiStyle.TEXT))


func _fill_runs() -> void:
	var tiers: HFlowContainer = HFlowContainer.new()
	tiers.add_theme_constant_override("h_separation", 12)
	tiers.add_theme_constant_override("v_separation", 12)
	for i: int in run.tiers.size():
		var won: bool = codex.won_tier >= i
		var open: bool = codex.open_tier(run) >= i
		var chip: PanelContainer = UiStyle.chip("%s · %s" % [run.tiers[i].name, "won" if won else ("open" if open else "locked")], UiStyle.CLAY_500 if won else (UiStyle.MOSS_400 if open else UiStyle.LINE_500), won, 17)
		chip.tooltip_text = run.tiers[i].text
		tiers.add_child(chip)
	_page.add_child(tiers)
	if codex.runs.is_empty():
		_page.add_child(UiStyle.over_scene(UiStyle.wrapped("No run has ended yet. Each one is kept here once it does.", 20, UiStyle.BONE_300), 6))
		return
	var wins: int = codex.runs.filter(func(entry: Dictionary) -> bool: return bool(entry.get("won", false))).size()
	_page.add_child(UiStyle.over_scene(UiStyle.label("The last %d runs, %d won" % [codex.runs.size(), wins], 20, UiStyle.BONE_300), 6))
	for entry: Dictionary in codex.runs:
		_run_row(entry)


func _run_row(entry: Dictionary) -> void:
	var won: bool = bool(entry.get("won", false))
	var card: VBoxContainer = _card(_page, UiStyle.CLAY_500 if won else UiStyle.LINE_500)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(330, 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var floor_now: int = int(entry.get("floor", 0))
	var where: String = "Fell on floor %d" % floor_now if floor_now > 0 else ("Won" if won else "Fell in act %d, day %d" % [int(entry.get("act", 1)), int(entry.get("day", 1))])
	words.add_child(UiStyle.heading(where, 24, UiStyle.HIGHLIGHT if won else UiStyle.TEXT))
	var tier: int = clampi(int(entry.get("tier", 0)), 0, maxi(run.tiers.size() - 1, 0))
	words.add_child(UiStyle.label("%s · %d fights · %d relics · seed %d" % [run.tiers[tier].name if not run.tiers.is_empty() else "", int(entry.get("fights", 0)), int(entry.get("relics", 0)), int(entry.get("seed", 0))], 16, UiStyle.TEXT_DIM))
	for hero: Variant in entry.get("heroes", []):
		var data: Dictionary = hero if hero is Dictionary else {}
		var hero_id: String = str(data.get("id", ""))
		if not run.content.heroes.has(hero_id):
			continue
		var path_id: String = str(data.get("path", ""))
		var form: String = path_id if run.content.paths.has(path_id) else "base"
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		box.custom_minimum_size = Vector2(250, 0)
		row.add_child(box)
		box.add_child(Portrait.make(FigureArt.key_for(hero_id, true, form), Vector2(72, 80), 0.5))
		var names := VBoxContainer.new()
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(names)
		names.add_child(UiStyle.strong(hero_id.capitalize(), 19, UiStyle.TEXT))
		var apex_id: String = str(data.get("apex", ""))
		var said: String = run.content.apexes[apex_id].name if run.content.apexes.has(apex_id) else (run.content.paths[path_id].name if run.content.paths.has(path_id) else "never transformed")
		names.add_child(UiStyle.label(said, 16, UiStyle.ACCENT_TEXT if form != "base" else UiStyle.TEXT_DIM))


func _fill_heroes() -> void:
	_count("paths", run.content.paths.size(), "paths taken, and %d of %d apexes reached" % [(codex.met["apexes"] as Array).size(), run.content.apexes.size()])
	for hero_id: String in run.content.hero_ids:
		var hero: HeroDef = run.content.heroes[hero_id]
		var card: VBoxContainer = _card(_page)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		row.add_child(Portrait.make(FigureArt.key_for(hero_id, true, "base"), Vector2(120, 150), 0.6))
		var name_column := VBoxContainer.new()
		name_column.custom_minimum_size = Vector2(150, 0)
		name_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_column)
		name_column.add_child(UiStyle.heading(hero_id.capitalize(), 28, UiStyle.TEXT))
		name_column.add_child(UiStyle.label("%s · %s" % [hero.title.capitalize(), HeroDef.ROLE_NAMES[hero.role].capitalize()], 16, UiStyle.TEXT_DIM))
		for path: PathDef in hero.paths:
			var known: bool = codex.has("paths", path.id)
			var box := HBoxContainer.new()
			box.add_theme_constant_override("separation", 12)
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(box)
			var portrait: Portrait = Portrait.make(FigureArt.key_for(hero_id, true, path.id), Vector2(84, 110), 0.6)
			portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if not known:
				portrait.modulate = Color(0.11, 0.095, 0.085)
			box.add_child(portrait)
			var words := VBoxContainer.new()
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			box.add_child(words)
			words.add_child(UiStyle.heading(path.name, 22, UiStyle.ACCENT_TEXT if known else UiStyle.TEXT_DIM))
			words.add_child(UiStyle.wrapped(path.deed.text, 16, UiStyle.TEXT_DIM))
			var apexes: PackedStringArray = PackedStringArray()
			for apex: ApexDef in path.apexes:
				apexes.append(apex.name if codex.has("apexes", apex.id) else UNKNOWN)
			if not apexes.is_empty():
				words.add_child(UiStyle.wrapped("Apexes: " + ", ".join(apexes), 16, UiStyle.HIGHLIGHT))


func _fill_bonds() -> void:
	_count("bonds", run.bond_ids.size(), "bonds woken")
	var all: Array[Array] = []
	for id: String in run.bond_ids:
		var bond: BondDef = run.bonds[id]
		var names: PackedStringArray = PackedStringArray()
		for path_id: String in bond.paths:
			names.append("%s (%s)" % [run.content.paths[path_id].name, run.content.paths[path_id].hero.capitalize()])
		all.append([codex.has("bonds", id), null, " and ".join(names), "", "Woken by transforming both.", UiStyle.RIFT_300])
	_entries(all)


func _fill_relics() -> void:
	_count("relics", run.relic_ids.size(), "relics held")
	var all: Array[Array] = []
	for id: String in run.relic_ids:
		var relic: RelicDef = run.relics[id]
		all.append([codex.has("relics", id), ItemIcon.for_relic(relic, 56.0), relic.name, RelicDef.TIER_LABELS[relic.tier], relic.text, RunDayScreen.TIER_COLORS[relic.tier]])
	_entries(all)


func _fill_items() -> void:
	_count("items", run.item_ids.size(), "items carried")
	var all: Array[Array] = []
	var colors: Array[Color] = [UiStyle.CHARM, UiStyle.TACTIC, UiStyle.SIGIL, UiStyle.EMBER]
	for id: String in run.item_ids:
		var item: ItemDef = run.items[id]
		all.append([codex.has("items", id), ItemIcon.for_item(item, 56.0), item.name, ItemDef.KIND_NAMES[item.kind], item.text, colors[item.kind]])
	_entries(all)


func _fill_enemies() -> void:
	_count("enemies", run.content.enemies.size(), "enemies met, with %d ways they twist" % (codex.met["specializations"] as Array).size())
	var all: Array[Array] = []
	for id: String in run.content.enemies:
		var enemy: EnemyDef = run.content.enemies[id]
		var said: String = enemy.threat
		var twists: PackedStringArray = PackedStringArray()
		var unmet: int = 0
		for spec: SpecializationDef in enemy.specializations:
			if codex.has("specializations", spec.id):
				twists.append("%s: %s" % [spec.name, spec.text])
			else:
				unmet += 1
		if unmet > 0:
			twists.append("%d %s not met yet." % [unmet, "twist" if unmet == 1 else "twists"])
		if not twists.is_empty():
			said += "\n" + "\n".join(twists)
		all.append([codex.has("enemies", id), Portrait.make("enemies/" + id, Vector2(96, 96), 0.8), enemy.name, EnemyDef.ARCHETYPE_NAMES[enemy.archetype].replace("_", " "), said, UiStyle.EMBER_500])
	_entries(all)
