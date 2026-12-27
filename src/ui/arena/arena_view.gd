class_name ArenaView
extends Control
## The arena on screen (docs/plans/phases/rebuild-phase3-fight-sandbox.md, section
## 2): one view for placement and the fight. It maps the sim's plane to
## pixels, draws the board, and keeps a token per unit. It only reads the
## setup or the fight; it never changes them.
##   - The board lies on the ground of the painting behind it (its stage),
##     seen from a little above: what's deep on the plane is drawn TILT as
##     tall. It sits in `SEAT`, a part of the 1920 by 1080 picture, wherever
##     that lands in the view. The heroes are on the left and the enemies on
##     the right (docs/plans/art/painted-look.md, section 5): the plane's y,
##     the sim's rows, grows to the right, and its columns come toward the
##     viewer. A hex's corners reach past the plane's edge at the columns'
##     ends, so the drawn area is that much wider than the plane
##     (`drawn_rect`).
##   - The ground is the stage's own, painted (ui/arena/stage), so nothing's
##     drawn under the fight. While placing, faint hexes show where heroes
##     can stand, and a wash of red where the enemies are.
##   - The hexes, the water, and the void are drawn with `_draw()`; units
##     are `UnitToken` nodes, each a figure standing on its point, and rocks
##     are `RockProp` nodes, each a ruin picked by its hex (`prop_for`), all
##     drawn in order down the screen so the nearer stand in front
##     (`_stack_tokens`).
##   - The fight: sync_fight() moves the tokens to where a FightPlayer draws
##     each unit (with its bars and statuses), adds a token for each summon
##     as it joins, and hides the fallen (section 4). The log entries the
##     player hands out go to `fx`, the layer of momentary things drawn over
##     the tokens (section 5).
##   - Clicking reports the token under the pointer (`unit_clicked`: the log
##     filters to it, and a hero's details open while the fight isn't
##     playing; sections 6 and 7), or the bare board (`ground_clicked`).
##   - Placement: a hero's token can be dragged onto a hex (section 3). The
##     view only reports the drop (`hero_dropped`); whoever shows it decides
##     whether the move is legal, and calls `flash_hex` if it isn't.
##   - Shallow water (phase 8 part 3): its hexes are drawn on the ground,
##     from the setup while placing and from the fight's water each frame
##     (it can change), and a unit standing on it shows a ripple.
##   - Each act has its own stage and ruins (`act_art`:
##     "<name>_act2" where it's drawn, else the act before's).
##   - The void (phase 8 part 3): its hexes are open sky between the
##     islands (the screen's own sky, `sky`, seen through them), with the
##     rock's edge showing under the ground above, and no ground, zone, or
##     hex line, from the setup while
##     placing and from the fight's islands each frame. A unit that falls
##     shows "Falls", then its ghost (FightFx). A bridge warned before it
##     breaks (8c-5c) is tinted red until it does.
##   - Paths (docs/plans/phases/rebuild-phase4-paths.md, section 6): a transformed
##     hero stands as its path's figure; a vowed one keeps its base figure.
##     Either way the path is named under it while placing, with its
##     tactic. A transformed Trapper's snares are markers on their hexes,
##     dragged like heroes (`snare_dropped`), and the same rule decides.

signal hero_dropped(hero_id: String, hex: Vector2i)
## One of a hero's placed snares was dropped on a hex (placement).
signal snare_dropped(hero_id: String, index: int, hex: Vector2i)
signal unit_hovered(unit_id: String)
signal unit_unhovered(unit_id: String)
## A unit's token was clicked (the left button let go on it, not a drag).
signal unit_clicked(unit_id: String)
## The board was clicked away from every token.
signal ground_clicked
## A click on the bare board, on a hex (phase 5: Dig In's rock).
signal hex_clicked(hex: Vector2i)

enum Mode { PLACEMENT, FIGHT }

## How much of its depth the ground keeps, seen from a little above.
const TILT: float = 0.44
## The stage's picture, and where the board lies on it.
const STAGE := Vector2(1920, 1080)
const SEAT := Rect2(235, 362, 1450, 545)
## How much of a hero someone in front of them may hide, and how much of
## themself is left once they hide more.
const COVERS: float = 0.45
const COVERING_ALPHA: float = 0.55
## Figures drawn apart in a melee (_part_figures): how close their feet are
## down the screen (hexes), how much of their widths they keep between them,
## the farthest one's drawn from its point (hexes), and how often it's tried.
const PART_DEPTH: float = 0.34
const PART_SHARE: float = 0.34
const PART_MOST: float = 0.45
const PART_PASSES: int = 3
## A flat-top hex's corner radius on the plane: rows are HEX apart, so the
## corners are HEX / sqrt(3) from the center.
const HEX_CORNER: float = HexGrid.HEX / 1.7320508
## The edge of a hex on each side, so where a hero can go is plain.
const ZONE_EDGES: Array[Color] = [Color(0.925, 0.886, 0.816, 0.5), Color(0, 0, 0, 0), Color(0.82, 0.27, 0.19, 0.55)]
## Under a dragged hero: the hex takes them, or doesn't (and gets a cross).
const HEX_TAKES := Color(0.925, 0.886, 0.816, 0.45)
const HEX_REFUSES := Color(0.72, 0.24, 0.16, 0.5)
## What's left of a hero where they stood while they're dragged.
const LIFTED_ALPHA: float = 0.3
## Placement's tints over the ground: your side gold, the middle row
## plain, theirs red.
const ZONE_FILLS: Array[Color] = [Color(0.93, 0.88, 0.76, 0.16), Color(0, 0, 0, 0), Color(0.85, 0.3, 0.25, 0.16)]
## How much of itself a hex shows while placing, so they read as marks on
## the ground and not a grid.
const HEX_INSET: float = 0.86
## The arena's art (art/ui/arena/).
const ART_DIR: String = "res://art/ui/arena/"
const PROPS: Array[String] = ["broken_column", "fallen_capital", "headless_statue", "rift_altar", "rift_crystal"]
const PROPS_DIR: String = ART_DIR + "props/%s"
## How many hexes one collapse tile spans.
const COLLAPSE_TILE_HEXES: float = 1.25
const FLASH := Color(0.84, 0.35, 0.31, 0.7)
## How long a refused hex flashes, in seconds.
const FLASH_SECONDS: float = 0.5
## A placed snare's marker.
const SNARE_COLOR := Color("93a860")
## A placed lantern's marker (phase 5c step 7d).
const LANTERN_COLOR := Color("efb27a")
## Shallow water's hexes: its tile (flat where none is drawn), its shore
## where it meets the ground, and how many hexes a tile spans. It drifts
## this many tiles a second.
const WATER_FILL := Color(0.24, 0.47, 0.62, 0.62)
const WATER_TINT := Color(1.0, 1.0, 1.0, 0.92)
const WATER_EDGE := Color(0.62, 0.72, 0.66, 0.55)
const WATER_BANK := Color(0.16, 0.26, 0.28, 0.55)
const WATER_TILE_HEXES: float = 3.0
const WATER_DRIFT := Vector2(0.018, 0.011)
## The void's hexes: the rift's sky showing through (flat where the view has
## no `sky`), the ink line round them, and the rock under the ground above
## them, this many hexes deep, by act.
const VOID_FILL := Color("1c1411")
const VOID_EDGE := Color("120c10")
## How dark the sky is, that far down.
const VOID_DEPTH := Color(0.17, 0.13, 0.20)
const CLIFF_HEXES: float = 0.34
const CLIFFS: Array[Color] = [Color("8c7450"), Color("5c7460"), Color("665679")]
## A bridge warned before it breaks (8c-5c).
const WARNED_BRIDGE := Color(0.9, 0.35, 0.3, 0.45)


var mode: Mode = Mode.PLACEMENT
## Whether `hero` may stand on a hex (hero id, hex -> bool), for the light
## under a dragged hero; whoever shows the view sets it.
var may_stand: Callable = Callable()
## The hex under what's dragged ((-1, -1): none), and whether it takes it.
var over_hex := Vector2i(-1, -1)
var over_takes: bool = false
var grid: HexGrid
## The board on the plane: every hex, half a hex beyond the outermost ones.
var board: Rect2i
## What's drawn: the board, widened at the sides to take in the hexes'
## corners.
var drawn_rect: Rect2i
var rocks: Array[ArenaPlane.Circle] = []
## The act whose ground, island, and ruins are drawn.
var act: int = 1
## The sky drawn behind the view (its texture covers its rect), so the void
## shows the same one; null: none.
var sky: TextureRect = null
## The water's hexes, as the setup or the fight has them now.
var water: Array[Vector2i] = []
## The void's hexes, as the setup or the fight has them now.
var void_hexes: Array[Vector2i] = []
## The bridges warned and not yet broken (8c-5c), from the fight's islands.
var warned_bridges: Array[Vector2i] = []
## One ruin per rock, in the setup's order.
var rock_props: Array[RockProp] = []
## One per unit, in the fight's order.
var tokens: Array[UnitToken] = []
## Shots, swipes, numbers, and names over the tokens.
var fx: FightFx
## Pixels per plane unit, and where the board's top-left corner is drawn.
var scale_px: float = 0.1
var _origin: Vector2 = Vector2.ZERO
## A refused hex, and how long it still flashes.
var flashing: Vector2i = Vector2i(-1, -1)
var _flash_left: float = 0.0
## While placing: the snares the heroes place, one per marker.
var snare_markers: Array[SnareMarker] = []


## One placed snare's marker on the board.
class SnareMarker:
	var hero_id: String
	var index: int
	var hex: Vector2i
	## A placed lantern's (First Lantern, phase 5c step 7d), drawn as one.
	var lantern: bool = false


## A rock on the board, drawn as a ruin (art/ui/arena/props/) standing on
## the rock's point, 1.5 hexes wide so its base covers the rock. It takes no
## clicks; the view stacks it with the units.
class RockProp:
	extends Control
	## A prop's canvas, and where on it the ruin stands.
	const CANVAS := Vector2(300, 300)
	const FEET := Vector2(150, 246)
	const HEXES: float = 1.5
	var prop: String
	var plane_pos: Vector2i
	var texture: Texture2D

	func place(view: ArenaView) -> void:
		var side: float = HEXES * view.hex_px()
		size = Vector2(side, side)
		position = view.to_pixel(plane_pos) - FEET / CANVAS * side

	func center() -> Vector2:
		return position + FEET / CANVAS * size.x

	func _draw() -> void:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)


## What's drawn under the pointer while a snare is dragged.
class SnarePreview:
	extends Control
	var reach: float = 8.0

	func _draw() -> void:
		ArenaView.draw_snare(self, Vector2.ZERO, reach, SNARE_COLOR)


## Shows a fight's setup: its board, rocks, and every unit on its hex.
func show_setup(setup: FightSetup, content: ContentDb) -> void:
	grid = content.tuning.make_grid()
	board = grid.bounds()
	var overhang: int = ceili(HEX_CORNER) - HexGrid.HALF_HEX
	drawn_rect = board.grow_individual(overhang, 0, overhang, 0)
	rocks.clear()
	act = setup.act
	water = setup.water.duplicate()
	void_hexes = setup.void_hexes.duplicate()
	for prop: RockProp in rock_props:
		prop.queue_free()
	rock_props.clear()
	for rock: Vector2i in setup.rocks:
		rocks.append(ArenaPlane.Circle.make(grid.center(rock.x, rock.y), content.tuning.rock_radius, "rock"))
		var prop := RockProp.new()
		prop.prop = prop_for(rock)
		prop.texture = act_art(PROPS_DIR % prop.prop, act)
		prop.plane_pos = grid.center(rock.x, rock.y)
		prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rock_props.append(prop)
		add_child(prop)
	for token: UnitToken in tokens:
		token.queue_free()
	tokens.clear()
	fx.clear()
	snare_markers.clear()
	# Who holds the line as they're placed (Vanguard), said under them.
	var hexes: Dictionary[String, Vector2i] = {}
	for hero: UnitSetup in setup.heroes:
		if content.heroes.has(hero.def.id):
			hexes[hero.def.id] = Vector2i(hero.col, hero.row)
	var vanguard: String = Vanguard.holder(content, hexes) if content.tuning.vanguard_for_act(act) != Vector2i.ZERO else ""
	for unit: UnitSetup in setup.units():
		var token: UnitToken = UnitToken.make(unit.id, label_for(unit.def, content), unit.side, content.tuning.unit_radius, unit.def.has_trait("flying"), figure_for(unit.def, unit.side, form_of(unit), content))
		token.plane_pos = grid.center(unit.col, unit.row)
		token.tactic_label = unit.tactic.name if unit.tactic != null else ""
		token.path_label = path_tag(unit)
		if unit.side == EffectSource.Team.HEROES and unit.def.id == vanguard:
			token.path_label = "Vanguard" if token.path_label.is_empty() else token.path_label + " · Vanguard"
		token.in_water = water.has(Vector2i(unit.col, unit.row))
		_add_token(token)
		for i: int in unit.snares.size():
			var marker := SnareMarker.new()
			marker.hero_id = unit.id
			marker.index = i
			marker.hex = unit.snares[i]
			snare_markers.append(marker)
		if unit.lantern.x >= 0:
			var lantern := SnareMarker.new()
			lantern.hero_id = unit.id
			lantern.index = 0
			lantern.hex = unit.lantern
			lantern.lantern = true
			snare_markers.append(lantern)
	_layout()


## A picture of the place in an act's own look: "<path>_act3" where it's
## drawn, else the first act's.
static func act_art(path: String, in_act: int) -> Texture2D:
	var own: Texture2D = ArtFile.texture("%s_act%d" % [path, in_act]) if in_act > 1 else null
	return own if own != null else ArtFile.texture(path)


## The ruin a rock on `hex` is drawn as: always the same for the same hex
## (a UI rule; the sim never sees it).
static func prop_for(hex: Vector2i) -> String:
	return PROPS[posmod(hex.x * 3 + hex.y * 7, PROPS.size())]


## A hero's form: its apex's once earned, where that figure is drawn
## (docs/plans/art/asset-contract.md, section 3), else its path's once
## transformed, else "base".
static func form_of(unit: UnitSetup) -> String:
	if unit.apex != null and unit.stage == PathDef.Stage.APEX and FigureArt.has_figure(FigureArt.key_for(unit.def.id, true, unit.apex.id)):
		return unit.apex.id
	return unit.path.id if unit.path != null and unit.stage >= PathDef.Stage.TRANSFORMED else "base"


## What's named under a hero on a path while placing: "Deadeye (vow)" or,
## transformed, "Deadeye" ("": no path).
static func path_tag(unit: UnitSetup) -> String:
	if unit.path == null:
		return ""
	if unit.apex != null:
		return unit.apex.name if unit.stage == PathDef.Stage.APEX else "%s (%s vow)" % [unit.path.name, unit.apex.name]
	return unit.path.name if unit.stage == PathDef.Stage.TRANSFORMED else "%s (vow)" % unit.path.name


## Puts every unit where `player` draws it: a token for each unit the fight
## has (summons included, as they join), hidden once it falls.
func sync_fight(player: FightPlayer) -> void:
	if player.sim.has_water:
		water = player.sim.water.hexes
	if player.sim.has_void:
		void_hexes = player.sim.islands.hexes
		warned_bridges = player.sim.islands.warned_hexes()
	for unit: UnitState in player.sim.units:
		var unit_token: UnitToken = token(unit.id)
		if unit_token == null:
			var key: String = figure_for(unit.def, unit.side, "base", player.content)
			# A copy (phase 8 part 6, Lucan) stands as the figure of whoever
			# it copies (paler: UnitToken.show_state).
			var original: UnitToken = token(unit.mirror_of.id) if unit.mirror_of != null else null
			if original != null:
				key = original.art_key
			unit_token = UnitToken.make(unit.id, label_for(unit.def, player.content), unit.side, unit.radius, unit.flying, key)
			_add_token(unit_token)
		unit_token.plane_pos = unit.pos
		unit_token.visible = unit.alive
		unit_token.facing_left = faces_left(unit, unit_token.facing_left)
		unit_token.set_clock(player.drawn_time())
		unit_token.names_shown = player.paused or player.finished() or fx.hovered == unit.id
		unit_token.show_state(unit, player.sim.tick)
		unit_token.place_at(self, fx.moved_position(unit.id, player.drawn_position(unit), player.drawn_time()))
	_part_figures()
	_stack_tokens()
	_see_heroes()
	fx.update(player)
	queue_redraw()


func _add_token(unit_token: UnitToken) -> void:
	tokens.append(unit_token)
	add_child(unit_token)
	unit_token.mouse_entered.connect(func() -> void:
		fx.hovered = unit_token.unit_id
		unit_hovered.emit(unit_token.unit_id))
	unit_token.mouse_exited.connect(func() -> void:
		if fx.hovered == unit_token.unit_id:
			fx.hovered = ""
		unit_unhovered.emit(unit_token.unit_id))


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	queue_redraw()


func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fx = FightFx.make(self)
	add_child(fx)


func _ready() -> void:
	set_process(false)


## A left click let go on the board (tokens pass their clicks up to here).
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or click.pressed:
		return
	var hit: UnitToken = token_at(click.position)
	if hit != null:
		unit_clicked.emit(hit.unit_id)
	else:
		ground_clicked.emit()
		var hex: Vector2i = hex_at(click.position)
		if hex.x >= 0:
			hex_clicked.emit(hex)


## The shown token whose rect covers a pixel (its figure, and at least
## UnitToken.HIT_PX around its point, so small units are easy to click; the
## one drawn in front), or null.
func token_at(pixel: Vector2) -> UnitToken:
	var children: Array[Node] = get_children()
	for i: int in range(children.size() - 1, -1, -1):
		var found: UnitToken = children[i] as UnitToken
		if found != null and found.visible and not found.is_queued_for_deletion() and found.get_rect().has_point(pixel):
			return found
	return null


## In a melee the figures would stand in front of each other, so those too
## close together are drawn a little apart, side to side; the bigger of two
## moves less. Where they are in the fight doesn't change.
func _part_figures() -> void:
	var near: Array[UnitToken] = []
	for each: UnitToken in tokens:
		if each.visible and each.has_figure():
			near.append(each)
	var shift: Array[float] = []
	shift.resize(near.size())
	shift.fill(0.0)
	var deep: float = PART_DEPTH * hex_px()
	var most: float = PART_MOST * hex_px()
	for _pass: int in PART_PASSES:
		for i: int in near.size():
			for j: int in range(i + 1, near.size()):
				var from: Vector2 = near[i].center()
				var to: Vector2 = near[j].center()
				if absf(to.y - from.y) > deep:
					continue
				var wide: Vector2 = Vector2(near[i].figure_width(), near[j].figure_width())
				var apart: float = (to.x + shift[j]) - (from.x + shift[i])
				var lack: float = (wide.x + wide.y) * PART_SHARE - absf(apart)
				if lack <= 0.0:
					continue
				# One right on top of the other: the hero goes left.
				var way: float = signf(apart) if absf(apart) > 1.0 else (1.0 if near[i].is_hero() else -1.0)
				var share: float = wide.y / maxf(wide.x + wide.y, 1.0)
				shift[i] = clampf(shift[i] - way * lack * share, -most, most)
				shift[j] = clampf(shift[j] + way * lack * (1.0 - share), -most, most)
	for i: int in near.size():
		near[i].part_to(shift[i])


## Whoever stands in front of a hero and hides them is half seen through.
func _see_heroes() -> void:
	for each: UnitToken in tokens:
		if each.is_hero() or not each.visible or not each.has_figure():
			continue
		var over: Rect2 = each.shown_rect()
		for hero: UnitToken in tokens:
			if not hero.is_hero() or not hero.visible or not hero.has_figure() or hero.get_index() > each.get_index():
				continue
			var under: Rect2 = hero.shown_rect()
			if over.intersection(under).get_area() > under.get_area() * COVERS:
				each.modulate.a *= COVERING_ALPHA
				break


## Keeps the tokens in order down the screen, so a unit nearer the bottom
## (nearer the viewer) is drawn over the ones behind it; ties keep the
## fight's order.
func _stack_tokens() -> void:
	var standing: Array[Control] = []
	standing.append_array(tokens)
	standing.append_array(rock_props)
	var order: Array[Control] = standing.duplicate()
	var rank: Dictionary[Control, int] = {}
	for i: int in standing.size():
		rank[standing[i]] = i
	order.sort_custom(func(a: Control, b: Control) -> bool:
		var a_y: float = a.call("center").y
		var b_y: float = b.call("center").y
		return a_y < b_y if a_y != b_y else rank[a] < rank[b])
	# The tokens and ruins trade places among the children's slots they
	# already hold (the view has other children: the effects, banners, and
	# the popup).
	var slots: Array[int] = []
	for each: Control in standing:
		slots.append(each.get_index())
	slots.sort()
	for i: int in order.size():
		if order[i].get_index() != slots[i]:
			move_child(order[i], slots[i])


func token(unit_id: String) -> UnitToken:
	for found: UnitToken in tokens:
		if found.unit_id == unit_id:
			return found
	return null


## Which way a unit faces on the screen: toward its target's side, or as it
## was when its target is (nearly) straight above or below it or it has none.
func faces_left(unit: UnitState, was_left: bool) -> bool:
	if unit.target == null:
		return was_left
	var across: float = to_pixel(unit.target.pos).x - to_pixel(unit.pos).x
	return was_left if absf(across) < hex_px() / 10.0 else across < 0.0


## A unit's figure (FigureArt): a hero's form (base, or a transformed
## hero's path or apex), a companion's (drawn as a hero's base form), or its
## enemy's (a thrall raised on the heroes' side too): a specialized enemy's
## own figure where it's drawn ("enemies/rift_hound_ashback", by the
## specialization's word in `content`), else the enemy's.
static func figure_for(kit: UnitDef, team: EffectSource.Team, form: String = "base", content: ContentDb = null) -> String:
	var key: String = FigureArt.key_for(kit.id, team == EffectSource.Team.HEROES, form)
	if team == EffectSource.Team.HEROES and FigureArt.has_figure(key):
		return key
	key = FigureArt.key_for(kit.id, false)
	if content != null and content.specializations.has(kit.specialization):
		var specialized: String = "%s_%s" % [key, content.specializations[kit.specialization].name.to_snake_case()]
		if FigureArt.has_figure(specialized):
			return specialized
	return key


## A token's short label: a hero's name (its id), or the last word of an
## enemy's ("Rift Pup" -> "Pup"), before any "of" ("The Heart of the Rift"
## -> "Heart").
static func label_for(kit: UnitDef, content: ContentDb) -> String:
	if content.heroes.has(kit.id):
		return kit.id.capitalize()
	var words: PackedStringArray = kit.name.get_slice(" of ", 0).split(" ", false)
	return words[words.size() - 1] if not words.is_empty() else kit.id


# --- the plane and the screen ------------------------------------------------------

## Where a point on the plane is drawn.
func to_pixel(point: Vector2i) -> Vector2:
	return to_pixel_f(Vector2(point))


## to_pixel for a point between whole units (a unit drawn mid-step).
func to_pixel_f(point: Vector2) -> Vector2:
	return _origin + Vector2(point.y - drawn_rect.position.y, (point.x - drawn_rect.position.x) * TILT) * scale_px


## The point on the plane under a pixel (rounded to a whole unit).
func to_plane(pixel: Vector2) -> Vector2i:
	var along: Vector2 = (pixel - _origin) / scale_px / Vector2(1.0, TILT)
	return Vector2i(roundi(along.y) + drawn_rect.position.x, roundi(along.x) + drawn_rect.position.y)


## Where a rect on the plane is drawn.
func rect_to_pixels(rect: Rect2i) -> Rect2:
	var a: Vector2 = to_pixel(rect.position)
	return Rect2(a, to_pixel(rect.end) - a).abs()


## Where the board lies: its part of the stage's picture, where that covers
## the view.
func seat() -> Rect2:
	var grown: float = maxf(size.x / STAGE.x, size.y / STAGE.y)
	var corner: Vector2 = (size - STAGE * grown) / 2.0
	return Rect2(corner + SEAT.position * grown, SEAT.size * grown)


## The hex under a pixel, or (-1, -1) off the board.
func hex_at(pixel: Vector2) -> Vector2i:
	var point: Vector2i = to_plane(pixel)
	if not board.has_point(point):
		return Vector2i(-1, -1)
	var index: int = grid.nearest_hex(point)
	return Vector2i(grid.col_of(index), grid.row_of(index))


## Pixels per hex (HEX plane units).
func hex_px() -> float:
	return scale_px * HexGrid.HEX


# --- placement --------------------------------------------------------------------

## True for a hero's token while placing: it can be dragged.
func can_drag(unit_token: UnitToken) -> bool:
	return mode == Mode.PLACEMENT and unit_token.is_hero()


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	_light_under(at_position, data)
	return mode == Mode.PLACEMENT and data is Dictionary and ((data as Dictionary).has("hero") or (data as Dictionary).has("snare"))


## Lights the hex a dragged hero is over.
func _light_under(at_position: Vector2, data: Variant) -> void:
	if mode != Mode.PLACEMENT or not data is Dictionary or not (data as Dictionary).has("hero") or not may_stand.is_valid():
		return
	var hex: Vector2i = hex_at(at_position)
	if hex == over_hex:
		return
	over_hex = hex
	over_takes = hex.x >= 0 and may_stand.call(String((data as Dictionary)["hero"]), hex)
	queue_redraw()


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var hex: Vector2i = hex_at(at_position)
	if hex.x < 0:
		return
	var dropped: Dictionary = data
	if dropped.has("snare"):
		snare_dropped.emit(String(dropped["snare"]), int(dropped["index"]), hex)
	else:
		hero_dropped.emit(String(dropped["hero"]), hex)


## Dragging a snare's marker (a drag that starts on a token is the token's).
func _get_drag_data(at_position: Vector2) -> Variant:
	var marker: SnareMarker = snare_at(at_position)
	if mode != Mode.PLACEMENT or marker == null:
		return null
	var preview := SnarePreview.new()
	preview.reach = snare_px()
	preview.modulate.a = 0.8
	set_drag_preview(preview)
	return {"snare": marker.hero_id, "index": marker.index}


## The snare marker under a pixel while placing, or null.
func snare_at(pixel: Vector2) -> SnareMarker:
	var reach: float = maxf(snare_px(), UnitToken.HIT_PX)
	for marker: SnareMarker in snare_markers:
		if to_pixel(grid.center(marker.hex.x, marker.hex.y)).distance_to(pixel) <= reach:
			return marker
	return null


## A snare's radius on screen.
func snare_px() -> float:
	return maxf(Snares.RADIUS * scale_px * 0.7, 6.0)


## A placed lantern's mark (phase 5c step 7d): a warm ring with a dot.
static func draw_lantern(canvas: CanvasItem, at: Vector2, reach: float) -> void:
	canvas.draw_arc(at, reach, 0.0, TAU, 32, LANTERN_COLOR, 2.5, true)
	canvas.draw_circle(at, reach * 0.35, LANTERN_COLOR)


## A snare's mark: a ring with a cross in it.
static func draw_snare(canvas: CanvasItem, at: Vector2, reach: float, color: Color) -> void:
	canvas.draw_arc(at, reach, 0.0, TAU, 20, color, 2.0, true)
	canvas.draw_line(at - Vector2(reach, reach) * 0.6, at + Vector2(reach, reach) * 0.6, color, 2.0, true)
	canvas.draw_line(at - Vector2(reach, -reach) * 0.6, at + Vector2(reach, -reach) * 0.6, color, 2.0, true)


## Flashes a hex red for a moment (a refused move).
func flash_hex(hex: Vector2i) -> void:
	flashing = hex
	_flash_left = FLASH_SECONDS
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if _flash_left <= 0.0:
		set_process(false)
		return
	_flash_left -= delta
	if _flash_left <= 0.0:
		flashing = Vector2i(-1, -1)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
	elif what == NOTIFICATION_DRAG_BEGIN:
		var dragged: Variant = get_viewport().gui_get_drag_data()
		var lifted: UnitToken = token(String((dragged as Dictionary).get("hero", ""))) if dragged is Dictionary else null
		if lifted != null:
			lifted.modulate.a = LIFTED_ALPHA
	elif what == NOTIFICATION_DRAG_END:
		over_hex = Vector2i(-1, -1)
		if mode == Mode.PLACEMENT:
			for each: UnitToken in tokens:
				each.modulate.a = 1.0
		queue_redraw()


func _layout() -> void:
	if grid == null:
		return
	var room: Rect2 = seat()
	var flat := Vector2(drawn_rect.size.y, drawn_rect.size.x * TILT)
	scale_px = maxf(minf(room.size.x / flat.x, room.size.y / flat.y), 0.001)
	# _origin is the drawn area's top-left corner on the screen.
	_origin = room.get_center() - flat * scale_px / 2.0
	for unit_token: UnitToken in tokens:
		unit_token.place(self)
	for prop: RockProp in rock_props:
		prop.place(self)
	_stack_tokens()
	queue_redraw()


# --- drawing -------------------------------------------------------------------

func _draw() -> void:
	if grid == null:
		return
	_draw_water()
	_draw_void()
	for hex: Vector2i in warned_bridges:
		draw_colored_polygon(hex_corners(grid.center(hex.x, hex.y)), WARNED_BRIDGE)
	for index: int in grid.size():
		var col: int = grid.col_of(index)
		var row: int = grid.row_of(index)
		if not void_hexes.is_empty() and void_hexes.has(Vector2i(col, row)):
			continue
		if mode == Mode.FIGHT:
			continue
		var corners: PackedVector2Array = hex_corners(grid.center(col, row), HEX_INSET)
		if ZONE_FILLS[grid.zone(row)].a > 0.0:
			draw_colored_polygon(corners, ZONE_FILLS[grid.zone(row)])
			corners.append(corners[0])
			draw_polyline(corners, ZONE_EDGES[grid.zone(row)], 2.0, true)
	if mode == Mode.PLACEMENT and over_hex.x >= 0:
		var lit: PackedVector2Array = hex_corners(grid.center(over_hex.x, over_hex.y), HEX_INSET)
		draw_colored_polygon(lit, HEX_TAKES if over_takes else HEX_REFUSES)
		if not over_takes:
			for each: Array in [[lit[1], lit[4]], [lit[2], lit[5]]]:
				UiStyle.drag_along(self, (each[0] as Vector2).lerp(each[1], 0.2), (each[0] as Vector2).lerp(each[1], 0.8), hex_px() * 0.09, Color(UiStyle.BONE_100, 0.75))
	if flashing.x >= 0:
		var flash := FLASH
		flash.a *= clampf(_flash_left / FLASH_SECONDS, 0.0, 1.0)
		draw_colored_polygon(hex_corners(grid.center(flashing.x, flashing.y)), flash)
	if mode == Mode.FIGHT:
		fx.draw_ground(self)
	else:
		for marker: SnareMarker in snare_markers:
			if marker.lantern:
				draw_lantern(self, to_pixel(grid.center(marker.hex.x, marker.hex.y)), snare_px())
			else:
				draw_snare(self, to_pixel(grid.center(marker.hex.x, marker.hex.y)), snare_px(), SNARE_COLOR)


## The hex past edge `i` (from corner i to corner i + 1) of `hex`, or
## (-1, -1) off the board.
func _neighbor(hex: Vector2i, i: int) -> Vector2i:
	var angle: float = (i + 0.5) * TAU / 6.0
	var at := Vector2i((Vector2(grid.center(hex.x, hex.y)) + Vector2(cos(angle), sin(angle)) * HexGrid.HEX).round())
	if not board.has_point(at):
		return Vector2i(-1, -1)
	var index: int = grid.nearest_hex(at)
	return Vector2i(grid.col_of(index), grid.row_of(index))


## The shallows: their tile, drifting, with a bright line and a dark bank
## where they meet the ground.
func _draw_water() -> void:
	var tile: Texture2D = ArtFile.texture(ART_DIR + "water_tile")
	var drift: Vector2 = WATER_DRIFT * (Time.get_ticks_msec() / 1000.0)
	for hex: Vector2i in water:
		var pool: PackedVector2Array = hex_corners(grid.center(hex.x, hex.y))
		if tile == null:
			draw_colored_polygon(pool, WATER_FILL)
			continue
		var uvs := PackedVector2Array()
		for corner: Vector2 in pool:
			uvs.append((corner - _origin) / Vector2(1.0, TILT) / (WATER_TILE_HEXES * hex_px()) + drift)
		draw_colored_polygon(_grown(pool), WATER_TINT, uvs, tile)
	var wide: float = maxf(hex_px() * 0.03, 1.5)
	for hex: Vector2i in water:
		var pool: PackedVector2Array = hex_corners(grid.center(hex.x, hex.y))
		for i: int in 6:
			if water.has(_neighbor(hex, i)):
				continue
			var a: Vector2 = pool[i]
			var b: Vector2 = pool[(i + 1) % 6]
			if _is_far_side(pool, i):
				# The bank behind it, in shade.
				var down := Vector2(0.0, wide * 2.4)
				draw_colored_polygon(PackedVector2Array([a, b, b + down, a + down]), WATER_BANK)
			UiStyle.drag_along(self, a, b, wide * (1.6 + 1.2 * absf(sin(hex.x * 2.3 + hex.y * 1.3 + i))), WATER_EDGE)


## The void: the sky through the island, under the rock of the ground above.
func _draw_void() -> void:
	var deep := Vector2(0.0, CLIFF_HEXES * hex_px())
	var line: float = maxf(hex_px() * 0.035, 1.5)
	var rock: Color = CLIFFS[clampi(act - 1, 0, CLIFFS.size() - 1)]
	for hex: Vector2i in void_hexes:
		_draw_sky(hex_corners(grid.center(hex.x, hex.y)))
	for hex: Vector2i in void_hexes:
		var hole: PackedVector2Array = hex_corners(grid.center(hex.x, hex.y))
		for i: int in 6:
			var beyond: Vector2i = _neighbor(hex, i)
			if beyond.x < 0 or void_hexes.has(beyond) or not _is_far_side(hole, i):
				continue
			# The rock under the ground behind it, one slab a side.
			var a: Vector2 = hole[i]
			var b: Vector2 = hole[(i + 1) % 6]
			for slab: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([a, b, b + deep, a + deep]), hole):
				# Lit at the lip and lost in the dark below.
				var shades := PackedColorArray()
				for point: Vector2 in slab:
					var down: float = clampf((point.y - lerpf(a.y, b.y, inverse_lerp(a.x, b.x, point.x) if not is_equal_approx(a.x, b.x) else 0.5)) / deep.y, 0.0, 1.0)
					shades.append(rock.darkened(0.42 if a.x > b.x else 0.55).lerp(VOID_EDGE, down))
				draw_polygon(slab, shades)
			for crack: int in 4:
				# Where the rock has split: a few drags straight down.
				var t: float = 0.14 + 0.24 * crack + 0.07 * sin(hex.x * 5.3 + hex.y * 2.9 + crack * 1.9 + i)
				var from: Vector2 = a.lerp(b, t)
				var fall: float = 0.45 + 0.40 * absf(sin(hex.x * 2.3 + hex.y * 4.1 + crack * 2.7))
				UiStyle.drag_along(self, from + deep * 0.10, from + deep * fall, line * (1.6 + 1.4 * absf(cos(crack * 2.1 + hex.x))), Color(rock.darkened(0.30), 0.38) if crack % 2 == 0 else Color(rock.darkened(0.75), 0.8))
	for hex: Vector2i in void_hexes:
		var hole: PackedVector2Array = hex_corners(grid.center(hex.x, hex.y))
		for i: int in 6:
			if not void_hexes.has(_neighbor(hex, i)):
				UiStyle.drag_along(self, hole[i], hole[(i + 1) % 6], line * (0.8 + 0.7 * absf(sin(hex.x * 3.1 + hex.y * 1.7 + i))), rock.darkened(0.10) if _is_far_side(hole, i) else VOID_EDGE)


## A hex a hair bigger, so neighbors leave no seam.
static func _grown(hex: PackedVector2Array) -> PackedVector2Array:
	var middle: Vector2 = (hex[0] + hex[3]) / 2.0
	var bigger := PackedVector2Array()
	for corner: Vector2 in hex:
		bigger.append(corner + (corner - middle).normalized() * 0.75)
	return bigger


## Whether a hex's side `i` (corner i to the next) is on its far side, up
## the screen.
static func _is_far_side(hex: PackedVector2Array, i: int) -> bool:
	return hex[i].y + hex[(i + 1) % 6].y < hex[0].y + hex[3].y - 0.5


## The sky behind the view, seen through `hole`.
func _draw_sky(hole: PackedVector2Array) -> void:
	if sky == null or sky.texture == null or sky.size.x <= 0.0 or sky.size.y <= 0.0:
		draw_colored_polygon(hole, VOID_FILL)
		return
	var picture: Vector2 = sky.texture.get_size()
	var grown: float = maxf(sky.size.x / picture.x, sky.size.y / picture.y)
	var corner: Vector2 = (sky.size - picture * grown) / 2.0
	var across: Transform2D = sky.get_global_transform().affine_inverse() * get_global_transform()
	var uvs := PackedVector2Array()
	for at: Vector2 in hole:
		uvs.append((across * at - corner) / (picture * grown))
	draw_colored_polygon(_grown(hole), VOID_DEPTH, uvs, sky.texture)


## Tiles `texture` over `rect` at `tile_px` pixels a tile, lined up with the
## board's top-left corner so neighboring rects' tiles meet.
func draw_tiled(canvas: CanvasItem, texture: Texture2D, rect: Rect2, tile_px: float, modulate_color: Color = Color.WHITE) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or tile_px <= 0.0:
		return
	var per_px: Vector2 = texture.get_size() / tile_px / Vector2(1.0, TILT)
	var from: Vector2 = (rect.position - rect_to_pixels(drawn_rect).position) * per_px
	canvas.draw_texture_rect_region(texture, rect, Rect2(from, rect.size * per_px), modulate_color)


## A hex's six corners in pixels, `share` of the way out.
func hex_corners(center: Vector2i, share: float = 1.0) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for i: int in 6:
		var angle: float = i * TAU / 6.0
		corners.append(to_pixel_f(Vector2(center) + Vector2(cos(angle), sin(angle)) * HEX_CORNER * share))
	return corners
