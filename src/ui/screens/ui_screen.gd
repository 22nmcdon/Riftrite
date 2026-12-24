class_name UiScreen
extends VBoxContainer
## A screen of the game. Main shows one at a time; a screen builds itself
## in build().

## False: Main hides the title backdrop behind this screen (the arena needs
## a quiet background to read).
var shows_backdrop: bool = true
## True: Main gives it the whole window, with no margin (a screen with its
## own top bar and hero bar, like the mock's).
var full_bleed: bool = false
## The scene behind the screen (art/ui/), and the dark laid over it so words
## read: "left", "soft" (top and bottom), "all", or "" for none. A screen may
## change them while it's up (set_scene).
var scene: String = "backgrounds/title"
var shade: String = "soft"

## The scene changed (Main shows it).
signal scene_changed
## Something came up that has a tip (TipCard); Main shows it the first time.
signal tip(id: String)


func setup() -> UiScreen:
	add_theme_constant_override("separation", 12)
	build()
	return self


## Puts another scene behind the screen.
func set_scene(picture: String, dark: String = "soft") -> void:
	if scene == picture and shade == dark:
		return
	scene = picture
	shade = dark
	scene_changed.emit()


## Escape while this screen is up: true if the screen used it (something of
## its own closed), else Main opens the pause menu.
func escape() -> bool:
	return false


## The Escape menu is opening or closing over this screen (the fight pauses).
func paused_by_menu(_paused: bool) -> void:
	pass


## Fills the screen. Screens override this.
func build() -> void:
	pass


func heading(text: String) -> void:
	add_child(UiStyle.over_scene(UiStyle.heading(text, 38)))


## A dim line under a heading saying what to do here.
func hint(text: String) -> void:
	add_child(UiStyle.over_scene(UiStyle.wrapped(text, 19, UiStyle.CREAM_300), 3))


## A centered panel (the mock's rounded navy box) holding a column; returns
## the column. `width` 0 lets it size to its content.
func card(_kind: String = "", width: int = 0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.frame("panel", 36, 28))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size = Vector2(width, 0)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	return column


## A big primary button (the screen's main way on).
func primary_button(text: String, action: Callable, width: int = 280) -> Button:
	var button: Button = UiStyle.primary(UiStyle.button(text, action))
	button.add_theme_font_size_override("font_size", 22)
	button.custom_minimum_size = Vector2(width, 56)
	return button
