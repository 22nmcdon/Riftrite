class_name TitleScreen
extends UiScreen
## The title, over its scene: Continue (when a run is saved), New run,
## Practice (any fight, with every path free to try), the Codex, How to play,
## Settings, and Quit. The menu stands on the left, where the scene is kept
## dark for it.

signal practice_requested
signal run_requested
signal continue_requested
signal codex_requested
signal guide_requested

## The game's name.
const GAME: String = "Three Vows Deep"
const LINE: String = "A guild of heroes, and the rifts below the Hollow."
const ACTS_LINE: String = "Three acts of the rift, and what lies deeper."
const MENU_WIDTH: float = 400.0

## Main sets these: a run is saved (and where it stands), and the build.
var can_continue: bool = false
var continue_line: String = ""
var _menu: VBoxContainer
var _settings: PanelContainer = null


func build() -> void:
	scene = "backgrounds/title"
	shade = "left"
	full_bleed = true
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 96], ["right", 60], ["top", 64], ["bottom", 36]]:
		margin.add_theme_constant_override("margin_" + String(side[0]), int(side[1]))
	add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var logo: Label = UiStyle.heading(GAME, 118, UiStyle.BONE_100)
	logo.add_theme_font_override("font", UiStyle.font(UiStyle.TITLE_FONT))
	logo.add_theme_color_override("font_outline_color", UiStyle.UMBER_900)
	logo.add_theme_constant_override("outline_size", 0)
	logo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	logo.add_theme_constant_override("shadow_offset_y", 7)
	column.add_child(logo)
	column.add_child(UiStyle.over_scene(UiStyle.label(LINE, 26, UiStyle.BONE_100), 4))
	column.add_child(UiStyle.over_scene(UiStyle.label(ACTS_LINE, 21, UiStyle.MOSS_200), 4))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	column.add_child(gap)
	_menu = VBoxContainer.new()
	_menu.custom_minimum_size = Vector2(MENU_WIDTH, 0)
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_menu.add_theme_constant_override("separation", 12)
	column.add_child(_menu)
	if can_continue:
		_entry("Continue the run", func() -> void: continue_requested.emit(), true)
		if not continue_line.is_empty():
			_menu.add_child(UiStyle.over_scene(UiStyle.label(continue_line, 17, UiStyle.BONE_300), 6))
	_entry("New run", func() -> void: run_requested.emit(), not can_continue)
	_entry("Practice", func() -> void: practice_requested.emit())
	_entry("Codex", func() -> void: codex_requested.emit())
	_entry("How to play", func() -> void: guide_requested.emit())
	_entry("Settings", toggle_settings)
	_entry("Quit", _quit)
	var version: Label = UiStyle.over_scene(UiStyle.label("Version %s" % ProjectSettings.get_setting("application/config/version", "dev"), 15, UiStyle.TEXT_DIM), 6)
	column.add_child(version)


func _entry(text: String, action: Callable, gold: bool = false) -> void:
	var button: Button = UiStyle.button(text, action)
	button.size_flags_horizontal = Control.SIZE_FILL
	button.custom_minimum_size = Vector2(0, 60)
	button.add_theme_font_size_override("font_size", 23)
	if gold:
		UiStyle.primary(button)
	_menu.add_child(button)


## Opens the settings beside the menu, or closes them.
func toggle_settings() -> void:
	if _settings != null:
		_settings.queue_free()
		_settings = null
		return
	_settings = PanelContainer.new()
	_settings.top_level = true
	_settings.add_theme_stylebox_override("panel", UiStyle.frame("panel", 36, 28))
	_settings.custom_minimum_size = Vector2(620, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_settings.add_child(column)
	column.add_child(UiStyle.heading("Settings", 32))
	column.add_child(SettingsPanel.make())
	var close: Button = UiStyle.button("Close", toggle_settings)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(close)
	add_child(_settings)
	_settings.minimum_size_changed.connect(_fit_settings, CONNECT_DEFERRED)
	_fit_settings()


## The settings are as tall as they need, beside the menu (their wrapped
## lines only know their height once laid out).
func _fit_settings() -> void:
	if _settings != null:
		_settings.reset_size()
		_settings.position = Vector2(560, maxf(get_viewport_rect().size.y - _settings.size.y, 0.0) / 2.0)


func escape() -> bool:
	if _settings != null:
		toggle_settings()
	return true


func _quit() -> void:
	get_tree().quit()
