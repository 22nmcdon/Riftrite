class_name ActMap
extends Control
## The act map (docs/plans/phases/rebuild-phase5b-art.md, section 4, Decision 4;
## laid out in docs/plans/art/painted-look.md, section 5): the act as one view
## from up high (art/ui/map/act_map, _act2, _act3), a broken road of rock
## shelves winding away to the tear, a shelf a day and
## the boss's last. The view itself is the screen's scene (UiScreen.scene,
## drawn by Main to cover the window); this lies over the whole window and
## stands the days on it. It only reads the run.
##   - Today's fights stand on today's shelf: whoever leads each, painted.
##     A click selects one (`selected`, reported by `node_selected`), and
##     whoever shows the map says what that fight is.
##   - Every other day's fights are dabs of paint on its shelf, by tier (a
##     shard stands on an elite's, three on the boss's), known from the
##     act's start. Past days are dim, with the fight fought there ringed
##     (bone won, red lost), and over them the node taken at that day's end
##     (phase 5c step 8: a camp's place, Rift Tear, or the Magpie;
##     RunState.taken_nodes); today's too, once it's taken.
##   - A dragged stroke runs from day to day, bright as far as the run has
##     come.

signal node_selected(index: int)

const MAP_SIZE := Vector2(1920, 1080)
## Each island's fights' middle, in the map's pixels: days 1-6, then the
## boss's. The left side is kept clear for the fight's words.
const ISLANDS: Array[Vector2] = [
	Vector2(1252, 902), Vector2(1408, 778), Vector2(1344, 706), Vector2(1220, 654),
	Vector2(1262, 592), Vector2(1190, 546), Vector2(1500, 512)]
## How near each shelf is: the size of what stands on it.
const NEAR: Array[float] = [1.0, 0.86, 0.68, 0.56, 0.48, 0.42, 0.46]
## How the near corner of the first shelf runs: up to the right.
const LEAN: Array[float] = [-0.30, 0.08, 0.05, 0.1, -0.1, 0.1, 0.0]
## How far apart a day's fights stand on the nearest shelf (map pixels):
## today's, and the dabs; and how far over them its place is.
const FIGHT_GAP: float = 168.0
const DAB_GAP: float = 96.0
const PLACE_RISE: float = 74.0
## Sizes on the nearest shelf: whoever stands on today's, a dab, a place.
const LEADER_SIDE: float = 216.0
const LEADER_MOST: float = 460.0
const DAB_SIDE: float = 88.0
const PLACE_SIDE: float = 74.0
const TIER_DABS: Dictionary[String, Color] = {
	"easier": Color("cbbda4"), "harder": Color("c98a63"), "elite": Color("d8552f"), "boss": Color("f3d9b8")}
## A bigger dab for what's worse.
const TIER_SIZES: Dictionary[String, float] = {"easier": 0.8, "harder": 0.95, "elite": 1.2, "boss": 1.7}
const PAST_ALPHA: float = 0.45
const WON_RING := Color("ece0c2")
const LOST_RING := Color("c9402c")
const TODAY_GLOW := Color(0.95, 0.62, 0.45, 0.6)

var session: RunSession
## Day (1-based) -> its fights' nodes, in RunState.options' order.
var fights: Dictionary[int, Array] = {}
## Day -> its place's node (only days reached).
var places: Dictionary[int, TextureRect] = {}
## Today's selected fight (an index into RunState.today()).
var selected: int = 0
var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _title: VBoxContainer = null
var _time: float = 0.0


static func make(run_session: RunSession) -> ActMap:
	var map := ActMap.new()
	map.session = run_session
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map._build()
	return map


func _build() -> void:
	var state: RunState = session.state()
	var content: ContentDb = session.content
	# The farthest first, so what's near stands before what's behind it.
	for day: int in range(state.options.size(), 0, -1):
		var nodes: Array[TextureButton] = []
		var options: Array = state.options[day - 1]
		for i: int in options.size():
			var encounter: EncounterDef = content.encounters[options[i]]
			var node := TextureButton.new()
			if day == state.day:
				node.set_meta("figure", "enemies/" + ActMap.leader(encounter, content))
				node.texture_normal = FigureArt.texture(node.get_meta("figure"))
				node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			else:
				node.texture_normal = ArtFile.texture(UiStyle.FRAMES % "dab")
				node.self_modulate = TIER_DABS.get(encounter.tier, TIER_DABS["easier"])
			node.set_meta("tier", encounter.tier)
			node.ignore_texture_size = true
			node.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			node.tooltip_text = "Day %d · %s (%s)" % [day, encounter.name, encounter.tier]
			node.disabled = day != state.day
			node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if day == state.day else Control.CURSOR_ARROW
			if day < state.day:
				node.modulate.a = PAST_ALPHA if _fought_there(day) != i else 1.0
			if day == state.day:
				node.pressed.connect(select.bind(i))
			add_child(node)
			nodes.append(node)
		fights[day] = nodes
		if not _place_id(day).is_empty():
			var place := TextureRect.new()
			place.texture = ArtFile.texture(RunContent.ART_UI + _place_icon(day))
			place.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			place.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			place.mouse_filter = Control.MOUSE_FILTER_PASS
			place.tooltip_text = "Day %d · %s" % [day, _place_name(day)]
			if day < state.day:
				place.modulate.a = PAST_ALPHA
			add_child(place)
			places[day] = place


## The day's heading and its line, at the map's top left.
func set_title(text: String, line: String) -> void:
	_title = VBoxContainer.new()
	_title.position = Vector2(44, 92)
	_title.add_theme_constant_override("separation", 0)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_title.add_child(UiStyle.over_scene(UiStyle.heading(text, 28, UiStyle.BONE_300), 6))
	_title.add_child(UiStyle.over_scene(UiStyle.label(line, 18, UiStyle.TEXT_DIM), 6))


## Who stands for a fight: its strongest enemy.
static func leader(encounter: EncounterDef, content: ContentDb) -> String:
	var best: String = encounter.enemies[0].enemy
	for placed: EncounterDef.Placed in encounter.enemies:
		if content.enemies[placed.enemy].kit.stats.values[UnitStats.Stat.HP] > content.enemies[best].kit.stats.values[UnitStats.Stat.HP]:
			best = placed.enemy
	return best


## Selects today's fight `index` (a node click, or the screen's default).
func select(index: int) -> void:
	selected = index
	queue_redraw()
	node_selected.emit(index)


## Which of a past day's fights was fought last there (-1: none).
func _fought_there(day: int) -> int:
	var state: RunState = session.state()
	for i: int in range(state.fought.size() - 1, -1, -1):
		var fought: RunState.Fought = state.fought[i]
		if fought.day == day and fought.act == state.act:
			return (state.options[day - 1] as Array).find(fought.encounter)
	return -1


## A day's last try (today's: now).
func _attempt(day: int) -> int:
	var state: RunState = session.state()
	if day == state.day:
		return state.attempt
	var last: int = 0
	for fought: RunState.Fought in state.fought:
		if fought.day == day and fought.act == state.act:
			last = maxi(last, fought.attempt)
	return last


## The node taken at the end of `day` ("camp:<place>", "rift_tear",
## "magpie"; "" if none yet).
func _place_id(day: int) -> String:
	var state: RunState = session.state()
	if day == state.day and not state.node.is_empty():
		return "camp:" + state.place if state.node == "camp" else state.node
	return state.taken_nodes[day - 1] if day - 1 < state.taken_nodes.size() else ""


func _place_icon(day: int) -> String:
	return RunDayScreen.node_icon(session.run, _place_id(day))


func _place_name(day: int) -> String:
	return RunDayScreen.node_name(session.run, _place_id(day))


## Where a point of the map (its pixels) is drawn.
func to_view(point: Vector2) -> Vector2:
	return _origin + point * _scale


## How near day `day`'s shelf is (1.0: the nearest).
static func near(day: int) -> float:
	return NEAR[mini(day - 1, NEAR.size() - 1)]


## Where day `day`'s fight `index` of `count` stands on the map, `gap` apart.
static func fight_point(day: int, index: int, count: int, gap: float = DAB_GAP) -> Vector2:
	var middle: Vector2 = ISLANDS[mini(day - 1, ISLANDS.size() - 1)]
	var over: float = index - (count - 1) / 2.0
	return middle + Vector2(over * gap, over * gap * LEAN[mini(day - 1, LEAN.size() - 1)]) * near(day)


func _gap(day: int) -> float:
	return FIGHT_GAP if day == session.state().day else DAB_GAP


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
		_layout()


func _layout() -> void:
	# As Main draws the scene: covering the window, from its left edge (day
	# 1 is there; a tall window cuts the right, which has nothing on it).
	var window: Vector2 = get_viewport_rect().size if is_inside_tree() else size
	_scale = maxf(window.x / MAP_SIZE.x, window.y / MAP_SIZE.y)
	_origin = Vector2(0.0, (window.y - MAP_SIZE.y * _scale) / 2.0) - (global_position if is_inside_tree() else Vector2.ZERO)
	for day: int in fights:
		var nodes: Array = fights[day]
		for i: int in nodes.size():
			var node: TextureButton = nodes[i]
			var at: Vector2 = to_view(fight_point(day, i, nodes.size(), _gap(day)))
			if day == session.state().day:
				# Standing there at their own size, feet on the shelf; never too
				# small to read, nor a boss too large for the sky.
				var key: String = node.get_meta("figure")
				var drawn: Vector2 = FigureArt.canvas(key)
				var by: float = LEADER_SIDE / StandingFigure.PERSON
				by = minf(by, LEADER_MOST / maxf(drawn.x, drawn.y)) * _scale * maxf(ActMap.near(day), 0.62)
				node.size = drawn * by
				node.position = at - FigureArt.feet(key) * by
			else:
				var side: float = DAB_SIDE * _scale * ActMap.near(day) * TIER_SIZES.get(node.get_meta("tier"), 1.0)
				node.size = Vector2(side, side * 0.5)
				node.position = at - node.size / 2.0
	for day: int in places:
		var place: TextureRect = places[day]
		var side: float = PLACE_SIDE * _scale * maxf(ActMap.near(day), 0.6)
		place.size = Vector2(side, side)
		place.position = to_view(ISLANDS[mini(day - 1, ISLANDS.size() - 1)] - Vector2(0.0, PLACE_RISE * ActMap.near(day))) - place.size / 2.0
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var state: RunState = session.state()
	_draw_road(state.day)
	# Today's fights stand in light, the selected one most.
	var today: Array = fights.get(state.day, [])
	for i: int in today.size():
		var at: Vector2 = to_view(fight_point(state.day, i, today.size(), FIGHT_GAP))
		var radius: float = LEADER_SIDE * _scale * maxf(ActMap.near(state.day), 0.62) * 0.36
		var glow: Color = TODAY_GLOW
		glow.a *= (1.0 if i == selected else 0.35) * (0.82 + 0.18 * sin(_time * 2.6))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.34))
		for ring: int in 5:
			draw_circle(Vector2.ZERO, radius * (1.5 - ring * 0.2), Color(glow, glow.a * 0.24))
		draw_set_transform(Vector2.ZERO)
		(today[i] as TextureButton).self_modulate = Color.WHITE if i == selected else Color(0.62, 0.58, 0.56)
	# What's to come: an elite is a shard standing on its dab, a boss a crown
	# of three.
	for day: int in fights:
		if day == state.day:
			continue
		for node: TextureButton in fights[day]:
			var shards: int = {"elite": 1, "boss": 3}.get(node.get_meta("tier"), 0)
			for i: int in shards:
				var foot: Vector2 = node.position + node.size * Vector2(0.5, 0.42) + Vector2((i - (shards - 1) / 2.0) * node.size.x * 0.22, 0.0)
				var tall: float = node.size.x * (0.62 if i * 2 == shards - 1 else 0.44)
				var color: Color = Color(TIER_DABS[node.get_meta("tier")], node.modulate.a)
				var tip: Vector2 = foot + Vector2((i - (shards - 1) / 2.0) * tall * 0.22, -tall)
				var half: float = tall * 0.17
				draw_colored_polygon(PackedVector2Array([foot - Vector2(half, 0.0), tip, foot]), color)
				draw_colored_polygon(PackedVector2Array([foot, tip, foot + Vector2(half, 0.0)]), color.darkened(0.45))
	# A past day's fight fought there: ringed, bone won or red lost.
	for day: int in range(1, state.day):
		var index: int = _fought_there(day)
		if index < 0:
			continue
		var won: bool = false
		for fought: RunState.Fought in state.fought:
			if fought.day == day and fought.act == state.act and fought.attempt == _attempt(day):
				won = fought.outcome != FightResult.Outcome.DEFEAT
		draw_set_transform(to_view(fight_point(day, index, (fights[day] as Array).size())), 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, DAB_SIDE * _scale * ActMap.near(day) * 0.66, 0.4, TAU + 0.1, 40, WON_RING if won else LOST_RING, 5.0 * _scale, true)
		draw_set_transform(Vector2.ZERO)


## The road from day to day: a dragged stroke, bright up to today and dim
## past it, thinner as it goes away.
func _draw_road(today: int) -> void:
	for i: int in fights.size() - 1:
		var from: Vector2 = to_view(ISLANDS[mini(i, ISLANDS.size() - 1)])
		var to: Vector2 = to_view(ISLANDS[mini(i + 1, ISLANDS.size() - 1)])
		if from.is_equal_approx(to):
			continue
		var bend: Vector2 = (from + to) / 2.0 + Vector2(0.0, 30.0 * _scale * ActMap.near(i + 1))
		var walked: bool = i + 1 < today
		var color: Color = Color(WON_RING, 0.85) if walked else Color(0.80, 0.62, 0.50, 0.34)
		for step: int in range(0, 14, 2):
			var t: float = lerpf(0.26, 0.74, step / 13.0)
			var end: float = t + 0.026
			var wide: float = 9.0 * _scale * lerpf(ActMap.near(i + 1), ActMap.near(i + 2), t)
			draw_line(from.lerp(bend, t).lerp(bend.lerp(to, t), t), from.lerp(bend, end).lerp(bend.lerp(to, end), end), color, wide, true)
