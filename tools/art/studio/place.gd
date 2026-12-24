extends SceneTree
## Renders places (scenes/*.py writes them as JSON): things from the kits,
## people, islands, and lamps, lit by one sun with shadows, on nothing (the
## sky is painted behind afterwards). For each place it writes <name>.png and
## <name>.glow.png (only what glows, for the bloom).
##   xvfb-run godot --path . -s place.gd -- <place.json>...

const KITS: Array[String] = ["dungeon", "hexagon", "halloween", "adventures", "skeletons"]

var stage: SubViewport
var materials: Array[ShaderMaterial] = []
var spec: Dictionary
static var _toon: Shader
static var _line: Shader


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_toon = load("res://place.gdshader")
	_line = load("res://line.gdshader")
	for file: String in OS.get_cmdline_user_args():
		spec = JSON.parse_string(FileAccess.get_file_as_string(file))
		await _render(file.get_basename())
	quit()


func _v(a: Variant, otherwise: Vector3 = Vector3.ZERO) -> Vector3:
	return Vector3(a[0], a[1], a[2]) if a is Array else otherwise


func _render(to: String) -> void:
	if stage != null:
		stage.queue_free()
	materials.clear()
	stage = SubViewport.new()
	stage.size = Vector2i(spec["size"][0], spec["size"][1])
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.own_world_3d = true
	stage.positional_shadow_atlas_size = 0
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = spec["fov"]
	camera.near = 0.2
	camera.far = 600.0
	stage.add_child(camera)
	camera.position = _v(spec["eye"])
	camera.look_at(_v(spec["look"]))
	camera.current = true
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.look_at_from_position(_v(spec["sun"]), Vector3.ZERO)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = float(spec.get("shadows", 60.0))
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	for lamp: Dictionary in spec["lamps"]:
		var light := OmniLight3D.new()
		stage.add_child(light)
		light.position = _v(lamp["at"])
		light.light_color = Color(lamp["color"])
		light.light_energy = float(lamp.get("power", 1.0))
		light.omni_range = float(lamp["reach"])
		light.omni_attenuation = 1.0
	for thing: Dictionary in spec["things"]:
		var node: Node3D = _make(thing)
		if node == null:
			print("No such thing: ", thing)
			continue
		var holder := Node3D.new()
		stage.add_child(holder)
		holder.add_child(node)
		holder.position = _v(thing.get("at"))
		holder.rotation = _v(thing.get("turn")) * PI / 180.0
		var s: Variant = thing.get("size", 1.0)
		holder.scale = _v(s) if s is Array else Vector3.ONE * float(s)
		if node.has_method("pose"):
			node.call("pose", thing.get("move", "idle"), float(thing.get("share", 0.3)))
		_ink(holder, thing)
	for i: int in 3:
		await process_frame
	stage.get_texture().get_image().save_png(to + ".png")
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("glow_only", true)
	for i: int in 2:
		await process_frame
	stage.get_texture().get_image().save_png(to + ".glow.png")


func _make(thing: Dictionary) -> Node3D:
	if thing.has("kit"):
		for kit: String in KITS:
			for kind: String in ["gltf", "gltf.glb", "glb"]:
				var path: String = "res://kits/%s/%s.%s" % [kit, thing["kit"], kind]
				if ResourceLoader.exists(path):
					return (load(path) as PackedScene).instantiate()
		return null
	if thing.has("who"):
		var all: Dictionary = HeroSpecs.all()
		all.merge(EnemySpecs.all())
		var who: Dictionary = all[thing["who"]]
		return Beasts.make(who) if who.has("beast") else Person.make(who)
	if thing.has("prop"):
		return Props.make(thing["prop"])
	if thing.has("island"):
		return _island(thing)
	if thing.has("solid"):
		return _solid(thing)
	return null


## A mesh from triangles (every three points one), flat, each its color.
func _flat(points: PackedVector3Array, colors: PackedColorArray, glow: bool) -> Node3D:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i: int in range(0, points.size(), 3):
		var n: Vector3 = (points[i + 2] - points[i]).cross(points[i + 1] - points[i]).normalized()
		for k: int in 3:
			normals[i + k] = n
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.set_meta("made", true)
	node.set_meta("glow", glow)
	return node


func _solid(thing: Dictionary) -> Node3D:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for p: Array in thing["solid"]:
		points.append(Vector3(p[0], p[1], p[2]))
	for c: String in thing["colors"]:
		for k: int in 3:
			colors.append(Color(c))
	return _flat(points, colors, thing.get("glow", false))


## A floating island: a ragged top (a little uneven, `rise` high), a lip of
## earth, and rock tapering to a few points under it, `deep` down.
func _island(thing: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(thing.get("seed", 1))
	var radius: float = float(thing["island"])
	var deep: float = float(thing.get("deep", radius * 0.9))
	var rise: float = float(thing.get("rise", 0.0))
	var top := Color(thing.get("top", "c8b56a"))
	var side := Color(thing.get("side", "8a7a4a"))
	var dark := Color(thing.get("dark", "5e4f3a"))
	var sides: int = int(thing.get("sides", 26))
	var ragged: float = float(thing.get("ragged", 0.16))
	var long: Array = thing.get("long", [1.0, 1.0])
	var reach: Array[float] = []
	var bumps := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for s: int in sides:
		var t: float = TAU * s / sides
		reach.append(radius * (1.0 + ragged * (0.55 * sin(2.0 * t + bumps[0]) + 0.45 * sin(3.0 * t + bumps[1]) + 0.3 * sin(5.0 * t + bumps[2]) + rng.randf_range(-0.35, 0.35))))
	# Rings from the middle of the top out, over the lip, and down.
	var rings: Array = [[0.0, 0.0, top], [0.35, 0.0, top], [0.7, 0.0, top], [1.0, 0.0, top], [1.015, -0.055, top.darkened(0.12)], [0.95, -0.10, side], [0.86, -0.26, side.darkened(0.08)], [0.66, -0.50, dark], [0.40, -0.76, dark.darkened(0.08)], [0.10, -1.0, dark.darkened(0.16)]]
	var spots: Array = []
	for r: int in rings.size():
		var row: Array[Vector3] = []
		for s: int in sides:
			var t: float = TAU * s / sides
			var out_to: float = reach[s] * rings[r][0]
			var y: float = rings[r][1] * deep
			if r in [1, 2]:
				y += rng.randf_range(0.0, 1.0) * rise
				out_to *= rng.randf_range(0.9, 1.1)
			elif r >= 6:
				y += rng.randf_range(-0.10, 0.10) * deep
				out_to *= rng.randf_range(0.72, 1.2)
			elif r == 5:
				y += rng.randf_range(-0.04, 0.02) * deep
			row.append(Vector3(cos(t) * out_to * long[0], y, sin(t) * out_to * long[1]))
		spots.append(row)
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for r: int in rings.size() - 1:
		for s: int in sides:
			var n: int = (s + 1) % sides
			var a: Vector3 = spots[r][s]
			var b: Vector3 = spots[r][n]
			var c: Vector3 = spots[r + 1][s]
			var d: Vector3 = spots[r + 1][n]
			for face: Array in [[a, b, c], [b, d, c]]:
				points.append_array(PackedVector3Array(face))
				var own: Color = rings[r + 1][2]
				var stir: float = rng.randf_range(-0.03, 0.03) if r < 4 else rng.randf_range(-0.08, 0.08)
				own = own.lightened(stir) if stir > 0.0 else own.darkened(-stir)
				for k: int in 3:
					colors.append(own)
	return _flat(points, colors, false)


func _look(node: MeshInstance3D, thing: Dictionary) -> void:
	var look := ShaderMaterial.new()
	look.shader = _toon
	var glows: bool = node.get_meta("glow", false) or thing.get("glow", false)
	if node.has_meta("made"):
		look.set_shader_parameter("vertex_color", true)
	elif node.has_meta("atlas"):
		look.set_shader_parameter("albedo_tex", node.get_meta("atlas"))
	else:
		var own: BaseMaterial3D = node.mesh.surface_get_material(0) as BaseMaterial3D
		if own != null and own.albedo_texture != null:
			look.set_shader_parameter("albedo_tex", own.albedo_texture)
	look.set_shader_parameter("glow", 1.0 if glows else 0.0)
	_grade(look)
	if thing.has("tint"):
		look.set_shader_parameter("tint", Color(thing["tint"]))
	if node.has_meta("made") or thing.has("who") or thing.get("own_green", false):
		look.set_shader_parameter("grass_mix", 0.0)
	if node.has_meta("made") or thing.has("who") or thing.get("own_grey", false):
		look.set_shader_parameter("stone_mix", 0.0)
	node.material_override = look
	materials.append(look)
	if glows or thing.get("no_line", false):
		return
	var shell := MeshInstance3D.new()
	shell.mesh = _smoothed(node.mesh)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.set_meta("shell", true)
	var ink := ShaderMaterial.new()
	ink.shader = _line
	ink.set_shader_parameter("width", 0.0011 * float(spec.get("line", 1.0)))
	_grade(ink)
	shell.material_override = ink
	materials.append(ink)
	if node.skin != null:
		shell.skin = node.skin
		node.get_parent().add_child(shell)
		shell.skeleton = NodePath("..")
	else:
		node.add_child(shell)


func _grade(material: ShaderMaterial) -> void:
	for field: String in spec["grade"]:
		var value: Variant = spec["grade"][field]
		material.set_shader_parameter(field, Color(value) if value is String else value)


func _ink(holder: Node3D, thing: Dictionary) -> void:
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.visible and not mesh.has_meta("shell"):
			_look(mesh, thing)


static var _shells: Dictionary[Mesh, ArrayMesh] = {}


func _smoothed(mesh: Mesh) -> ArrayMesh:
	if _shells.has(mesh):
		return _shells[mesh]
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var sums: Dictionary[Vector3i, Vector3] = {}
		for i: int in verts.size():
			var key := Vector3i((verts[i] * 1000.0).round())
			sums[key] = sums.get(key, Vector3.ZERO) + normals[i]
		for i: int in verts.size():
			var sum: Vector3 = sums[Vector3i((verts[i] * 1000.0).round())]
			normals[i] = sum.normalized() if sum.length() > 0.01 else normals[i]
		var kept: Array = []
		kept.resize(Mesh.ARRAY_MAX)
		kept[Mesh.ARRAY_VERTEX] = verts
		kept[Mesh.ARRAY_NORMAL] = normals
		kept[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		kept[Mesh.ARRAY_BONES] = arrays[Mesh.ARRAY_BONES]
		kept[Mesh.ARRAY_WEIGHTS] = arrays[Mesh.ARRAY_WEIGHTS]
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept)
	_shells[mesh] = made
	return made
