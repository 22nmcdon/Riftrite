class_name PauseMenu
extends Control
## The Escape menu (docs/plans/phases/finish-plan.md, F-3), over every screen
## but the title: Resume, How to play, Settings, Abandon the run (in a run;
## it asks once), Back to the title, and Quit. Main opens it on Escape (after
## whatever else Escape closes) and pauses a fight under it. In a run it
## names the seed, for a bug report.

signal resumed
signal guide_requested
signal abandon_requested
signal title_requested
signal quit_requested

const WIDTH: float = 560.0
const SCRIM := Color(0.035, 0.028, 0.024, 0.76)

var settings: SettingsPanel
## Which page shows: "menu", "settings", or "abandon".
var page: String = "menu"
var _in_run: bool = false
var _note: String = ""
var _column: VBoxContainer


## `in_run`: a run is open, so it can be abandoned. `note`: a dim line at the
## bottom (the seed).
static func make(in_run: bool, note: String = "") -> PauseMenu:
	var menu := PauseMenu.new()
	menu._in_run = in_run
	menu._note = note
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.z_index = 50
	var scrim := ColorRect.new()
	scrim.color = SCRIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	panel.add_theme_stylebox_override("panel", UiStyle.frame("panel", 40, 34))
	center.add_child(panel)
	menu._column = VBoxContainer.new()
	menu._column.add_theme_constant_override("separation", 14)
	panel.add_child(menu._column)
	menu.show_page("menu")
	return menu


func show_page(which: String) -> void:
	page = which
	for child: Node in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	settings = null
	match which:
		"settings":
			_title("Settings")
			settings = SettingsPanel.make()
			_column.add_child(settings)
			_button("Back", show_page.bind("menu"))
		"abandon":
			_title("Abandon this run?")
			var line: Label = UiStyle.wrapped("It ends here as a loss, and can't be taken up again.", 19, UiStyle.TEXT)
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_column.add_child(line)
			_button("Abandon it", func() -> void: abandon_requested.emit())
			UiStyle.primary(_button("Keep going", show_page.bind("menu")))
		_:
			_title("Paused")
			UiStyle.primary(_button("Resume", func() -> void: resumed.emit()))
			_button("How to play", func() -> void: guide_requested.emit())
			_button("Settings", show_page.bind("settings"))
			if _in_run:
				_button("Abandon the run", show_page.bind("abandon"))
			_button("Save and go to the title" if _in_run else "Back to the title", func() -> void: title_requested.emit())
			_button("Quit the game", func() -> void: quit_requested.emit())
			if not _note.is_empty():
				var note: Label = UiStyle.wrapped(_note, 15, UiStyle.TEXT_DIM)
				note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				_column.add_child(note)


func _title(text: String) -> void:
	var title: Label = UiStyle.heading(text, 36, UiStyle.HIGHLIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(title)
	_column.add_child(UiStyle.ornament())


func _button(text: String, action: Callable) -> Button:
	var button: Button = UiStyle.button(text, action)
	button.size_flags_horizontal = Control.SIZE_FILL
	button.custom_minimum_size = Vector2(0, 56)
	button.add_theme_font_size_override("font_size", 21)
	_column.add_child(button)
	return button


## Escape goes back a page, then resumes.
func back() -> void:
	if page == "menu":
		resumed.emit()
	else:
		show_page("menu")
