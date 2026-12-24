class_name StandingFigure
extends Control
## One figure standing in a painting, large: its feet at a point of this
## control, `tall` pixels for a person's height (FigureArt.CANVAS's units).

## A person's height in the figures' canvas units.
const PERSON: float = 390.0

var key: String = "":
	set(value):
		key = value
		queue_redraw()
## Where its feet are, as a share of this control.
var feet_at := Vector2(0.5, 1.0)
var tall: float = 700.0


static func make(figure: String, height: float) -> StandingFigure:
	var stand := StandingFigure.new()
	stand.key = figure
	stand.tall = height
	stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return stand


func _draw() -> void:
	var picture: Texture2D = FigureArt.texture(key)
	if picture == null:
		return
	var by: float = tall / PERSON
	var at: Vector2 = size * feet_at
	# The dark it stands on.
	draw_set_transform(at, 0.0, Vector2(1.0, 0.16))
	for ring: int in 5:
		draw_circle(Vector2.ZERO, tall * (0.34 - ring * 0.05), Color(UiStyle.UMBER_950, 0.16))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(picture, Rect2(at - FigureArt.feet(key) * by, FigureArt.canvas(key) * by), false)
