class_name Becoming
extends Control
## A hero transforming, large on the draft's ledge: the form they were gives
## way to the one they are, in the rift's light. With the calmer effects on,
## only the figures change, and no light flares.

## The draft's ledge, as RunStartScreen has it.
const LEDGE := Vector2(385.0, 772.0)
const STANDS: float = 640.0
const SECONDS: float = 1.5

var before: StandingFigure
var after: StandingFigure
## How far along it is, 0 to 1.
var along: float = 0.0


static func make(from: String, to: String) -> Becoming:
	var made := Becoming.new()
	made.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.after = StandingFigure.make(to, STANDS)
	made.before = StandingFigure.make(from, STANDS)
	for figure: StandingFigure in [made.after, made.before]:
		figure.feet_at = Vector2.ZERO
		made.add_child(figure)
	made._show()
	return made


func _process(delta: float) -> void:
	if along < 1.0:
		along = minf(along + delta / SECONDS, 1.0)
	_show()


func _show() -> void:
	var window: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080)
	var by: float = maxf(window.x / 1920.0, window.y / 1080.0)
	var at: Vector2 = (window - Vector2(1920, 1080) * by) / 2.0 + LEDGE * by - (global_position if is_inside_tree() else Vector2.ZERO)
	var turned: float = smoothstep(0.35, 0.75, along)
	for figure: StandingFigure in [before, after]:
		figure.position = at
		figure.tall = STANDS * by
	# The old form burns white, then it's gone; the new one comes out of the light.
	var hot: float = 0.0 if Settings.is_on("calm") else 1.0 - absf(along - 0.5) * 2.0
	before.modulate = Color(1.0 + hot * 2.0, 1.0 + hot * 1.5, 1.0 + hot, 1.0 - turned)
	after.modulate = Color(1.0 + hot * 2.0, 1.0 + hot * 1.5, 1.0 + hot, turned)
	queue_redraw()


func _draw() -> void:
	if Settings.is_on("calm"):
		return
	# The rift flares behind them, and settles to a glow.
	var flare: float = maxf(1.0 - absf(along - 0.5) * 2.2, 0.0) + 0.25 * smoothstep(0.5, 1.0, along)
	var middle: Vector2 = after.position - Vector2(0.0, after.tall * 0.52)
	for ring: int in 14:
		draw_circle(middle, after.tall * (0.80 - ring * 0.052), Color(1.0, 0.72 + ring * 0.015, 0.52 + ring * 0.025, 0.035 * flare))
