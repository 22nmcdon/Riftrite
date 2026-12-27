class_name CommandBar
extends VBoxContainer
## The player's command in a fight (Commands; docs/plans/tuning/fun-pass.md,
## section 2): a button for each hero, with its key and its signature's name.
## Pressing one asks for that hero (hero_called); once a hero has answered,
## the buttons give way to who did and when. It only reads the fight.

signal hero_called(hero_id: String)

const KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E]
const LEAD: String = "Your command, once a fight"

var lead: Label
var line: Label
var buttons: Dictionary[String, Button] = {}
var _order: Array[String] = []


static func make() -> CommandBar:
	var bar := CommandBar.new()
	bar.add_theme_constant_override("separation", 6)
	bar.lead = UiStyle.strong(LEAD, 17, UiStyle.HIGHLIGHT)
	bar.add_child(bar.lead)
	bar.line = UiStyle.label("", 16, UiStyle.TEXT_DIM)
	bar.line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return bar


## A button for each hero of `player`'s fight, in the hero bar's order.
func start(player: FightPlayer, names: FightNames) -> void:
	for id: String in buttons:
		remove_child(buttons[id])
		buttons[id].queue_free()
	buttons.clear()
	_order.clear()
	if line.get_parent() != null:
		remove_child(line)
	var ids: Array[String] = []
	for hero: UnitSetup in player.setup.heroes:
		ids.append(hero.id)
	_order = HeroTeam.ordered(player.content, ids)
	for i: int in _order.size():
		var id: String = _order[i]
		var button: Button = UiStyle.button("", func() -> void: hero_called.emit(id))
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var unit: UnitState = player.sim.unit_by_id(id)
		var ability: String = unit.signature.def.name if unit != null and unit.signature != null else "no signature"
		button.text = "%s   %s: %s" % [key_text(i), names.name_of(id), ability]
		buttons[id] = button
		add_child(button)
	add_child(line)
	refresh(player, names)


static func key_text(index: int) -> String:
	return OS.get_keycode_string(KEYS[index]) if index < KEYS.size() else " "


## The hero whose key `keycode` is ("" for none).
func hero_for(keycode: Key) -> String:
	var index: int = KEYS.find(keycode)
	return _order[index] if index >= 0 and index < _order.size() else ""


## Shows the command as it stands in the fight.
func refresh(player: FightPlayer, names: FightNames) -> void:
	var sim: CombatSim = player.sim
	var waiting: String = sim.commanded.id if sim.commanded != null and not sim.command_spent and sim.commanded.alive else ""
	# Called while paused: it's read as the fight moves on.
	var called: Commands.Order = player.setup.orders.back() if not player.setup.orders.is_empty() else null
	var on_its_way: bool = called != null and called.tick == sim.tick + 1
	if on_its_way:
		waiting = called.hero
	for id: String in buttons:
		var problem: String = player.order_problem(id)
		buttons[id].visible = not sim.command_spent
		buttons[id].disabled = not problem.is_empty() or id == waiting
	if sim.command_spent:
		line.text = "%s answered your command." % names.name_of(sim.commanded.id)
	elif on_its_way:
		line.text = "%s is ready. Press Play." % names.name_of(waiting) if player.paused else ""
	elif not waiting.is_empty():
		line.text = "%s is waiting for a target in reach. You can still call someone else." % names.name_of(waiting)
	elif player.once and not _order.is_empty() and player.order_problem(_order[0]) == "you've seen this part":
		line.text = "You've seen this part. You can call someone once it's past."
	else:
		line.text = "They use their signature right now: free, and %d%% stronger." % (player.content.tuning.command_power_bp / 100)
