class_name HeroBar
extends PanelContainer
## The team, in the painting's near edge: each hero's painted head and
## shoulders with the few things that matter beside it, straight on the
## picture, no cards. In heroes.json's order, across the bottom. Clicking a hero opens its panel (card_clicked). Each
## shows:
##   - its portrait (its path's once transformed);
##   - its name, and its path in clay ("Deadeye · vowed") or moss once
##     transformed ("Hearthwall");
##   - its HP, a stroke of paint with the numbers on it (live in a fight),
##     and its wounds when it has any;
##   - its vowed deed: in a run a thin stroke that fills, with its share (the
##     numbers with the testing tools on); in Practice, what the last fight
##     put into it, or in a fight what this one has so far;
##   - its slots, out of the fight or under the pointer: Charm, Tactic, and
##     Sigil in Practice, each item by its sign in a run (its name and what
##     it does on hover);
##   - in a fight that has one, the command: once a fight, one hero uses
##     their big move right then. While it's to give, each hero who can has
##     it on a red slab under their HP (its press is command_given); given,
##     the one who took it keeps it, burnt out (show_command).

signal card_clicked(hero_id: String)
signal command_given(hero_id: String)

## The heroes' command keys, in the bar's order.
const KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E]

## A hero's command: none here, to give, not theirs to take right now, or
## given to them.
enum Command { NONE, READY, WAITING, USED }

const CARD_SIZE := Vector2(372, 164)
const PORTRAIT_SIZE := Vector2(140, 164)
## An item's icon on a slot's chip (ItemIcon; phase 5b): the item's own, or
## in Practice the slot's bare frame.
const CHIP_ICON: float = 30.0

var session: PracticeSession
var cards: Dictionary[String, Card] = {}
var _row: HBoxContainer


## One hero's card.
class Card:
	extends PanelContainer
	var hero_id: String
	var portrait_holder: Control
	var name_label: Label
	var path_label: Label
	var hp_bar: UiStyle.Meter
	var hp_text: Label
	var wounds_text: Label
	var deed_text: Label
	var deed_bar: UiStyle.Meter
	var chips: HBoxContainer
	var command: Button
	var selected: bool = false
	## In a fight its slots only show under the pointer.
	var fighting: bool = false
	var _hovered: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_hovered = true
			restyle())
		mouse_exited.connect(func() -> void:
			_hovered = false
			restyle())

	func restyle() -> void:
		var lit: bool = selected or _hovered
		add_theme_stylebox_override("panel", UiStyle.frame("stroke_lit" if lit else "stroke", 0.0, 0.0))
		if name_label != null:
			name_label.add_theme_color_override("font_color", UiStyle.HIGHLIGHT if lit else UiStyle.TEXT)
		if chips != null:
			chips.visible = lit or not fighting


static func make(practice: PracticeSession) -> HeroBar:
	var bar := HeroBar.new()
	bar.session = practice
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", UiStyle.room_box(24, 10))
	bar._row = HBoxContainer.new()
	bar._row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar._row.add_theme_constant_override("separation", 14)
	bar.add_child(bar._row)
	for hero_id: String in HeroTeam.ordered(practice.content, practice.team):
		var card := Card.new()
		card.hero_id = hero_id
		card.custom_minimum_size = CARD_SIZE
		card.gui_input.connect(bar._on_card_input.bind(hero_id))
		bar._row.add_child(card)
		bar.cards[hero_id] = card
		bar._build_card(card)
		card.restyle()
	bar.refresh()
	return bar


func _build_card(card: Card) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	card.portrait_holder = Control.new()
	card.portrait_holder.custom_minimum_size = PORTRAIT_SIZE
	card.portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(card.portrait_holder)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	card.name_label = UiStyle.over_scene(UiStyle.heading("", 31, UiStyle.TEXT), 5)
	column.add_child(card.name_label)
	card.path_label = UiStyle.over_scene(UiStyle.strong("", 16, UiStyle.HIGHLIGHT), 5)
	card.path_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(card.path_label)
	card.hp_bar = UiStyle.bar(1.0, UiStyle.GOOD, 24) as UiStyle.Meter
	column.add_child(card.hp_bar)
	card.hp_text = UiStyle.over_scene(UiStyle.strong("", 16, UiStyle.TEXT), 5)
	card.hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.hp_bar.add_child(card.hp_text)
	card.wounds_text = UiStyle.over_scene(UiStyle.label("", 15, UiStyle.BAD), 5)
	card.wounds_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(card.wounds_text)
	card.deed_text = UiStyle.over_scene(UiStyle.label("", 15, UiStyle.ACCENT_TEXT), 5)
	card.deed_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.deed_bar = UiStyle.bar(0.0, UiStyle.MOSS_400, 10) as UiStyle.Meter
	column.add_child(card.deed_bar)
	column.add_child(card.deed_text)
	card.chips = HBoxContainer.new()
	card.chips.add_theme_constant_override("separation", 6)
	column.add_child(card.chips)
	for node: Node in column.find_children("*", "Control", true, false):
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.command = Button.new()
	card.command.pressed.connect(func() -> void: command_given.emit(card.hero_id))
	card.command.add_theme_font_size_override("font_size", 18)
	card.command.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.command.focus_mode = Control.FOCUS_NONE
	card.command.visible = false
	column.add_child(card.command)


## The hero whose key `keycode` is ("" for none).
func hero_for(keycode: Key) -> String:
	var index: int = KEYS.find(keycode)
	return cards.keys()[index] if index >= 0 and index < cards.size() else ""


## The hero called while the fight stands still, to be read as it moves on
## ("": none).
static func called_now(player: FightPlayer) -> String:
	var called: Commands.Order = player.setup.orders.back() if not player.setup.orders.is_empty() else null
	return called.hero if called != null and called.tick == player.sim.tick + 1 else ""


## Every hero's command as `player`'s fight has it (Commands).
func show_commands(player: FightPlayer, names: FightNames) -> void:
	var sim: CombatSim = player.sim
	var called: String = called_now(player)
	for i: int in cards.size():
		var id: String = cards.keys()[i]
		var unit: UnitState = sim.unit_by_id(id)
		if unit == null or unit.signature == null or not unit.alive:
			show_command(id, Command.NONE)
			continue
		var state: Command = Command.READY if player.order_problem(id).is_empty() else Command.WAITING
		if sim.command_spent:
			state = Command.USED if sim.commanded == unit else Command.NONE
		elif id == called or (called.is_empty() and unit.signature.ordered):
			state = Command.WAITING
		var key: String = OS.get_keycode_string(KEYS[i]) + "   " if i < KEYS.size() and state in [Command.READY, Command.WAITING] else ""
		show_command(id, state, key + unit.signature.def.name, "%s uses it right now, free. Once a fight." % names.name_of(id))


## Shows `hero_id`'s command as it stands: `move` is their big move's name,
## and `tip` what it would do (on hover).
func show_command(hero_id: String, state: Command, move: String = "", tip: String = "") -> void:
	var button: Button = cards[hero_id].command
	button.visible = state != Command.NONE
	button.disabled = state != Command.READY
	button.text = move + (" · used" if state == Command.USED else "")
	button.tooltip_text = tip
	if button.get_meta("state", Command.NONE) == state:
		return
	button.set_meta("state", state)
	button.modulate.a = 0.45 if state == Command.WAITING else 1.0
	if state == Command.READY:
		UiStyle.primary(button)
	else:
		UiStyle.quiet(UiStyle.plain(button))
		button.add_theme_color_override("font_disabled_color", UiStyle.TEXT_DIM)


func _on_card_input(event: InputEvent, hero_id: String) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
		card_clicked.emit(hero_id)


## Marks the card of the hero whose panel is open ("": none).
func select(hero_id: String) -> void:
	for id: String in cards:
		cards[id].selected = id == hero_id
		cards[id].restyle()


## Shows each hero as the session has it (placing), or as `sim` has it now
## (in a fight: HP and this fight's deed so far).
func refresh(sim: CombatSim = null) -> void:
	var amounts: Array[FightResult.Deed] = []
	if sim != null:
		amounts = sim.deed_amounts()
	for hero_id: String in cards:
		var card: Card = cards[hero_id]
		if card.fighting != (sim != null):
			card.fighting = sim != null
			card.restyle()
		var hero: HeroDef = session.content.heroes[hero_id]
		var path: PathDef = session.path_of(hero_id)
		var stage: PathDef.Stage = session.stage_of(hero_id)
		var transformed: bool = stage >= PathDef.Stage.TRANSFORMED
		var kit: UnitDef = session.kit_of(hero_id)
		var key: String = FigureArt.key_for(hero_id, true, path.id if transformed else "base")
		var existing: Portrait = card.portrait_holder.get_child(0) as Portrait if card.portrait_holder.get_child_count() > 0 else null
		if existing == null or existing.get_meta("key", "") != key:
			for child: Node in card.portrait_holder.get_children():
				card.portrait_holder.remove_child(child)
				child.free()
			var portrait: Portrait = Portrait.make(key, PORTRAIT_SIZE, 0.5)
			portrait.headroom = 0.36
			portrait.fill = Color(0, 0, 0, 0)
			portrait.set_meta("key", key)
			portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			card.portrait_holder.add_child(portrait)
		card.name_label.text = ArenaView.label_for(hero.kit, session.content)
		card.path_label.text = "" if path == null else (path.name if transformed else "%s · vowed" % path.name)
		# An apex (phase 8 part 2): its name once earned, "· <apex> vowed" before.
		var apex: ApexDef = session.apex_of(hero_id)
		if apex != null:
			card.path_label.text = apex.name if stage == PathDef.Stage.APEX else "%s · %s vowed" % [path.name, apex.name]
		card.path_label.add_theme_color_override("font_color", UiStyle.ACCENT_TEXT if transformed else UiStyle.HIGHLIGHT)
		var max_hp: int = kit.stats.get_stat(UnitStats.Stat.HP)
		var hp: int = max_hp
		var unit: UnitState = sim.unit_by_id(hero_id) if sim != null else null
		if unit != null:
			hp = unit.hp if unit.alive else 0
			max_hp = unit.max_hp
		var run_session := session as RunSession
		if run_session != null and unit == null:
			var wounds: int = run_session.state().hero(hero_id).wounds
			card.hp_bar.lost = run_session.wound_share(hero_id)
			max_hp = FixedMath.apply_bp(max_hp, FixedMath.BP_ONE - int(round(card.hp_bar.lost * FixedMath.BP_ONE)))
			hp = max_hp
			card.wounds_text.text = "" if wounds == 0 else ("1 wound" if wounds == 1 else "%d wounds" % wounds)
			# An oath's burden and the fights it has left (phase 5c step 8c).
			var run_hero: RunState.Hero = run_session.state().hero(hero_id)
			var oath: EventDef.Oath = run_session.flow.oath_of(run_hero)
			if oath != null:
				card.wounds_text.text += "%s%s (%d fight%s)" % ["" if wounds == 0 else " · ", oath.name, run_hero.oath_fights, "" if run_hero.oath_fights == 1 else "s"]
				card.wounds_text.tooltip_text = "%s %s" % [oath.burden, oath.reward]
		card.path_label.visible = not card.path_label.text.is_empty()
		card.wounds_text.visible = not card.wounds_text.text.is_empty()
		card.hp_bar.set_share(float(hp) / maxf(max_hp, 1))
		card.portrait_holder.modulate = Color(0.42, 0.39, 0.37) if hp <= 0 else Color.WHITE
		card.hp_text.text = "%d / %d" % [hp, max_hp]
		card.deed_text.text = _deed_text(hero_id, path, sim, amounts)
		card.deed_text.visible = run_session == null or Settings.testing_tools()
		card.deed_bar.tooltip_text = card.deed_text.text
		card.deed_bar.visible = run_session != null
		if run_session != null:
			card.deed_bar.set_share(_deed_share(run_session, hero_id, amounts))
		_fill_chips(card, hero_id)


## How full the deed being filled is, this fight's share so far with it.
func _deed_share(run_session: RunSession, hero_id: String, amounts: Array[FightResult.Deed]) -> float:
	var hero: RunState.Hero = run_session.state().hero(hero_id)
	if hero.transformed and (hero.apex.is_empty() or hero.apex_earned):
		return 1.0
	var progress: Array = run_session.deed_progress(hero_id)
	var amount: int = int(progress[0])
	for deed: FightResult.Deed in amounts:
		if deed.hero == hero_id and deed.path == run_session.deed_key(hero_id):
			amount += deed.amount
	return clampf(float(amount) / maxf(progress[1], 1), 0.0, 1.0)


func _deed_text(hero_id: String, path: PathDef, sim: CombatSim, amounts: Array[FightResult.Deed]) -> String:
	if path == null:
		return "No vow"
	var run_session := session as RunSession
	if run_session != null:
		var progress: Array = run_session.deed_progress(hero_id)
		# The vowed apex's deed once the hero is vowed to one (phase 8 part 2).
		var deed_def: DeedDef = run_session.deed_now(hero_id)
		var key: String = run_session.deed_key(hero_id)
		var apex: ApexDef = run_session.apex_of(hero_id)
		var named: String = apex.name if apex != null and key == apex.id else path.name
		if not Settings.testing_tools():
			# A bar and a share read faster than the numbers (playtest-ready.md,
			# Question PE); the panel has them.
			var hero: RunState.Hero = run_session.state().hero(hero_id)
			var share: int = floori(_deed_share(run_session, hero_id, amounts) * 100.0)
			if hero.transformed and (apex == null or hero.apex_earned):
				return "Deed filled"
			return "%s deed %d%%%s" % [named, share, " · filled!" if share >= 100 else ""]
		var so_far: String = ""
		if sim != null:
			for deed: FightResult.Deed in amounts:
				if deed.hero == hero_id and deed.path == key:
					so_far = " · +%s now" % UnitInfo.deed_amount_text(deed_def, deed.amount)
		return "%s deed %s / %s%s" % [named, UnitInfo.deed_amount_text(deed_def, progress[0]), UnitInfo.deed_amount_text(deed_def, progress[1]), so_far]
	if sim != null:
		for deed: FightResult.Deed in amounts:
			if deed.hero == hero_id and deed.path == path.id:
				return "%s deed · this fight %s" % [path.name, UnitInfo.deed_amount_text(path.deed, deed.amount)]
	if path.deed.by_the_run():
		# Shards from Tithe (phase 8 part 5, Decision 3).
		return "%s deed · counted in a run" % path.name
	var last: int = session.last_deed(hero_id, path.id)
	return "%s deed · %s" % [path.name, "no fight yet" if last < 0 else "last fight %s" % UnitInfo.deed_amount_text(path.deed, last)]


func _fill_chips(card: Card, hero_id: String) -> void:
	var run_session := session as RunSession
	if run_session != null:
		_fill_run_chips(card, run_session, hero_id)
		return
	var tactic_id: String = session.tactics.get(hero_id, "")
	if card.chips.get_child_count() > 0 and card.chips.get_meta("tactic", "") == tactic_id:
		return
	card.chips.set_meta("tactic", tactic_id)
	for child: Node in card.chips.get_children():
		card.chips.remove_child(child)
		child.free()
	var tactic: TacticDef = session.content.tactics.get(tactic_id, null)
	var slots: Array[Array] = [["Charm", UiStyle.CHARM, false, "No charm (charms come with the run)"],
		["Tactic", UiStyle.TACTIC, tactic != null, tactic.name if tactic != null else "No tactic"],
		["Sigil", UiStyle.SIGIL, false, "No sigil (sigils come with the run)"]]
	for slot: Array in slots:
		var chip: ItemIcon = ItemIcon.make(String(slot[0]).to_lower(), "", CHIP_ICON)
		chip.modulate.a = 1.0 if slot[2] else 0.45
		chip.tooltip_text = slot[3]
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		card.chips.add_child(chip)


## A run's slots: each item by its sign.
func _fill_run_chips(card: Card, run_session: RunSession, hero_id: String) -> void:
	var slots: Array[String] = run_session.state().hero(hero_id).slots
	var key: String = ",".join(slots.map(func(id: String) -> String: return "%s%d" % [id, run_session.state().item_ranks.get(id, 0)]))
	if card.chips.get_child_count() > 0 and card.chips.get_meta("slots", "") == key:
		return
	card.chips.set_meta("slots", key)
	for child: Node in card.chips.get_children():
		card.chips.remove_child(child)
		child.free()
	for id: String in slots:
		var item: ItemDef = run_session.run.items.get(id, null)
		if item == null:
			continue
		var chip: ItemIcon = ItemIcon.for_item(item, CHIP_ICON)
		var rank: int = run_session.state().item_ranks.get(id, 1)
		chip.tooltip_text = ("%s · rank %s\n%s\n%s" % [item.name, ItemDef.RANK_NAMES[rank - 1], item.text, ModInfo.item_numbers(item, null, run_session.content, rank)]).strip_edges()
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		card.chips.add_child(chip)
