class_name SettingsPanel
extends VBoxContainer
## The settings (Settings), a row each: what it is, a line on what it does,
## and its switch. Shown on the title and in the Escape menu.

## One was changed, by its id.
signal changed(id: String)

const ROWS: Array[Array] = [
	["fullscreen", "Fullscreen", "Fill the whole screen."],
	["numbers", "Damage numbers", "Show each hit and heal as a number over its target."],
	["calm", "Calmer effects", "Dimmer flashes in fights."],
	["tips", "Tips", "Explain new things the first time they come up."],
	["testing_tools", "Testing tools", "For playtesters: the run's seed, target lines, the combo readout, and pixel art."],
]

var switches: Dictionary[String, CheckButton] = {}
var speeds: Dictionary[float, Button] = {}


static func make() -> SettingsPanel:
	var panel := SettingsPanel.new()
	panel.add_theme_constant_override("separation", 16)
	var speed_row: HBoxContainer = panel._row("Fight speed", "How fast fights play when they start.")
	for speed: float in FightPlayer.SPEEDS:
		var button: Button = UiStyle.button(ArenaScreen.speed_text(speed), panel._set_speed.bind(speed))
		button.toggle_mode = true
		panel.speeds[speed] = button
		speed_row.add_child(button)
	for row: Array in ROWS:
		var id: String = row[0]
		var toggle := CheckButton.new()
		toggle.button_pressed = Settings.is_on(id)
		toggle.toggled.connect(panel._change.bind(id))
		panel.switches[id] = toggle
		panel._row(row[1], row[2]).add_child(toggle)
	panel._show_speed()
	panel._row("Tips already read", "Show every tip again, from the first.").add_child(UiStyle.button("Show again", TipCard.forget))
	return panel


func _row(title: String, line: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(UiStyle.strong(title, 20, UiStyle.TEXT))
	words.add_child(UiStyle.wrapped(line, 16, UiStyle.TEXT_DIM))
	return row


func _change(on: bool, id: String) -> void:
	Settings.change(id, on)
	if id == "fullscreen":
		Settings.apply_window()
	changed.emit(id)


func _set_speed(speed: float) -> void:
	Settings.change("fight_speed", speed)
	_show_speed()
	changed.emit("fight_speed")


func _show_speed() -> void:
	for speed: float in speeds:
		speeds[speed].set_pressed_no_signal(is_equal_approx(speed, float(Settings.value("fight_speed"))))
