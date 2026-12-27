class_name Portrait
extends Control
## A unit's portrait in a box, as the playtester's mock draws them
## (docs/mockups/hero-panel-layout.pdf): on a raised box, optionally
## with a soft circle behind. Its portrait (art/portraits/heroes/<hero>/<form>
## or enemies/<enemy>; docs/plans/art/asset-contract.md, section 4) covers the box from the
## top where it's drawn; else its figure (FigureArt) is cropped to the top
## `shown` share (1.0: all of it; 0.6: head and shoulders), scaled to the
## box's height and centered across it. Nothing is drawn without art.

const DIR: String = "res://art/portraits/"

var texture: Texture2D = null
## Whether `texture` is a portrait (else a figure to crop).
var is_portrait: bool = false
var bounds: Rect2 = Rect2(Vector2.ZERO, FigureArt.CANVAS)
var canvas: Vector2 = FigureArt.CANVAS
## The share of the figure's height that fills the box, from its top.
var shown: float = 1.0
## Room over the figure's head, as a share of the box's height.
var headroom: float = 0.06
var fill: Color = UiStyle.UMBER_600
var circle: bool = false
var radius: int = 6


## A portrait for the figure `key` ("heroes/maren/base", "enemies/rift_pup").
static func make(key: String, min_size: Vector2, shown_share: float = 1.0, with_circle: bool = false) -> Portrait:
	var portrait := Portrait.new()
	# In the same hand as the hero's own (FigureArt.in_one_hand).
	var base: String = key.get_base_dir() + "/base"
	portrait.texture = art_for(base if key.begins_with("heroes/") and ArtPath.is_under(DIR + key, DIR + base) else key)
	portrait.is_portrait = portrait.texture != null
	if not portrait.is_portrait:
		portrait.texture = FigureArt.texture(key)
	portrait.bounds = FigureArt.bounds(key)
	portrait.canvas = FigureArt.canvas(key)
	portrait.shown = shown_share
	portrait.circle = with_circle
	portrait.custom_minimum_size = min_size
	portrait.clip_contents = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return portrait


## The portrait drawn for the figure `key` (in `folder`: DIR, or a test's
## fixtures), or null: portraits mirror the figures' names.
static func art_for(key: String, folder: String = DIR) -> Texture2D:
	return ArtFile.texture(folder + key) if not key.is_empty() else null


func _draw() -> void:
	var back: StyleBoxFlat = UiStyle.box(fill, fill, 0, radius)
	draw_style_box(back, Rect2(Vector2.ZERO, size))
	if circle:
		draw_circle(Vector2(size.x * 0.5, size.y * 0.44), minf(size.x, size.y) * 0.36, UiStyle.UMBER_600)
	if texture == null:
		return
	if is_portrait:
		var cover: float = maxf(size.x / texture.get_width(), size.y / texture.get_height())
		var drawn: Vector2 = texture.get_size() * cover
		draw_texture_rect(texture, Rect2(Vector2((size.x - drawn.x) / 2.0, 0.0), drawn), false)
		return
	var scale_to: float = size.y * (1.0 - headroom) / (bounds.size.y * shown)
	var middle: float = bounds.position.x + bounds.size.x / 2.0
	var at := Vector2(size.x / 2.0 - middle * scale_to, size.y * headroom - bounds.position.y * scale_to)
	draw_texture_rect(texture, Rect2(at, canvas * scale_to), false)
