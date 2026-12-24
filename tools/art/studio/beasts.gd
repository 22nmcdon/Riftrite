class_name Beasts
extends Node3D
## The creatures the free kits don't have, made from Shapes on a few simple
## bodies, each with its own way to move: four-legged ("hound"), "moth",
## "snake", "mite", "totem", "shards", "spirit", and the bosses' own. A spec:
##   beast    the body plan
##   colors   named colors the plan uses ("skin", "belly", "glow", ...)
##   size     1.0
##   and the plan's own fields (see each _plan).
## pose(move, share) moves the joints for the game's six moves.

var spec: Dictionary
var plan: String
## Named joints (Node3D) the poses turn.
var joints: Dictionary[String, Node3D] = {}
var rest: Dictionary[String, Transform3D] = {}


static func make(made_of: Dictionary) -> Beasts:
	var beast := Beasts.new()
	beast.set_meta("figure", true)
	beast.spec = made_of
	beast.plan = made_of["beast"]
	beast.call("_" + beast.plan)
	for joint: String in beast.joints:
		beast.rest[joint] = beast.joints[joint].transform
	beast.scale = Vector3.ONE * float(made_of.get("size", 1.0))
	return beast


func _c(part: String, otherwise: String = "56407e") -> String:
	return (spec.get("colors", {}) as Dictionary).get(part, otherwise)


func _dark(part: String, by: float = 0.3, otherwise: String = "56407e") -> String:
	return Color(_c(part, otherwise)).darkened(by).to_html(false)


func _joint(joint: String, at: Vector3, parent: String = "") -> Node3D:
	var node := Node3D.new()
	node.position = at
	(joints[parent] if not parent.is_empty() else self as Node3D).add_child(node)
	joints[joint] = node
	return node


func _eyes(parent: Node3D, at: Vector3, size: float = 0.05, apart: float = -1.0) -> void:
	var x: float = at.x if apart < 0.0 else apart
	for side: float in [-1.0, 1.0]:
		parent.add_child(Shapes.ball(Vector3(side * x, at.y, at.z), Vector3(size, size * 1.15, size * 0.6), _c("glow", "62f2df"), true))


# --- four legs: hounds, pups, goats ----------------------------------------------------

## head: "wolf" or "ram"; spines: how many down the back; mane, bulk.
func _hound() -> void:
	var bulk: float = float(spec.get("bulk", 1.0))
	var body: Node3D = _joint("body", Vector3(0, 0.72, 0))
	var skin: String = _c("skin")
	var under: String = _c("belly", _dark("skin", 0.25))
	body.add_child(Shapes.tube([Vector3(0, 0.02, -0.62), Vector3(0, 0.05, -0.45), Vector3(0, 0.02, -0.05), Vector3(0, 0.10, 0.32), Vector3(0, 0.16, 0.55)], [0.14 * bulk, 0.24 * bulk, 0.22 * bulk, 0.31 * bulk, 0.20 * bulk], skin, 9))
	body.add_child(Shapes.ball(Vector3(0, -0.08, 0.30), Vector3(0.25, 0.22, 0.26) * bulk, under))
	var neck: Node3D = _joint("head", Vector3(0, 0.24, 0.52), "body")
	neck.add_child(Shapes.tube([Vector3(0, -0.12, -0.12), Vector3(0, 0.14, 0.10)], [0.22 * bulk, 0.19], skin, 8))
	if spec.get("head", "wolf") == "ram":
		neck.add_child(Shapes.tube([Vector3(0, 0.26, -0.04), Vector3(0, 0.22, 0.14), Vector3(0, 0.08, 0.36), Vector3(0, 0.0, 0.50)], [0.16, 0.22, 0.15, 0.10], skin, 8))
		neck.add_child(Shapes.ball(Vector3(0, -0.02, 0.48), Vector3(0.11, 0.09, 0.08), under))
		neck.add_child(Shapes.tube([Vector3(0, -0.06, 0.36), Vector3(0, -0.30, 0.38)], [0.08, 0.005], under, 6))
		for side: float in [-1.0, 1.0]:
			var points: Array = []
			var radii: Array = []
			for i: int in 9:
				var turn: float = i / 8.0 * 4.6
				points.append(Vector3(side * (0.13 + i * 0.035), 0.30 + sin(turn + 0.5) * 0.24, 0.02 - cos(turn + 0.5) * 0.24))
				radii.append(lerpf(0.105, 0.015, i / 8.0))
			neck.add_child(Shapes.tube(points, radii, _c("horn", "d8cba0"), 7))
			neck.add_child(Shapes.tube([Vector3(side * 0.18, 0.18, 0.06), Vector3(side * 0.40, 0.12, 0.02)], [0.06, 0.01], skin, 5))
		_eyes(neck, Vector3(0.17, 0.22, 0.24), 0.045)
	else:
		neck.add_child(Shapes.ball(Vector3(0, 0.22, 0.14), Vector3(0.24, 0.22, 0.24), skin))
		neck.add_child(Shapes.tube([Vector3(0, 0.18, 0.26), Vector3(0, 0.15, 0.46), Vector3(0, 0.14, 0.60)], [0.16, 0.115, 0.075], skin, 7))
		neck.add_child(Shapes.ball(Vector3(0, 0.18, 0.61), Vector3(0.06, 0.05, 0.05), "1a1024"))
		var jaw: Node3D = _joint("jaw", Vector3(0, 0.10, 0.22), "head")
		jaw.add_child(Shapes.tube([Vector3(0, -0.02, 0), Vector3(0, -0.04, 0.30)], [0.10, 0.05], under, 6))
		for side: float in [-1.0, 1.0]:
			jaw.add_child(Shapes.tube([Vector3(side * 0.05, 0.0, 0.26), Vector3(side * 0.05, 0.10, 0.27)], [0.022, 0.002], "f4ead0", 4))
			neck.add_child(Shapes.tube([Vector3(side * 0.13, 0.36, 0.10), Vector3(side * 0.21, 0.62, 0.02)], [0.095, 0.004], skin, 5, false, Vector2(1.0, 0.6)))
		_eyes(neck, Vector3(0.125, 0.27, 0.33), 0.055)
	for i: int in int(spec.get("spines", 0)):
		var t: float = i / maxf(int(spec["spines"]) - 1, 1)
		var tall: float = float(spec.get("spine", 0.34)) * (0.6 + 0.8 * sin(PI * (0.25 + t * 0.6)))
		body.add_child(Shapes.gem(Vector3(0, 0.30 + 0.05 * t + tall * 0.25, -0.50 + t * 0.95), tall * 1.4, 0.065, _c("spine", _c("glow", "62f2df")), spec.get("bright", true), Vector3(-28, 0, 0)))
	if spec.has("mane"):
		for i: int in 9:
			var turn: float = -1.9 + 3.8 * i / 8.0
			neck.add_child(Shapes.tube([Vector3(sin(turn) * 0.16, 0.10 + cos(turn) * 0.16, -0.08), Vector3(sin(turn) * 0.42, 0.10 + cos(turn) * 0.42, -0.24)], [0.10, 0.004], spec["mane"], 5, spec.get("mane_glows", false)))
	if spec.has("plates"):
		for i: int in 4:
			body.add_child(Shapes.box(Vector3((-0.12 if i % 2 == 0 else 0.13) * bulk, 0.24 * bulk + 0.03 * i, -0.42 + i * 0.24), Vector3(0.26, 0.14, 0.26) * bulk, spec["plates"]))
	if spec.get("standing_stones", false):
		for i: int in 3:
			body.add_child(Shapes.group([Shapes.box(Vector3(0, 0.22, 0), Vector3(0.20, 0.5 - i * 0.08, 0.14), _c("stone", "8a93a0"))], Vector3((i - 1) * 0.17, 0.20 * bulk, -0.32 + i * 0.26), Vector3(-12, 20 * i, (1 - i) * 14)))
	var legs: Array = [["fl", 0.17, 0.36], ["fr", -0.17, 0.36], ["bl", 0.15, -0.42], ["br", -0.15, -0.42]]
	for leg: Array in legs:
		var hip: Node3D = _joint(leg[0], Vector3(leg[1] * bulk, 0.0, leg[2]), "body")
		var front: bool = String(leg[0]).begins_with("f")
		hip.add_child(Shapes.tube([Vector3(0, 0.08, 0), Vector3(0, -0.24, 0.03 if front else -0.07), Vector3(0, -0.46, -0.02 if front else -0.02), Vector3(0, -0.64, 0.0)], [0.14 * bulk, 0.105 * bulk, 0.07 * bulk, 0.075 * bulk], skin, 7))
		hip.add_child(Shapes.ball(Vector3(0, -0.66, 0.05), Vector3(0.095, 0.065, 0.13) * bulk, _c("paw", under)))
	var tail: Node3D = _joint("tail", Vector3(0, 0.08, -0.60), "body")
	if spec.get("head", "wolf") == "ram":
		tail.add_child(Shapes.tube([Vector3.ZERO, Vector3(0, 0.05, -0.18)], [0.09, 0.02], under, 6))
	else:
		tail.add_child(Shapes.tube([Vector3.ZERO, Vector3(0, 0.08, -0.26), Vector3(0, 0.26, -0.48), Vector3(0, 0.46, -0.52)], [0.075, 0.095, 0.075, 0.005], _c("tail", skin), 7))
	if spec.has("flames"):
		tail.add_child(Shapes.group([Props.make({"make": "flame", "color": spec["flames"], "size": 0.9})], Vector3(0, 0.42, -0.5)))
		body.add_child(Shapes.group([Props.make({"make": "flame", "color": spec["flames"], "size": 1.0})], Vector3(0, 0.26, 0.1), Vector3(-25, 0, 0)))
		body.add_child(Shapes.group([Props.make({"make": "flame", "color": spec["flames"], "size": 0.8})], Vector3(0, 0.22, -0.25), Vector3(-25, 0, 0)))


# --- wings: moths -----------------------------------------------------------------------

func _moth() -> void:
	var body: Node3D = _joint("body", Vector3(0, 1.5, 0))
	body.add_child(Shapes.tube([Vector3(0, -0.50, -0.12), Vector3(0, -0.25, -0.05), Vector3(0, 0.05, 0), Vector3(0, 0.22, 0.04)], [0.05, 0.15, 0.19, 0.14], [_c("belly", "ff9a3c"), _c("belly", "ff9a3c"), _c("skin"), _c("skin")], 8))
	body.add_child(Shapes.ball(Vector3(0, 0.34, 0.08), Vector3(0.18, 0.17, 0.17), _c("skin")))
	body.add_child(Shapes.ring(Vector3(0, 0.20, 0.03), 0.17, 0.07, _c("fluff", "d8cba0"), false, Vector3.ZERO, 12))
	_eyes(body, Vector3(0.10, 0.36, 0.20), 0.07)
	for side: float in [-1.0, 1.0]:
		body.add_child(Shapes.tube([Vector3(side * 0.06, 0.48, 0.10), Vector3(side * 0.18, 0.72, 0.16), Vector3(side * 0.34, 0.80, 0.22)], [0.022, 0.02, 0.045], _c("fluff", "d8cba0"), 5))
		var wing: Node3D = _joint("wing_l" if side < 0 else "wing_r", Vector3(side * 0.10, 0.10, -0.02), "body")
		var upper: Array = [Vector2(0, 0.0), Vector2(0.30, 0.42), Vector2(0.78, 0.66), Vector2(0.98, 0.44), Vector2(0.90, 0.10), Vector2(0.50, -0.08)]
		var lower: Array = [Vector2(0, 0.0), Vector2(0.52, -0.06), Vector2(0.72, -0.30), Vector2(0.56, -0.60), Vector2(0.30, -0.52), Vector2(0.10, -0.20)]
		for shape: Array in [upper, lower]:
			var turned: Array = shape.map(func(p: Vector2) -> Vector2: return Vector2(p.x * side, p.y))
			wing.add_child(Shapes.slab(turned, 0.03, _c("wing", _c("skin"))))
		wing.add_child(Shapes.ball(Vector3(side * 0.66, 0.36, 0.02), Vector3(0.14, 0.14, 0.035), _c("glow", "62f2df"), true))
		wing.add_child(Shapes.ball(Vector3(side * 0.44, -0.30, 0.02), Vector3(0.10, 0.10, 0.035), _c("belly", "ff9a3c"), true))


# --- long and low: eels, serpents --------------------------------------------------------

func _snake() -> void:
	var count: int = 9
	var parent: String = ""
	var thick: float = float(spec.get("thick", 0.19))
	for i: int in count:
		var at := Vector3(0, 0.16, -0.95) if i == 0 else Vector3(0, 0, 0.23)
		var joint: Node3D = _joint("s%d" % i, at, parent)
		var wide: float = thick * (0.45 + 0.75 * sin(PI * (0.15 + 0.68 * i / (count - 1.0))))
		joint.add_child(Shapes.ball(Vector3(0, 0, 0.11), Vector3(wide, wide, 0.20), _c("skin")))
		joint.add_child(Shapes.ball(Vector3(0, -wide * 0.35, 0.11), Vector3(wide * 0.8, wide * 0.75, 0.19), _c("belly", "8fd0c8")))
		if spec.get("fin", false) and i > 0:
			joint.add_child(Shapes.slab([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.0, 0.26)], 0.03, _c("glow", "62f2df"), true))
		parent = "s%d" % i
	var head: Node3D = _joint("head", Vector3(0, 0, 0.24), parent)
	head.add_child(Shapes.ball(Vector3(0, 0.02, 0.10), Vector3(0.23, 0.17, 0.27), _c("skin")))
	head.add_child(Shapes.tube([Vector3(0, 0, 0.22), Vector3(0, -0.01, 0.44)], [0.17, 0.08], _c("skin"), 8, false, Vector2(1.0, 0.7)))
	var jaw: Node3D = _joint("jaw", Vector3(0, -0.06, 0.08), "head")
	jaw.add_child(Shapes.tube([Vector3(0, -0.03, 0.02), Vector3(0, -0.05, 0.34)], [0.14, 0.07], _c("belly", "8fd0c8"), 7, false, Vector2(1.0, 0.5)))
	for side: float in [-1.0, 1.0]:
		jaw.add_child(Shapes.tube([Vector3(side * 0.08, 0.0, 0.28), Vector3(side * 0.08, 0.12, 0.30)], [0.025, 0.002], "f4ead0", 4))
		if spec.get("hood", false):
			head.add_child(Shapes.slab([Vector2(0, 0.10), Vector2(side * 0.40, 0.02), Vector2(side * 0.30, -0.36), Vector2(0, -0.30)], 0.05, _c("skin")))
		if spec.get("fin", false):
			head.add_child(Shapes.tube([Vector3(side * 0.16, 0.04, -0.02), Vector3(side * 0.42, 0.18, -0.20)], [0.09, 0.004], _c("glow", "62f2df"), 4, true, Vector2(1.0, 0.3)))
	_eyes(head, Vector3(0.14, 0.11, 0.22), 0.055)


# --- many legs: mites --------------------------------------------------------------------

func _mite() -> void:
	var body: Node3D = _joint("body", Vector3(0, 0.36, 0))
	body.add_child(Shapes.ball(Vector3(0, 0.06, -0.14), Vector3(0.36, 0.30, 0.40), _c("skin"), false, 8, 5))
	body.add_child(Shapes.ball(Vector3(0, -0.02, 0.28), Vector3(0.22, 0.19, 0.20), _dark("skin", 0.2), false, 8, 5))
	for i: int in 5:
		body.add_child(Shapes.gem(Vector3((i - 2) * 0.12, 0.34 - absf(i - 2) * 0.05, -0.18 - 0.05 * (i % 2)), 0.36, 0.06, _c("glow", "9c88d8"), true, Vector3(-20, 0, (2 - i) * 14)))
	for side: float in [-1.0, 1.0]:
		body.add_child(Shapes.tube([Vector3(side * 0.09, -0.06, 0.42), Vector3(side * 0.16, -0.10, 0.58), Vector3(side * 0.03, -0.12, 0.68)], [0.05, 0.04, 0.004], "f4ead0", 5))
		for i: int in 3:
			var leg: Node3D = _joint("%s%d" % ["l" if side < 0 else "r", i], Vector3(side * 0.22, 0, 0.16 - i * 0.20), "body")
			leg.add_child(Shapes.tube([Vector3.ZERO, Vector3(side * 0.26, 0.16, 0), Vector3(side * 0.44, -0.34, 0)], [0.05, 0.045, 0.012], _dark("skin", 0.3), 5))
	_eyes(body, Vector3(0.10, 0.06, 0.44), 0.05)


# --- standing stones ------------------------------------------------------------------------

func _totem() -> void:
	var body: Node3D = _joint("body", Vector3.ZERO)
	var y: float = 0.0
	for i: int in 3:
		var w: float = 0.72 - i * 0.12
		var h: float = 0.62 - i * 0.05
		body.add_child(Shapes.group([Shapes.box(Vector3.ZERO, Vector3(w, h, w * 0.86), _c("skin") if i % 2 == 0 else _dark("skin", 0.18))], Vector3(0, y + h / 2.0, 0), Vector3(0, (i - 1) * 9, (i - 1) * 2)))
		for side: float in [-1.0, 1.0]:
			body.add_child(Shapes.gem(Vector3(side * w * 0.22, y + h * 0.60, w * 0.44), 0.17, 0.07, _c("glow", "b79cf0"), true, Vector3(0, 0, side * 40)))
		body.add_child(Shapes.box(Vector3(0, y + h * 0.27, w * 0.44), Vector3(w * 0.42, 0.06, 0.03), _c("glow", "b79cf0"), true))
		y += h
	for side: float in [-1.0, 1.0]:
		body.add_child(Shapes.tube([Vector3(side * 0.18, y - 0.06, 0), Vector3(side * 0.50, y + 0.12, 0), Vector3(side * 0.54, y + 0.48, 0)], [0.10, 0.08, 0.005], _c("horn", "d8cba0"), 6))
	var orb: Node3D = _joint("orb", Vector3(0, y + 0.34, 0), "body")
	orb.add_child(Shapes.gem(Vector3.ZERO, 0.52, 0.15, _c("glow", "b79cf0"), true))


# --- living glass -----------------------------------------------------------------------------

## A walking heap of glass: big shards for a trunk, arms, and a head; or,
## with "shard" true, one small shard on its points.
func _glass() -> void:
	var glass: String = _c("skin", "8fc9d2")
	var deep: String = _c("deep", "4f8fa0")
	if spec.get("shard", false):
		var one: Node3D = _joint("body", Vector3(0, 0.55, 0))
		one.add_child(Shapes.gem(Vector3(0, 0.12, 0), 1.05, 0.24, glass, false, Vector3(0, 20, 8)))
		one.add_child(Shapes.gem(Vector3(0.22, -0.10, 0.05), 0.62, 0.13, deep, false, Vector3(0, 0, -34)))
		one.add_child(Shapes.gem(Vector3(-0.22, -0.12, 0.02), 0.58, 0.13, deep, false, Vector3(0, 0, 38)))
		_eyes(one, Vector3(0.09, 0.22, 0.21), 0.05)
		for side: float in [-1.0, 1.0]:
			var foot: Node3D = _joint("l" if side < 0 else "r", Vector3(side * 0.13, -0.22, 0), "body")
			foot.add_child(Shapes.gem(Vector3(0, -0.14, 0), 0.42, 0.08, deep))
		return
	var body: Node3D = _joint("body", Vector3(0, 0.98, 0))
	body.add_child(Shapes.gem(Vector3(0, 0.12, 0), 1.35, 0.46, glass, false, Vector3(0, 15, 4)))
	for i: int in 6:
		var turn: float = TAU * i / 6.0 + 0.3
		body.add_child(Shapes.gem(Vector3(cos(turn) * 0.34, 0.10 + 0.13 * (i % 3), sin(turn) * 0.28), 0.85, 0.17, deep if i % 2 == 0 else glass, false, Vector3(sin(turn) * 24, 0, -cos(turn) * 34)))
	body.add_child(Shapes.ball(Vector3(0, 0.12, 0.40), Vector3(0.13, 0.17, 0.06), _c("glow", "62f2df"), true))
	var head: Node3D = _joint("head", Vector3(0, 0.74, 0.10), "body")
	head.add_child(Shapes.gem(Vector3(0, 0.10, 0), 0.62, 0.24, glass))
	_eyes(head, Vector3(0.09, 0.10, 0.20), 0.05)
	if spec.get("crown", false):
		for i: int in 7:
			var turn: float = PI * (i / 6.0)
			head.add_child(Shapes.gem(Vector3(cos(turn) * 0.34, 0.26 + sin(turn) * 0.24, -0.08), 0.66, 0.09, _c("glow", "62f2df"), true, Vector3(0, 0, rad_to_deg(turn) - 90)))
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = _joint("arm_l" if side < 0 else "arm_r", Vector3(side * 0.48, 0.36, 0.05), "body")
		arm.add_child(Shapes.gem(Vector3(side * 0.12, -0.22, 0), 0.70, 0.15, glass, false, Vector3(0, 0, side * 24)))
		arm.add_child(Shapes.gem(Vector3(side * 0.24, -0.66, 0.08), 0.78, 0.20, deep, false, Vector3(-12, 0, side * 8)))
		var leg: Node3D = _joint("l" if side < 0 else "r", Vector3(side * 0.24, -0.36, 0), "body")
		leg.add_child(Shapes.gem(Vector3(0, -0.32, 0), 0.74, 0.17, deep))


# --- the bosses -----------------------------------------------------------------------------------

## Old Mother Ash: a stooped, burning crone of cinders over a brazier skirt.
func _mother() -> void:
	var ash: String = _c("skin", "4a3f4a")
	var ember: String = _c("glow", "ff9a3c")
	var body: Node3D = _joint("body", Vector3(0, 0.9, 0))
	body.add_child(Shapes.tube([Vector3(0, -0.90, 0), Vector3(0, -0.55, 0), Vector3(0, 0.0, 0.02), Vector3(0, 0.45, 0.10)], [0.86, 0.70, 0.44, 0.40], [_dark("skin", 0.3), ash, ash, ash], 11))
	for i: int in 11:
		var turn: float = TAU * i / 11.0
		body.add_child(Shapes.tube([Vector3(cos(turn) * 0.80, -0.86, sin(turn) * 0.80), Vector3(cos(turn) * 0.95, -0.62, sin(turn) * 0.95), Vector3(cos(turn) * 0.86, -0.30, sin(turn) * 0.86)], [0.13, 0.10, 0.004], ember, 5, true))
	for i: int in 4:
		body.add_child(Shapes.tube([Vector3(-0.28 + i * 0.18, -0.52, 0.66 - absf(i - 1.5) * 0.06), Vector3(-0.22 + i * 0.15, -0.15, 0.50), Vector3(-0.26 + i * 0.18, 0.12, 0.42)], [0.03, 0.035, 0.012], ember, 4, true))
	var head: Node3D = _joint("head", Vector3(0, 0.62, 0.34), "body")
	head.add_child(Shapes.ball(Vector3(0, 0.08, 0), Vector3(0.36, 0.38, 0.36), "2c2430"))
	head.add_child(Shapes.tube([Vector3(0, 0.0, 0.28), Vector3(0, -0.04, 0.56), Vector3(0, -0.16, 0.66)], [0.10, 0.07, 0.01], ash, 6))
	head.add_child(Shapes.tube([Vector3(0, 0.42, 0.06), Vector3(0, 0.20, -0.20), Vector3(0, -0.36, -0.26)], [0.10, 0.46, 0.40], _dark("skin", 0.12), 9))
	_eyes(head, Vector3(0.14, 0.12, 0.31), 0.085)
	for i: int in 5:
		head.add_child(Shapes.group([Props.make({"make": "flame", "size": 0.9 + 0.35 * (1 - absf(i - 2) / 2.0), "color": ember})], Vector3((i - 2) * 0.16, 0.42 - absf(i - 2) * 0.06, -0.06)))
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = _joint("arm_l" if side < 0 else "arm_r", Vector3(side * 0.42, 0.34, 0.14), "body")
		arm.add_child(Shapes.tube([Vector3.ZERO, Vector3(side * 0.34, -0.26, 0.10), Vector3(side * 0.42, -0.42, 0.46)], [0.17, 0.12, 0.09], ash, 7))
		for k: int in 4:
			arm.add_child(Shapes.tube([Vector3(side * 0.42 + (k - 1.5) * 0.06, -0.42, 0.46), Vector3(side * 0.42 + (k - 1.5) * 0.13, -0.38, 0.66), Vector3(side * 0.42 + (k - 1.5) * 0.12, -0.52, 0.78)], [0.045, 0.035, 0.004], ember, 5, true))


## The Mournwater: a drowned giant rising from its own pool, a bell for a heart.
func _mourn() -> void:
	var deep: String = _c("skin", "1f5a66")
	var glow: String = _c("glow", "62f2df")
	var body: Node3D = _joint("body", Vector3(0, 0.55, 0))
	for i: int in 3:
		add_child(Shapes.ring(Vector3(0, 0.05 + i * 0.03, 0), 1.0 - i * 0.22, 0.05, glow if i == 0 else _dark("skin", -0.1), i == 0))
	body.add_child(Shapes.tube([Vector3(0, -0.55, 0), Vector3(0, -0.30, 0), Vector3(0, 0.15, 0), Vector3(0, 0.75, 0.05), Vector3(0, 1.05, 0.05)], [0.95, 0.62, 0.42, 0.66, 0.34], [glow, deep, deep, deep, deep], 11))
	for i: int in 9:
		var turn: float = TAU * i / 9.0
		body.add_child(Shapes.tube([Vector3(cos(turn) * 0.60, 0.70, sin(turn) * 0.55), Vector3(cos(turn) * 0.70, 0.35, sin(turn) * 0.64), Vector3(cos(turn) * 0.62, -0.05 - 0.1 * (i % 3), sin(turn) * 0.60)], [0.07, 0.06, 0.004], "4f8a5a", 5))
	body.add_child(Shapes.group([Props.make({"make": "bell", "handle": false, "size": 1.35, "glow": glow})], Vector3(0, 0.62, 0.56)))
	var head: Node3D = _joint("head", Vector3(0, 1.16, 0.14), "body")
	head.add_child(Shapes.ball(Vector3(0, 0.18, 0), Vector3(0.34, 0.38, 0.34), deep))
	_eyes(head, Vector3(0.14, 0.20, 0.30), 0.085)
	head.add_child(Shapes.ball(Vector3(0, -0.02, 0.29), Vector3(0.10, 0.13, 0.05), "0c2028", true))
	for i: int in 7:
		var turn: float = PI * i / 6.0
		head.add_child(Shapes.gem(Vector3(cos(turn) * 0.34, 0.40 + sin(turn) * 0.20, -0.04), 0.60, 0.08, "8fc9d2", false, Vector3(0, 0, rad_to_deg(turn) - 90)))
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = _joint("arm_l" if side < 0 else "arm_r", Vector3(side * 0.62, 0.72, 0.06), "body")
		arm.add_child(Shapes.tube([Vector3.ZERO, Vector3(side * 0.40, -0.10, 0.16), Vector3(side * 0.52, -0.52, 0.42), Vector3(side * 0.50, -0.80, 0.52)], [0.24, 0.18, 0.15, 0.22], deep, 8))
		for k: int in 3:
			arm.add_child(Shapes.tube([Vector3(side * 0.50 + (k - 1) * 0.13, -0.82, 0.56), Vector3(side * 0.50 + (k - 1) * 0.17, -1.04, 0.70)], [0.08, 0.02], deep, 6))


## The Heart of the Rift: a cracked crown-stone heart in a cage of shards.
func _heart() -> void:
	var crown: String = _c("skin", "9c88d8")
	var glow: String = _c("glow", "62f2df")
	var body: Node3D = _joint("body", Vector3(0, 1.45, 0))
	body.add_child(Shapes.gem(Vector3.ZERO, 1.9, 0.60, "3a2c66", false, Vector3(0, 18, 0)))
	body.add_child(Shapes.gem(Vector3(0, 0, 0.14), 1.25, 0.50, glow, true, Vector3(0, 40, 0)))
	for i: int in 5:
		body.add_child(Shapes.gem(Vector3((i - 2) * 0.20, 0.10 * (i % 2), 0.46 - absf(i - 2) * 0.08), 1.25 - absf(i - 2) * 0.2, 0.12, crown, false, Vector3(6, 0, (2 - i) * 12)))
	body.add_child(Shapes.ball(Vector3(0, 0.05, 0.62), Vector3(0.17, 0.23, 0.05), "f4f0ff", true))
	body.add_child(Shapes.ball(Vector3(0, 0.05, 0.665), Vector3(0.055, 0.19, 0.03), "1a1024", true))
	var ring: Node3D = _joint("ring", Vector3.ZERO, "body")
	for i: int in 9:
		var turn: float = TAU * i / 9.0
		ring.add_child(Shapes.gem(Vector3(cos(turn) * 1.02, 0.14 * (1 if i % 2 == 0 else -1), sin(turn) * 1.02), 0.72, 0.13, crown if i % 3 else "e8e0ff", i % 3 == 0, Vector3(0, 0, cos(turn) * -18)))
	var top: Node3D = _joint("top", Vector3(0, 1.02, 0), "body")
	for i: int in 7:
		var turn: float = PI * i / 6.0
		top.add_child(Shapes.gem(Vector3(cos(turn) * 0.62, sin(turn) * 0.34, 0), 0.78, 0.11, "e8e0ff", true, Vector3(0, 0, rad_to_deg(turn) - 90)))
	for i: int in 5:
		add_child(Shapes.gem(Vector3((i - 2) * 0.30, 0.12 + 0.05 * (i % 2), 0.2 * (i % 2)), 0.46, 0.13, "5e4c78", false, Vector3(0, 0, (i - 2) * -16)))


# --- moving -------------------------------------------------------------------------------------------

func _turn(joint: String, degrees: Vector3, shift: Vector3 = Vector3.ZERO) -> void:
	if not joints.has(joint):
		return
	joints[joint].transform = rest[joint] * Transform3D(Basis.from_euler(degrees * PI / 180.0), Vector3.ZERO)
	joints[joint].position = rest[joint].origin + shift


func pose(move: String, share: float) -> void:
	for joint: String in joints:
		joints[joint].transform = rest[joint]
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var wave: float = sin(TAU * share)
	# Out and back, once over the move, fastest in the middle.
	var strike: float = sin(PI * clampf((share - 0.15) / 0.7, 0.0, 1.0))
	match move:
		"hit":
			rotation.x = -0.22 * sin(PI * share)
			position.z = -0.16 * sin(PI * share)
		"fall":
			var down: float = share * share
			if plan in ["hound", "mite", "snake"]:
				rotation.z = 1.45 * down
				position.y = 0.10 * down
			elif plan in ["totem", "glass", "heart", "mother", "mourn"]:
				rotation.z = 0.35 * down
				scale = Vector3.ONE * float(spec.get("size", 1.0)) * Vector3(1.0 + 0.2 * down, 1.0 - 0.72 * down, 1.0 + 0.2 * down)
			else:
				rotation.x = -1.2 * down
				position.y = 0.05 * down
	match plan:
		"hound":
			_hound_pose(move, share, wave, strike)
		"moth":
			var beat: float = sin(TAU * share * 2.0)
			_turn("wing_l", Vector3(0, 38.0 * beat + 12.0, 0))
			_turn("wing_r", Vector3(0, -38.0 * beat - 12.0, 0))
			_turn("body", Vector3(22.0 * strike if move in ["attack", "cast"] else (14.0 if move == "walk" else 0.0), 0, 0), Vector3(0, 0.07 * wave + (0.10 * strike if move == "cast" else 0.0), 0.25 * strike if move == "attack" else 0.0))
		"snake":
			for i: int in 9:
				var sway: float = (26.0 if move == "walk" else 13.0) * sin(TAU * share + i * 0.9)
				var rise: float = (-15.0 if i in [5, 6] else (15.0 if i == 8 else 0.0)) * (1.0 + 0.5 * strike if move in ["attack", "cast"] else 1.0)
				_turn("s%d" % i, Vector3(rise, sway, 0))
			_turn("head", Vector3(-10.0 * strike if move in ["attack", "cast"] else 4.0 * wave, 0, 0), Vector3(0, 0, 0.22 * strike if move == "attack" else 0.0))
			_turn("jaw", Vector3(38.0 * strike if move in ["attack", "cast"] else 5.0, 0, 0))
		"mite":
			for i: int in 3:
				var step: float = sin(TAU * share + i * 2.1) * (26.0 if move == "walk" else 3.0)
				_turn("l%d" % i, Vector3(0, step, step * 0.4))
				_turn("r%d" % i, Vector3(0, -step, step * 0.4))
			_turn("body", Vector3(-18.0 * strike if move in ["attack", "cast"] else 0.0, 0, 0), Vector3(0, 0.02 * wave + (0.12 * strike if move == "cast" else 0.0), 0.28 * strike if move == "attack" else 0.0))
		"totem":
			_turn("orb", Vector3(0, 360.0 * share, 0), Vector3(0, 0.06 * wave + 0.16 * (strike if move == "cast" else 0.0), 0))
			if move == "walk":
				_turn("body", Vector3(0, 0, 3.0 * wave))
		"glass":
			var stride: float = 24.0 * wave if move == "walk" else 0.0
			_turn("l", Vector3(stride, 0, 0))
			_turn("r", Vector3(-stride, 0, 0))
			_turn("body", Vector3(16.0 * strike if move == "attack" else 0.0, 0, 3.0 * wave), Vector3(0, 0.03 * wave if move != "walk" else 0.05 * absf(wave), 0.14 * strike if move == "attack" else 0.0))
			_turn("arm_l", Vector3(-stride * 0.7 - (70.0 * strike if move == "cast" else 0.0), 0, 0))
			_turn("arm_r", Vector3(stride * 0.7 - (95.0 * strike if move in ["attack", "cast"] else 0.0), 0, 0))
			_turn("head", Vector3(4.0 * wave, 0, 0))
		"mother", "mourn":
			_turn("body", Vector3(12.0 * strike if move == "attack" else (-10.0 * strike if move == "cast" else 0.0), 0, 2.5 * wave), Vector3(0, 0.03 * wave, 0))
			_turn("head", Vector3(4.0 * wave - (12.0 * strike if move == "cast" else 0.0), 0, 0))
			_turn("arm_l", Vector3(4.0 * wave - (75.0 * strike if move == "cast" else 0.0), 0, 0))
			_turn("arm_r", Vector3(-4.0 * wave - (80.0 * strike if move in ["attack", "cast"] else 0.0), 0, 0))
		"heart":
			_turn("ring", Vector3(8.0 * wave, 40.0 * share + (60.0 * strike if move in ["attack", "cast"] else 0.0), 0))
			_turn("body", Vector3(10.0 * strike if move == "attack" else 0.0, 0, 2.0 * wave), Vector3(0, 0.07 * wave + (0.18 * strike if move == "cast" else 0.0), 0))
			_turn("top", Vector3(0, 0, 0), Vector3(0, 0.05 * wave + (0.20 * strike if move == "cast" else 0.0), 0))


func _hound_pose(move: String, share: float, wave: float, strike: float) -> void:
	var swing: float = 34.0 if move == "walk" else 0.0
	_turn("fl", Vector3(swing * wave, 0, 0))
	_turn("br", Vector3(swing * wave, 0, 0))
	_turn("fr", Vector3(-swing * wave, 0, 0))
	_turn("bl", Vector3(-swing * wave, 0, 0))
	_turn("tail", Vector3(8.0 * wave, 14.0 * sin(TAU * share * 2.0), 0))
	_turn("head", Vector3(3.0 * wave, 0, 0))
	_turn("body", Vector3.ZERO, Vector3(0, 0.05 * absf(wave) if move == "walk" else 0.012 * wave, 0))
	if move in ["attack", "cast"]:
		var up: float = 1.6 if move == "cast" else 1.0
		var ram: bool = spec.get("head", "wolf") == "ram"
		_turn("body", Vector3((10.0 if ram else -16.0) * strike * up, 0, 0), Vector3(0, 0.12 * strike * up, 0.30 * strike))
		_turn("head", Vector3((26.0 if ram else -8.0) * strike, 0, 0))
		_turn("jaw", Vector3(34.0 * strike, 0, 0))
		_turn("fl", Vector3(-44.0 * strike, 0, 0))
		_turn("fr", Vector3(-36.0 * strike, 0, 0))
