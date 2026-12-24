class_name Export
extends RefCounted
## Writes each figure's raw frames for pack.py: one tall strip of every
## frame (STRIP below), a still at STILL_PX, a portrait, and a .json with
## its points. pack.py crops them, sets their edges, and lays them out in
## the art pack.

## The game's moves: their frames, how fast they play (the kits' own time,
## or this many seconds for a creature), and whether they loop.
const MOVES: Array = [["idle", 8, 1.2, true], ["walk", 8, 0.8, true], ["attack", 8, 0.7, false], ["cast", 8, 0.9, false], ["hit", 3, 0.3, false], ["fall", 6, 0.6, false]]
## Pixels to a unit of the studio's space: in a sheet, and in a still.
const SHEET_PX: float = 112.0
const STILL_PX: float = 330.0
const PORTRAIT: int = 512

var studio: SceneTree
var stage: SubViewport
var camera: Camera3D
var place: Node3D


func run(tree: SceneTree, folder: String, only: String, part: int, parts: int) -> void:
	studio = tree
	stage = SubViewport.new()
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(stage)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 60.0
	stage.add_child(camera)
	camera.current = true
	place = Node3D.new()
	place.rotation.y = tree.get_script().YAW
	stage.add_child(place)
	var all: Dictionary = tree.get_script().specs()
	var keys: Array = all.keys().filter(func(k: String) -> bool: return Array(only.split(",")).any(func(g: String) -> bool: return k.match(g)))
	for i: int in range(part, keys.size(), parts):
		await _one(keys[i], all[keys[i]], folder)
		print("done ", keys[i])


func _aim(at: Vector3, tall: float) -> void:
	var pitch: float = studio.get_script().PITCH
	camera.size = tall
	camera.position = at + Vector3(0, sin(pitch), cos(pitch)) * 20.0
	camera.look_at(at)


func _shoot() -> Image:
	await studio.process_frame
	await RenderingServer.frame_post_draw
	return stage.get_texture().get_image()


## Where a point in the stage lands on the picture, in units from its feet
## (x right, y down).
func _seen(at: Vector3) -> Vector2:
	return Vector2(camera.basis.x.dot(at), -camera.basis.y.dot(at))


func _one(key: String, spec: Dictionary, folder: String) -> void:
	var figure: Node3D = studio.get_script().build(spec)
	place.add_child(figure)
	var person: Person = figure as Person
	var size: float = float(spec.get("size", 1.0))
	# The frame's room: wider for a big figure; feet at (half, feet_down down).
	var wide: float = 6.6 * maxf(size, 1.0)
	var tall: float = 5.6 * maxf(size, 1.0)
	var feet_down: float = 0.76
	# A big figure's frames hold fewer pixels a unit: it's drawn bigger.
	var px: float = SHEET_PX / sqrt(maxf(size, 1.0))
	var frame := Vector2i(int(wide * px), int(tall * px))
	stage.size = frame
	_aim(Vector3.ZERO, tall)
	var middle: Vector3 = camera.basis.y * tall * (feet_down - 0.5)
	_aim(middle, tall)
	var count: int = 0
	for move: Array in MOVES:
		count += int(move[1])
	var strip: Image = Image.create_empty(frame.x, frame.y * count, false, Image.FORMAT_RGBA8)
	var at: int = 0
	var info: Dictionary = {"key": key, "px": px, "still_px": STILL_PX, "frame": [frame.x, frame.y], "feet": [frame.x / 2.0, frame.y * feet_down], "moves": []}
	for move: Array in MOVES:
		var frames: int = move[1]
		var seconds: float = move[2]
		if person != null and move[0] != "idle":
			seconds = minf(person.clip_length(move[0]), 1.0)
		info["moves"].append([move[0], frames, snappedf(seconds, 0.01), move[3]])
		for i: int in frames:
			figure.call("pose", move[0], float(i) / (frames if move[3] else frames - 1))
			var shot: Image = await _shoot()
			shot.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(shot, Rect2i(Vector2i.ZERO, frame), Vector2i(0, at * frame.y))
			at += 1
	# Points: the head's top, and where its attack leaves from.
	figure.call("pose", "attack", 0.5)
	await studio.process_frame
	if person != null:
		var hand: String = "handslot.l" if spec.get("left") is Dictionary and spec["left"].get("make") == "bow" else "handslot.r"
		info["muzzle"] = _pair(_seen(person.skeleton.global_transform * person.skeleton.get_bone_global_pose(person.skeleton.find_bone(hand)).origin))
	figure.call("pose", "idle", 0.0)
	await studio.process_frame
	var look: Vector3
	var room: float = 1.95 * size
	if person != null:
		var head: Vector3 = person.skeleton.global_transform * person.skeleton.get_bone_global_pose(person.skeleton.find_bone("head")).origin
		info["head"] = _pair(_seen(head + Vector3(0, 1.12 * size, 0)))
		look = head + Vector3(0, 0.30 * size, 0)
	else:
		var beast: Beasts = figure as Beasts
		var whole: bool = beast.plan in ["totem", "heart"] or spec.get("shard", false)
		look = (beast.joints["head"] if beast.joints.has("head") else beast.joints["body"]).global_position + Vector3(0, 0.12 * size, 0)
		room = {"hound": 1.6, "moth": 2.1, "snake": 1.25, "mite": 1.5, "totem": 2.9, "glass": 2.0, "mother": 1.9, "mourn": 2.0, "heart": 3.2}[beast.plan] * size
		if whole and beast.plan == "totem":
			look = place.global_position + Vector3(0, 1.15 * size, 0)
		if spec.get("shard", false):
			room = 1.7 * size
	var base: String = folder.path_join(key.replace("/", "~"))
	strip.save_png(base + ".strip.png")
	stage.size = Vector2i(int(wide * STILL_PX), int(tall * STILL_PX))
	(await _shoot()).save_png(base + ".still.png")
	stage.size = Vector2i(PORTRAIT, PORTRAIT)
	_aim(look, room)
	(await _shoot()).save_png(base + ".portrait.png")
	var file: FileAccess = FileAccess.open(base + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(info))
	file.close()
	figure.queue_free()
	await studio.process_frame


static func _pair(at: Vector2) -> Array:
	return [snappedf(at.x, 0.001), snappedf(at.y, 0.001)]
