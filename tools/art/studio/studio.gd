extends SceneTree
## Renders the game's figures from the specs. See README.md.
##   --preview=<glob>   one picture of the figures that match (their idle)
##   --moves=<key>      one picture of a figure's clips, frame by frame
##   --out=<folder>     writes each figure's still, sheet, and portrait there
##   --only=<glob>      which figures to write; --part=k/n every nth

const YAW: float = 0.72
const PITCH: float = 0.24
## Canvas units to one unit of the studio's space (a person is about 2.4).
const UNITS: float = 165.0

var stage: SubViewport
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


static func specs() -> Dictionary:
	var all: Dictionary = HeroSpecs.all()
	all.merge(EnemySpecs.all())
	return all


static func build(spec: Dictionary) -> Node3D:
	var figure: Node3D = Beasts.make(spec) if spec.has("beast") else Person.make(spec)
	Ink.apply(figure, float(spec.get("line", 1.0)))
	return figure


func _stage(size: Vector2i, tall: float) -> void:
	stage = SubViewport.new()
	stage.size = size
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = tall
	camera.near = 0.1
	camera.far = 60.0
	stage.add_child(camera)
	camera.current = true


## Points the camera so the ground point (x, 0) sits `up` of the way up.
func _aim(at: Vector3) -> void:
	var back := Vector3(0, sin(PITCH), cos(PITCH)) * 20.0
	camera.position = at + back
	camera.look_at(at)


func _shoot() -> Image:
	await process_frame
	await process_frame
	return stage.get_texture().get_image()


func _run() -> void:
	var args: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.trim_prefix("--").split("=")
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	if args.has("preview"):
		await _preview(args["preview"], args.get("to", "/tmp/studio.png"), args.get("move", "idle"), float(args.get("at", "0.3")), int(args.get("cols", "10")))
	elif args.has("moves"):
		await _moves(args["moves"], args.get("to", "/tmp/moves.png"))
	elif args.has("out"):
		var part: PackedStringArray = String(args.get("part", "0/1")).split("/")
		await Export.new().run(self, args["out"], args.get("only", "*"), part[0].to_int(), part[1].to_int())
	quit()


func _preview(match_to: String, to: String, move: String, share: float, cols: int) -> void:
	var keys: Array = specs().keys().filter(func(k: String) -> bool: return k.match(match_to))
	var rows: int = ceili(keys.size() / float(cols))
	var cell := Vector2(2.6, 3.5)
	var px: float = 90.0
	_stage(Vector2i(int(cols * cell.x * px), int(rows * cell.y * px)), rows * cell.y)
	_aim(Vector3.ZERO)
	var right: Vector3 = camera.basis.x
	var up: Vector3 = camera.basis.y
	for i: int in keys.size():
		var figure: Node3D = build(specs()[keys[i]])
		var place := Node3D.new()
		stage.add_child(place)
		place.add_child(figure)
		place.rotation.y = YAW
		place.position = right * ((i % cols) - (cols - 1) / 2.0) * cell.x + up * (((rows - 1) / 2.0 - i / cols) * cell.y - cell.y * 0.42)
		figure.call("pose", move, share)
	(await _shoot()).save_png(to)
	print(keys)


func _moves(key: String, to: String) -> void:
	var moves: Array = ["idle", "walk", "attack", "cast", "hit", "fall"]
	var cell := Vector2(3.2, 3.6)
	_stage(Vector2i(int(8 * cell.x * 70), int(moves.size() * cell.y * 70)), moves.size() * cell.y)
	_aim(Vector3.ZERO)
	for row: int in moves.size():
		for i: int in 8:
			var place := Node3D.new()
			stage.add_child(place)
			var figure: Node3D = build(specs()[key])
			place.add_child(figure)
			place.rotation.y = YAW
			place.position = camera.basis.x * (i - 3.5) * cell.x + camera.basis.y * ((2.5 - row) * cell.y - cell.y * 0.4)
			figure.call("pose", moves[row], i / 7.0)
	(await _shoot()).save_png(to)
