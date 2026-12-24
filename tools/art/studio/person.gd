class_name Person
extends Node3D
## A figure on the kits' shared skeleton: a body, head, arms, and legs from
## any of the kits' characters, what it wears and holds, each part's colors,
## and pieces made in code (props.gd). A spec (specs/*.gd) is a Dictionary:
##   body, head, arms, legs   whose part ("Knight", "Rogue", "Mage",
##                            "Barbarian", "Rogue_Hooded", "Skeleton_...")
##   wear    kit pieces kept where they hang ("Knight_Helmet", "Mage_Cape")
##   right, left   what each hand holds: a kit piece's name or a prop
##   on      {bone: [props]}  props fixed to a bone
##   colors  {part: {"col,row": color}}  a part's atlas cells recolored
##           ("body", "head", "arms", "legs", or a worn or held piece's name)
##   size    1.0, or bigger for an elite
##   clips   the animation each of the game's moves uses
##   prop    each: {"make": name, ...}, see Props.make

const KITS: Dictionary[String, String] = {"Knight": "adventures", "Rogue": "adventures", "Rogue_Hooded": "adventures", "Mage": "adventures", "Barbarian": "adventures", "Skeleton_Mage": "skeletons", "Skeleton_Minion": "skeletons", "Skeleton_Rogue": "skeletons", "Skeleton_Warrior": "skeletons"}
const CLIPS: Dictionary[String, String] = {"idle": "Idle", "walk": "Running_A", "attack": "1H_Melee_Attack_Slice_Diagonal", "cast": "Spellcast_Shoot", "hit": "Hit_A", "fall": "Death_A"}
## The atlas is 8 columns by 4 rows of gradients, light at the top.
const COLS: int = 8
const ROWS: int = 4

static var _scenes: Dictionary[String, PackedScene] = {}
static var _atlases: Dictionary[String, Image] = {}

var skeleton: Skeleton3D
var player: AnimationPlayer
var clips: Dictionary
## Props held upright while standing (settled once posed).
var upright: Array[Node3D] = []


static func scene(kit: String) -> Node3D:
	if not _scenes.has(kit):
		_scenes[kit] = load("res://kits/%s/%s.glb" % [KITS[kit], kit])
	return _scenes[kit].instantiate()


static func make(spec: Dictionary) -> Person:
	var person := Person.new()
	person.set_meta("figure", true)
	var base: String = spec.get("body", "Knight")
	var rig: Node3D = scene(base)
	person.add_child(rig)
	person.skeleton = rig.find_children("*", "Skeleton3D", true, false)[0]
	person.player = rig.find_children("*", "AnimationPlayer", true, false)[0]
	person.clips = CLIPS.duplicate()
	person.clips.merge(spec.get("clips", {}), true)
	for old: Node in person.skeleton.find_children("*", "MeshInstance3D", true, false):
		old.get_parent().remove_child(old)
		old.queue_free()
	var colors: Dictionary = spec.get("colors", {})
	person._part(base, "Body", colors.get("body", {}))
	person._part(spec.get("head", base), "Head", colors.get("head", {}))
	for side: String in ["Left", "Right"]:
		person._part(spec.get("arms", base), "Arm" + side, colors.get("arms", {}))
		person._part(spec.get("legs", base), "Leg" + side, colors.get("legs", {}))
	for worn: String in spec.get("wear", []):
		person._wear(worn, colors.get(worn, {}))
	for hand: String in ["right", "left"]:
		if spec.has(hand):
			person._hold(spec[hand], "handslot.r" if hand == "right" else "handslot.l", colors)
	var fixed: Dictionary = spec.get("on", {})
	for bone: String in fixed:
		for prop: Dictionary in fixed[bone]:
			person._fix(bone, Props.make(prop))
	person.scale = Vector3.ONE * float(spec.get("size", 1.0))
	person._settle()
	return person


## Remembers how each upright prop is turned, then stands it straight.
func _settle() -> void:
	for prop: Node3D in upright:
		prop.set_meta("turn", prop.basis)
	pose("idle", 0.0)


## One of `kit`'s body parts, bound to this skeleton (all kits share it).
func _part(kit: String, part: String, recolor: Dictionary) -> void:
	var from: Node3D = scene(kit)
	for node: Node in from.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var is_head: bool = part == "Head" and ("Head" in String(mesh.name) or "Skull" in String(mesh.name) or "Jaw" in String(mesh.name) or "Eyes" in String(mesh.name))
		if mesh.get_parent() is BoneAttachment3D or not (is_head or String(mesh.name).ends_with(part)):
			continue
		_take(mesh, kit, recolor)
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
	from.queue_free()


func _take(mesh: MeshInstance3D, kit: String, recolor: Dictionary) -> void:
	mesh.get_parent().remove_child(mesh)
	mesh.owner = null
	mesh.visible = true
	mesh.set_meta("atlas", atlas(kit, mesh, recolor))


## A piece a character wears or holds, where it hangs on its own model.
func _wear(piece: String, recolor: Dictionary) -> void:
	var found: Array = _find(piece)
	if found.is_empty():
		push_error("No kit piece %s" % piece)
		return
	var mesh: MeshInstance3D = found[0]
	var bone: String = (mesh.get_parent() as BoneAttachment3D).bone_name if mesh.get_parent() is BoneAttachment3D else ""
	_take(mesh, found[1], recolor)
	if bone.is_empty():
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
	else:
		_fix(bone, mesh)


static func _find(piece: String) -> Array:
	for kit: String in KITS:
		var from: Node3D = scene(kit)
		var mesh: MeshInstance3D = from.find_child(piece, true, false) as MeshInstance3D
		if mesh != null:
			return [mesh, kit]
		from.free()
	return []


## A kit piece (by name) or a prop in a hand.
func _hold(what: Variant, bone: String, colors: Dictionary) -> void:
	if what is Dictionary:
		var prop: Node3D = Props.make(what)
		_fix(bone, prop)
		# Upright as the figure stands (a staff on end, a lantern hanging):
		# the hand's own turn is taken off.
		if what.get("upright", not String(what["make"]) in ["claws", "gem"]):
			upright.append(prop)
			# These hang (or are aimed) straight even mid-swing.
			prop.set_meta("always", String(what["make"]) in ["bow", "lantern", "chain", "censer", "cord", "strings", "sling"] or (what["make"] == "staff" and what.get("top", "") != "spear"))
		return
	var found: Array = _find(what)
	if found.is_empty():
		push_error("No kit piece %s" % what)
		return
	_take(found[0], found[1], colors.get(what, {}))
	_fix(bone, found[0])


func _fix(bone: String, node: Node3D) -> void:
	var holder := BoneAttachment3D.new()
	skeleton.add_child(holder)
	holder.bone_name = bone
	holder.add_child(node)


## A kit's texture with some gradients recolored: "col,row" -> a color (its
## middle; lighter at the top, darker below, as the kits paint theirs).
static func atlas(kit: String, mesh: MeshInstance3D, recolor: Dictionary) -> Texture2D:
	if not _atlases.has(kit):
		var painted: Texture2D = (mesh.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
		var image: Image = painted.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGB8)
		image.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		_atlases[kit] = image
	var copy: Image = _atlases[kit].duplicate()
	var cell := Vector2i(copy.get_width() / COLS, copy.get_height() / ROWS)
	for key: String in recolor:
		var at: PackedStringArray = key.split(",")
		var middle := Color(String(recolor[key]))
		var light: Color = middle.lightened(0.22)
		var dark: Color = middle.darkened(0.42).lerp(Color(0.16, 0.08, 0.3), 0.15)
		for y: int in cell.y:
			var t: float = y / float(cell.y - 1)
			var c: Color = light.lerp(middle, t * 2.0) if t < 0.5 else middle.lerp(dark, t * 2.0 - 1.0)
			copy.fill_rect(Rect2i(at[0].to_int() * cell.x, at[1].to_int() * cell.y + y, cell.x, 1), c)
	return ImageTexture.create_from_image(copy)


func clip_length(move: String) -> float:
	return player.get_animation(_clip(move)).length


## A clip's name; "Name@0.2-0.8" plays only that part of it.
func _clip(move: String) -> String:
	return String(clips[move]).get_slice("@", 0)


func pose(move: String, share: float) -> void:
	var from: float = 0.0
	var to: float = 1.0
	if "@" in String(clips[move]):
		var span: PackedStringArray = String(clips[move]).get_slice("@", 1).split("-")
		from = span[0].to_float()
		to = span[1].to_float()
	player.play(_clip(move))
	player.seek(lerpf(from, to, share) * clip_length(move) * 0.999, true)
	player.pause()
	var swings: bool = move in ["attack", "cast", "fall"]
	for prop: Node3D in upright:
		if swings and not (prop.get_meta("always") and move != "fall"):
			# Gripped like the kits' own weapons.
			prop.basis = prop.get_meta("turn")
			continue
		var bone: int = skeleton.find_bone((prop.get_parent() as BoneAttachment3D).bone_name)
		prop.basis = skeleton.get_bone_global_pose(bone).basis.orthonormalized().inverse() * (prop.get_meta("turn") as Basis)
	for child: Node in find_children("*", "Node3D", true, false):
		if child.has_meta("spin"):
			(child as Node3D).rotation.y = TAU * share * float(child.get_meta("spin"))
