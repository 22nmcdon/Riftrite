class_name SideBook
extends HBoxContainer
## The layout of the screens that are read (Practice, the Codex, the Guide):
## the title and a list of names down the left, straight on the painting,
## the open one marked with a stroke of red, and beside it a page of words
## that scrolls. The painting's own subject shows at the right.

const LIST_WIDTH: float = 330.0

var names: Array[Button] = []
var page: VBoxContainer
## What's under the page and doesn't scroll (Practice's team).
var foot: VBoxContainer
var _open: Callable
var _scroll: ScrollContainer
var _list: VBoxContainer


## `open` is called with a name's index; `width` is the page's.
static func make(title: String, open: Callable, back: Callable, width: float = 1060.0) -> SideBook:
	var book := SideBook.new()
	book._open = open
	book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	book.add_theme_constant_override("separation", 40)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = LIST_WIDTH
	left.add_theme_constant_override("separation", 18)
	book.add_child(left)
	left.add_child(UiStyle.over_scene(UiStyle.heading(title, 50, UiStyle.TEXT), 6))
	var roll := ScrollContainer.new()
	roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(roll)
	book._list = VBoxContainer.new()
	book._list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book._list.add_theme_constant_override("separation", 2)
	roll.add_child(book._list)
	var way_back: Button = UiStyle.quiet(UiStyle.button("Back", back))
	way_back.add_theme_font_size_override("font_size", 23)
	way_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(way_back)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = width
	right.add_theme_constant_override("separation", 16)
	book.add_child(right)
	book._scroll = ScrollContainer.new()
	book._scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	book._scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(book._scroll)
	book.page = VBoxContainer.new()
	book.page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book.page.add_theme_constant_override("separation", 14)
	book._scroll.add_child(book.page)
	book.foot = VBoxContainer.new()
	book.foot.add_theme_constant_override("separation", 6)
	right.add_child(book.foot)
	return book


## Fills `screen`, with room round it. A `wide` page reaches across the
## painting's subject, so the painting is darkened behind it.
func fill(screen: UiScreen, wide: bool = false) -> void:
	screen.full_bleed = true
	screen.shade = "page" if wide else "words"
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 48], ["right", 40], ["top", 40], ["bottom", 34]]:
		margin.add_theme_constant_override("margin_" + String(side[0]), int(side[1]))
	screen.add_child(margin)
	margin.add_child(self)


## A small heading in the list ("Act 2").
func add_heading(text: String) -> void:
	_list.add_child(UiStyle.over_scene(UiStyle.caps(text.to_upper(), 15, UiStyle.HIGHLIGHT), 5))


func add_name(text: String, size_of: int = 24) -> Button:
	var button: Button = UiStyle.button(text, _open.bind(names.size()))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_FILL
	button.add_theme_font_size_override("font_size", size_of)
	names.append(button)
	_list.add_child(button)
	return button


## Marks the name at `index`, and empties the page for its words.
func turn_to(index: int) -> void:
	for i: int in names.size():
		UiStyle.plain(names[i])
		if i == index:
			UiStyle.primary(names[i])
		else:
			UiStyle.quiet(names[i])
	for child: Node in page.get_children():
		page.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0


## Puts the dark edge words on a painting need round the page's, and lifts the dim ones.
func ink() -> void:
	for each: Node in page.find_children("*", "Label", true, false):
		var label: Label = each as Label
		UiStyle.over_scene(label, 5)
		if label.get_theme_color("font_color") == UiStyle.TEXT_DIM:
			label.add_theme_color_override("font_color", UiStyle.BONE_300)
