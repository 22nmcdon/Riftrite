class_name Ink
extends RefCounted
## Puts the studio's look on a figure: the toon shade on every mesh, and an
## ink outline (a second mesh, its normals averaged where corners meet so
## the line never tears) on every mesh that doesn't glow.

static var _toon: Shader = null
static var _ink: Shader = null


static func apply(root: Node, line: float = 1.0) -> void:
	if _toon == null:
		_toon = load("res://toon.gdshader")
		_ink = load("res://ink.gdshader")
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.has_meta("inked") or not mesh.visible:
			continue
		mesh.set_meta("inked", true)
		var look := ShaderMaterial.new()
		look.shader = _toon
		if mesh.has_meta("made"):
			look.set_shader_parameter("vertex_color", true)
		else:
			look.set_shader_parameter("albedo_tex", mesh.get_meta("atlas"))
		look.set_shader_parameter("glow", 1.0 if mesh.get_meta("glow", false) else 0.0)
		mesh.material_override = look
		if not mesh.get_meta("glow", false):
			_outline(mesh, line)


static func _outline(mesh: MeshInstance3D, line: float) -> void:
	var made := ArrayMesh.new()
	for surface: int in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var sums: Dictionary[Vector3i, Vector3] = {}
		for i: int in verts.size():
			var key := Vector3i((verts[i] * 2000.0).round())
			sums[key] = sums.get(key, Vector3.ZERO) + normals[i]
		for i: int in verts.size():
			var sum: Vector3 = sums[Vector3i((verts[i] * 2000.0).round())]
			normals[i] = sum.normalized() if sum.length() > 0.01 else normals[i]
		var kept: Array = []
		kept.resize(Mesh.ARRAY_MAX)
		kept[Mesh.ARRAY_VERTEX] = verts
		kept[Mesh.ARRAY_NORMAL] = normals
		kept[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		kept[Mesh.ARRAY_BONES] = arrays[Mesh.ARRAY_BONES]
		kept[Mesh.ARRAY_WEIGHTS] = arrays[Mesh.ARRAY_WEIGHTS]
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept)
	var shell := MeshInstance3D.new()
	shell.mesh = made
	shell.set_meta("inked", true)
	var look := ShaderMaterial.new()
	look.shader = _ink
	# The line's width is the figure's, whatever a piece is scaled to.
	var grown: float = 1.0
	var at: Node = mesh
	while at is Node3D and not at is Skeleton3D and not at.has_meta("figure"):
		var s: Vector3 = (at as Node3D).scale.abs()
		grown *= pow(maxf(s.x * s.y * s.z, 0.000001), 1.0 / 3.0)
		at = at.get_parent()
	look.set_shader_parameter("width", 0.021 * line / grown)
	shell.material_override = look
	if mesh.skin != null:
		shell.skin = mesh.skin
		mesh.get_parent().add_child(shell)
		shell.skeleton = NodePath("..")
	else:
		mesh.add_child(shell)
