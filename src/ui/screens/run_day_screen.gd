class_name RunDayScreen
extends UiScreen
## A day of the run between fights (docs/plans/phases/rebuild-phase5-run.md,
## section 11; part 6, section 9, the playtester's mock): the top bar (the
## day, the act and place, shards, and relics), the day's step in the middle,
## and the hero bar along the bottom (a hero's card opens its panel, where
## its vow can be switched until it transforms). Each step stands over its own
## scene (UiScreen.scene; finish-plan.md, F-4): the act map, camp's place, an
## event's, the Pedlar's stall; cards sit in centered rows, and the button
## that moves the day on is always in the footer over the hero bar. Every button is a RunFlow
## action through the session, which saves; the screen then shows the run
## again. What's waiting comes first, wherever the day is:
##   - a transformation ("Maren transforms: Deadeye");
##   - an upgrade pick (a card per upgrade: who it's for, its kind and
##     source, its name and rule; Take), or "Take 3 shards instead";
##   - a relic choice (each relic's flavor, boon, and cost; Take), or neither.
## Then the day's step (phase 5c step 8: route, loadout, fight, after it,
## the shop, a node):
##   - the route: the act map (ActMap; phase 5b), and beside it the card of
##     today's fight selected on it (tier and pay, what it tests, its
##     enemies and their threat lines, and where they stand once Scouted);
##   - the loadout: each hero's slots (click a filled one to take it off) and
##     the stash (equip each item to a hero; "no effect" where it does
##     nothing); then To the fight;
##   - after the fight: how it went, then To the Pedlar;
##   - the shop: the Pedlar's wares, a relic, treating wounds, selling, a
##     reroll; then Leave the Pedlar (after the boss, the boss shop, and
##     leaving it is the run's end);
##   - the nodes: a card each (Camp, Rift Tear, the Magpie; Go to);
##   - a node: camp (the place, its options (Choose), then what one opened:
##     Map the Rift's swap, or the Hunt (Fight the Hunt)), the Magpie's
##     stall, or the Rift Tear taken; then On to day N;
##   - the run's end: won or lost, and every fight fought.

## To the arena for the waiting fight (the day's, or a Hunt).
signal fight_requested
## The run is over and the player is done with it.
signal finished

## An item's, relic's, or upgrade's icon at the head of its card.
## Each relic tier's color on its card (phase 5c step 5a; the frames per tier
## are the UI redesign's).
const TIER_COLORS: Array[Color] = [UiStyle.TEXT_DIM, UiStyle.MOSS_400, UiStyle.RIFT_300, UiStyle.CLAY_500, UiStyle.HIGHLIGHT, UiStyle.GOOD]
const CARD_ICON: float = 60.0
## A camp option's icon, and the place's node beside the camp's heading.
const OPTION_ICON: float = 56.0
const PLACE_ICON: float = 64.0
## Up to this many relics are named on the top bar.
const RELIC_NAMES: int = 4
## A card in a row, and a ware's over the shop's scene.
const CARD_WIDTH: float = 400.0
const WARE_WIDTH: float = 318.0
## The column at the right of the act map (the selected fight's card).
const ROUTE_CARD_WIDTH: float = 600.0
## A line of text over a scene is never wider than this.
const LINE_WIDTH: float = 1100.0
## The share of the screen the wares take beside the shop's keeper.
const SHOP_SHARE: float = 0.62

var session: RunSession
## The route's act map (null off the route).
var act_map: ActMap = null
## The shop's keeper, standing in his scene (null out of a shop).
var _keeper: ShopStage = null
var hero_bar: HeroBar
var hero_panel: HeroPanel
var body: VBoxContainer
## The day's way on (To the fight, Leave the Pedlar, ...), over the hero bar.
var footer: HBoxContainer
var _scroll: ScrollContainer
var _margin: MarginContainer
var _upper: Control
var message: Label
var _top: HBoxContainer


static func make(run_session: RunSession) -> RunDayScreen:
	var screen := RunDayScreen.new()
	screen.session = run_session
	screen.full_bleed = true
	return screen


func build() -> void:
	add_theme_constant_override("separation", 0)
	_upper = Control.new()
	_upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_upper)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upper.add_child(column)
	var bar: PanelContainer = RunDayScreen.top_bar()
	_top = bar.get_child(0) as HBoxContainer
	column.add_child(bar)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_margin = MarginContainer.new()
	_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_margin)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 26)
	_margin.add_child(body)
	message = UiStyle.over_scene(UiStyle.label("", 19, UiStyle.BAD))
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.visible = false
	column.add_child(message)
	var under := MarginContainer.new()
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_theme_constant_override("margin_top", 6)
	under.add_theme_constant_override("margin_bottom", 14)
	column.add_child(under)
	footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 18)
	under.add_child(footer)
	hero_panel = HeroPanel.make(session)
	hero_panel.z_index = 5
	_upper.add_child(hero_panel)
	hero_bar = HeroBar.make(session)
	add_child(hero_bar)
	hero_bar.card_clicked.connect(open_panel)
	hero_panel.closed.connect(func() -> void: hero_bar.select(""))
	hero_panel.path_chosen.connect(_switch_vow, CONNECT_DEFERRED)
	hero_panel.apex_chosen.connect(_vow_apex, CONNECT_DEFERRED)
	refresh()


## Escape closes the hero panel before it opens the menu.
func escape() -> bool:
	if hero_panel.visible:
		hero_panel.close()
		return true
	return false


## The top of every day's screen, on the picture: the day, the act and
## place, and (on the right) shards and relics. fill_top_bar fills it.
static func top_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiStyle.room_box(44, 16))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	bar.add_child(row)
	return bar


## Fills `row` (a top bar's) for the run: "Day 3 of 7", "Act 1 · Waystone",
## then shards and the relics' names.
static func fill_top_bar(row: HBoxContainer, run_session: RunSession, where: String = "") -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	var state: RunState = run_session.state()
	var floor_now: int = run_session.flow.floor_number()
	var title: String = "Floor %d" % floor_now if floor_now > 0 else "Day %d of %d" % [state.day, run_session.flow.act.days.size()]
	row.add_child(UiStyle.over_scene(UiStyle.heading(title, 34, UiStyle.HIGHLIGHT), 6))
	var place: String = where
	if place.is_empty():
		place = RunDayScreen.place_name(run_session)
	var said: String = "%s · %s" % ["Endless" if floor_now > 0 else "Act %d" % state.act, place]
	if state.tier > 0 and state.tier < run_session.run.tiers.size():
		said += " · %s" % run_session.run.tiers[state.tier].name
	var at: Label = UiStyle.over_scene(UiStyle.label(said, 20, UiStyle.BONE_300), 6)
	at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(at)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	fill_purse(row, run_session)


## When it is in the run: "Day 3 of 7 · Act 1", or "Floor 12 · Endless".
static func when(run_session: RunSession) -> String:
	var state: RunState = run_session.state()
	var floor_now: int = run_session.flow.floor_number()
	var said: String = "Floor %d · Endless" % floor_now if floor_now > 0 else "Day %d of %d · Act %d" % [state.day, run_session.flow.act.days.size(), state.act]
	if state.tier > 0 and state.tier < run_session.run.tiers.size():
		said += " · %s" % run_session.run.tiers[state.tier].name
	return said


## Adds what the run carries to `row`: its relics, then its shards.
static func fill_purse(row: HBoxContainer, run_session: RunSession) -> void:
	var state: RunState = run_session.state()
	for id: String in state.relics:
		var relic: RelicDef = run_session.run.relics[id]
		# By name while they fit, then by icon alone.
		var chip: Control = UiStyle.chip(relic.name, UiStyle.RIFT_300, true, 15, ItemIcon.for_relic(relic, 24.0)) if state.relics.size() <= RELIC_NAMES else ItemIcon.for_relic(relic, 38.0)
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = "%s · %s\n%s\n%s\n%s" % [relic.name, RelicDef.TIER_LABELS[relic.tier], relic.flavor, relic.text, ModInfo.relic_numbers(relic, run_session.content)]
		if relic.grows != null:
			chip.tooltip_text += "\n" + ModInfo.growth_now(relic.grows, state.growth.get(id, 0), null, run_session.content)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chip)
	var shards: Label = UiStyle.over_scene(UiStyle.strong("%d shards" % state.shards, 20, UiStyle.HIGHLIGHT), 6)
	shards.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(shards)


## A picture from art/ui/ (camp's icons and the map's nodes), `side` pixels
## square.
static func art_icon(path: String, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = ArtFile.texture(RunContent.ART_UI + path)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A node's picture (phase 5c step 8): "camp:<place>" is its place's;
## "rift_tear" and "magpie" their nodes' ("" for none).
static func node_icon(run: RunContent, id: String) -> String:
	if id.begins_with("camp:"):
		for place: CampsDef.Place in run.camps.places:
			if place.id == id.trim_prefix("camp:"):
				return place.icon
		return run.camps.nodes["camp"].icon
	if id.begins_with("event:"):
		return run.camps.nodes["event"].icon
	return run.camps.nodes[id].icon if run.camps.nodes.has(id) else ""


## A node's name: a camp's place's, or the node's.
static func node_name(run: RunContent, id: String) -> String:
	if id.begins_with("camp:"):
		for place: CampsDef.Place in run.camps.places:
			if place.id == id.trim_prefix("camp:"):
				return place.name
		return run.camps.nodes["camp"].name
	if id.begins_with("event:"):
		var scene: EventDef.Scene = run.events.scene(id.trim_prefix("event:"))
		return scene.name if scene != null else run.camps.nodes["event"].name
	return run.camps.nodes[id].name if run.camps.nodes.has(id) else ""


## A node's line on its card: an event's scene, or the node's.
static func node_text(run: RunContent, id: String) -> String:
	if id.begins_with("event:"):
		var scene: EventDef.Scene = run.events.scene(id.trim_prefix("event:"))
		return scene.text if scene != null else ""
	return run.camps.nodes[id].text if run.camps.nodes.has(id) else ""


## Today's camp's picture (its place's).
static func place_icon(run_session: RunSession) -> String:
	return RunDayScreen.node_icon(run_session.run, "camp:" + run_session.state().place)


## Where the run is: the node it's in (its camp's place), or "The rift".
static func place_name(run_session: RunSession) -> String:
	var state: RunState = run_session.state()
	if state.phase == RunState.Phase.SHOP:
		return "The Pedlar"
	if state.phase == RunState.Phase.NODE:
		return RunDayScreen.node_name(run_session.run, "camp:" + state.place if state.node == "camp" else state.node)
	return "The rift"


## Shows the run as it stands.
func refresh() -> void:
	session.sync()
	RunDayScreen.fill_top_bar(_top, session)
	for holder: Node in [body, footer]:
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	for each: Node in [act_map, _keeper]:
		if each != null:
			_upper.remove_child(each)
			each.queue_free()
	act_map = null
	_keeper = null
	_say("")
	var state: RunState = session.state()
	_lay_out(state)
	if state.phase == RunState.Phase.ENDED:
		_fill_end()
	else:
		_fill_waiting()
		match state.phase:
			RunState.Phase.ROUTE:
				_fill_route()
			RunState.Phase.LOADOUT:
				_fill_loadout()
			RunState.Phase.AFTER:
				_fill_after()
			RunState.Phase.SHOP:
				_fill_shop()
				var label: String = "Leave the Pedlar"
				if session.flow.boss_shop() and not state.endless:
					var next: ActDef = session.run.next_act(state)
					if session.flow.can_go_deeper():
						label = "Leave the Pedlar: on to Act %d, or go deeper" % next.act if next != null else "Leave the Pedlar: end the run, or go deeper"
					else:
						label = "Leave the Pedlar: on to Act %d" % next.act if next != null else "Leave the Pedlar: the run's end"
				_way_on(label, _do.bind(session.flow.leave_shop))
			RunState.Phase.NODES:
				_fill_nodes()
			RunState.Phase.NODE:
				_fill_node()
			RunState.Phase.CHOICE:
				_fill_choice()
	Glossary.explain_cards(body, session.content)
	hero_bar.refresh()
	_ask_for_tips(state)


## The scene for where the day is, and how the body sits over it: beside the
## map or the keeper on the right, low over a place's scene, or in the
## middle.
func _lay_out(state: RunState) -> void:
	var waiting: bool = not state.pick.is_empty() or not state.relic_choice.is_empty()
	var beside: float = 0.0
	var low: bool = false
	# The act map's words are on its left, under its title.
	var on_map: bool = state.phase == RunState.Phase.ROUTE and session.flow.floor_number() == 0
	var act_scene: String = "backgrounds/route_act%d" % clampi(state.act, 1, 3)
	match state.phase:
		RunState.Phase.ROUTE:
			if not on_map:
				set_scene(act_scene, "soft")
			else:
				set_scene("map/act_map" + ("_act%d" % state.act if state.act > 1 else ""), "route")
				beside = ROUTE_CARD_WIDTH
		RunState.Phase.LOADOUT:
			set_scene("backgrounds/loadout", "all")
		RunState.Phase.SHOP:
			set_scene("shops/pedlar_scene", "")
			beside = SHOP_SHARE
		RunState.Phase.NODES:
			set_scene(act_scene, "soft")
			low = true
		RunState.Phase.NODE:
			low = not waiting
			match state.node:
				"camp":
					set_scene("backgrounds/camp_" + state.place, "all" if waiting else "soft")
				"magpie":
					set_scene("shops/magpie_scene", "")
					beside = SHOP_SHARE
					low = false
				"rift_tear":
					set_scene("backgrounds/rift_tear")
				"oath":
					set_scene("backgrounds/oath")
				_:
					set_scene("backgrounds/event_" + state.node.trim_prefix("event:"))
		RunState.Phase.ENDED:
			set_scene("backgrounds/won" if Codex.beat_the_rift(session.run, state) else "backgrounds/lost", "all")
		_:
			set_scene(act_scene, "all" if waiting else "soft")
	var width: float = get_viewport_rect().size.x if is_inside_tree() else 1920.0
	if beside > 0.0:
		_scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if on_map else Control.SIZE_SHRINK_END
		_scroll.custom_minimum_size.x = beside if beside > 1.0 else width * beside
	else:
		_scroll.size_flags_horizontal = Control.SIZE_FILL
		_scroll.custom_minimum_size.x = 0.0
	for side: Array in [["left", 44 if on_map else (12 if beside > 0.0 else 60)], ["right", 28 if beside > 0.0 else 60], ["top", 106 if on_map else 24], ["bottom", 18]]:
		_margin.add_theme_constant_override("margin_" + String(side[0]), int(side[1]))
	body.alignment = BoxContainer.ALIGNMENT_END if low else (BoxContainer.ALIGNMENT_BEGIN if beside > 0.0 else BoxContainer.ALIGNMENT_CENTER)
	_scroll.scroll_vertical = 0


## The tips this moment calls for (TipCard; F-5).
func _ask_for_tips(state: RunState) -> void:
	if not state.just_transformed.is_empty():
		tip.emit("transform")
	if not session.flow.apex_waiting().is_empty():
		tip.emit("apex")
	match state.phase:
		RunState.Phase.ROUTE:
			tip.emit("lost" if state.attempt > 0 else "route")
		RunState.Phase.LOADOUT:
			if not state.stash.is_empty():
				tip.emit("loadout")
		RunState.Phase.AFTER:
			if not state.pick.is_empty():
				tip.emit("pick")
			tip.emit("deed")
		RunState.Phase.SHOP:
			tip.emit("shop")
		RunState.Phase.NODES:
			tip.emit("nodes")
	if state.phase != RunState.Phase.ENDED and state.heroes.any(func(hero: RunState.Hero) -> bool: return hero.wounds > 0):
		tip.emit("wound")


## A button in the footer: the day's way on (gold), or beside it.
func _way_on(text: String, action: Callable, main_one: bool = true) -> Button:
	var button: Button = UiStyle.button(text, action)
	button.custom_minimum_size = Vector2(300, 58)
	button.add_theme_font_size_override("font_size", 22)
	if main_one:
		UiStyle.primary(button)
	footer.add_child(button)
	return button


## Why an action was refused, over the footer ("" clears it).
func _say(text: String) -> void:
	message.text = text
	message.visible = not text.is_empty()


## Opens a hero's panel from its card (again: closes it).
func open_panel(hero_id: String) -> void:
	if hero_panel.visible and hero_panel.showing == hero_id:
		hero_panel.close()
		return
	var hero: RunState.Hero = session.state().hero(hero_id)
	hero_panel.editable = not hero.transformed
	hero_panel.apex_editable = session.state().apex_open and hero.transformed and not hero.apex_earned
	hero_panel.open(hero_id)
	hero_bar.select(hero_id)


## The apex vow, from the hero panel or the day's apex section (phase 8
## part 2).
func _vow_apex(hero_id: String, apex_id: String, _stage: PathDef.Stage) -> void:
	_do(session.flow.vow_apex.bind(hero_id, apex_id))
	if hero_panel.visible:
		hero_panel.show_hero(hero_id)


func _switch_vow(hero_id: String, path_id: String, stage: PathDef.Stage) -> void:
	if stage != PathDef.Stage.VOWED:
		return
	_do(session.flow.switch_vow.bind(hero_id, path_id))
	if hero_panel.visible:
		hero_panel.show_hero(hero_id)


## Runs a RunFlow action through the session; shows why if it's refused.
func _do(action: Callable) -> void:
	var said: String = session.act(action)
	refresh()
	if not said.is_empty():
		_say(said[0].to_upper() + said.substr(1))


# --- pieces ------------------------------------------------------------------------

func _section(title: String, line: String = "") -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 18)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 5)
	words.custom_minimum_size = Vector2(minf(LINE_WIDTH, _room()), 0)
	# Over a shop's bright, busy scene it needs a real panel to read.
	section.add_child(_plate(words) if _keeper != null or shade != "all" else UiStyle.veil(words))
	section.set_meta("words", words)
	var head: Label = UiStyle.over_scene(UiStyle.heading(title, 38, UiStyle.HIGHLIGHT), 6)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(head)
	words.add_child(UiStyle.ornament())
	if not line.is_empty():
		_line(section, line, 19, UiStyle.BONE_300)
	body.add_child(section)
	return section


## A centered line of text over the scene, no wider than LINE_WIDTH.
func _line(section: Container, text: String, size: int, color: Color) -> Label:
	var line: Label = UiStyle.over_scene(UiStyle.wrapped(text, size + 1, color), 3)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	line.custom_minimum_size = Vector2(minf(LINE_WIDTH, _room()), 0)
	# With the section's heading, or under its cards on a dark of its own.
	if section.has_meta("words") and section.get_child_count() == 1:
		(section.get_meta("words") as Control).add_child(line)
	else:
		section.add_child(_plate(line) if _keeper != null or shade != "all" else UiStyle.veil(line))
	return line


## "1 relic", "no relics", "3 relics".
static func _count(number: int, what: String) -> String:
	return "%s %s%s" % ["no" if number == 0 else str(number), what, "" if number == 1 else "s"]


func _plate(child: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.frame("panel_plain", 24, 12))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	child.custom_minimum_size.x = minf(child.custom_minimum_size.x, _room() - 60.0)
	panel.add_child(child)
	return panel


## How wide the body is.
func _room() -> float:
	var width: float = get_viewport_rect().size.x if is_inside_tree() else 1920.0
	return _scroll.custom_minimum_size.x - 48.0 if _scroll.custom_minimum_size.x > 0.0 else width - 140.0


## A card (UiStyle.CardPanel) in `row`, `width` wide (0: CARD_WIDTH), holding
## a column. Cards in a row are as tall as the tallest; `_act` puts a card's
## button at its foot.
static func _card(row: Container, width: float = 0.0, rim: Color = UiStyle.LINE_500) -> VBoxContainer:
	var panel: UiStyle.CardPanel = UiStyle.card_panel(rim)
	panel.custom_minimum_size = Vector2(width if width > 0.0 else CARD_WIDTH, 0)
	row.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	return column


## Puts `button` at the foot of a card (more go under it).
static func _act(card: VBoxContainer, button: Button) -> Button:
	if not card.has_meta("foot"):
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(gap)
		card.set_meta("foot", true)
	button.size_flags_horizontal = Control.SIZE_FILL
	button.custom_minimum_size.y = 46
	card.add_child(button)
	return button


## A card's head: its icon (ItemIcon; phase 5b) beside its kind and name.
static func _card_head(card: VBoxContainer, icon: Control, kind: Control, title: Control) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	card.add_child(head)
	head.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(words)
	words.add_child(kind)
	words.add_child(title)


static func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 20)
	row.add_theme_constant_override("v_separation", 16)
	return row


## A line for each growing card the last fight stepped up (phase 5c step 4):
## "Notched Bow (Maren): now +3% ATK".
static func grew_lines(run_session: RunSession) -> Array[String]:
	var state: RunState = run_session.state()
	var lines: Array[String] = []
	for key: String in state.grew:
		var hero_id: String = key.get_slice(":", 0)
		var card_id: String = key.get_slice(":", 1)
		if hero_id.is_empty():
			var relic: RelicDef = run_session.run.relics[card_id]
			lines.append("%s: %s" % [relic.name, ModInfo.growth_now(relic.grows, state.growth.get(card_id, 0), null, run_session.content)])
		elif card_id == "apex":
			# An apex's run snowball (phase 8 part 5): "hero:apex:<id>".
			var apex: ApexDef = run_session.content.apexes[key.get_slice(":", 2)]
			var holder: RunState.Hero = state.hero(hero_id)
			var holder_name: String = ArenaView.label_for(run_session.content.heroes[hero_id].kit, run_session.content)
			lines.append("%s (%s): %s" % [apex.name, holder_name, ModInfo.growth_now(apex.grows, holder.growth.get(key.substr(hero_id.length() + 1), 0), run_session.run.hero_kit(holder), run_session.content)])
		elif card_id == "path":
			# A path's run snowball (phase 8 part 6): "hero:path:<id>".
			var path: PathDef = run_session.content.paths[key.get_slice(":", 2)]
			var walker: RunState.Hero = state.hero(hero_id)
			lines.append("%s (%s): %s" % [path.name, ArenaView.label_for(run_session.content.heroes[hero_id].kit, run_session.content),
				ModInfo.growth_now(path.transformed_grows, walker.growth.get(RunContent.path_growth_key(path), 0), run_session.run.hero_kit(walker), run_session.content)])
		else:
			var upgrade: UpgradeDef = run_session.run.upgrades[card_id]
			var hero: RunState.Hero = state.hero(hero_id)
			var name: String = ArenaView.label_for(run_session.content.heroes[hero_id].kit, run_session.content)
			lines.append("%s (%s): %s" % [upgrade.name, name, ModInfo.growth_now(upgrade.grows, hero.growth.get(card_id, 0), run_session.run.hero_kit(hero), run_session.content)])
	return lines


## A hero's short name ("Vell"), as the board and the hero bar call them.
func _hero_name(hero_id: String) -> String:
	return ArenaView.label_for(session.content.heroes[hero_id].kit, session.content)


# --- what's waiting ----------------------------------------------------------------

func _fill_waiting() -> void:
	var state: RunState = session.state()
	if not state.grew.is_empty():
		var section: VBoxContainer = _section("What grew", "Growing cards step up with what the heroes do, for the rest of the run.")
		for line: String in grew_lines(session):
			_line(section, line, 18, UiStyle.HIGHLIGHT)
	if not state.ranked.is_empty():
		var section: VBoxContainer = _section("Ranked up", "Items rank up with use, for the rest of the run.")
		for id: String in state.ranked:
			var item: ItemDef = session.run.items[id]
			var rank: int = state.item_ranks.get(id, 1)
			_line(section, "%s: rank %s · %s" % [item.name, ItemDef.RANK_NAMES[rank - 1], ModInfo.item_numbers(item, null, session.content, rank)], 18, UiStyle.HIGHLIGHT)
	for hero_id: String in state.just_transformed:
		var path: PathDef = session.path_of(hero_id)
		var section: VBoxContainer = _section("%s transforms: %s" % [_hero_name(hero_id), path.name], path.transformed_text)
		_line(section, "Cost: " + path.transformed_cost, 18, UiStyle.BAD)
	for hero_id: String in state.just_apexed:
		var apex: ApexDef = session.apex_of(hero_id)
		_section("%s reaches the apex: %s" % [_hero_name(hero_id), apex.name], apex.text)
	_fill_apex_vows()
	if not state.pick.is_empty():
		_fill_pick()
	if not state.relic_choice.is_empty():
		_fill_relic_choice()


## The apex vow, while any hero waits on it (phase 8 part 2): each waiting
## hero's apexes as cards, Vow on one. It can wait: the hero panel offers it
## too, and the run goes on without it.
func _fill_apex_vows() -> void:
	var waiting: Array[String] = session.flow.apex_waiting()
	if waiting.is_empty():
		return
	var section: VBoxContainer = _section("The apex vow is open", "A transformed hero can vow to one of its path's two apexes: the taste comes at once, and when the apex deed fills, the hero transforms again. The vow can be switched for free until then.")
	for hero_id: String in waiting:
		var path: PathDef = session.path_of(hero_id)
		section.add_child(UiStyle.strong("%s (%s)" % [_hero_name(hero_id), path.name], 20, UiStyle.TEXT))
		var row: HFlowContainer = _row()
		section.add_child(row)
		for apex: ApexDef in path.apexes:
			var card: VBoxContainer = _card(row, 0, UiStyle.CLAY_500)
			card.add_child(UiStyle.heading(apex.name, 26, UiStyle.TEXT))
			card.add_child(UiStyle.wrapped(apex.fantasy, 16, UiStyle.TEXT_DIM))
			card.add_child(UiStyle.wrapped("Taste: " + apex.taste, 17, UiStyle.HIGHLIGHT))
			card.add_child(UiStyle.wrapped("Apex: " + apex.text, 17, UiStyle.ACCENT_TEXT))
			card.add_child(UiStyle.wrapped("Deed: %s (%s)" % [apex.deed.text, UnitInfo.deed_amount_text(apex.deed, apex.deed.threshold)], 16, UiStyle.TEXT_DIM))
			_act(card, UiStyle.primary(UiStyle.button("Vow to %s" % apex.name, _vow_apex.bind(hero_id, apex.id, PathDef.Stage.APEX_VOWED))))


func _fill_pick() -> void:
	var state: RunState = session.state()
	var section: VBoxContainer = _section("Choose an upgrade", "Upgrades are permanent. Each card names the hero it's for.")
	var row: HFlowContainer = _row()
	section.add_child(row)
	for i: int in state.pick.size():
		var upgrade: UpgradeDef = session.run.upgrades[state.pick[i]]
		var card: VBoxContainer = _card(row, 0, UiStyle.CLAY_500)
		_card_head(card, ItemIcon.for_upgrade(upgrade, CARD_ICON), UiStyle.caps(RunDayScreen.upgrade_source(upgrade, session.content), 14, UiStyle.HIGHLIGHT),
			UiStyle.heading(upgrade.name, 26, UiStyle.TEXT))
		card.add_child(UiStyle.label("for %s" % _hero_name(upgrade.hero), 16, UiStyle.TEXT_DIM))
		card.add_child(UiStyle.wrapped(upgrade.text, 17, UiStyle.TEXT))
		var numbers: String = ModInfo.upgrade_numbers(upgrade, session.run.hero_kit(state.hero(upgrade.hero)), session.content)
		if upgrade.stacks():
			numbers = ModInfo.stack_now(upgrade, session.run.stack_amount(state.hero(upgrade.hero), upgrade))
		_add_numbers(card, numbers)
		_act(card, UiStyle.primary(UiStyle.button("Take", _do.bind(session.flow.take_pick.bind(i)))))
	_way_on("Take %d shards instead" % session.flow.act.pick_shards, _do.bind(session.flow.take_shards), false)


## "HERO · MAREN", "TASTE · DEADEYE", or "PATH · DEADEYE" (the mock's;
## phase 5c step 7's layers).
static func upgrade_source(upgrade: UpgradeDef, content: ContentDb) -> String:
	if upgrade.layer == UpgradeDef.Layer.HERO:
		return "HERO · %s" % ArenaView.label_for(content.heroes[upgrade.hero].kit, content).to_upper()
	if upgrade.layer == UpgradeDef.Layer.APEX:
		return "APEX · %s" % content.apexes[upgrade.apex].name.to_upper()
	return "%s · %s" % [UpgradeDef.LAYER_NAMES[upgrade.layer].to_upper(), content.paths[upgrade.path].name.to_upper()]


func _fill_relic_choice() -> void:
	var state: RunState = session.state()
	var price: int = state.relic_choice_price
	var section: VBoxContainer = _section("Choose a relic, or neither", "Once taken, a relic stays for the run (%d so far)." % state.relics.size())
	var row: HFlowContainer = _row()
	section.add_child(row)
	for i: int in state.relic_choice.size():
		var relic: RelicDef = session.run.relics[state.relic_choice[i]]
		var label: String = "Take · %d shards" % price if price > 0 else "Take"
		if state.shrine.begins_with("wound:"):
			label = "Take · a wound on %s" % _hero_name(state.shrine.trim_prefix("wound:"))
		elif state.shrine.begins_with("relic:"):
			label = "Take · give up %s" % session.run.relics[state.shrine.trim_prefix("relic:")].name
		_act(_relic_card(row, relic), UiStyle.primary(UiStyle.button(label, _do.bind(session.flow.take_relic.bind(i)))))
	_way_on("Take neither", _do.bind(session.flow.decline_relic), false)


func _relic_card(row: Container, relic: RelicDef) -> VBoxContainer:
	var card: VBoxContainer = _card(row, 0, UiStyle.RIFT_300)
	_card_head(card, ItemIcon.for_relic(relic, CARD_ICON), UiStyle.caps("%s RELIC" % RelicDef.TIER_LABELS[relic.tier].to_upper(), 14, TIER_COLORS[relic.tier]),
		UiStyle.heading(relic.name, 26, UiStyle.TEXT))
	card.add_child(UiStyle.wrapped(relic.flavor, 16, UiStyle.TEXT_DIM))
	card.add_child(UiStyle.wrapped(relic.text, 17, UiStyle.TEXT))
	_add_numbers(card, ModInfo.relic_numbers(relic, session.content))
	return card


# --- the nodes (phase 5c step 8) ---------------------------------------------------

## The day's nodes: a card each (Camp, Rift Tear, the Magpie), one taken.
func _fill_nodes() -> void:
	var state: RunState = session.state()
	var section: VBoxContainer = _section("Where to, before day %d" % (state.day + 1), "Take one. Camp's options and the Magpie happen now; a Rift Tear is for tomorrow's fight.")
	var row: HFlowContainer = _row()
	section.add_child(row)
	for i: int in state.nodes.size():
		var id: String = state.nodes[i]
		var node_name: String = RunDayScreen.node_name(session.run, id)
		var card: VBoxContainer = _card(row)
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 12)
		card.add_child(title)
		title.add_child(RunDayScreen.art_icon(RunDayScreen.node_icon(session.run, id), OPTION_ICON))
		var name_label: Label = UiStyle.heading(node_name, 26, UiStyle.TEXT)
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title.add_child(name_label)
		if id.begins_with("event:"):
			card.add_child(UiStyle.caps("EVENT", 14, UiStyle.HIGHLIGHT))
		card.add_child(UiStyle.wrapped(RunDayScreen.node_text(session.run, id), 17, UiStyle.TEXT))
		_act(card, UiStyle.primary(UiStyle.button("Go to %s" % node_name, _do.bind(session.flow.choose_node.bind(i)))))


## Whether something in the node still waits, so leaving isn't the way on yet.
func _busy() -> bool:
	return not session.flow._node_waiting().is_empty()


## In a node: camp's options, the Magpie's stall, or a Rift Tear taken;
## then on to the next day.
func _fill_node() -> void:
	var state: RunState = session.state()
	match state.node:
		"camp":
			_fill_camp()
		"magpie":
			_fill_shop()
		"rift_tear":
			_fill_depths()
		"oath":
			_fill_oath()
		_:
			if state.node.begins_with("event:"):
				_fill_event()
	var walking_away: bool = (state.node.begins_with("event:") or state.node == "oath") and not state.event_done
	var leave: String = ("Walk away · on to day %d" if walking_away else "On to day %d") % (state.day + 1)
	_way_on(leave, _do.bind(session.flow.leave_node), not _busy())


## An event's scene (phase 5c step 8c): its text, then a card per choice
## (its label, what it does, and a button, or one per hero, item, or path
## it can be for; greyed where it can't be done). Walking away is the
## node's leave button.
func _fill_event() -> void:
	var state: RunState = session.state()
	var flow: RunFlow = session.flow
	var scene: EventDef.Scene = flow.event_scene()
	var section: VBoxContainer = _section(scene.name, scene.text)
	if state.event_done:
		_line(section, "Chosen.", 18, UiStyle.ACCENT_TEXT)
		if not state.hunt.is_empty():
			_fill_hunt()
		return
	var row: HFlowContainer = _row()
	section.add_child(row)
	for i: int in scene.choices.size():
		var choice: EventDef.Choice = scene.choices[i]
		var card: VBoxContainer = _card(row)
		card.add_child(UiStyle.heading(choice.label, 24, UiStyle.TEXT))
		card.add_child(UiStyle.wrapped(choice.text, 16, UiStyle.TEXT))
		if choice.needs() == EventDef.Needs.NOTHING:
			var button: Button = UiStyle.primary(UiStyle.button(choice.label, _do.bind(flow.choose_event.bind(i, ""))))
			var why: String = flow.event_problem(i)
			button.disabled = not why.is_empty()
			button.tooltip_text = why
			_act(card, button)
			continue
		for target: String in flow.event_targets(choice):
			var why: String = flow.event_problem(i, target)
			var button: Button = UiStyle.button("%s · %s" % [choice.label, _target_name(target)], _do.bind(flow.choose_event.bind(i, target)))
			button.disabled = not why.is_empty()
			button.tooltip_text = why
			_act(card, button)


## A choice's target as the player reads it: a hero's name, an item's, or
## "Maren to Trapper".
func _target_name(target: String) -> String:
	if target.contains(":"):
		return "%s to %s" % [_hero_name(target.get_slice(":", 0)), session.content.paths[target.get_slice(":", 1)].name]
	if session.run.items.has(target):
		return session.run.items[target].name
	return _hero_name(target)


## A Bloodied Oath (phase 5c step 8c): its two oaths, each on its hero
## (burden and reward); take one, or walk away.
func _fill_oath() -> void:
	var state: RunState = session.state()
	var events: EventDef = session.run.events
	var section: VBoxContainer = _section("A Bloodied Oath", "Each oath binds the hero named on it for their next %d fights. Take one, or pass." % events.oath_fights)
	if state.event_done:
		_line(section, "Sworn.", 18, UiStyle.ACCENT_TEXT)
		return
	var row: HFlowContainer = _row()
	section.add_child(row)
	for i: int in state.oath_offer.size():
		var oath: EventDef.Oath = events.oath(state.oath_offer[i].get_slice(":", 0))
		var hero_id: String = state.oath_offer[i].get_slice(":", 1)
		var card: VBoxContainer = _card(row, 0, UiStyle.RIFT_300)
		card.add_child(UiStyle.caps(_hero_name(hero_id).to_upper(), 14, UiStyle.HIGHLIGHT))
		card.add_child(UiStyle.heading(oath.name, 24, UiStyle.TEXT))
		card.add_child(UiStyle.wrapped("Burden: " + oath.burden, 16, UiStyle.TEXT))
		card.add_child(UiStyle.wrapped("Reward: " + oath.reward, 16, UiStyle.ACCENT_TEXT))
		_act(card, UiStyle.primary(UiStyle.button("Swear %s to it" % _hero_name(hero_id), _do.bind(session.flow.take_oath.bind(i)))))


## A Rift Tear's depths (phase 5c step 8b): a card each, with the rift
## modifiers it adds (the day's, shown before one's chosen); then the one
## chosen.
func _fill_depths() -> void:
	var state: RunState = session.state()
	var run: RunContent = session.run
	if not state.rift_depth.is_empty():
		_section("Rift Tear: %s" % run.camps.depth(state.rift_depth).name, RunDayScreen.rift_line(run, state))
		return
	var section: VBoxContainer = _section("Rift Tear: how deep?", "Tomorrow's fight comes through the tear. The deeper, the harder, and the better the relics for winning it.")
	var row: HFlowContainer = _row()
	section.add_child(row)
	var drawn: Array[String] = Offers.rift_modifiers(run, state)
	for i: int in run.camps.depths.size():
		var depth: CampsDef.Depth = run.camps.depths[i]
		var card: VBoxContainer = _card(row, 0, UiStyle.RIFT_300)
		card.add_child(UiStyle.heading(depth.name, 26, UiStyle.TEXT))
		card.add_child(UiStyle.wrapped(depth.text, 17, UiStyle.TEXT))
		for id: String in drawn.slice(0, depth.modifiers):
			var modifier: CampsDef.Modifier = run.camps.modifiers[id]
			card.add_child(UiStyle.wrapped("%s: %s" % [modifier.name, modifier.text], 16, UiStyle.RIFT_300))
		_act(card, UiStyle.primary(UiStyle.button("Go %s" % depth.name.to_lower(), _do.bind(session.flow.choose_depth.bind(i)))))


## The Shrine's offerings (phase 5c step 8b): shards, a wound on a hero, or a
## relic for one a tier higher.
func _fill_shrine() -> void:
	var state: RunState = session.state()
	var run: RunContent = session.run
	var section: VBoxContainer = _section("The Shrine asks an offering", "Offer something for a relic. Nothing is given up unless you take the relic.")
	var row: HFlowContainer = _row()
	section.add_child(row)
	var shards: VBoxContainer = _card(row)
	shards.add_child(UiStyle.heading("Shards", 24, UiStyle.TEXT))
	shards.add_child(UiStyle.wrapped("For a rare relic.", 16, UiStyle.TEXT_DIM))
	var pay: Button = UiStyle.button("Offer %d shards" % session.flow.act.shrine_price, _do.bind(session.flow.shrine_offer.bind("shards", "")))
	pay.disabled = state.shards < session.flow.act.shrine_price
	shards.add_child(pay)
	var blood: VBoxContainer = _card(row)
	blood.add_child(UiStyle.heading("Blood", 24, UiStyle.TEXT))
	blood.add_child(UiStyle.wrapped("A wound on a hero, for a rare relic.", 16, UiStyle.TEXT_DIM))
	for hero: RunState.Hero in state.heroes:
		if hero.wounds < session.content.tuning.max_wounds:
			blood.add_child(UiStyle.button("Offer a wound on %s" % _hero_name(hero.id), _do.bind(session.flow.shrine_offer.bind("wound", hero.id))))
	var relics: VBoxContainer = _card(row)
	relics.add_child(UiStyle.heading("A relic", 24, UiStyle.TEXT))
	relics.add_child(UiStyle.wrapped("One you hold, for a relic a tier higher.", 16, UiStyle.TEXT_DIM))
	for id: String in state.relics:
		var tier: String = session.flow.shrine_tier(id)
		if not tier.is_empty():
			relics.add_child(UiStyle.button("Offer %s (for %s)" % [run.relics[id].name, "an " + tier if tier == "epic" else "a " + tier], _do.bind(session.flow.shrine_offer.bind("relic", id))))


# --- camp -------------------------------------------------------------------------

func _fill_camp() -> void:
	var state: RunState = session.state()
	var camps: CampsDef = session.run.camps
	var place_line: String = ""
	for place: CampsDef.Place in camps.places:
		if place.id == state.place:
			place_line = place.text
	var section: VBoxContainer = _section("Camp: %s" % RunDayScreen.place_name(session), place_line)
	# The place's node over its name (phase 5b).
	var icon: TextureRect = RunDayScreen.art_icon(RunDayScreen.place_icon(session), PLACE_ICON)
	(section.get_meta("words") as Control).add_child(icon)
	(section.get_meta("words") as Control).move_child(icon, 0)
	if state.camp_used.is_empty():
		var row: HFlowContainer = _row()
		section.add_child(row)
		for i: int in state.camp.size():
			var option: CampsDef.Option = camps.options[state.camp[i]]
			var card: VBoxContainer = _card(row)
			var title := HBoxContainer.new()
			title.add_theme_constant_override("separation", 12)
			card.add_child(title)
			title.add_child(RunDayScreen.art_icon(option.icon, OPTION_ICON))
			var name_label: Label = UiStyle.heading(option.name, 26, UiStyle.TEXT)
			name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			title.add_child(name_label)
			card.add_child(UiStyle.wrapped(option.text, 17, UiStyle.TEXT))
			_act(card, UiStyle.primary(UiStyle.button("Choose", _do.bind(session.flow.choose_camp.bind(i)))))
	else:
		_line(section, "Taken: %s" % camps.options[state.camp_used].name, 18, UiStyle.ACCENT_TEXT)
	if not state.hunt.is_empty():
		_fill_hunt()
	if state.mapping:
		_fill_mapping()
	if state.shrine == "open":
		_fill_shrine()
	if state.dig_in and state.rock.is_empty():
		_line(body, "Dig In: you'll set your rock on the board before the fight (click a hex of your zone).", 19, UiStyle.BONE_300)


## A Hunt's pack waiting (camp's Hunt, or Carrion Birds): Fight the Hunt.
func _fill_hunt() -> void:
	var hunt: EncounterDef = session.content.encounters[session.state().hunt]
	var hunt_section: VBoxContainer = _section("The Hunt: %s" % hunt.name, "A small pack, fought now for %d shards. Losing it isn't a loss." % session.flow.act.pay["hunt"])
	var hunt_row: HFlowContainer = _row()
	hunt_section.add_child(hunt_row)
	_enemies(_card(hunt_row, 560.0), hunt)
	_way_on("Fight the Hunt", func() -> void: fight_requested.emit())


func _fill_mapping() -> void:
	var state: RunState = session.state()
	var section: VBoxContainer = _section("Map the Rift", "Swap one of tomorrow's fights for another of its kind.")
	var row: HFlowContainer = _row()
	section.add_child(row)
	var tomorrow: Array = state.options[state.day]
	for i: int in tomorrow.size():
		var encounter: EncounterDef = session.content.encounters[tomorrow[i]]
		var card: VBoxContainer = _card(row)
		card.add_child(UiStyle.heading(encounter.name, 24, UiStyle.TEXT))
		card.add_child(UiStyle.wrapped("It tests %s." % encounter.tests, 16, UiStyle.TEXT_DIM))
		_act(card, UiStyle.button("Swap it", _do.bind(session.flow.swap_fight.bind(i))))


func _fill_shop() -> void:
	var state: RunState = session.state()
	var magpie: bool = state.shop == "magpie"
	_keeper = ShopStage.make(state.shop)
	_upper.add_child(_keeper)
	_upper.move_child(_keeper, 0)
	var section: VBoxContainer = _section("The Magpie" if magpie else "The Pedlar",
		"What he took from bands who fell in the rift: charms already at rank II, a relic cheap. One look. He buys relics, and swaps one a visit." if magpie
			else "Charms, tactics, sigils, and gambits; one you own comes a rank up. He buys yours back for half.")
	var row: HFlowContainer = _row()
	section.add_child(row)
	for i: int in state.wares.size():
		if state.wares[i].is_empty():
			continue
		var item: ItemDef = session.run.items[state.wares[i]]
		# Owned, buying it is its next rank; the Magpie's (and Insider's) are
		# rank II at least.
		var rank: int = session.flow.ware_rank(i)
		var card: VBoxContainer = _item_card(row, item, rank)
		(card.get_parent() as Control).custom_minimum_size = Vector2(WARE_WIDTH, 0)
		_act(card, UiStyle.primary(UiStyle.button("Buy · %d shards" % session.flow.price_of(item.id), _do.bind(session.flow.buy.bind(i)))))
	for i: int in state.shop_relics.size():
		if state.shop_relics[i].is_empty():
			continue
		var card: VBoxContainer = _relic_card(row, session.run.relics[state.shop_relics[i]])
		(card.get_parent() as Control).custom_minimum_size = Vector2(WARE_WIDTH, 0)
		if i == state.black_market_slot:
			# Black Market (phase 8 part 6): a tier up, at the lower tier's price.
			card.add_child(UiStyle.wrapped("Black market: a tier up, at a %s's price" % state.black_market_tier, 15, UiStyle.TEXT_DIM))
		var price: int = session.flow.relic_price(i)
		_act(card, UiStyle.primary(UiStyle.button("Take · free" if price == 0 else "Buy · %d shards" % price, _do.bind(session.flow.buy_relic.bind(i)))))
		if i == state.black_market_slot and session.flow.black_market_rerolls_left() > 0:
			_act(card, UiStyle.button("Reroll it · free", _do.bind(session.flow.reroll_black_market)))
	var more: HFlowContainer = _row()
	section.add_child(more)
	for hero: RunState.Hero in state.heroes:
		if hero.wounds > 0:
			more.add_child(UiStyle.button("Treat a wound on %s · %d shards" % [_hero_name(hero.id), session.flow.wound_price()], _do.bind(session.flow.treat_wound.bind(hero.id))))
	if not magpie:
		# The Pedlar buys back what the run owns, for half (loadout rule 9).
		for id: String in state.item_ranks:
			more.add_child(UiStyle.button("Sell %s · %d shard%s" % [session.run.items[id].name, session.flow.sell_price(id), "" if session.flow.sell_price(id) == 1 else "s"],
				_do.bind(session.flow.sell.bind(id))))
			# Ottilie's Transmuter turns it into shards at its full price
			# (phase 8 part 6).
			if session.flow.transmutes_left() > 0:
				more.add_child(UiStyle.button("Transmute %s · %d shards" % [session.run.items[id].name, session.flow.transmute_price(id)],
					_do.bind(session.flow.transmute.bind(id))))
			# Grand Transmutation: into another item of its kind.
			if session.flow.transmutes_into_left() > 0:
				more.add_child(UiStyle.button("Transmute %s into another %s" % [session.run.items[id].name, ItemDef.KIND_NAMES[session.run.items[id].kind]],
					_do.bind(session.flow.transmute_into.bind(id))))
	if magpie:
		more.add_child(UiStyle.label("One look", 17, UiStyle.TEXT_DIM))
		# He buys relics, and swaps one a visit (phase 5c step 6e).
		var dealing: HFlowContainer = HFlowContainer.new()
		dealing.add_theme_constant_override("h_separation", 12)
		dealing.add_theme_constant_override("v_separation", 8)
		section.add_child(dealing)
		for id: String in state.relics:
			var relic: RelicDef = session.run.relics[id]
			dealing.add_child(UiStyle.button("Sell %s · %d shards" % [relic.name, session.flow.relic_sell_price(id)], _do.bind(session.flow.sell_relic.bind(id))))
			var swap: Button = UiStyle.button("Swap %s" % relic.name, _do.bind(session.flow.swap_relic.bind(id)))
			swap.disabled = state.magpie_swapped or relic.tier == RelicDef.Tier.BOND
			dealing.add_child(swap)
	else:
		var price: int = session.flow.reroll_price()
		more.add_child(UiStyle.button("Reroll · %d shard%s" % [price, "" if price == 1 else "s"], _do.bind(session.flow.reroll)))
		if session.flow.boss_shop():
			more.add_child(UiStyle.label("After the boss: a legendary is on offer.", 17, UiStyle.HIGHLIGHT))


## A card's numbers line (ModInfo; phase 5c, step 2: every stat change says
## its amount), under its sentence.
static func _add_numbers(card: Container, numbers: String) -> void:
	if not numbers.is_empty():
		card.add_child(UiStyle.wrapped(numbers, 16, UiStyle.HIGHLIGHT))


## An item's card at `rank` (phase 5c step 6): its kind and rank, name,
## rule, that rank's numbers, and the next rank's. Nothing says who it does
## nothing on (loadout rule 2).
func _item_card(row: Container, item: ItemDef, rank: int = 1) -> VBoxContainer:
	var colors: Array[Color] = [UiStyle.CHARM, UiStyle.TACTIC, UiStyle.SIGIL, UiStyle.EMBER]
	var card: VBoxContainer = _card(row, 0, colors[item.kind])
	_card_head(card, ItemIcon.for_item(item, CARD_ICON),
		UiStyle.caps("%s · RANK %s" % [ItemDef.KIND_NAMES[item.kind].to_upper(), ItemDef.RANK_NAMES[rank - 1]], 14, colors[item.kind]),
		UiStyle.heading(item.name, 24, UiStyle.TEXT))
	card.add_child(UiStyle.wrapped(item.text, 17, UiStyle.TEXT))
	_add_numbers(card, ModInfo.item_numbers(item, null, session.content, rank))
	var next: String = ModInfo.next_rank_line(item, session.content, rank)
	if not next.is_empty():
		card.add_child(UiStyle.wrapped(next, 15, UiStyle.TEXT_DIM))
	return card


## What an item has counted toward its next rank: "2 of 4 won fights to
## rank II" ("" at rank III).
func _rank_progress(item: ItemDef) -> String:
	var progress: Vector2i = session.flow.rank_progress(item.id)
	if progress.y == 0:
		return ""
	var rank: int = session.state().item_ranks.get(item.id, 1)
	match item.kind:
		ItemDef.Kind.TACTIC:
			return "%ds of %ds fought to rank %s" % [progress.x / 1000, progress.y / 1000, ItemDef.RANK_NAMES[rank]]
		ItemDef.Kind.SIGIL:
			return "%d of %d casts to rank %s" % [progress.x, progress.y, ItemDef.RANK_NAMES[rank]]
		ItemDef.Kind.GAMBIT:
			return "%d of %d fights to rank %s" % [progress.x, progress.y, ItemDef.RANK_NAMES[rank]]
	return "%d of %d won fights to rank %s" % [progress.x, progress.y, ItemDef.RANK_NAMES[rank]]


# --- the route and the loadout --------------------------------------------------------

## Today's boss's name (its fight's first enemy; Acts 2 and 3 have their
## own), or "The boss" if today has none.
func _boss_name() -> String:
	var today: Array[String] = session.state().today()
	if today.is_empty():
		return "The boss"
	var encounter: EncounterDef = session.content.encounters[today[0]]
	return session.content.enemies[encounter.enemies[0].enemy].name

func _fill_route() -> void:
	var state: RunState = session.state()
	var kind: String = session.run.day_kind(state, state.day)
	if session.flow.floor_number() > 0:
		_fill_floor(kind)
		return
	var line: String = {"normal": "An easier fight and a harder one that pays more.", "elite": "An elite day: two elites, each built around one mechanic.", "boss": "%s waits." % _boss_name()}[kind]
	if state.attempt > 0:
		line = "The day again. One more loss ends the run. " + line
	act_map = ActMap.make(session)
	_upper.add_child(act_map)
	_upper.move_child(act_map, 0)
	act_map.set_title("Choose today's fight", line)
	var beside := VBoxContainer.new()
	body.add_child(beside)
	body.move_child(beside, 0)
	act_map.node_selected.connect(_show_route_card.bind(beside))
	_show_route_card(0, beside)


## Today's fight `index` in words, on the dark side of the map: its name,
## what it tests, who's in it, what they carry, where they stand once
## Scouted, and Fight this. Under it, the day's other fight, to look at
## instead.
func _show_route_card(index: int, holder: Container) -> void:
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	var state: RunState = session.state()
	var options: Array[String] = state.today()
	if index >= options.size():
		return
	if act_map != null:
		act_map.selected = index
		act_map.queue_redraw()
	var encounter: EncounterDef = session.content.encounters[options[index]]
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 8)
	holder.add_child(card)
	var tier_color: Color = {"elite": UiStyle.EMBER_500, "boss": UiStyle.RIFT_300}.get(encounter.tier, UiStyle.HIGHLIGHT)
	card.add_child(UiStyle.over_scene(UiStyle.heading(encounter.name, 50, UiStyle.TEXT), 6))
	card.add_child(UiStyle.over_scene(UiStyle.strong("%s · %d shards" % [encounter.tier.capitalize(), session.flow.act.pay[encounter.tier]], 20, tier_color), 6))
	card.add_child(UiStyle.over_scene(UiStyle.wrapped("It tests %s." % encounter.tests, 19, UiStyle.BONE_300), 6))
	_enemies(card, encounter)
	if session.run.veiled(state):
		card.add_child(UiStyle.wrapped("What they carry is veiled until the fight starts.", 17, UiStyle.RIFT_300))
	else:
		_carried(card, encounter, index)
	if state.scouted.has(state.day) or session.run.relic_rule(state, "always_scout"):
		card.add_child(UiStyle.wrapped("Scouted: " + RunDayScreen.placements(encounter, session.content), 16, UiStyle.ACCENT_TEXT))
	if not state.rift_depth.is_empty():
		card.add_child(UiStyle.wrapped(RunDayScreen.rift_line(session.run, state), 16, UiStyle.RIFT_300))
	if session.flow.floor_number() > 0:
		card.add_child(UiStyle.wrapped(RunDayScreen.floor_line(session.flow), 16, UiStyle.RIFT_300))
	for line: Node in card.find_children("*", "Label", true, false):
		UiStyle.over_scene(line as Label, 6)
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation", 14)
	card.add_child(ways)
	var fight: Button = UiStyle.primary(UiStyle.button("Fight this", _do.bind(session.flow.choose_fight.bind(index))))
	fight.custom_minimum_size = Vector2(250, 66)
	fight.add_theme_font_size_override("font_size", 25)
	ways.add_child(fight)
	for other: int in options.size():
		if other != index and act_map != null:
			var look: Button = UiStyle.quiet(UiStyle.button("Or %s" % session.content.encounters[options[other]].name, act_map.select.bind(other)))
			look.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ways.add_child(look)
	Glossary.explain_cards(holder, session.content)


## What today's fight `index` has drawn: specializations, what the rift
## learned, and upgrades.
func _carried(card: VBoxContainer, encounter: EncounterDef, index: int) -> void:
	var state: RunState = session.state()
	var learned: Array = state.today_learned[index] if index < state.today_learned.size() else []
	var drawn: Array = (state.today_specs[index] as Array).duplicate() if index < state.today_specs.size() else []
	for pick: Variant in learned:
		var enemy: int = int((pick as Dictionary)["enemy"])
		if enemy < drawn.size():
			drawn[enemy] = ""
	var specialized: String = RunDayScreen.specs_line(session.content, encounter, drawn)
	if not specialized.is_empty():
		card.add_child(UiStyle.wrapped(specialized, 16, UiStyle.HIGHLIGHT))
	var learned_text: String = RunDayScreen.learned_line(session.run, encounter, learned)
	if not learned_text.is_empty():
		card.add_child(UiStyle.wrapped(learned_text, 16, UiStyle.RIFT_300))
	var upgraded: String = RunDayScreen.upgrades_line(session.content, state.today_upgrades[index] if index < state.today_upgrades.size() else [])
	if not upgraded.is_empty():
		card.add_child(UiStyle.wrapped(upgraded, 16, UiStyle.HIGHLIGHT))


## An endless floor's route (phase 8 part 1, Decision 2): its one fight's
## card, after a line on the floor and the rift modifiers gathered so far.
func _fill_floor(kind: String) -> void:
	var line: String = {"normal": "The rift grows deeper.", "elite": "An elite floor.", "boss": "%s waits again, stronger." % _boss_name()}[kind]
	var section: VBoxContainer = _section("Floor %d" % session.flow.floor_number(), line + " The first loss ends the run.")
	var gathered: Array[String] = []
	for id: String in session.state().endless_mods:
		var modifier: CampsDef.Modifier = session.run.camps.modifiers[id]
		gathered.append("%s: %s" % [modifier.name, modifier.text])
	if not gathered.is_empty():
		_line(section, "The rift's modifiers, for good:\n" + "\n".join(gathered), 18, UiStyle.RIFT_300)
	var beside: HFlowContainer = _row()
	section.add_child(beside)
	_show_route_card(0, beside)


## An endless floor's numbers (phase 8 part 1): "Floor 4: enemies ×1.74 HP
## and ATK, Rift Collapse from 41s, crumbled ground ×1.74."
static func floor_line(flow: RunFlow) -> String:
	var floor_now: int = flow.floor_number()
	var endless: ActDef.Endless = flow.act.endless
	@warning_ignore("integer_division")
	var start_s: int = maxi(flow.run.content.tuning.collapse_start_ticks / FixedMath.TICKS_PER_SECOND - endless.collapse_step_ms * floor_now / 1000, endless.collapse_floor_ms / 1000)
	return "Floor %d: enemies ×%s HP and ATK, Rift Collapse from %ds, crumbled ground ×%s." % [floor_now,
		RunDayScreen.times(ActDef.Endless.compound(endless.growth_bp, floor_now)), start_s, RunDayScreen.times(ActDef.Endless.compound(endless.crumble_growth_bp, floor_now))]


## Basis points as a multiplier: 15209 is "1.52", 662118 is "66.2", larger
## shortened ("1.2k").
static func times(bp: int) -> String:
	if bp >= 10000000:
		@warning_ignore("integer_division")
		return UiStyle.short_number(bp / 10000)
	if bp >= 100000:
		@warning_ignore("integer_division")
		return "%d.%d" % [bp / 10000, bp % 10000 / 1000]
	@warning_ignore("integer_division")
	return "%d.%02d" % [bp / 10000, bp % 10000 / 100]


## After the act's boss shop (phase 8 part 1): end the run won, or go
## deeper; after Act 1 in a testing run (phase 8 part 3), on to Act 2 too.
func _fill_choice() -> void:
	var state: RunState = session.state()
	var boss: String = session.content.encounters[state.options.back()[0]].name if not state.options.is_empty() and not (state.options.back() as Array).is_empty() else "The boss"
	var next: ActDef = session.run.next_act(state)
	var testing: bool = session.flow.act.endless != null and session.flow.act.endless.testing
	var section: VBoxContainer = _section("%s is beaten" % boss, "Act %d is won. %sGo deeper into the rift%s: every floor's enemies are stronger, a rift modifier joins every third floor for good, Rift Collapse comes sooner, and the first loss ends the run. Your heroes, relics, loadout, and shards go with you." % [state.act,
		"Go on to Act %d, or " % next.act if next != null else "End the run here, or ", " (a testing option)" if testing else ""])
	var best: Dictionary = RunRecords.best(session.records_path, state.act)
	if not best.is_empty():
		_line(section, "Your deepest after Act %d so far: floor %d." % [state.act, int(best["floor"])], 18, UiStyle.HIGHLIGHT)
	_way_on("End the run", _do.bind(session.flow.end_run), false)
	if next != null:
		_way_on("On to Act %d" % next.act, _do.bind(session.flow.next_act))
	_way_on("Go deeper (testing)" if testing else "Go deeper", _do.bind(session.flow.go_deeper), next == null)


## The next day fight's Rift Tear (phase 5c step 8b): "Through a Deep rift
## tear: a Shield of a tenth of their max HP; Hastened: ...".
static func rift_line(run: RunContent, state: RunState) -> String:
	var depth: CampsDef.Depth = run.camps.depth(state.rift_depth)
	if depth == null:
		return ""
	var parts: Array[String] = ["a Shield of a tenth of their max HP"]
	for id: String in state.rift_mods:
		var modifier: CampsDef.Modifier = run.camps.modifiers[id]
		parts.append("%s (%s)" % [modifier.name, modifier.text])
	return "Through a %s rift tear: %s." % [depth.name, "; ".join(parts)]


## A fight's enemies on its card: each kind's portrait, "Rift Hound ×2", and
## its threat line.
func _enemies(card: Container, encounter: EncounterDef) -> void:
	var counts: Dictionary[String, int] = {}
	for placed: EncounterDef.Placed in encounter.enemies:
		counts[placed.enemy] = counts.get(placed.enemy, 0) + 1
	for id: String in counts:
		var enemy: EnemyDef = session.content.enemies[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var portrait: Portrait = Portrait.make("enemies/" + id, Vector2(84, 74), 0.8)
		portrait.fill = Color(0, 0, 0, 0)
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(portrait)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(words)
		words.add_child(UiStyle.strong("%s%s" % [enemy.name, " ×%d" % counts[id] if counts[id] > 1 else ""], 18, UiStyle.TEXT))
		words.add_child(UiStyle.wrapped(enemy.threat, 16, UiStyle.TEXT_DIM))


## Today's fight's specializations (phase 8 part 3), one line each: "2
## Gnawing Rift Pups: Its bites make you Bleed, and the Bleed stacks."; ""
## if none.
static func specs_line(content: ContentDb, encounter: EncounterDef, drawn: Array) -> String:
	var counts: Dictionary[String, int] = {}
	var order: Array[String] = []
	for spec_id: Variant in drawn:
		var id: String = str(spec_id)
		if id.is_empty() or not content.specializations.has(id):
			continue
		if not counts.has(id):
			order.append(id)
		counts[id] = counts.get(id, 0) + 1
	var lines: Array[String] = []
	for id: String in order:
		var spec: SpecializationDef = content.specializations[id]
		var who: String = "%s %s" % [spec.name, content.enemies[spec.enemy].name]
		lines.append("%s: %s" % [who if counts[id] == 1 else "%d %ss" % [counts[id], who], spec.text])
	return "Specialized: " + "\n".join(lines) if not lines.is_empty() else ""


## What the rift learned for a boss's adds (phase 8 part 3, RiftLearns), one
## line each, naming the habit it answers: "Learned: Anchored Rift Hound,
## against your Roots: It can't be knocked back ..."; "" if nothing.
static func learned_line(run: RunContent, encounter: EncounterDef, learned: Array) -> String:
	var lines: Array[String] = []
	for pick: Variant in learned:
		var entry: Dictionary = pick
		var enemy: int = int(entry["enemy"])
		var habit: RiftLearnsDef.Habit = run.learns.habit(str(entry["habit"])) if run.learns != null else null
		if habit == null or enemy >= encounter.enemies.size():
			continue
		var enemy_name: String = run.content.enemies[encounter.enemies[enemy].enemy].name
		if entry.has("upgrade") and run.content.enemy_upgrades.has(str(entry["upgrade"])):
			var upgrade: EnemyUpgradeDef = run.content.enemy_upgrades[str(entry["upgrade"])]
			lines.append("%s %s, against %s: %s" % [upgrade.name, enemy_name, habit.against, upgrade.text])
		elif entry.has("specialization") and run.content.specializations.has(str(entry["specialization"])):
			var spec: SpecializationDef = run.content.specializations[str(entry["specialization"])]
			lines.append("%s %s, against %s: %s" % [spec.name, enemy_name, habit.against, spec.text])
	return "Learned: " + "\n".join(lines) if not lines.is_empty() else ""


## Today's elite's upgrades (phase 8 part 3), one line each: "Upgraded:
## Frenzied: It attacks faster once it's below half its HP."; "" if none.
static func upgrades_line(content: ContentDb, drawn: Array) -> String:
	var lines: Array[String] = []
	for upgrade_id: Variant in drawn:
		var upgrade: EnemyUpgradeDef = content.enemy_upgrades.get(str(upgrade_id))
		if upgrade != null:
			lines.append("%s: %s" % [upgrade.name, upgrade.text])
	return "Upgraded: " + "\n".join(lines) if not lines.is_empty() else ""


## Where a fight's enemies stand: "Rift Hound (1, 4), ...".
static func placements(encounter: EncounterDef, content: ContentDb) -> String:
	var parts: Array[String] = []
	for placed: EncounterDef.Placed in encounter.enemies:
		parts.append("%s (%d, %d)" % [content.enemies[placed.enemy].name, placed.hex.x, placed.hex.y])
	return ", ".join(parts)


func _fill_loadout() -> void:
	var state: RunState = session.state()
	var encounter: EncounterDef = session.content.encounters[state.chosen]
	var section: VBoxContainer = _section("Loadout for %s" % encounter.name, "Any hero can hold any item; one slot holds one thing, and a hero holds one tactic and one gambit. Click a filled slot to take it off.")
	var team: HFlowContainer = _row()
	section.add_child(team)
	for hero: RunState.Hero in state.heroes:
		var card: VBoxContainer = _card(team, 540.0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		card.add_child(row)
		row.add_child(Portrait.make(FigureArt.key_for(hero.id, true, hero.path if hero.transformed else "base"), Vector2(120, 150), 0.55))
		var slots := VBoxContainer.new()
		slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slots.add_theme_constant_override("separation", 8)
		row.add_child(slots)
		slots.add_child(UiStyle.heading(_hero_name(hero.id), 26, UiStyle.TEXT))
		for i: int in hero.slots.size():
			var id: String = hero.slots[i]
			var text: String = "Empty" if id.is_empty() else "%s %s" % [session.run.items[id].name, ItemDef.RANK_NAMES[state.item_ranks.get(id, 1) - 1]]
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 10)
			slots.add_child(line)
			var icon: Control = ItemIcon.for_item(session.run.items[id], 40.0) if not id.is_empty() else Control.new()
			icon.custom_minimum_size = Vector2(40, 40)
			line.add_child(icon)
			var slot: Button = UiStyle.button(text, _do.bind(session.flow.unequip.bind(hero.id, i)))
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot.disabled = id.is_empty()
			if not id.is_empty():
				slot.tooltip_text = "%s\n%s\nClick to take it off." % [session.run.items[id].text, _rank_progress(session.run.items[id])]
			line.add_child(slot)
		# Switch Places from rank II: the player picks the moment (phase 5c
		# step 6d).
		var gambit: KitMod = session.run.loadout_gambit(hero, state)
		if gambit != null and gambit.swap_choice:
			@warning_ignore("integer_division")
			var moment: int = hero.gambit_at if hero.gambit_at > 0 else gambit.swap_ticks / FixedMath.TICKS_PER_SECOND
			var moments := HFlowContainer.new()
			card.add_child(moments)
			for seconds: int in RunFlow.GAMBIT_MOMENTS:
				var button: Button = UiStyle.button("Switch at %ds" % seconds, _do.bind(session.flow.set_gambit_at.bind(hero.id, seconds)))
				button.disabled = seconds == moment
				moments.add_child(button)
	var stash: VBoxContainer = _section("Stash", "" if not state.stash.is_empty() else "Nothing yet: the Pedlar sells charms, tactics, and sigils.")
	var cards: HFlowContainer = _row()
	stash.add_child(cards)
	for id: String in state.stash:
		var item: ItemDef = session.run.items[id]
		var card: VBoxContainer = _item_card(cards, item, state.item_ranks.get(id, 1))
		var progress: String = _rank_progress(item)
		if not progress.is_empty():
			card.add_child(UiStyle.wrapped(progress, 15, UiStyle.TEXT_DIM))
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(gap)
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 8)
		card.add_child(buttons)
		for hero: RunState.Hero in state.heroes:
			var free: int = hero.slots.find("")
			var equip: Button = UiStyle.button("To %s" % _hero_name(hero.id), _do.bind(session.flow.equip.bind(hero.id, maxi(free, 0), id)))
			equip.disabled = free < 0
			equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			buttons.add_child(equip)
	_way_on("To the fight", func() -> void: fight_requested.emit())


# --- after the fight, and the end -------------------------------------------------------

func _fill_after() -> void:
	var state: RunState = session.state()
	var waiting: bool = not state.pick.is_empty() or not state.relic_choice.is_empty()
	if not state.fought.is_empty():
		var last: RunState.Fought = state.fought.back()
		var encounter: EncounterDef = session.content.encounters[last.encounter]
		var said: String = "In %ds. It paid %d shards.%s" % [last.seconds, session.flow.act.pay[encounter.tier] + session.run.relic_sum(state, "pay_add") + (session.run.relic_sum(state, "elite_pay_add") if encounter.tier == "elite" else 0),
			RunDayScreen.extra_pay(last)]
		var title: String = "%s: %s" % [encounter.name, RunDayScreen.outcome_word(last.outcome)]
		if waiting:
			# What's to choose comes first; how the fight went is a line over it.
			body.move_child(_line(body, "%s. %s" % [title, said], 19, UiStyle.BONE_300).get_parent(), 0)
		else:
			_section(title, said)
	if not waiting:
		_way_on("Move on" if state.endless else "To the Pedlar", _do.bind(session.flow.finish_day))


## What a fight paid besides its tier (phase 8 part 5): " Tithe: +3.
## Collection: +2." ("" for none).
static func extra_pay(fought: RunState.Fought) -> String:
	var line: String = ""
	if fought.tithe > 0:
		line += " Tithe: +%d." % fought.tithe
	if fought.collected > 0:
		line += " Collection: +%d." % fought.collected
	return line


static func outcome_word(outcome: FightResult.Outcome) -> String:
	match outcome:
		FightResult.Outcome.VICTORY:
			return "Victory"
		FightResult.Outcome.DEFEAT:
			return "Defeat"
	return "A tie (it counts as a win)"


func _fill_end() -> void:
	var state: RunState = session.state()
	var won: bool = state.outcome == RunState.Outcome.WON
	var section: VBoxContainer
	if state.endless:
		# Endless (phase 8 part 1): the floor it fell on is the score.
		var floor_now: int = session.flow.floor_number()
		section = _section("The rift takes them on floor %d" % floor_now, "Act %d won, then %d floors deep, with %s and %s found." % [state.act, floor_now, _count(state.relics.size(), "relic"), _count(state.bonds_found.size(), "duo bond")])
		var best: Dictionary = RunRecords.best(session.records_path, state.act)
		var said: String = "A new deepest: floor %d." % floor_now if session.new_best else "Your deepest: floor %d." % int(best.get("floor", floor_now))
		_line(section, said, 20, UiStyle.HIGHLIGHT)
	else:
		section = _section("The rift is quiet: the run is won" if won else "The rift keeps them: the run is lost",
			"Act %d, day %d of %d, with %s and %s found." % [state.act, state.day, session.flow.act.days.size(), _count(state.relics.size(), "relic"), _count(state.bonds_found.size(), "duo bond")])
	if session.opened_tier > 0:
		_line(section, "A harder rift opens: %s. %s" % [session.run.tiers[session.opened_tier].name, session.run.tiers[session.opened_tier].text], 22, UiStyle.ACCENT_TEXT)
	if session.run.acts.size() > 1 and not state.endless:
		var furthest: Dictionary = RunRecords.furthest(session.records_path)
		if session.new_furthest:
			_line(section, "Your furthest yet: Act %d, day %d." % [state.act, state.day], 20, UiStyle.HIGHLIGHT)
		elif not furthest.is_empty():
			_line(section, "Your furthest: Act %d, day %d." % [int(furthest["act"]), int(furthest["day"])], 18, UiStyle.TEXT_DIM)
	var row: HFlowContainer = _row()
	section.add_child(row)
	for hero: RunState.Hero in state.heroes:
		var card: VBoxContainer = _card(row, 330.0, UiStyle.CLAY_500 if won else UiStyle.LINE_500)
		var form: String = hero.path if hero.transformed else "base"
		var portrait: Portrait = Portrait.make(FigureArt.key_for(hero.id, true, form), Vector2(286, 210), 0.62)
		card.add_child(portrait)
		card.add_child(UiStyle.heading(_hero_name(hero.id), 26, UiStyle.TEXT))
		var became: String = session.content.apexes[hero.apex].name if hero.apex_earned else (session.content.paths[hero.path].name if hero.transformed else "%s, never filled" % session.content.paths[hero.path].name)
		card.add_child(UiStyle.label("%s · %s" % [became, _count(hero.upgrades.size(), "upgrade")], 17, UiStyle.ACCENT_TEXT if hero.transformed else UiStyle.TEXT_DIM))
	var history: VBoxContainer = _card(row, 640.0)
	history.add_child(UiStyle.heading("The road", 26, UiStyle.TEXT))
	var road := ScrollContainer.new()
	road.custom_minimum_size = Vector2(0, 250)
	road.size_flags_vertical = Control.SIZE_EXPAND_FILL
	road.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	history.add_child(road)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 2)
	road.add_child(lines)
	for fought: RunState.Fought in state.fought:
		var lost: bool = fought.outcome == FightResult.Outcome.DEFEAT
		lines.add_child(UiStyle.wrapped("%sDay %d%s: %s, %s in %ds" % ["Act %d, " % fought.act if state.act > 1 else "", fought.day, " (again)" if fought.attempt > 0 else "", session.content.encounters[fought.encounter].name,
			RunDayScreen.outcome_word(fought.outcome).to_lower(), fought.seconds], 17, UiStyle.BAD if lost else UiStyle.TEXT))
	_way_on("Back to the title", func() -> void: finished.emit())
