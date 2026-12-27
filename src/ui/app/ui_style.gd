class_name UiStyle
extends RefCounted
## The look (docs/plans/art/painted-look.md): the UI is paint laid over the
## picture. Panels and buttons are strokes of near-black umber with ragged
## ends and no rims; the one thing to press next is a stroke of madder red;
## words are bone, and clay marks what's current. Grenze for names and
## headings, Alegreya for text (both OFL, in art/fonts). The strokes are
## nine-patches (art/ui/frames/: `frame`), or flat boxes where a pack draws
## none. The fight keeps its own colors for sides and statuses.

# --- palette ---
const UMBER_950 := Color("0d0b0a")
const UMBER_900 := Color("120f0d")
const UMBER_850 := Color("171310")
const UMBER_800 := Color("1d1815")
const UMBER_750 := Color("241d19")
const UMBER_700 := Color("2a231e")
const UMBER_600 := Color("382e27")
const LINE_500 := Color("5a4d44")
const LINE_400 := Color("7a6959")
const MOSS_400 := Color("7f9f86")
const MOSS_200 := Color("b4cbb3")
const CLAY_300 := Color("eda883")
const CLAY_500 := Color("b5694a")
const BONE_100 := Color("ece2d0")
const BONE_300 := Color("cfc2ac")
const ASH_300 := Color("b3a493")
const RUST_300 := Color("e58a72")
const GREEN_400 := Color("a3b56c")
const MADDER_500 := Color("a03a2c")
const INK_TEXT := Color("14100e")
# The fight's own colors.
const EMBER_500 := Color("c5602f")
const RIFT_500 := Color("7d4a6b")
const RIFT_300 := Color("c39ab8")
const SIGIL_300 := Color("b593b4")
const FROST_400 := Color("8fabb3")
const BLOOD_500 := Color("a5332c")

# --- what the UI uses them for ---
const BACKGROUND := UMBER_950
const PANEL := UMBER_800
const PANEL_RAISED := UMBER_700
const BORDER := LINE_500
const TEXT := BONE_100
const TEXT_DIM := ASH_300
const ACCENT_TEXT := MOSS_200
const EMBER := EMBER_500
const GOOD := GREEN_400
const BAD := RUST_300
const SHIELD := FROST_400
const HIGHLIGHT := CLAY_300
## Enemy lines in the fight log (the rift's cold violet).
const ENEMY_TEXT := RIFT_300
## The item language's colors: charms clay, tactics moss, sigils mauve.
const CHARM := CLAY_300
const TACTIC := MOSS_200
const SIGIL := SIGIL_300

## Short status tags for the fight view.
const STATUS_TAGS: Dictionary[String, String] = {"burn": "BRN", "poison": "PSN", "bleed": "BLD", "briar_torn": "BRR"}
## Status colors for the fight view.
const STATUS_COLORS: Dictionary[String, Color] = {"burn": Color("e0703a"), "poison": Color("7ed14f"), "bleed": Color("d14545"), "briar_torn": Color("d14545")}
const BODY_FONT: String = "res://art/fonts/Alegreya-Regular.ttf"
## Alegreya has no semibold: its bold stands in.
const SEMIBOLD_FONT: String = "res://art/fonts/Alegreya-Bold.ttf"
const BOLD_FONT: String = "res://art/fonts/Alegreya-Bold.ttf"
const HEADING_FONT: String = "res://art/fonts/Grenze-SemiBold.woff2"
## The game's name on the title.
const TITLE_FONT: String = "res://art/fonts/Grenze-Bold.woff2"
## The old body font, for the few characters the new fonts lack.
const FALLBACK_FONT: String = "res://art/fonts/WorkSans-Regular.ttf"
const RADIUS: int = 8
## The drawn frames: how far in from each side their ragged ends reach, and
## how far those run out past what they frame.
const FRAMES: String = "res://art/ui/frames/%s"
const FRAME_CORNER := Vector2(40, 26)
const BUTTON_CORNER := Vector2(30, 22)
const FRAME_SPILL := Vector2(14, 7)
const BUTTON_SPILL := Vector2(8, 4)
## Text at a size below this is drawn SMALL_LIFT bigger, so nothing is too
## small to read at 1080p.
const SMALL: int = 19
const SMALL_LIFT: int = 2

static var _fonts: Dictionary[String, Font] = {}


## A font, with Work Sans behind it for anything it lacks, and lining
## figures (Alegreya's default old-style ones sit low in "HP 270 / 270").
static func font(path: String) -> Font:
	if not _fonts.has(path):
		var base: FontFile = load(path) as FontFile
		var fallback: Font = load(FALLBACK_FONT) as Font
		var variation := FontVariation.new()
		variation.base_font = base
		variation.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
		variation.fallbacks = [fallback]
		_fonts[path] = variation
	return _fonts[path]


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = font(BODY_FONT)
	theme.default_font_size = 19
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_font("bold_font", "RichTextLabel", font(BOLD_FONT))
	theme.set_stylebox("panel", "PanelContainer", frame("panel_plain", 14, 12))
	theme.set_stylebox("panel", "Panel", frame("panel_plain", 14, 12))
	# Buttons: a dark stroke that lightens under the pointer.
	theme.set_font("font", "Button", font(SEMIBOLD_FONT))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", HIGHLIGHT)
	theme.set_color("font_hover_pressed_color", "Button", HIGHLIGHT)
	theme.set_color("font_disabled_color", "Button", Color(TEXT_DIM, 0.45))
	for kind: String in ["Button", "MenuButton"]:
		theme.set_stylebox("normal", kind, button_frame("button"))
		theme.set_stylebox("hover", kind, button_frame("button_hover"))
		theme.set_stylebox("pressed", kind, button_frame("button_pressed"))
		theme.set_stylebox("hover_pressed", kind, button_frame("button_hover"))
		theme.set_stylebox("disabled", kind, button_frame("button_disabled"))
		theme.set_stylebox("focus", kind, StyleBoxEmpty.new())
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
		theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	for toggle: Array in [["checked", "toggle_on"], ["unchecked", "toggle_off"], ["checked_disabled", "toggle_on"], ["unchecked_disabled", "toggle_off"]]:
		var drawn: Texture2D = ArtFile.texture(FRAMES % toggle[1])
		if drawn != null:
			theme.set_icon(toggle[0], "CheckButton", drawn)
	theme.set_stylebox("panel", "TooltipPanel", frame("tip", 14, 10))
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font_size("font_size", "TooltipLabel", 16)
	theme.set_stylebox("separator", "HSeparator", line_box(LINE_500))
	var scroll_grabber: StyleBoxFlat = box(LINE_500, LINE_500, 0)
	scroll_grabber.set_corner_radius_all(4)
	theme.set_stylebox("grabber", "VScrollBar", scroll_grabber)
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(LINE_400, LINE_400, 0))
	var groove: StyleBoxFlat = box(Color(UMBER_950, 0.45), UMBER_950, 0)
	groove.content_margin_left = 4
	groove.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", groove)
	return theme


static var _frames: Dictionary[String, StyleBox] = {}
static var _drag: Texture2D = null


## A drawn frame (art/ui/frames/) with `across` and `down` pixels of room
## inside it. The same box is shared by everything that asks for the same
## one, so don't change it: duplicate() it first.
static func frame(name: String, across: float = 20.0, down: float = 16.0) -> StyleBox:
	var key: String = "%s:%s:%s" % [name, across, down]
	if not _frames.has(key):
		_frames[key] = _framed(name, across, down, FRAME_CORNER)
	return _frames[key]


static func button_frame(name: String, across: float = 22.0, down: float = 10.0) -> StyleBox:
	var key: String = "%s:%s:%s" % [name, across, down]
	if not _frames.has(key):
		_frames[key] = _framed(name, across, down, BUTTON_CORNER)
	return _frames[key]


static func _framed(name: String, across: float, down: float, corner: Vector2) -> StyleBox:
	var drawn: Texture2D = ArtFile.texture(FRAMES % name)
	var style: StyleBox
	if drawn == null:
		style = box(MADDER_500, MADDER_500) if name.begins_with("gold") else box(PANEL, CLAY_500 if name.ends_with("gold") else BORDER)
	else:
		var patch := StyleBoxTexture.new()
		patch.texture = drawn
		patch.texture_margin_left = corner.x
		patch.texture_margin_right = corner.x
		patch.texture_margin_top = corner.y
		patch.texture_margin_bottom = corner.y
		if name != "bar" and name != "well":
			var spill: Vector2 = BUTTON_SPILL if corner == BUTTON_CORNER else FRAME_SPILL
			patch.expand_margin_left = spill.x
			patch.expand_margin_right = spill.x
			patch.expand_margin_top = spill.y
			patch.expand_margin_bottom = spill.y
		style = patch
	# Clear of the ragged ends.
	var clear: float = 5.0 if corner == FRAME_CORNER and across >= 10.0 else 0.0
	style.content_margin_left = across + clear
	style.content_margin_right = across + clear
	style.content_margin_top = down
	style.content_margin_bottom = down
	return style


## The card frame whose rim is nearest a color: "card_gold", "card_teal",
## "card_rift", "card_ember", or "card_line".
static func card_frame(rim: Color, lit: bool = false, across: float = 22.0, down: float = 18.0) -> StyleBox:
	var name: String = "card_line"
	if rim != LINE_500 and rim != LINE_400:
		var near: float = INF
		for each: Array in [["card_gold", CLAY_500], ["card_teal", MOSS_400], ["card_rift", RIFT_300], ["card_ember", EMBER_500]]:
			var own: Color = each[1]
			var off: float = Vector3(own.r - rim.r, own.g - rim.g, own.b - rim.b).length()
			if off < near:
				near = off
				name = each[0]
	return frame(name + ("_lit" if lit else ""), across, down)


## A card: a framed panel that lights up under the pointer.
class CardPanel:
	extends PanelContainer
	var rim: Color = UiStyle.LINE_500
	## Drawn lit without the pointer (chosen).
	var held: bool = false

	func _init() -> void:
		mouse_entered.connect(restyle)
		mouse_exited.connect(restyle)

	func restyle() -> void:
		var under: bool = is_inside_tree() and get_global_rect().has_point(get_global_mouse_position())
		add_theme_stylebox_override("panel", UiStyle.card_frame(rim, held or under))


static func card_panel(rim: Color = LINE_500, held: bool = false) -> CardPanel:
	var card := CardPanel.new()
	card.rim = rim
	card.held = held
	card.add_theme_stylebox_override("panel", card_frame(rim, held))
	return card


## A soft dark behind words over a scene (art/ui/frames/veil), wider than
## what it holds by its fading edge.
static func veil(child: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var drawn: Texture2D = ArtFile.texture(FRAMES % "veil")
	if drawn == null:
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		var patch := StyleBoxTexture.new()
		patch.texture = drawn
		patch.set_texture_margin_all(56)
		patch.set_expand_margin_all(48)
		patch.set_content_margin_all(0)
		panel.add_theme_stylebox_override("panel", patch)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(child)
	return panel


## The ornament under a heading.
static func ornament(width: float = 380.0) -> TextureRect:
	var line := TextureRect.new()
	line.texture = ArtFile.texture(FRAMES % "ornament")
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.custom_minimum_size = Vector2(width, 20)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## A label drawn over a scene: outlined and shadowed so it reads anywhere.
static func over_scene(node: Label, outline: int = 8) -> Label:
	node.add_theme_color_override("font_outline_color", Color(UMBER_950, 0.92))
	node.add_theme_constant_override("outline_size", outline)
	# Dim ink is for dark panels: on a picture the quietest words are bone.
	if node.has_theme_color_override("font_color") and node.get_theme_color("font_color") == TEXT_DIM:
		node.add_theme_color_override("font_color", BONE_300)
	return node


## A flat rounded box: `fill`, a `width`-pixel rim of `border`.
static func box(fill: Color, border: Color, width: int = 1, radius: int = RADIUS) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


## A button's box: roomier than a panel's.
static func button_box(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = box(fill, border)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style


## A 1-pixel line (separators).
static func line_box(color: Color) -> StyleBoxLine:
	var style := StyleBoxLine.new()
	style.color = color
	style.thickness = 1
	return style


## The primary action's look (a stroke of madder red with bone words), e.g.
## "Fight", or the tab that's open.
static func primary(button: Button) -> Button:
	button.add_theme_stylebox_override("normal", button_frame("gold"))
	button.add_theme_stylebox_override("hover", button_frame("gold_hover"))
	button.add_theme_stylebox_override("pressed", button_frame("gold_pressed"))
	button.add_theme_stylebox_override("hover_pressed", button_frame("gold_hover"))
	button.add_theme_stylebox_override("disabled", button_frame("gold_disabled"))
	button.add_theme_color_override("font_disabled_color", Color(BONE_100, 0.5))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("fbf3e4"))
	button.add_theme_font_override("font", font(BOLD_FONT))
	return button


## A button that's only its words, over a painting: for what's there to use
## but never the main thing. A stroke shows behind it under the pointer.
static func quiet(button: Button) -> Button:
	button.add_theme_stylebox_override("normal", room_box(14.0, 6.0))
	button.add_theme_stylebox_override("pressed", button_frame("button", 14.0, 6.0))
	button.add_theme_stylebox_override("hover", button_frame("button_hover", 14.0, 6.0))
	button.add_theme_stylebox_override("hover_pressed", button_frame("button_hover", 14.0, 6.0))
	button.add_theme_stylebox_override("disabled", room_box(14.0, 6.0))
	button.add_theme_color_override("font_color", BONE_300)
	button.add_theme_color_override("font_outline_color", Color(UMBER_950, 0.85))
	button.add_theme_constant_override("outline_size", 5)
	return button


## A soft dark falling off from a screen's top left corner.
static func corner_shade() -> Texture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(UMBER_950, 0.88), Color(UMBER_950, 0.66), Color(UMBER_950, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var made := GradientTexture2D.new()
	made.gradient = fade
	made.fill = GradientTexture2D.FILL_RADIAL
	made.fill_from = Vector2.ZERO
	made.fill_to = Vector2(1.0, 0.0)
	return made


## Nothing drawn, with room round what it holds.
static func room_box(across: float, down: float) -> StyleBoxEmpty:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = across
	style.content_margin_right = across
	style.content_margin_top = down
	style.content_margin_bottom = down
	return style


## Undoes primary(): back to the theme's button.
static func plain(button: Button) -> Button:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.remove_theme_stylebox_override(state)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.remove_theme_color_override(state)
	button.remove_theme_font_override("font")
	return button


## A square icon button (the panel's back, forward, and close).
static func square(button: Button) -> Button:
	button.custom_minimum_size = Vector2(52, 52)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, button_frame({"normal": "button", "pressed": "button_pressed"}.get(state, "button_hover"), 0.0, 6.0))
	button.add_theme_font_size_override("font_size", 22)
	return button


## A small outlined tag (a slot chip, an upgrade taken): `color` rim and
## text; `filled` gives it a dark fill, else it's dim and dashed-looking.
## `icon` (an ItemIcon, say) goes before the text.
static func chip(text: String, color: Color, filled: bool = true, size: int = 14, icon: Control = null) -> PanelContainer:
	var holder := PanelContainer.new()
	var style: StyleBoxFlat = box(UMBER_800 if filled else Color(0, 0, 0, 0), color if filled else Color(LINE_500, 0.8), 1, 4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	holder.add_theme_stylebox_override("panel", style)
	var text_label: Label = label(text, size, color if filled else TEXT_DIM)
	text_label.add_theme_font_override("font", font(BOLD_FONT if filled else BODY_FONT))
	if icon == null:
		holder.add_child(text_label)
		return holder
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(icon)
	text_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text_label)
	holder.add_child(row)
	return holder


## A thin bar: `share` (0 to 1) of it filled with `fill` over a near-black
## track; `lost` (0 to 1) at its end drawn as grey stripes (wounds).
static func bar(share: float, fill: Color, height: float = 12.0, lost: float = 0.0) -> Control:
	var meter := Meter.new()
	meter.share = clampf(share, 0.0, 1.0)
	meter.fill = fill
	meter.lost = clampf(lost, 0.0, 1.0)
	meter.custom_minimum_size = Vector2(0, height)
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return meter


## One drag of paint over `rect` on `on`, in `color`: what every bar is made
## of.
static func drag(on: CanvasItem, rect: Rect2, color: Color) -> void:
	if rect.size.x <= 0.5:
		return
	if _drag == null:
		_drag = ArtFile.texture(FRAMES % "drag")
	if _drag == null:
		on.draw_rect(rect, color)
	else:
		on.draw_texture_rect(_drag, rect, false, color)


## A stroke of paint from `a` to `b`, `wide` across: an edge that belongs to
## the painting, where a drawn line would look like a diagram.
static func drag_along(on: CanvasItem, a: Vector2, b: Vector2, wide: float, color: Color) -> void:
	var along: Vector2 = b - a
	on.draw_set_transform(a, along.angle())
	drag(on, Rect2(-wide * 0.4, -wide * 0.5, along.length() + wide * 0.8, wide), color)
	on.draw_set_transform(Vector2.ZERO)


## The bar bar() makes.
class Meter:
	extends Control
	var share: float = 1.0
	var fill: Color = Color.WHITE
	var lost: float = 0.0

	func set_share(value: float) -> void:
		share = clampf(value, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var track := Rect2(Vector2.ZERO, size)
		UiStyle.drag(self, track, Color("3b2a23"))
		var usable: float = size.x * (1.0 - lost)
		UiStyle.drag(self, Rect2(0, size.y * 0.08, usable * share, size.y * 0.84), fill)
		if lost > 0.0:
			var start: float = usable
			UiStyle.drag(self, Rect2(start, 0, size.x - start, size.y), Color("3a332e"))
			var x: float = start
			while x < size.x:
				var top: float = minf(x + size.y, size.x)
				draw_line(Vector2(x, size.y), Vector2(top, size.y - (top - x)), Color("574d45"), 2.0)
				x += 8.0


## A number shortened past 9,999 (phase 8 part 1: endless's enemies grow
## large): 12.4k, 3.1M, 2.0B.
static func short_number(value: int) -> String:
	var size: int = absi(value)
	if size < 10000:
		return str(value)
	var sign: String = "-" if value < 0 else ""
	for unit: Array in [[1000000000, "B"], [1000000, "M"], [1000, "k"]]:
		if size >= unit[0]:
			@warning_ignore("integer_division")
			var tenths: int = size * 10 / int(unit[0])
			@warning_ignore("integer_division")
			return "%s%d.%d%s" % [sign, tenths / 10, tenths % 10, unit[1]]
	return str(value)


## A heading or a name in Grenze.
static func heading(text: String, size: int = 28, color: Color = BONE_100) -> Label:
	var node: Label = label(text, size, color)
	node.add_theme_font_override("font", font(HEADING_FONT))
	return node


## A label in bold Alegreya (`semibold` is the same, since Alegreya has none).
static func strong(text: String, size: int = 16, color: Color = TEXT, semibold: bool = false) -> Label:
	var node: Label = label(text, size, color)
	node.add_theme_font_override("font", font(SEMIBOLD_FONT if semibold else BOLD_FONT))
	return node


## Small spaced capitals ("UPGRADES TAKEN", "VOWED").
static func caps(text: String, size: int = 13, color: Color = TEXT_DIM) -> Label:
	var node: Label = label(text.to_upper(), size, color)
	node.add_theme_font_override("font", spaced_bold())
	return node


static var _spaced: FontVariation = null


## Bold Alegreya with a little room between letters.
static func spaced_bold() -> Font:
	if _spaced == null:
		_spaced = FontVariation.new()
		_spaced.base_font = font(BOLD_FONT)
		_spaced.spacing_glyph = 1
	return _spaced


## A dark see-through plate holding `child`, so text reads over the bright
## backdrop.
static func plate(child: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UMBER_900, 0.72)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(child)
	return panel


## A label that wraps at word boundaries and fills its row's width.
static func wrapped(text: String, size: int, color: Color) -> Label:
	var label_node: Label = label(text, size, color)
	label_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label_node


static func label(text: String, size: int = 16, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size + SMALL_LIFT if size < SMALL else size)
	node.add_theme_color_override("font_color", color)
	return node


static func button(text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	node.pressed.connect(action)
	return node
