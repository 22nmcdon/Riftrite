class_name FigureSheet
extends RefCounted
## A figure's moving frames, from an art pack (docs/plans/art/asset-contract.md,
## section 11): one picture with a row of frames for each move. The pack's
## manifest lists each move as [frames, seconds, loops, the row's top, a
## frame's width and height in pixels, its left and top from the feet in
## canvas units], and `unit`: canvas units to a pixel.
## It only knows which frame shows when; UnitToken decides the move.

const IDLE: String = "idle"
const WALK: String = "walk"
const ATTACK: String = "attack"
const CAST: String = "cast"
const HIT: String = "hit"
const FALL: String = "fall"
const MOVES: Array[String] = [IDLE, WALK, ATTACK, CAST, HIT, FALL]


class Move:
	var frames: int
	var seconds: float
	var loops: bool
	var top: float
	## A frame's size in pixels, and where it's drawn: from the feet, in
	## canvas units.
	var cell: Vector2
	var drawn: Rect2


static var _made: Dictionary[String, FigureSheet] = {}

var texture: Texture2D
var moves: Dictionary[String, Move] = {}


## The sheet at `path` (cached), or null without its picture.
static func make(path: String, listed: Dictionary) -> FigureSheet:
	if _made.has(path):
		return _made[path]
	var sheet := FigureSheet.new()
	sheet.texture = ArtFile.texture(path)
	var unit: float = float(listed.get("unit", 1.0))
	var rows: Dictionary = listed.get("moves", {})
	for id: String in rows:
		var row: Array = rows[id]
		var move := Move.new()
		move.frames = int(row[0])
		move.seconds = float(row[1])
		move.loops = int(row[2]) != 0
		move.top = float(row[3])
		move.cell = Vector2(row[4], row[5])
		move.drawn = Rect2(Vector2(row[6], row[7]), move.cell * unit)
		sheet.moves[id] = move
	_made[path] = sheet if sheet.texture != null and sheet.moves.has(IDLE) else null
	return _made[path]


## The move it has for `id` (idle's for one it lacks).
func move(id: String) -> Move:
	return moves.get(id, moves[IDLE])


## Which frame of a move shows `seconds` in, played `rate` times as fast: a
## move that doesn't loop holds its last.
func frame(id: String, seconds: float, rate: float = 1.0) -> int:
	var shown: Move = move(id)
	var at: int = int(floorf(maxf(seconds, 0.0) * rate / shown.seconds * shown.frames))
	return posmod(at, shown.frames) if shown.loops else mini(at, shown.frames - 1)


## A frame's place on the picture, in pixels.
func region(id: String, index: int) -> Rect2:
	var shown: Move = move(id)
	return Rect2(Vector2(index * shown.cell.x, shown.top), shown.cell)
