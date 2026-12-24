class_name Shapes
extends RefCounted
## Low-poly pieces made in code, shaded like the kits' own models: what the
## free kits don't have (a bow, a bell, every beast). Each returns a node
## with its mesh; `glow` skips the shading and the ink line.


static func _mesh(verts: PackedVector3Array, faces: PackedInt32Array, colors: PackedColorArray, glow: bool) -> Node3D:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i: int in range(0, faces.size(), 3):
		var a: Vector3 = verts[faces[i]]
		var n: Vector3 = (verts[faces[i + 2]] - a).cross(verts[faces[i + 1]] - a)
		for k: int in 3:
			normals[faces[i + k]] += n
	for i: int in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 0.0 else Vector3.UP
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.set_meta("made", true)
	node.set_meta("glow", glow)
	return node


## A tube through `points` with a radius at each (a limb, a horn, a tail, a
## bow; a ball, with a round run of radii). `flat` squashes it across.
static func tube(points: Array, radii: Array, color: Variant, sides: int = 8, glow: bool = false, flat: Vector2 = Vector2.ONE) -> Node3D:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	var up: Vector3 = Vector3.UP
	var tint: Color = Color(color) if not color is Array else Color.WHITE
	for i: int in points.size():
		var along: Vector3 = ((points[mini(i + 1, points.size() - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		if absf(along.dot(up)) > 0.95:
			up = Vector3.FORWARD if absf(along.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
		var side: Vector3 = along.cross(up).normalized()
		var over: Vector3 = side.cross(along).normalized()
		var c: Color = Color(color[mini(i, (color as Array).size() - 1)]) if color is Array else tint
		for s: int in sides:
			var turn: float = TAU * s / sides
			verts.append((points[i] as Vector3) + (side * cos(turn) * flat.x + over * sin(turn) * flat.y) * float(radii[i]))
			colors.append(c)
		up = over
	for i: int in points.size() - 1:
		for s: int in sides:
			var a: int = i * sides + s
			var b: int = i * sides + (s + 1) % sides
			faces.append_array([a, b, a + sides, b, b + sides, a + sides])
	for cap: int in [0, points.size() - 1]:
		var middle: int = verts.size()
		verts.append(points[cap])
		colors.append(colors[cap * sides])
		for s: int in sides:
			var a: int = cap * sides + s
			var b: int = cap * sides + (s + 1) % sides
			faces.append_array([middle, b, a] if cap == 0 else [middle, a, b])
	return _mesh(verts, faces, colors, glow)


## A ball (or egg), `size` its half-extents.
static func ball(at: Vector3, size: Vector3, color: Variant, glow: bool = false, sides: int = 10, rings: int = 7) -> Node3D:
	var points: Array = []
	var radii: Array = []
	for i: int in rings + 1:
		var turn: float = PI * i / rings
		points.append(Vector3(0, -cos(turn), 0))
		radii.append(maxf(sin(turn), 0.02))
	var node: Node3D = tube(points, radii, color, sides, glow)
	node.scale = size
	node.position = at
	return node


## A flat shape (points in x, y) with thickness: a blade, a wing, a banner.
static func slab(outline: Array, depth: float, color: Variant, glow: bool = false) -> Node3D:
	var flat := PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(flat):
		flat.reverse()
	var inside: PackedInt32Array = Geometry2D.triangulate_polygon(flat)
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	var count: int = flat.size()
	for z: float in [depth / 2.0, -depth / 2.0]:
		for p: Vector2 in flat:
			verts.append(Vector3(p.x, p.y, z))
			colors.append(Color(color))
	for i: int in range(0, inside.size(), 3):
		faces.append_array([inside[i], inside[i + 2], inside[i + 1]])
		faces.append_array([inside[i] + count, inside[i + 1] + count, inside[i + 2] + count])
	# The rim, with its own corners so the faces stay flat.
	for i: int in count:
		var next: int = (i + 1) % count
		var start: int = verts.size()
		for p: Vector3 in [verts[i], verts[next], verts[next + count], verts[i + count]]:
			verts.append(p)
			colors.append(Color(color).darkened(0.12))
		faces.append_array([start, start + 1, start + 2, start, start + 2, start + 3])
	return _mesh(verts, faces, colors, glow)


static func box(at: Vector3, size: Vector3, color: Variant, glow: bool = false) -> Node3D:
	var node: Node3D = slab([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)], 1.0, color, glow)
	node.scale = size
	node.position = at
	return node


## A ring (a halo, a chain's link) round `axis`.
static func ring(at: Vector3, radius: float, thick: float, color: Variant, glow: bool = false, tilt: Vector3 = Vector3.ZERO, steps: int = 20) -> Node3D:
	var points: Array = []
	var radii: Array = []
	for i: int in steps + 1:
		var turn: float = TAU * i / steps
		points.append(Vector3(cos(turn) * radius, 0, sin(turn) * radius))
		radii.append(thick)
	var node: Node3D = tube(points, radii, color, 6, glow)
	node.position = at
	node.rotation = tilt
	return node


## Nodes in one holder, moved and turned (degrees) together.
static func group(parts: Array, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO, size: float = 1.0) -> Node3D:
	var holder := Node3D.new()
	for part: Node3D in parts:
		holder.add_child(part)
	holder.position = at
	holder.rotation_degrees = turn
	holder.scale = Vector3.ONE * size
	return holder


## A crystal: a long eight-sided gem.
static func gem(at: Vector3, height: float, width: float, color: Variant, glow: bool = false, turn: Vector3 = Vector3.ZERO) -> Node3D:
	var node: Node3D = tube([Vector3(0, -height * 0.5, 0), Vector3(0, -height * 0.12, 0), Vector3(0, height * 0.18, 0), Vector3(0, height * 0.5, 0)], [0.004, width, width * 0.86, 0.004], color, 5, glow)
	node.position = at
	node.rotation_degrees = turn
	return node
