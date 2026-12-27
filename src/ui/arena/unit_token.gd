class_name UnitToken
extends Control
## One unit on the board (docs/plans/phases/rebuild-phase3-fight-sandbox.md, sections
## 2 and 8): its figure (FigureArt), standing where the unit is on the plane,
## over a small ring (gold for heroes, red for enemies; phase 5b), with its
## short name under it.
## Figures face right; a unit faces the side its target is on (enemies
## face left until they have one; ArenaView.faces_left). A kit without art
## is drawn as a circle of the unit's own radius instead, warm for heroes
## and cold for enemies.
## A figure is FIGURE_HEXES tall (its whole canvas), so a pup is small and
## a sentinel big. Units are small on the plane (0.2 hex wide since
## playtest gate 1), so the ring is never drawn under MIN_BODY_PX, the bars
## keep a fixed width, and the token's own rect (what hovers, clicks, and
## drags) covers the figure and at least HIT_PX around the unit's point.
## A figure with a sheet (FigureSheet) moves: it breathes while it stands,
## walks, winds up its attack as its cooldown runs out and strikes on the
## hit, casts, and flinches, all on the fight's own clock, so it pauses and
## speeds up with the fight (a still is drawn as it is).
## `ArenaView` places it. In a fight, show_state() gives it the unit's bars
## (section 5): HP with any Shield after it and mana under that (only for a
## unit with a mana signature), over the figure's head, with a tag per
## status (with stacks for damage over time) in a row over them; and a cast
## bar under its feet while it casts. A hero's name always shows; an
## enemy's only while placing, paused, or hovered (`names_shown`), so a
## crowd stays readable. A stealthed unit is drawn see-through.
## While placing, a hero's token can be dragged (drops on a token go to the
## view, as if on the hex it stands on), and a hero's tactic is named under
## its name (phase 3b).

const HERO_FILL := UiStyle.MOSS_400
const ENEMY_FILL := UiStyle.RIFT_500
const ENEMY_TEXT := UiStyle.BONE_100
const LINE := UiStyle.UMBER_900
const SHADOW := Color(0.0, 0.0, 0.0, 0.45)
const BAR_BACK := Color(0.05, 0.04, 0.035, 0.88)
const HERO_HP := UiStyle.GOOD
const ENEMY_HP := UiStyle.BAD
const MANA := Color("9cc0cc")
## The ring under a figure's feet, as in the arena look test: gold for
## heroes, red for enemies, over a soft shadow.
const HERO_RING := Color("ece0c2")
const ENEMY_RING := Color("c9402c")
const RING_SHADOW := Color(0.16, 0.12, 0.06, 0.35)
## The ripple round a unit standing on water (phase 8 part 3).
const RIPPLE := Color(0.78, 0.92, 1.0, 0.75)
const CAST := UiStyle.CLAY_300
## Tags for the statuses that aren't damage over time (by StatusDef.Kind).
const STATUS_TAGS: Dictionary = {
	StatusDef.Kind.ROOT: "ROOT", StatusDef.Kind.STUN: "STUN", StatusDef.Kind.SLOW: "SLOW", StatusDef.Kind.TAUNT: "TAUNT",
	StatusDef.Kind.SILENCE: "SIL", StatusDef.Kind.MARKED: "MARK", StatusDef.Kind.UNDYING: "UNDY", StatusDef.Kind.ENGAGED: "ENG",
	StatusDef.Kind.STEALTH: "HID", StatusDef.Kind.WARDED: "WARD", StatusDef.Kind.BOOST: "UP", StatusDef.Kind.GROUNDED: "GRND",
	StatusDef.Kind.CONFUSED: "CONF", StatusDef.Kind.CONTROLLED: "CTRL",
}
const STATUS_COLORS: Dictionary = {
	StatusDef.Kind.ROOT: Color("8fbf5a"), StatusDef.Kind.STUN: Color("f0d060"), StatusDef.Kind.SLOW: Color("7fb8d8"),
	StatusDef.Kind.TAUNT: Color("e07050"), StatusDef.Kind.SILENCE: Color("b79cf0"), StatusDef.Kind.MARKED: Color("ff8a80"),
	StatusDef.Kind.UNDYING: Color("f1e6cc"), StatusDef.Kind.ENGAGED: Color("c9993b"),
	StatusDef.Kind.STEALTH: Color("9aa7b8"), StatusDef.Kind.WARDED: Color("8fd0c8"), StatusDef.Kind.BOOST: Color("ffd27f"),
	StatusDef.Kind.GROUNDED: Color("b08a5a"), StatusDef.Kind.CONFUSED: Color("e0a0e8"), StatusDef.Kind.CONTROLLED: Color("c890ff"),
}
## Status art (docs/plans/art/asset-contract.md, section 6): a status with a
## file here, by its id, is drawn as its icon and its stacks, not its word.
const STATUS_ART: String = "res://art/ui/statuses/%s"
## How see-through a stealthed unit is drawn.
const STEALTH_ALPHA: float = 0.4
## A copy (phase 8 part 6, Lucan) is drawn paler than whoever it copies.
const COPY_ALPHA: float = 0.7
## How far above its shadow a flier without art is drawn, in its own radii
## (a flier's figure is drawn in the air already).
const FLIGHT_LIFT: float = 0.35
## A figure's canvas height, in hexes.
const FIGURE_HEXES: float = 1.85
## How much of the way aside a figure slides each time (part_to).
const PART_PACE: float = 0.25
## The ring under a figure's feet: how much flatter than wide it is.
const RING_FLAT: float = ArenaView.TILT
## The smallest circle drawn, the smallest half-width to hover or grab, and
## the bars' and text's sizes, in pixels.
const MIN_BODY_PX: float = 8.0
const HIT_PX: float = 16.0
const BAR_WIDTH: float = 52.0
const BAR_HEIGHT: float = 6.0
const LABEL_SIZE: int = 15
const TAG_SIZE: int = 13
## A status icon's side; it has its own dark line, so it needs no plate.
const ICON_SIDE: float = 25.0
## A status row's room for one tag, and how many fit before "+N".
const TAG_GAP: float = 2.0
const MAX_TAGS: int = 5
## How a figure moves, in seconds of the fight: how long before its hit an
## attack winds up, and how long its follow-through, a cast's, and a flinch
## last. WINDUP_SHARE of the attack's frames come before the hit.
const WINDUP: float = 0.32
const WINDUP_SHARE: float = 0.45
const FOLLOW: float = 0.42
const CAST_FOLLOW: float = 0.55
const CAST_SHARE: float = 0.55
const FLINCH: float = 0.24
## A unit is walking if it moved within this long.
const WALKING: float = 0.12
const FLASH: float = 0.12
const NEVER: float = -100.0

var unit_id: String
var label_text: String
## While placing: the hero's tactic's name ("": none).
var tactic_label: String = ""
## While placing: the hero's path, as ArenaView.path_tag names it ("": none).
var path_label: String = ""
var side: EffectSource.Team
## Its radius on the plane, and where it stands there.
var radius: int
var flying: bool = false
var plane_pos: Vector2i
## Its figure (FigureArt's key; null texture without art), what the figure
## covers of its canvas, and which way it faces.
var art_key: String = ""
var figure: Texture2D = null
var figure_bounds: Rect2 = Rect2(Vector2.ZERO, FigureArt.CANVAS)
## Its canvas and feet (FigureArt: twice the size for a boss), and the
## manifest's head and muzzle, in canvas units.
var figure_canvas: Vector2 = FigureArt.CANVAS
var figure_feet: Vector2 = FigureArt.FEET
var figure_head: Vector2 = Vector2.ZERO
var figure_muzzle: Vector2 = Vector2.ZERO
var facing_left: bool = false
## How far beside its point it's drawn, in pixels, so a melee can be read
## (ArenaView._part_figures). `feet` has it in; center() doesn't.
var aside: float = 0.0
## Its radius on screen, the figure's pixels per canvas pixel, and where
## the unit's point is in the token's rect (set by place()).
var radius_px: float = 0.0
var figure_scale: float = 0.0
var feet: Vector2 = Vector2.ZERO
## In a fight (show_state): shares of the bars, 0 to 1; mana and cast are -1
## when there's no bar to show.
var in_fight: bool = false
var hp_share: float = 1.0
var shield_share: float = 0.0
var mana_share: float = -1.0
var cast_share: float = -1.0
## [text, color, icon (null without art), stacks ("" for none)] per status,
## in the unit's status order.
var status_tags: Array[Array] = []
## Standing on water (phase 8 part 3): a ripple round its ring.
var in_water: bool = false
## An enemy's name shows (a hero's always does): placing, paused, hovered.
var names_shown: bool = true
## Its frames (null: a still), the fight's clock in seconds (or real time
## while placing), and when it last struck, cast, was hit, and moved.
var sheet: FigureSheet = null
var clock: float = 0.0
var struck_at: float = NEVER
var cast_at: float = NEVER
var hurt_at: float = NEVER
var moved_at: float = NEVER
## Seconds until its basic attack is ready while it stands in reach (-1:
## not about to attack).
var strikes_in: float = -1.0
var _view: ArenaView = null


static func make(id: String, text: String, team: EffectSource.Team, unit_radius: int, flies: bool = false, figure_key: String = "") -> UnitToken:
	var token := UnitToken.new()
	token.unit_id = id
	token.label_text = text
	token.side = team
	token.radius = unit_radius
	token.flying = flies
	token.art_key = figure_key
	token.figure = FigureArt.texture(figure_key)
	token.figure_bounds = FigureArt.bounds(figure_key)
	token.figure_canvas = FigureArt.canvas(figure_key)
	token.figure_feet = FigureArt.feet(figure_key)
	token.figure_head = FigureArt.head(figure_key)
	token.figure_muzzle = FigureArt.muzzle(figure_key)
	token.sheet = FigureArt.sheet(figure_key)
	token.clock = absf(float(hash(id) % 1000)) / 1000.0
	token.facing_left = team != EffectSource.Team.HEROES
	token.name = id.replace("#", "_")
	token.mouse_filter = Control.MOUSE_FILTER_PASS
	token.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return token


func is_hero() -> bool:
	return side == EffectSource.Team.HEROES


func has_figure() -> bool:
	return figure != null


## The screen point the unit stands on (its point on the plane).
func center() -> Vector2:
	return position + feet - Vector2(aside, 0.0)


## The radius its circle (or the ring under its figure) is drawn at.
func body_px() -> float:
	return maxf(radius_px, MIN_BODY_PX)


const NOWHERE := Vector2i(-99999, -99999)
## Where it stood at the last show_state (to know it's walking).
var _stood_at: Vector2i = NOWHERE

## Where it was last drawn on the plane (between whole units mid-step).
var drawn_at: Vector2 = Vector2.ZERO


## Puts it where `view` draws its plane position, at the view's scale.
func place(view: ArenaView) -> void:
	place_at(view, Vector2(plane_pos))


## Puts it where `view` draws `point` on the plane.
func place_at(view: ArenaView, point: Vector2) -> void:
	_view = view
	drawn_at = point
	radius_px = radius * view.scale_px
	figure_scale = FIGURE_HEXES * view.hex_px() / FigureArt.CANVAS.y
	var at: Vector2 = view.to_pixel_f(point)
	var half: float = maxf(radius_px, HIT_PX)
	var rect := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
	if has_figure():
		var drawn: Rect2 = figure_rect()
		rect = rect.merge(Rect2(drawn.position + at, drawn.size))
	position = rect.position
	size = rect.size
	feet = at - rect.position + Vector2(aside, 0.0)
	queue_redraw()


## Slides to `across` pixels beside its point, a part of the way each time
## it's called.
func part_to(across: float) -> void:
	if is_equal_approx(aside, across):
		return
	aside = lerpf(aside, across, PART_PACE) if absf(across - aside) > 0.5 else across
	place_at(_view, drawn_at)


## How wide its figure's drawn, in pixels.
func figure_width() -> float:
	return figure_bounds.size.x * figure_scale


## What the figure covers, relative to the unit's point.
func figure_rect() -> Rect2:
	var left: float = figure_feet.x - figure_bounds.end.x if facing_left else figure_bounds.position.x - figure_feet.x
	return Rect2(Vector2(left, figure_bounds.position.y - figure_feet.y) * figure_scale + Vector2(aside, 0.0), figure_bounds.size * figure_scale)


## The same, where it is in the view.
func shown_rect() -> Rect2:
	var covered: Rect2 = figure_rect()
	return Rect2(center() + covered.position, covered.size)


## A point on the figure's canvas, relative to the unit's point (mirrored
## when it faces left).
func canvas_offset(at: Vector2) -> Vector2:
	var from_feet: Vector2 = (at - figure_feet) * figure_scale
	return Vector2((-from_feet.x if facing_left else from_feet.x) + aside, from_feet.y)


## Where the top of its head is (the manifest's head; the top of the circle
## without art), relative to the unit's point.
func head_offset() -> Vector2:
	if has_figure():
		return Vector2(aside, canvas_offset(figure_head).y)
	return Vector2(0.0, -body_px() * ((1.0 + FLIGHT_LIFT) if flying else 1.0))


## Where its shots leave from (the manifest's muzzle, else the middle of its
## figure), relative to the unit's point.
func muzzle_offset() -> Vector2:
	if has_figure():
		return canvas_offset(figure_muzzle)
	return body_offset()


## The middle of its body, relative to the unit's point (where shots and
## swipes land).
func body_offset() -> Vector2:
	if has_figure():
		var drawn: Rect2 = figure_rect()
		return Vector2(aside, (drawn.position.y + minf(drawn.end.y, 0.0)) / 2.0)
	return Vector2(0.0, -body_px() * FLIGHT_LIFT if flying else 0.0)


## Where the top of its bars is, relative to the unit's point (numbers and
## names pop up over it).
func over_bars_offset() -> Vector2:
	return head_offset() - Vector2(0.0, 3.0 + BAR_HEIGHT * (2.0 if mana_share >= 0.0 else 1.0) + 1.0)


## The fight's clock (ticks, between whole ones too): seeking back forgets
## the moves that haven't happened yet.
func set_clock(ticks: float) -> void:
	var now: float = ticks / FixedMath.TICKS_PER_SECOND
	if now < clock:
		struck_at = NEVER
		cast_at = NEVER
		hurt_at = NEVER
		moved_at = NEVER
	clock = now


## Something it did or took, from the log, at `tick`.
func strike(tick: int) -> void:
	struck_at = float(tick) / FixedMath.TICKS_PER_SECOND


func cast(tick: int) -> void:
	cast_at = float(tick) / FixedMath.TICKS_PER_SECOND


func hurt(tick: int) -> void:
	hurt_at = float(tick) / FixedMath.TICKS_PER_SECOND


## The move it's in and how far along it is, 0 to 1.
func shown_move() -> Array:
	if in_fight:
		if cast_share >= 0.0:
			return [FigureSheet.CAST, cast_share * CAST_SHARE]
		if clock - cast_at < CAST_FOLLOW:
			return [FigureSheet.CAST, lerpf(CAST_SHARE, 1.0, (clock - cast_at) / CAST_FOLLOW)]
		if clock - struck_at < FOLLOW:
			return [FigureSheet.ATTACK, lerpf(WINDUP_SHARE, 1.0, (clock - struck_at) / FOLLOW)]
		if clock - moved_at < WALKING:
			return [FigureSheet.WALK, _round(FigureSheet.WALK, clock)]
		if strikes_in >= 0.0 and strikes_in < WINDUP:
			return [FigureSheet.ATTACK, WINDUP_SHARE * (1.0 - strikes_in / WINDUP)]
		if clock - hurt_at < FLINCH:
			return [FigureSheet.HIT, (clock - hurt_at) / FLINCH]
	return [FigureSheet.IDLE, _round(FigureSheet.IDLE, clock + absf(float(hash(unit_id) % 997)) / 997.0 * StillMotion.BREATH)]


## The move it's in and which of its sheet's frames shows now.
func shown_frame() -> Array:
	var shown: Array = shown_move()
	var move: FigureSheet.Move = sheet.move(shown[0])
	return [shown[0], clampi(int(float(shown[1]) * move.frames), 0, move.frames - 1)]


## How far round a move that loops is at `seconds`.
func _round(id: String, seconds: float) -> float:
	var whole: float = StillMotion.STRIDE if id == FigureSheet.WALK else StillMotion.BREATH
	if sheet != null:
		whole = sheet.move(id).seconds
	return fposmod(seconds / whole, 1.0)


## While placing, it breathes in real time.
func _process(delta: float) -> void:
	if in_fight or not has_figure():
		set_process(false)
		return
	clock += delta
	queue_redraw()


## Reads the unit's bars and statuses (a fight's `tick` for the cast bar).
func show_state(unit: UnitState, tick: int) -> void:
	in_fight = true
	if unit.pos != _stood_at:
		if _stood_at != NOWHERE:
			moved_at = clock
		_stood_at = unit.pos
	strikes_in = -1.0
	var reach: UnitState = unit.target
	if unit.attack != null and reach != null and reach.alive and unit.attack_rate_bp > 0 and ArenaPlane.length_sq(reach.pos - unit.pos) <= unit.reach_sq:
		strikes_in = float(unit.attack.needed - unit.attack.progress_bp) / unit.attack_rate_bp / FixedMath.TICKS_PER_SECOND
	hp_share = float(unit.hp) / maxf(unit.max_hp, 1.0)
	shield_share = float(unit.shield) / maxf(unit.max_hp, 1.0)
	mana_share = minf(float(unit.mana) / unit.mana_cap, 1.0) if unit.mana_cap > 0 else -1.0
	cast_share = -1.0
	var signature: AbilityState = unit.signature
	if signature != null and signature.casting() and signature.def.cast_ticks > 0:
		cast_share = clampf(1.0 - float(signature.cast_ends_at - tick) / signature.def.cast_ticks, 0.0, 1.0)
	in_water = unit.on_water
	# A controlled enemy fights for the heroes: its ring turns gold while it does.
	side = unit.side
	status_tags.clear()
	for state: StatusState in unit.statuses:
		status_tags.append(status_tag(state))
	modulate.a = (STEALTH_ALPHA if Statuses.is_stealthed(unit) else 1.0) * (COPY_ALPHA if unit.mirror_of != null else 1.0)
	queue_redraw()


## A status's short tag, color, art, and stacks: "STUN", or "BRN 4" with its
## stacks.
static func status_tag(state: StatusState) -> Array:
	var tag: String = STATUS_TAGS.get(state.def.kind, state.def.name.left(4).to_upper())
	var color: Color = STATUS_COLORS.get(state.def.kind, UiStyle.TEXT)
	var stacks: String = ""
	if state.def.kind == StatusDef.Kind.DAMAGE_OVER_TIME:
		tag = UiStyle.STATUS_TAGS.get(state.def.id, state.def.name.left(3).to_upper())
		color = UiStyle.STATUS_COLORS.get(state.def.id, UiStyle.EMBER)
		stacks = "%d" % state.total_stacks()
	elif state.timed_stacks() > 1:
		# A stacking boost, or stacked Marks (phase 5c step 5c): "UP 3".
		stacks = "%d" % state.timed_stacks()
	if not stacks.is_empty():
		tag = "%s %s" % [tag, stacks]
	elif weakens(state.def):
		tag = "DOWN"
		color = STATUS_COLORS[StatusDef.Kind.MARKED]
	return [tag, color, status_art(state.def), stacks]


## A status's icon: its own, or its kind's (null without either).
static func status_art(def: StatusDef) -> Texture2D:
	var own: Texture2D = ArtFile.texture(STATUS_ART % def.id)
	return own if own != null else ArtFile.texture(STATUS_ART % ("weakened" if weakens(def) else StatusDef.KIND_NAMES[def.kind]))


## If a "boost" is one its holder would rather not have: it lowers a stat, or
## makes it miss.
static func weakens(def: StatusDef) -> bool:
	for i: int in def.boost_stats.size():
		var stat: String = AuraDef.STAT_NAMES[def.boost_stats[i]]
		if stat == "miss_bp" or def.boost_values[i] < (FixedMath.BP_ONE if stat in ["damage_bp", "healing_taken_bp"] else 0):
			return true
	return false


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _view == null or not _view.can_drag(self):
		return null
	if get_viewport().gui_is_dragging():
		_set_preview()
	return {"hero": unit_id}


## A see-through copy of the token under the pointer while it's dragged.
func _set_preview() -> void:
	var preview := UnitToken.make(unit_id, label_text, side, radius, flying, art_key)
	preview.radius_px = radius_px
	preview.figure_scale = figure_scale
	preview.facing_left = facing_left
	preview.size = size
	preview.feet = feet
	preview.modulate.a = 0.8
	var holder := Control.new()
	holder.add_child(preview)
	preview.position = -feet
	set_drag_preview(holder)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return _view != null and _view._can_drop_data(center(), data)


## A drop anywhere on the token (its figure reaches into the hex behind)
## counts for the hex it stands on.
func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_view._drop_data(center(), data)


func _draw() -> void:
	var below: float
	var body_radius: float = body_px()
	if has_figure():
		# The ring under its feet, then the figure standing on it.
		var ring_radius: float = maxf(body_radius, MIN_BODY_PX * 1.25)
		draw_set_transform(feet, 0.0, Vector2(1.0, RING_FLAT))
		draw_circle(Vector2.ZERO, ring_radius, RING_SHADOW)
		if in_water:
			draw_arc(Vector2.ZERO, ring_radius * 1.35, 0.0, TAU, 32, RIPPLE, 1.5 / RING_FLAT, true)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 32, HERO_RING if is_hero() else ENEMY_RING, 2.5 / RING_FLAT, true)
		draw_set_transform(feet, 0.0, Vector2(-figure_scale if facing_left else figure_scale, figure_scale))
		var hit: float = 1.0 - clampf((clock - hurt_at) / FLASH, 0.0, 1.0) if in_fight else 0.0
		# A painting is all lights and darks already: half the flash shows.
		if sheet == null:
			hit *= 0.28
		var tint := Color(1.0 + hit * 1.6, 1.0 + hit * 1.4, 1.0 + hit * 1.2)
		if sheet != null:
			var shown: Array = shown_frame()
			draw_texture_rect_region(sheet.texture, sheet.move(shown[0]).drawn, sheet.region(shown[0], shown[1]), tint)
		else:
			var moved: Array = shown_move()
			StillMotion.draw(self, figure, figure_canvas, figure_feet, StillMotion.pose(moved[0], moved[1]), tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		below = feet.y + ring_radius * RING_FLAT + 2.0
	else:
		var body: Vector2 = feet
		if in_water:
			draw_arc(feet, body_radius * 1.35, 0.0, TAU, 32, RIPPLE, 1.5, true)
		if flying:
			draw_circle(feet + Vector2(0.0, body_radius * 0.15), body_radius * 0.8, SHADOW)
			body -= Vector2(0.0, body_radius * FLIGHT_LIFT)
		draw_circle(body, body_radius, HERO_FILL if is_hero() else ENEMY_FILL)
		draw_arc(body, body_radius, 0.0, TAU, 32, LINE, 1.5, true)
		below = body.y + body_radius + 2.0
	var font: Font = get_theme_default_font()
	if in_fight and cast_share >= 0.0:
		var left: float = feet.x - BAR_WIDTH / 2.0
		UiStyle.drag(self, Rect2(left, below, BAR_WIDTH, BAR_HEIGHT * 0.75), BAR_BACK)
		UiStyle.drag(self, Rect2(left, below, BAR_WIDTH * cast_share, BAR_HEIGHT * 0.75), CAST)
		below += BAR_HEIGHT + 1.0
	if is_hero() or names_shown:
		var width: float = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
		var baseline: Vector2 = Vector2(feet.x - width / 2.0, below + 1.0 + font.get_ascent(LABEL_SIZE))
		# On a dark plate, so it reads over the island's sand.
		var plate := Rect2(baseline.x - 4.0, below, width + 8.0, font.get_height(LABEL_SIZE) + 2.0)
		draw_style_box(_name_plate(), plate)
		draw_string(font, baseline, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, HERO_RING if is_hero() else UiStyle.BONE_100)
		below = baseline.y + font.get_descent(LABEL_SIZE) + 2.0
	if not in_fight:
		for tag: Array in [[path_label, UiStyle.CLAY_300], [tactic_label, UiStyle.BONE_300]]:
			var text: String = tag[0]
			if text.is_empty():
				continue
			var tag_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE + 1).x
			var tag_at := Vector2(feet.x - tag_width / 2.0, below + font.get_ascent(TAG_SIZE + 1))
			draw_style_box(_name_plate(), Rect2(tag_at.x - 3.0, below, tag_width + 6.0, font.get_height(TAG_SIZE + 1)))
			draw_string(font, tag_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE + 1, tag[1])
			below = tag_at.y + font.get_descent(TAG_SIZE + 1) + 1.0
	if in_fight:
		_draw_bars(font)


static var _plate: StyleBoxFlat = null


static func _name_plate() -> StyleBoxFlat:
	if _plate == null:
		_plate = UiStyle.box(Color(UiStyle.UMBER_900, 0.78), Color(0, 0, 0, 0), 0, 4)
	return _plate


func _draw_bars(font: Font) -> void:
	var left: float = feet.x - BAR_WIDTH / 2.0
	var y: float = feet.y + over_bars_offset().y + 1.0
	var tall: float = BAR_HEIGHT * (2.0 if mana_share >= 0.0 else 1.0) + (1.0 if mana_share >= 0.0 else 0.0)
	UiStyle.drag(self, Rect2(left - 4.0, y - 2.5, BAR_WIDTH + 8.0, tall + 5.0), LINE)
	UiStyle.drag(self, Rect2(left, y, BAR_WIDTH, BAR_HEIGHT), BAR_BACK)
	UiStyle.drag(self, Rect2(left, y, BAR_WIDTH * clampf(hp_share, 0.0, 1.0), BAR_HEIGHT), HERO_HP if is_hero() else ENEMY_HP)
	if shield_share > 0.0:
		var start: float = clampf(hp_share, 0.0, 1.0)
		var shield_width: float = minf(shield_share, 1.0 - start) if start < 1.0 else minf(shield_share, 1.0)
		var shield_left: float = left + BAR_WIDTH * (start if start < 1.0 else 1.0 - shield_width)
		UiStyle.drag(self, Rect2(shield_left, y, BAR_WIDTH * shield_width, BAR_HEIGHT), UiStyle.SHIELD)
	if mana_share >= 0.0:
		var mana_y: float = y + BAR_HEIGHT + 1.0
		UiStyle.drag(self, Rect2(left, mana_y, BAR_WIDTH, BAR_HEIGHT), BAR_BACK)
		UiStyle.drag(self, Rect2(left, mana_y, BAR_WIDTH * clampf(mana_share, 0.0, 1.0), BAR_HEIGHT), MANA)
	if not status_tags.is_empty():
		_draw_tags(font, y - 3.0)


## The statuses in one row, centered over the bars, their bottom at
## `bottom`: an icon with its stacks, or the word where no icon is drawn.
## Past MAX_TAGS, "+N" says how many more.
func _draw_tags(font: Font, bottom: float) -> void:
	var icon_side: float = ICON_SIDE if status_tags.any(func(tag: Array) -> bool: return tag[2] != null) else TAG_SIZE + 5.0
	var shown: Array[Array] = []
	var width: float = -TAG_GAP
	for i: int in mini(status_tags.size(), MAX_TAGS):
		var tag: Array = status_tags[i]
		var text: String = tag[0] if tag[2] == null else tag[3]
		if i == MAX_TAGS - 1 and status_tags.size() > MAX_TAGS:
			tag = ["", UiStyle.TEXT, null, ""]
			text = "+%d" % (status_tags.size() - MAX_TAGS + 1)
		var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x + 4.0 if not text.is_empty() else 0.0
		var tag_width: float = (icon_side if tag[2] != null else 0.0) + text_width
		shown.append([tag, text, tag_width])
		width += tag_width + TAG_GAP
	var x: float = feet.x - width / 2.0
	for each: Array in shown:
		var tag: Array = each[0]
		var icon: Texture2D = tag[2]
		var room := Rect2(x, bottom - icon_side, each[2], icon_side)
		if icon != null:
			draw_texture_rect(icon, Rect2(room.position, Vector2(icon_side, icon_side)), false, tag[1])
		else:
			draw_style_box(_name_plate(), Rect2(x, bottom - TAG_SIZE - 5.0, each[2], TAG_SIZE + 5.0))
		if not String(each[1]).is_empty():
			var at := Vector2(x + (icon_side - 2.0 if icon != null else 2.0), bottom - (icon_side if icon != null else TAG_SIZE + 5.0) / 2.0 + font.get_ascent(TAG_SIZE) / 2.0 - 1.0)
			if icon != null:
				draw_string_outline(font, at, each[1], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, 5, UiStyle.UMBER_900)
			draw_string(font, at, each[1], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, tag[1] if icon == null else UiStyle.TEXT)
		x += float(each[2]) + TAG_GAP
