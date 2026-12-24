class_name Props
extends RefCounted
## What heroes and enemies carry and wear that the kits don't have, made in
## code (Shapes). A prop is {"make": name} with its own settings, and any
## of "at" [x, y, z], "turn" [degrees], "size".

const INK_WOOD: String = "a8703c"
const IRON: String = "8a95a8"
const GOLD: String = "ffd66e"
const AQUA: String = "62f2df"
const EMBER: String = "ff9a3c"
const BONE: String = "f4ead0"


static func make(spec: Dictionary) -> Node3D:
	var made: Node3D = _make(spec)
	var holder := Node3D.new()
	holder.add_child(made)
	var at: Array = spec.get("at", [0, 0, 0])
	var turn: Array = spec.get("turn", [0, 0, 0])
	holder.position = Vector3(at[0], at[1], at[2])
	holder.rotation_degrees = Vector3(turn[0], turn[1], turn[2])
	var size: Variant = spec.get("size", 1.0)
	holder.scale = Vector3(size[0], size[1], size[2]) if size is Array else Vector3.ONE * float(size)
	if spec.has("spin"):
		holder.set_meta("spin", spec["spin"])
	return holder


static func _c(spec: Dictionary, field: String, otherwise: String) -> String:
	return spec.get(field, otherwise)


static func _make(s: Dictionary) -> Node3D:
	match String(s["make"]):
		"bow":
			var wood: String = _c(s, "color", INK_WOOD)
			var points: Array = []
			var radii: Array = []
			for i: int in 13:
				var t: float = i / 12.0 * 2.0 - 1.0
				points.append(Vector3(0, t * 0.92, 0.30 * (1.0 - t * t) - (0.10 if absf(t) > 0.9 else 0.0)))
				radii.append(lerpf(0.055, 0.022, absf(t)))
			var parts: Array = [Shapes.tube(points, radii, wood, 6)]
			parts.append(Shapes.tube([Vector3(0, -0.90, -0.08), Vector3(0, 0, -0.10), Vector3(0, 0.90, -0.08)], [0.010, 0.010, 0.010], _c(s, "string", BONE), 4, true))
			parts.append(Shapes.tube([Vector3(0, -0.12, 0.30), Vector3(0, 0.12, 0.30)], [0.068, 0.068], "5a3a20", 6))
			if s.has("glow"):
				for y: float in [-0.62, 0.62]:
					parts.append(Shapes.gem(Vector3(0, y, 0.24), 0.26, 0.055, s["glow"], true))
			if s.get("arrow", false):
				parts.append(Shapes.tube([Vector3(0, 0, -0.10), Vector3(0, 0, 0.72)], [0.018, 0.018], "d8c49a", 5))
				parts.append(Shapes.tube([Vector3(0, 0, 0.70), Vector3(0, 0, 0.92)], [0.065, 0.004], s.get("glow", "c8d0d8"), 4, s.has("glow")))
			return Shapes.group(parts)
		"lantern":
			var light: String = _c(s, "light", "ffe9a0")
			var frame: String = _c(s, "color", "7a5a2c")
			return Shapes.group([
				Shapes.ring(Vector3(0, 0.02, 0), 0.075, 0.016, frame, false, Vector3(PI / 2.0, 0, 0), 12),
				Shapes.tube([Vector3(0, -0.06, 0), Vector3(0, -0.16, 0)], [0.05, 0.19], frame, 6),
				Shapes.tube([Vector3(0, -0.16, 0), Vector3(0, -0.44, 0)], [0.15, 0.13], light, 6, true),
				Shapes.tube([Vector3(0, -0.43, 0), Vector3(0, -0.50, 0)], [0.18, 0.18], frame, 6),
				Shapes.tube([Vector3(0.14, -0.14, 0), Vector3(0.13, -0.46, 0)], [0.018, 0.018], frame, 4),
				Shapes.tube([Vector3(-0.14, -0.14, 0), Vector3(-0.13, -0.46, 0)], [0.018, 0.018], frame, 4),
			])
		"staff":
			var parts: Array = [Shapes.tube([Vector3(0, -0.52, 0), Vector3(0, 1.10, 0)], [0.045, 0.045], _c(s, "color", INK_WOOD), 6)]
			match _c(s, "top", "orb"):
				"orb":
					parts.append(Shapes.ball(Vector3(0, 1.25, 0), Vector3.ONE * 0.17, _c(s, "light", AQUA), true))
				"lantern":
					parts.append(Shapes.tube([Vector3(0, 1.08, 0), Vector3(0, 1.32, 0.08), Vector3(0, 1.36, 0.28), Vector3(0, 1.26, 0.40)], [0.045, 0.04, 0.035, 0.03], _c(s, "color", INK_WOOD), 6))
					parts.append(Shapes.group([_make({"make": "lantern", "light": _c(s, "light", "ffe9a0")})], Vector3(0, 1.20, 0.42), Vector3.ZERO, 1.05))
				"crook":
					parts.append(Shapes.tube([Vector3(0, 1.08, 0), Vector3(0, 1.38, 0.02), Vector3(0, 1.52, 0.18), Vector3(0, 1.42, 0.34), Vector3(0, 1.24, 0.26)], [0.045, 0.045, 0.042, 0.038, 0.02], _c(s, "light", GOLD), 6))
				"gem":
					parts.append(Shapes.gem(Vector3(0, 1.36, 0), 0.55, 0.13, _c(s, "light", AQUA), true))
					parts.append(Shapes.ring(Vector3(0, 1.16, 0), 0.10, 0.03, IRON, false, Vector3.ZERO, 10))
				"spear":
					parts.append(Shapes.slab([Vector2(-0.10, 1.08), Vector2(0.10, 1.08), Vector2(0.13, 1.22), Vector2(0, 1.62), Vector2(-0.13, 1.22)], 0.05, _c(s, "light", "c8d0d8"), s.get("bright", false)))
					parts.append(Shapes.tube([Vector3(0, 1.0, 0), Vector3(0, 1.1, 0)], [0.07, 0.07], _c(s, "trim", "a8323f"), 6))
				"fire":
					parts.append(Shapes.tube([Vector3(0, 1.05, 0), Vector3(0, 1.2, 0)], [0.05, 0.13], IRON, 6))
					parts.append(Shapes.group([_make({"make": "flame", "size_in": 0.9})], Vector3(0, 1.2, 0)))
				"skull":
					parts.append(Shapes.ball(Vector3(0, 1.22, 0), Vector3(0.15, 0.17, 0.17), BONE))
					parts.append(Shapes.ball(Vector3(0.06, 1.22, 0.13), Vector3.ONE * 0.04, _c(s, "light", AQUA), true))
					parts.append(Shapes.ball(Vector3(-0.06, 1.22, 0.13), Vector3.ONE * 0.04, _c(s, "light", AQUA), true))
			return Shapes.group(parts)
		"flame":
			var hot: String = _c(s, "core", "ffe08a")
			var body: String = _c(s, "color", EMBER)
			return Shapes.group([
				Shapes.tube([Vector3(0, -0.04, 0), Vector3(0, 0.08, 0), Vector3(0.02, 0.26, 0), Vector3(0.06, 0.52, 0)], [0.06, 0.16, 0.11, 0.004], body, 7, true),
				Shapes.tube([Vector3(0.09, 0.02, 0), Vector3(0.14, 0.18, 0), Vector3(0.20, 0.34, 0)], [0.06, 0.07, 0.004], body, 6, true),
				Shapes.tube([Vector3(-0.08, 0.02, 0), Vector3(-0.13, 0.16, 0), Vector3(-0.15, 0.30, 0)], [0.06, 0.06, 0.004], body, 6, true),
				Shapes.tube([Vector3(0, 0.0, 0.06), Vector3(0, 0.10, 0.10), Vector3(0.02, 0.28, 0.07)], [0.05, 0.09, 0.004], hot, 6, true),
			], Vector3.ZERO, Vector3.ZERO, float(s.get("size_in", 1.0)))
		"bell":
			var metal: String = _c(s, "color", "c9963f")
			var parts: Array = [
				Shapes.tube([Vector3(0, 0.02, 0), Vector3(0, 0.0, 0), Vector3(0, -0.10, 0), Vector3(0, -0.26, 0), Vector3(0, -0.34, 0)], [0.04, 0.10, 0.15, 0.18, 0.25], metal, 10),
				Shapes.ball(Vector3(0, -0.37, 0), Vector3.ONE * 0.06, "6b4a1c"),
			]
			if s.get("handle", true):
				parts.append(Shapes.tube([Vector3(0, 0.0, 0), Vector3(0, 0.30, 0)], [0.045, 0.045], "5a3a20", 6))
			if s.has("glow"):
				parts.append(Shapes.ring(Vector3(0, -0.24, 0), 0.19, 0.022, s["glow"], true))
			return Shapes.group(parts)
		"hammer":
			var head: String = _c(s, "color", "6c7686")
			var parts: Array = [
				Shapes.tube([Vector3(0, -0.45, 0), Vector3(0, 1.0, 0)], [0.05, 0.05], INK_WOOD, 6),
				Shapes.box(Vector3(0, 1.05, 0), Vector3(0.36, 0.36, 0.64), head),
			]
			if s.has("glow"):
				parts.append(Shapes.box(Vector3(0, 1.05, 0.33), Vector3(0.24, 0.24, 0.04), s["glow"], true))
				parts.append(Shapes.box(Vector3(0, 1.05, -0.33), Vector3(0.24, 0.24, 0.04), s["glow"], true))
				parts.append(Shapes.box(Vector3(0.19, 1.05, 0), Vector3(0.02, 0.10, 0.40), s["glow"], true))
				parts.append(Shapes.box(Vector3(-0.19, 1.05, 0), Vector3(0.02, 0.10, 0.40), s["glow"], true))
			return Shapes.group(parts)
		"banner":
			var cloth: String = _c(s, "color", "a8323f")
			var parts: Array = [
				Shapes.tube([Vector3(0, -0.6, 0), Vector3(0, 1.75, 0)], [0.035, 0.035], INK_WOOD, 6),
				Shapes.tube([Vector3(-0.05, 1.62, 0), Vector3(0.62, 1.62, 0)], [0.03, 0.03], INK_WOOD, 6),
				Shapes.slab([Vector2(0.04, 1.60), Vector2(0.58, 1.60), Vector2(0.58, 0.72), Vector2(0.44, 0.86), Vector2(0.31, 0.66), Vector2(0.18, 0.86), Vector2(0.04, 0.72)], 0.03, cloth),
				Shapes.slab([Vector2(0.31, 1.44), Vector2(0.42, 1.24), Vector2(0.31, 1.04), Vector2(0.20, 1.24)], 0.05, _c(s, "mark", GOLD), true),
			]
			return Shapes.group(parts)
		"slabcrest":
			return Shapes.group([Shapes.slab([Vector2(-0.34, 0.95), Vector2(-0.10, 1.32), Vector2(0.24, 1.36), Vector2(0.50, 1.10), Vector2(0.26, 1.18), Vector2(0.05, 1.06), Vector2(-0.18, 0.86)], 0.09, _c(s, "color", "c22a3a"))], Vector3.ZERO, Vector3(0, 90, 0))
		"quiver":
			var parts: Array = [Shapes.tube([Vector3(0, -0.34, 0), Vector3(0, 0.30, 0)], [0.10, 0.13], "6b4a2a", 8), Shapes.ring(Vector3(0, 0.27, 0), 0.13, 0.03, GOLD, false, Vector3.ZERO, 10)]
			for i: int in 4:
				var x: float = (i - 1.5) * 0.055
				parts.append(Shapes.tube([Vector3(x, 0.25, 0), Vector3(x * 1.4, 0.55, 0)], [0.014, 0.014], "d8c49a", 4))
				parts.append(Shapes.slab([Vector2(x * 1.4 - 0.035, 0.46), Vector2(x * 1.4 + 0.035, 0.46), Vector2(x * 1.4, 0.64)], 0.02, _c(s, "fletch", "f4ead0")))
			return Shapes.group(parts)
		"halo":
			return Shapes.ring(Vector3.ZERO, float(s.get("radius", 0.5)), float(s.get("thick", 0.035)), _c(s, "color", GOLD), true, Vector3.ZERO, 28)
		"crown":
			var parts: Array = [Shapes.ring(Vector3.ZERO, 0.42, 0.045, _c(s, "color", GOLD), s.get("bright", false), Vector3.ZERO, 20)]
			var points: int = int(s.get("points", 7))
			for i: int in points:
				var turn: float = TAU * i / points
				var tall: float = float(s.get("tall", 0.34)) * (1.0 if i % 2 == 0 else 0.7)
				var out := Vector3(cos(turn), 0, sin(turn))
				parts.append(Shapes.tube([out * 0.42, out * 0.47 + Vector3(0, tall, 0)], [0.075, 0.004], _c(s, "color", GOLD), 5, s.get("bright", false)))
			return Shapes.group(parts)
		"orbit":
			# Shards (or flames, coins, bells) hanging round the figure.
			var parts: Array = []
			var count: int = int(s.get("count", 5))
			for i: int in count:
				var turn: float = TAU * i / count
				var at := Vector3(cos(turn), 0.12 * (1 if i % 2 == 0 else -1), sin(turn)) * float(s.get("radius", 0.95))
				match _c(s, "of", "gem"):
					"gem":
						parts.append(Shapes.gem(at, 0.36, 0.07, _c(s, "color", AQUA), true, Vector3(10, 0, 14)))
					"coin":
						parts.append(Shapes.ring(at, 0.07, 0.05, _c(s, "color", GOLD), false, Vector3(PI / 2.0, turn, 0), 12))
					"flame":
						parts.append(Shapes.group([_make({"make": "flame", "size_in": 0.55, "color": _c(s, "color", EMBER)})], at))
					"drop":
						parts.append(Shapes.tube([at + Vector3(0, -0.09, 0), at + Vector3(0, -0.02, 0), at + Vector3(0, 0.16, 0)], [0.03, 0.075, 0.004], _c(s, "color", "d1303f"), 7, true))
					"leaf":
						parts.append(Shapes.group([Shapes.slab([Vector2(0, -0.14), Vector2(0.07, 0), Vector2(0, 0.16), Vector2(-0.07, 0)], 0.02, _c(s, "color", "8fbf5a"))], at, Vector3(20, rad_to_deg(turn), 30)))
					"bell":
						parts.append(Shapes.group([_make({"make": "bell", "handle": false, "color": _c(s, "color", "c9963f")})], at, Vector3.ZERO, 0.6))
					"plate":
						parts.append(Shapes.group([Shapes.slab([Vector2(-0.13, 0.2), Vector2(0.13, 0.2), Vector2(0.13, -0.06), Vector2(0, -0.24), Vector2(-0.13, -0.06)], 0.05, _c(s, "color", GOLD), s.get("bright", false))], at, Vector3(0, -rad_to_deg(turn) + 90, 0)))
					"blade":
						parts.append(Shapes.group([Shapes.slab([Vector2(-0.05, -0.2), Vector2(0.05, -0.2), Vector2(0.06, 0.08), Vector2(0, 0.28), Vector2(-0.06, 0.08)], 0.03, _c(s, "color", "c8d0d8"), s.get("bright", false))], at, Vector3(0, -rad_to_deg(turn), 180)))
			return Shapes.group(parts)
		"chains":
			# Links wound round a forearm (along x, as the arm bones run in T).
			var parts: Array = []
			for i: int in int(s.get("count", 4)):
				parts.append(Shapes.ring(Vector3(0, 0.05 + i * 0.075, 0), 0.165, 0.034, _c(s, "color", IRON), false, Vector3(0.22 * (1 if i % 2 == 0 else -1), 0, 0.1), 12))
			return Shapes.group(parts)
		"chain":
			# A hanging length of links, from the hand down.
			var parts: Array = []
			var count: int = int(s.get("count", 6))
			for i: int in count:
				parts.append(Shapes.ring(Vector3(0, -0.13 * i, 0), 0.075, 0.026, _c(s, "color", IRON), false, Vector3(PI / 2.0, PI / 2.0 * (i % 2), 0), 10))
			if s.get("hook", true):
				parts.append(Shapes.tube([Vector3(0, -0.13 * count, 0), Vector3(0, -0.13 * count - 0.16, 0), Vector3(0.12, -0.13 * count - 0.28, 0), Vector3(0.24, -0.13 * count - 0.14, 0)], [0.05, 0.05, 0.045, 0.004], _c(s, "color", IRON), 6))
			if s.get("weight", false):
				parts.append(Shapes.ball(Vector3(0, -0.13 * count - 0.12, 0), Vector3.ONE * 0.2, _c(s, "color", IRON)))
			return Shapes.group(parts)
		"spikes":
			var parts: Array = []
			for i: int in int(s.get("count", 5)):
				var turn: float = deg_to_rad(float(s.get("from", -70)) + float(s.get("span", 140)) * i / maxf(int(s.get("count", 5)) - 1, 1))
				var out := Vector3(sin(turn), cos(turn), 0)
				parts.append(Shapes.tube([out * 0.05, out * float(s.get("long", 0.36))], [float(s.get("wide", 0.08)), 0.004], _c(s, "color", IRON), 5, s.get("bright", false)))
			return Shapes.group(parts)
		"wings":
			var parts: Array = []
			for side: float in [-1.0, 1.0]:
				var feathers: Array = []
				for i: int in 4:
					var long: float = 1.05 - i * 0.18
					feathers.append(Shapes.group([Shapes.slab([Vector2(0, -0.06), Vector2(long * 0.7, -0.09), Vector2(long, 0.0), Vector2(long * 0.7, 0.07), Vector2(0, 0.06)], 0.025, _c(s, "color", AQUA), s.get("bright", true))], Vector3(0, -i * 0.12, 0), Vector3(0, 0, 38 - i * 24)))
				var wing: Node3D = Shapes.group(feathers, Vector3(side * 0.12, 0, 0), Vector3(0, 25 if side > 0 else 155, 0))
				parts.append(wing)
			return Shapes.group(parts)
		"goggles":
			return Shapes.group([
				Shapes.ring(Vector3(-0.17, 0, 0), 0.125, 0.034, _c(s, "color", "c9963f"), false, Vector3(PI / 2.0, 0, 0), 14),
				Shapes.ring(Vector3(0.17, 0, 0), 0.125, 0.034, _c(s, "color", "c9963f"), false, Vector3(PI / 2.0, 0, 0), 14),
				Shapes.ball(Vector3(-0.17, 0, 0), Vector3(0.11, 0.11, 0.03), _c(s, "glass", "9fe8d8"), true),
				Shapes.ball(Vector3(0.17, 0, 0), Vector3(0.11, 0.11, 0.03), _c(s, "glass", "9fe8d8"), true),
			])
		"strap":
			return Shapes.ring(Vector3.ZERO, float(s.get("radius", 0.5)), float(s.get("thick", 0.035)), _c(s, "color", "5a3a20"), false, Vector3.ZERO, 22)
		"vial":
			var liquid: String = _c(s, "color", "7ed14f")
			return Shapes.group([
				Shapes.ball(Vector3(0, 0, 0), Vector3(0.15, 0.15, 0.15), liquid, s.get("bright", true)),
				Shapes.tube([Vector3(0, 0.10, 0), Vector3(0, 0.27, 0)], [0.055, 0.05], "dff2ee", 7),
				Shapes.tube([Vector3(0, 0.26, 0), Vector3(0, 0.33, 0)], [0.06, 0.055], "8a5a30", 6),
			])
		"pack":
			var cloth: String = _c(s, "color", "8a6a3c")
			var parts: Array = [
				Shapes.ball(Vector3(0, 0, 0), Vector3(0.46, 0.52, 0.34), cloth),
				Shapes.box(Vector3(0, -0.02, -0.33), Vector3(0.30, 0.24, 0.08), "6b4a2a"),
				Shapes.tube([Vector3(-0.48, 0.40, 0), Vector3(0.48, 0.40, 0)], [0.13, 0.13], _c(s, "roll", "a8323f"), 8),
				Shapes.ring(Vector3(0.40, -0.20, -0.10), 0.13, 0.03, IRON, false, Vector3(PI / 2.0, 0.8, 0), 12),
			]
			if s.get("gold", false):
				for i: int in 7:
					parts.append(Shapes.ring(Vector3(-0.27 + i * 0.09, 0.50 + 0.05 * (i % 3), 0.02 * (i % 2)), 0.06, 0.045, GOLD, false, Vector3(1.2 + i * 0.3, i, 0), 10))
			return Shapes.group(parts)
		"sling":
			return Shapes.group([
				Shapes.tube([Vector3(0, 0, 0), Vector3(0.05, -0.22, 0), Vector3(0, -0.44, 0)], [0.018, 0.018, 0.018], "5a3a20", 5),
				Shapes.tube([Vector3(0, 0, 0), Vector3(-0.05, -0.22, 0), Vector3(0, -0.44, 0)], [0.018, 0.018, 0.018], "5a3a20", 5),
				Shapes.ball(Vector3(0, -0.50, 0), Vector3.ONE * 0.12, _c(s, "stone", "9aa2ac")),
			])
		"coin":
			return Shapes.group([
				Shapes.tube([Vector3(0, 0, -0.03), Vector3(0, 0, 0.03)], [0.20, 0.20], GOLD, 14),
				Shapes.gem(Vector3(0, 0, 0.04), 0.2, 0.05, "c9963f"),
			])
		"mirror":
			return Shapes.group([
				Shapes.tube([Vector3(0, -0.30, 0), Vector3(0, 0.14, 0)], [0.04, 0.04], _c(s, "color", "c8d0d8"), 6),
				Shapes.ball(Vector3(0, 0.42, 0), Vector3(0.24, 0.31, 0.045), _c(s, "color", "c8d0d8")),
				Shapes.ball(Vector3(0, 0.42, 0.02), Vector3(0.18, 0.25, 0.045), _c(s, "glass", "c9f4ee"), true),
			])
		"mask":
			return Shapes.tube([Vector3(0, -0.12, 0), Vector3(0, 0.12, 0)], [0.40, 0.475], _c(s, "color", "2a2438"), 14, false, Vector2(1.0, 1.0))
		"horns":
			var parts: Array = []
			for side: float in [-1.0, 1.0]:
				parts.append(Shapes.tube([Vector3(side * 0.30, 0, 0), Vector3(side * 0.52, 0.12, 0), Vector3(side * 0.62, 0.36, 0.04), Vector3(side * 0.54, 0.60, 0.10)], [0.11, 0.09, 0.06, 0.004], _c(s, "color", BONE), 7, s.get("bright", false)))
			return Shapes.group(parts)
		"antlers":
			var parts: Array = []
			for side: float in [-1.0, 1.0]:
				parts.append(Shapes.tube([Vector3(side * 0.16, 0, 0), Vector3(side * 0.34, 0.26, -0.04), Vector3(side * 0.42, 0.58, 0)], [0.055, 0.045, 0.006], _c(s, "color", BONE), 6))
				parts.append(Shapes.tube([Vector3(side * 0.32, 0.22, -0.03), Vector3(side * 0.56, 0.36, 0.04)], [0.04, 0.005], _c(s, "color", BONE), 6))
				parts.append(Shapes.tube([Vector3(side * 0.38, 0.40, -0.01), Vector3(side * 0.24, 0.58, 0.06)], [0.035, 0.005], _c(s, "color", BONE), 6))
			return Shapes.group(parts)
		"seal":
			return Shapes.group([
				Shapes.tube([Vector3(0, 0, -0.03), Vector3(0, 0, 0.03)], [0.17, 0.17], _c(s, "color", GOLD), 12),
				Shapes.gem(Vector3(0, 0, 0.04), 0.24, 0.06, _c(s, "light", AQUA), true),
			])
		"cloth":
			# A hanging strip (a stole, an apron): width, and long.
			var w: float = float(s.get("wide", 0.3)) / 2.0
			var h: float = float(s.get("long", 0.6))
			return Shapes.slab([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 1.15, -h), Vector2(-w * 1.15, -h)], 0.035, _c(s, "color", BONE))
		"gem":
			return Shapes.gem(Vector3.ZERO, float(s.get("tall", 0.5)), float(s.get("wide", 0.1)), _c(s, "color", AQUA), s.get("bright", true))
		"ball":
			return Shapes.ball(Vector3.ZERO, Vector3.ONE * float(s.get("radius", 0.2)), _c(s, "color", IRON), s.get("bright", false))
		"cone":
			return Shapes.tube([Vector3.ZERO, Vector3(0, float(s.get("tall", 0.4)), 0)], [float(s.get("wide", 0.12)), 0.004], _c(s, "color", IRON), int(s.get("sides", 6)), s.get("bright", false))
		"claws":
			var parts: Array = []
			for i: int in 3:
				parts.append(Shapes.tube([Vector3((i - 1) * 0.07, 0, 0), Vector3((i - 1) * 0.09, 0.16, 0.03), Vector3((i - 1) * 0.08, 0.36, -0.02)], [0.035, 0.03, 0.003], _c(s, "color", "d1303f"), 5, s.get("bright", false)))
			return Shapes.group(parts)
		"strings":
			var parts: Array = []
			for i: int in 5:
				var x: float = (i - 2) * 0.10
				parts.append(Shapes.tube([Vector3(x * 0.3, 0, 0), Vector3(x, -0.55, 0.05 * (i % 2))], [0.010, 0.010], _c(s, "color", AQUA), 4, true))
				parts.append(Shapes.ball(Vector3(x, -0.58, 0.05 * (i % 2)), Vector3.ONE * 0.035, _c(s, "color", AQUA), true))
			parts.append(Shapes.box(Vector3.ZERO, Vector3(0.44, 0.05, 0.06), INK_WOOD))
			parts.append(Shapes.box(Vector3.ZERO, Vector3(0.06, 0.05, 0.34), INK_WOOD))
			return Shapes.group(parts)
		"cord":
			var points: Array = []
			var radii: Array = []
			for i: int in 15:
				var t: float = i / 14.0
				points.append(Vector3(sin(t * 7.0) * 0.13, -t * 0.85, cos(t * 5.0) * 0.08))
				radii.append(0.022)
			return Shapes.tube(points, radii, _c(s, "color", AQUA), 5, s.get("bright", true))
		"censer":
			return Shapes.group([
				_make({"make": "chain", "count": 4, "hook": false, "color": GOLD}),
				Shapes.ball(Vector3(0, -0.62, 0), Vector3.ONE * 0.16, "c9963f"),
				Shapes.ring(Vector3(0, -0.62, 0), 0.16, 0.022, _c(s, "light", AQUA), true),
			])
		"tower_shield":
			var parts: Array = [
				Shapes.slab([Vector2(-0.44, 0.78), Vector2(0, 0.92), Vector2(0.44, 0.78), Vector2(0.44, -0.62), Vector2(0, -0.90), Vector2(-0.44, -0.62)], 0.11, _c(s, "color", IRON)),
				Shapes.slab([Vector2(-0.28, 0.62), Vector2(0, 0.72), Vector2(0.28, 0.62), Vector2(0.28, -0.52), Vector2(0, -0.72), Vector2(-0.28, -0.52)], 0.16, _c(s, "face", "a8323f")),
				Shapes.gem(Vector3(0, 0.08, 0.09), 0.62, 0.12, _c(s, "glow", EMBER), true),
			]
			return Shapes.group(parts)
		"shell":
			# Stacked plates down the back or a shoulder.
			var parts: Array = []
			for i: int in int(s.get("count", 3)):
				parts.append(Shapes.ball(Vector3(0, -i * 0.12, 0), Vector3(0.24 - i * 0.03, 0.10, 0.22 - i * 0.02), _c(s, "color", IRON), false, 9, 5))
			return Shapes.group(parts)
	push_error("No prop %s" % s["make"])
	return Node3D.new()
