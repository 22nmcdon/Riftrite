class_name ChoiceRow
extends PanelContainer
## One thing to choose, straight on a painting: its sign at the left, what it
## is in the middle (`words`), and what to do with it at the right (`acts`).
## A slab of rock shows under the one the pointer's on, lit in `rim`'s color.

const SIGN_WIDTH: float = 96.0

var rim: Color = UiStyle.LINE_500
var words: VBoxContainer
var acts: VBoxContainer
var _row: HBoxContainer
var _sign: CenterContainer = null
var _under: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 20)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	words = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 3)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_meta("row", self)
	words.child_entered_tree.connect(_ink)
	_row.add_child(words)
	acts = VBoxContainer.new()
	acts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	acts.add_theme_constant_override("separation", 6)
	_row.add_child(acts)
	_restyle()


## Puts `sign_control` at the left.
func put_sign(sign_control: Control) -> void:
	if _sign == null:
		_sign = CenterContainer.new()
		_sign.custom_minimum_size.x = SIGN_WIDTH
		_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(_sign)
		_row.move_child(_sign, 0)
	_sign.add_child(sign_control)


func _process(_delta: float) -> void:
	# Its buttons take the pointer from it, so where the pointer is decides.
	var over: bool = is_visible_in_tree() and get_global_rect().has_point(get_global_mouse_position())
	if over != _under:
		_under = over
		_restyle()


func _restyle() -> void:
	add_theme_stylebox_override("panel", UiStyle.frame("stroke_under" if _under else "stroke", 18.0, 12.0))


## Words on a picture need their dark edge.
func _ink(node: Node) -> void:
	if node is Label:
		UiStyle.over_scene(node as Label, 5)
	elif node is Container:
		for each: Node in node.find_children("*", "Label", true, false):
			UiStyle.over_scene(each as Label, 5)
