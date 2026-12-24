class_name StillMotion
extends RefCounted
## Moves a painted still (a figure without a FigureSheet): the picture is
## bent, stretched, and leaned as one piece from its feet, the way a cut-out
## moves on a stick. UnitToken says which move it's in and how far along
## (0 to 1); this says what that does to the picture.

## Seconds in one breath, and in one stride's two steps.
const BREATH: float = 2.6
const STRIDE: float = 0.62
## Where in an attack its hit lands, and in a cast its signature leaves
## (UnitToken's, as a sheet's frames have them).
const HIT_AT: float = UnitToken.WINDUP_SHARE
const LEAVES_AT: float = UnitToken.CAST_SHARE
## The rows the picture is cut in, so a lean curves.
const ROWS: int = 10


## How the picture's changed: `lean` is how far its top goes forward, `lift`
## how far it's off the ground, `step` how far all of it goes forward (all
## shares of its height), and `tall` and `wide` stretch it.
class Pose:
	var lean: float = 0.0
	var lift: float = 0.0
	var step: float = 0.0
	var tall: float = 1.0
	var wide: float = 1.0


static func pose(move: String, share: float) -> Pose:
	var made := Pose.new()
	match move:
		FigureSheet.IDLE:
			var breath: float = sin(share * TAU)
			made.lean = 0.010 * breath
			made.tall = 1.0 + 0.010 * sin(share * TAU + 0.8)
		FigureSheet.WALK:
			made.lean = 0.055 + 0.018 * sin(share * TAU)
			made.lift = 0.030 * absf(sin(share * TAU))
			made.tall = 1.0 - 0.02 * absf(cos(share * TAU))
		FigureSheet.ATTACK:
			if share < HIT_AT:
				var back: float = ease(share / HIT_AT, 0.4)
				made.lean = -0.09 * back
				made.tall = 1.0 - 0.03 * back
			else:
				var after: float = (share - HIT_AT) / (1.0 - HIT_AT)
				var through: float = 1.0 - ease(after, -2.0)
				made.lean = 0.17 * through
				made.step = 0.07 * through
				made.wide = 1.0 + 0.05 * through
		FigureSheet.CAST:
			if share < LEAVES_AT:
				var drawn: float = ease(share / LEAVES_AT, 0.5)
				made.lean = -0.05 * drawn
				made.tall = 1.0 + 0.055 * drawn
				made.lift = 0.02 * drawn
			else:
				var let_go: float = 1.0 - ease((share - LEAVES_AT) / (1.0 - LEAVES_AT), -2.0)
				made.lean = 0.11 * let_go
				made.tall = 1.0 + 0.03 * let_go
		FigureSheet.HIT:
			made.lean = -0.12 * (1.0 - share)
			made.step = -0.03 * (1.0 - share)
		FigureSheet.FALL:
			var down: float = share * share
			made.lean = -0.75 * down
			made.tall = 1.0 - 0.72 * down
			made.wide = 1.0 + 0.12 * down
	return made


## Draws `picture`, `size` canvas units with its feet at `feet`, in a pose.
## The canvas's transform puts the feet at its origin already.
static func draw(canvas: CanvasItem, picture: Texture2D, size: Vector2, feet: Vector2, made: Pose, tint: Color) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for row: int in ROWS + 1:
		var down: float = float(row) / ROWS
		var y: float = down * size.y - feet.y
		# From the feet up, 0 to 1; what's below them stays put.
		var up: float = maxf(-y / feet.y, 0.0)
		var over: float = (made.step + made.lean * pow(up, 1.5)) * feet.y
		for side: int in 2:
			points.append(Vector2((side * size.x - feet.x) * made.wide + over, y * made.tall - made.lift * feet.y))
			uvs.append(Vector2(side, down))
		if row < ROWS:
			var at: int = row * 2
			order.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, PackedColorArray([tint]), uvs, PackedInt32Array(), PackedFloat32Array(), picture.get_rid())
