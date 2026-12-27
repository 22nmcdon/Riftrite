class_name FightFx
extends Control
## The momentary things on the board during a fight
## (docs/plans/phases/rebuild-phase3-fight-sandbox.md, section 5), made from the log
## entries the FightPlayer hands out and drawn over the tokens:
##   SHOT             a dot flying from the shooter's muzzle (FigureArt) to
##                    its target's body, landing at the shot's landing tick;
##                    SHOT_FIZZLED removes it
##   DAMAGE           a swipe from attacker to target when they're in melee
##                    reach (a shot or an area shows its own), and a number
##   STATUS_DAMAGE, COLLAPSE, HEAL, SHIELD   a number
##   FIRE             a signature's name over the unit that fired it
##   AREA_WARNING     the shape on the ground, filling up until it lands
##   AREA_LANDED      a flash of the shape
##   PUSH, LEAP, CHARGE, HOP   the moved unit slides from where it was to
##                    where it went (the sim moves it at once; moved_position)
##   DEATH            its figure falling and fading where it stood (a
##                    fading ring for a still figure)
##   SUMMON           a pulse where the summon appears ("Returns" for a
##                    companion back beside its hero)
##   PHASE            the phase's name over the unit
##   TACTIC           what a hero's tactic did, over it ("Holds its ground")
##   AURA             a faint ring round the holder while the aura holds
##   COLLAPSE_RING    the ring about to crumble striped, crumbled ground dark
##   GUARD            a brass number on the guard: what it took for an ally
## Zones, snares, and walls (phase 4) are drawn on the ground straight from
## the sim's state (CombatSim.zones, snares, walls) for as long as they last,
## so a skip or seek never loses them.
## Target lines (for a hovered unit, or all with a toggle; brighter for a
## Taunt) and Engage links come from the sim's state. The ground things are
## drawn under the tokens by ArenaView (draw_ground); the rest over them.
## Each lasts a set number of ticks of fight time (FightPlayer.drawn_time),
## so it pauses and changes speed with the fight. It only reads.

## How long each kind lasts, in ticks.
const NUMBER_TICKS: int = 16
const SWIPE_TICKS: int = 4
const POPUP_TICKS: int = 24
const PHASE_TICKS: int = 40
const LANDED_TICKS: int = 6
const MOVE_TICKS: int = 5
const GHOST_TICKS: int = 26
const PULSE_TICKS: int = 8
## A swipe is drawn when the target is within the attacker's melee reach,
## plus this much slack (plane units): hits from melee distance, not areas or
## shots.
const MELEE_SLACK: int = 100
## A batch this big (a skip or seek) isn't animated.
const MAX_ANIMATED: int = 60
const DAMAGE_COLOR := Color("f1e6cc")
const CRIT_COLOR := Color("f7c793")
const HEAL_COLOR := UiStyle.GOOD
## Lifesteal's heal (phase 5c step 5b): its own colour, since it isn't healing.
const LIFESTEAL_COLOR := Color("d9808a")
const COLLAPSE_COLOR := UiStyle.EMBER
## Areas by the caster's side: enemies' hostile, heroes' their own brass.
const ENEMY_AREA := Color(0.88, 0.36, 0.23)
const HERO_AREA := Color(0.90, 0.82, 0.68)
## The collapse tiles' tints: the rift's glow where the ground has crumbled,
## and embered cracks on the ring about to go.
## The size of a hex that words and small rings are measured by, as a share
## of the real one.
const WORDS: float = 0.5
const CRUMBLED := Color(1.0, 1.0, 1.0, 1.0)
const SCORCHED := Color(0.065, 0.05, 0.045, 0.9)
const BROKEN_EDGE := Color(0.88, 0.35, 0.18, 0.95)
const WARNED := Color(1.0, 0.62, 0.35, 0.9)
const TARGET_LINE := Color(1, 1, 1, 0.28)
const TAUNT_LINE := Color(0.88, 0.44, 0.23, 0.8)
const ENGAGE_LINK := UiStyle.CLAY_300

enum Kind { SHOT, SWIPE, NUMBER, POPUP, AREA, LANDED, GHOST, PULSE }
## Where on a unit an effect is drawn (_lift).
enum Lift { BODY, OVER_BARS, MUZZLE }


## One effect on the board.
class Fx:
	var kind: Kind
	var start: int
	var end: int
	## Where it starts on the plane (a shooter, an attacker, a hit unit).
	var from: Vector2
	## The unit it follows or aims at (a shot's target, a number's unit).
	var unit_id: String = ""
	var source_id: String = ""
	var text: String = ""
	var color: Color = Color.WHITE
	var big: bool = false
	## Areas: the shape's kind and size (hexes), and where an aimed one ends.
	var shape: String = ""
	var size: int = 0
	## A line's width, in hexes (phase 5c step 7b: Wide Sunfall).
	var width: int = 1
	var to: Vector2 = Vector2.ZERO


var effects: Array[Fx] = []
## Units sliding after a push, leap, charge, or hop, by id.
var moves: Dictionary[String, Fx] = {}
## Auras holding now: "holder:ability" -> holder id (a lookup; drawn in the
## fight's order).
var auras: Dictionary[String, String] = {}
## The ground left after the ring being warned crumbles (none: size 0).
var warned_safe: Rect2i = Rect2i()
## Target lines for every unit (a toggle), or only the hovered one.
var all_targets: bool = false
var hovered: String = ""
var _view: ArenaView
var _player: FightPlayer = null


static func make(view: ArenaView) -> FightFx:
	var fx := FightFx.new()
	fx._view = view
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 1
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return fx


func clear() -> void:
	effects.clear()
	moves.clear()
	auras.clear()
	warned_safe = Rect2i()
	queue_redraw()


## Turns new log entries into effects (a big batch from a skip or seek clears
## them instead).
func add_entries(entries: Array[LogEntry], player: FightPlayer) -> void:
	_player = player
	if entries.size() > MAX_ANIMATED:
		clear()
		return
	for entry: LogEntry in entries:
		_add(entry, player.sim)


## Drops the effects that are over and redraws the rest.
func update(player: FightPlayer) -> void:
	_player = player
	var now: float = player.drawn_time()
	effects = effects.filter(func(fx: Fx) -> bool: return now < fx.end)
	for unit_id: String in moves.keys():
		if now >= moves[unit_id].end:
			moves.erase(unit_id)
	if warned_safe.size != Vector2i.ZERO and player.sim.safe == warned_safe:
		warned_safe = Rect2i()
	queue_redraw()


## Where a sliding unit is drawn (after a push, leap, charge, or hop), or
## `otherwise` if it isn't sliding.
func moved_position(unit_id: String, otherwise: Vector2, now: float) -> Vector2:
	if not moves.has(unit_id):
		return otherwise
	var move: Fx = moves[unit_id]
	# Over (a frame can outlast a slide): where it stands now, not where it
	# landed.
	if now >= move.end:
		return otherwise
	return move.from.lerp(move.to, clampf((now - move.start) / float(move.end - move.start), 0.0, 1.0))


func _add(entry: LogEntry, sim: CombatSim) -> void:
	_animate(entry, sim)
	match entry.kind:
		LogEntry.Kind.SHOT:
			var shot: Fx = _new(Kind.SHOT, entry.tick, entry.end_tick, Vector2(entry.from_pos), entry.target)
			shot.source_id = entry.source_unit
			shot.color = _side_color(sim, entry.source_unit)
		LogEntry.Kind.SHOT_FIZZLED:
			for fx: Fx in effects:
				if fx.kind == Kind.SHOT and fx.source_id == entry.source_unit and fx.unit_id == entry.target:
					effects.erase(fx)
					break
		LogEntry.Kind.DAMAGE:
			var source: UnitState = sim.unit_by_id(entry.source_unit)
			var target: UnitState = sim.unit_by_id(entry.target)
			if source != null and target != null and _in_melee(source, target):
				var swipe: Fx = _new(Kind.SWIPE, entry.tick, entry.tick + SWIPE_TICKS, Vector2(source.pos), entry.target)
				swipe.color = _side_color(sim, entry.source_unit)
			_number(entry, sim, UiStyle.short_number(entry.amount) + ("!" if entry.crit else ""), CRIT_COLOR if entry.crit else DAMAGE_COLOR, entry.crit)
		LogEntry.Kind.STATUS_DAMAGE:
			_number(entry, sim, UiStyle.short_number(entry.amount), UiStyle.STATUS_COLORS.get(entry.status, UiStyle.EMBER), false)
		LogEntry.Kind.COLLAPSE:
			_number(entry, sim, UiStyle.short_number(entry.amount), COLLAPSE_COLOR, false)
		LogEntry.Kind.HEAL:
			_number(entry, sim, "+" + UiStyle.short_number(entry.amount), HEAL_COLOR, false)
		LogEntry.Kind.LIFESTEAL:
			_number(entry, sim, "+" + UiStyle.short_number(entry.amount), LIFESTEAL_COLOR, false)
		LogEntry.Kind.GUARD:
			var guard: UnitState = sim.unit_by_id(entry.source_unit)
			if guard != null and entry.amount > 0:
				var took: Fx = _new(Kind.NUMBER, entry.tick, entry.tick + NUMBER_TICKS, Vector2(guard.pos), guard.id)
				took.text = UiStyle.short_number(entry.amount)
				took.color = UiStyle.CLAY_300
		LogEntry.Kind.SHIELD:
			_number(entry, sim, "+" + UiStyle.short_number(entry.amount), UiStyle.SHIELD, false)
		LogEntry.Kind.MAX_HP_UP:
			# Max HP grown (phase 8 part 2): a heal-green number on the unit.
			_number(entry, sim, "+%s max" % UiStyle.short_number(entry.amount), HEAL_COLOR, false)
		LogEntry.Kind.HP_SPENT:
			# HP spent on a signature (phase 8 part 5): a blood-red number.
			_number(entry, sim, "-%s" % UiStyle.short_number(entry.amount), UiStyle.BLOOD_500, false)
		LogEntry.Kind.SHARDS:
			# Shards collected for the run (phase 8 part 5, Collection).
			# Past its cap for the fight (phase 8 part 6): greyed, "capped".
			if entry.capped:
				_number(entry, sim, "capped", UiStyle.LINE_400, false)
			else:
				_number(entry, sim, "+%d shard%s" % [entry.amount, "" if entry.amount == 1 else "s"], UiStyle.CLAY_300, false)
		LogEntry.Kind.MAX_HP_DOWN:
			# Engorged max HP given up (phase 8 part 5, Sanguine Nova).
			_number(entry, sim, "-%s max" % UiStyle.short_number(entry.amount), UiStyle.BLOOD_500, false)
		LogEntry.Kind.WALL_HIT:
			# A wall worn down (phase 8 part 2): its number at the wall's middle.
			if entry.amount > 0:
				var mid: Vector2 = (Vector2(entry.from_pos) + Vector2(entry.to_pos)) / 2.0
				var worn: Fx = _new(Kind.NUMBER, entry.tick, entry.tick + NUMBER_TICKS, mid, "")
				worn.text = UiStyle.short_number(entry.amount)
				worn.color = UiStyle.CLAY_300
		LogEntry.Kind.SHARED:
			# A linked ally's part of a hit (phase 8 part 2): a Shield-blue
			# number on it.
			_number(entry, sim, UiStyle.short_number(entry.amount), UiStyle.SHIELD, false)
		LogEntry.Kind.FIRE:
			var unit: UnitState = sim.unit_by_id(entry.source_unit)
			if unit != null and unit.def.signature != null and unit.def.signature.id == entry.source_ability:
				var popup: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(unit.pos), unit.id)
				popup.text = entry.source_ability_name
				popup.color = UiStyle.HIGHLIGHT
		LogEntry.Kind.TACTIC:
			var holder: UnitState = sim.unit_by_id(entry.source_unit)
			if holder != null:
				var said: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(holder.pos), holder.id)
				said.text = tactic_popup(entry)
				said.color = UiStyle.CLAY_300
		LogEntry.Kind.AREA_WARNING, LogEntry.Kind.AREA_LANDED:
			var warning: bool = entry.kind == LogEntry.Kind.AREA_WARNING
			var area: Fx = _new(Kind.AREA if warning else Kind.LANDED, entry.tick, entry.end_tick if warning else entry.tick + LANDED_TICKS, Vector2(entry.from_pos), "")
			var parts: PackedStringArray = entry.shape.split(" ")
			area.shape = parts[0]
			area.size = parts[1].to_int() if parts.size() > 1 else 1
			area.width = parts[2].to_int() if parts.size() > 2 else 1
			area.to = Vector2(entry.to_pos)
			var caster: UnitState = sim.unit_by_id(entry.source_unit)
			area.color = HERO_AREA if caster != null and caster.side == EffectSource.Team.HEROES else ENEMY_AREA
		LogEntry.Kind.PUSH, LogEntry.Kind.LEAP, LogEntry.Kind.CHARGE, LogEntry.Kind.HOP:
			if entry.from_pos != entry.to_pos:
				var mover: String = entry.target if entry.kind == LogEntry.Kind.PUSH else entry.source_unit
				var move := Fx.new()
				move.start = entry.tick
				move.end = entry.tick + MOVE_TICKS
				move.from = Vector2(entry.from_pos)
				move.to = Vector2(entry.to_pos)
				move.unit_id = mover
				moves[mover] = move
		LogEntry.Kind.SHIELD_SPENT:
			# A Shield spent (phase 8 part 4, Bulwark Burst): "Spends N Shield"
			# over the unit; its bar's Shield is gone (from the unit's state).
			var spender: UnitState = sim.unit_by_id(entry.target)
			if spender != null:
				var spends: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(spender.pos), spender.id)
				spends.text = "Spends %d Shield" % entry.amount
				spends.color = UiStyle.SHIELD
		LogEntry.Kind.RELEASED:
			# Stored damage let go (phase 8 part 4, Vengeance): "Releases N"
			# over the unit; the blast's hits show as hits.
			var releaser: UnitState = sim.unit_by_id(entry.target)
			if releaser != null:
				var lets_go: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(releaser.pos), releaser.id)
				lets_go.text = "Releases %d" % entry.amount
				lets_go.color = UiStyle.EMBER
		LogEntry.Kind.COPIED:
			# A copied signature (phase 8 part 3): "Copies <name>" over the copier.
			var copier: UnitState = sim.unit_by_id(entry.source_unit)
			if copier != null:
				var copies: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(copier.pos), copier.id)
				copies.text = "Copies %s" % entry.note
				copies.color = UiStyle.RIFT_300
		LogEntry.Kind.FELL:
			# A fall into the void (phase 8 part 3): "Falls" where it went
			# over; its DEATH line's ghost follows.
			var falls: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(entry.to_pos), entry.target)
			falls.text = "Falls"
			falls.color = UiStyle.BAD
		LogEntry.Kind.DEATH:
			var ghost: Fx = _new(Kind.GHOST, entry.tick, entry.tick + GHOST_TICKS, Vector2(entry.to_pos), entry.target)
			ghost.color = _side_color(sim, entry.target)
		LogEntry.Kind.ORDER:
			# The player's command (Commands): an ember ring on the hero called.
			var called: UnitState = sim.unit_by_id(entry.target)
			if called != null:
				var ring: Fx = _new(Kind.PULSE, entry.tick, entry.tick + PULSE_TICKS, Vector2(called.pos), called.id)
				ring.color = UiStyle.CLAY_300
		LogEntry.Kind.RISE:
			var risen: Fx = _new(Kind.PULSE, entry.tick, entry.tick + PULSE_TICKS, Vector2(entry.to_pos), entry.target)
			risen.color = UiStyle.CLAY_300
			var rises: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(entry.to_pos), entry.target)
			rises.text = "Rises"
			rises.color = UiStyle.CLAY_300
		LogEntry.Kind.RESISTED:
			var hero: UnitState = sim.unit_by_id(entry.target)
			if hero != null:
				var resisted: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(hero.pos), hero.id)
				resisted.text = "Resisted"
				resisted.color = UiStyle.TEXT
		LogEntry.Kind.ARRIVE:
			var arrived: Fx = _new(Kind.PULSE, entry.tick, entry.tick + PULSE_TICKS, Vector2(entry.to_pos), entry.target)
			arrived.color = UiStyle.CLAY_300
			var arrives: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(entry.to_pos), entry.target)
			arrives.text = "Arrives"
			arrives.color = UiStyle.CLAY_300
		LogEntry.Kind.DODGED:
			var dodger: UnitState = sim.unit_by_id(entry.target)
			if dodger != null:
				var miss: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(dodger.pos), dodger.id)
				miss.text = "Miss"
				miss.color = UiStyle.TEXT
		LogEntry.Kind.SUMMON:
			if entry.note.is_empty() or entry.note == "returns":
				var pulse: Fx = _new(Kind.PULSE, entry.tick, entry.tick + PULSE_TICKS, Vector2(entry.to_pos), entry.target)
				pulse.color = _side_color(sim, entry.target)
			if entry.note == "returns":
				# A companion back beside its hero (phase 8 part 6, Kestra).
				var returns: Fx = _new(Kind.POPUP, entry.tick, entry.tick + POPUP_TICKS, Vector2(entry.to_pos), entry.target)
				returns.text = "Returns"
				returns.color = UiStyle.CLAY_300
		LogEntry.Kind.PHASE:
			var target: UnitState = sim.unit_by_id(entry.target)
			if target != null:
				var phase: Fx = _new(Kind.POPUP, entry.tick, entry.tick + PHASE_TICKS, Vector2(target.pos), target.id)
				phase.text = entry.note
				phase.color = UiStyle.EMBER
				phase.big = true
		LogEntry.Kind.AURA:
			var key: String = "%s:%s" % [entry.source_unit, entry.source_ability]
			if entry.note.begins_with("starts"):
				auras[key] = entry.source_unit
			else:
				auras.erase(key)
		LogEntry.Kind.COLLAPSE_RING:
			if entry.note == "warned":
				warned_safe = Rect2i(entry.from_pos, entry.to_pos - entry.from_pos)


## Moves the figures behind an entry: its own basic attack or signature
## firing, and a hit landing.
func _animate(entry: LogEntry, sim: CombatSim) -> void:
	match entry.kind:
		LogEntry.Kind.FIRE:
			var unit: UnitState = sim.unit_by_id(entry.source_unit)
			var token: UnitToken = _view.token(entry.source_unit)
			if unit == null or token == null:
				return
			if unit.def.signature != null and unit.def.signature.id == entry.source_ability:
				token.cast(entry.tick)
			elif unit.attack != null and unit.attack.def.id == entry.source_ability:
				token.strike(entry.tick)
		LogEntry.Kind.DAMAGE:
			var hit: UnitToken = _view.token(entry.target)
			if hit != null and entry.amount > 0:
				hit.hurt(entry.tick)


## What a TACTIC line shows over its unit: the note's first part, without
## any payoff in brackets ("Holds its ground", "Moves out", "Mend waits").
static func tactic_popup(entry: LogEntry) -> String:
	var said: String = entry.note.get_slice(":", 0).get_slice(" (", 0)
	return said.left(1).to_upper() + said.substr(1)


func _new(kind: Kind, start: int, end: int, from: Vector2, unit_id: String) -> Fx:
	var fx := Fx.new()
	fx.kind = kind
	fx.start = start
	fx.end = maxi(end, start + 1)
	fx.from = from
	fx.unit_id = unit_id
	effects.append(fx)
	return fx


func _number(entry: LogEntry, sim: CombatSim, text: String, color: Color, big: bool) -> void:
	var unit: UnitState = sim.unit_by_id(entry.target)
	if unit == null or entry.amount <= 0 or not Settings.is_on("numbers"):
		return
	var number: Fx = _new(Kind.NUMBER, entry.tick, entry.tick + NUMBER_TICKS, Vector2(unit.pos), unit.id)
	number.text = text
	number.color = color
	number.big = big


static func _in_melee(source: UnitState, target: UnitState) -> bool:
	var reach: int = source.melee_reach + MELEE_SLACK
	return ArenaPlane.length_sq(source.pos - target.pos) <= reach * reach


static func _side_color(sim: CombatSim, unit_id: String) -> Color:
	var unit: UnitState = sim.unit_by_id(unit_id)
	return UnitToken.HERO_FILL if unit == null or unit.side == EffectSource.Team.HEROES else UnitToken.ENEMY_FILL


## Where a unit is drawn now, or `fallback` if it's gone.
func _unit_point(unit_id: String, fallback: Vector2) -> Vector2:
	var unit: UnitState = _player.sim.unit_by_id(unit_id) if _player != null else null
	return _player.drawn_position(unit) if unit != null else fallback


## Where a shot is drawn `t` of the way through its flight, in pixels: from
## its shooter's muzzle (as the shooter stands now; the target's body height
## once the shooter's gone) to its target's body.
func shot_at(fx: Fx, t: float) -> Vector2:
	var muzzle: bool = _view.token(fx.source_id) != null
	var leaves: Vector2 = _view.to_pixel_f(fx.from) + (_lift(fx.source_id, Lift.MUZZLE) if muzzle else _lift(fx.unit_id, Lift.BODY))
	var lands: Vector2 = _view.to_pixel_f(_unit_point(fx.unit_id, fx.from)) + _lift(fx.unit_id, Lift.BODY)
	return leaves.lerp(lands, t)


## How far from a unit's point its body, the top of its bars, or its muzzle
## is drawn (its token's figure), in pixels; nothing if it has no token.
func _lift(unit_id: String, lift: Lift) -> Vector2:
	var unit_token: UnitToken = _view.token(unit_id)
	if unit_token == null:
		return Vector2.ZERO
	match lift:
		Lift.BODY:
			return unit_token.body_offset()
		Lift.MUZZLE:
			return unit_token.muzzle_offset()
	return unit_token.over_bars_offset()


func _draw() -> void:
	if _player == null:
		return
	var now: float = _player.drawn_time()
	for key: String in auras:
		var holder: UnitState = _player.sim.unit_by_id(auras[key])
		if holder != null and holder.alive:
			var ring: Color = _side_color(_player.sim, holder.id)
			ring.a = 0.45
			_ring(self, _view.to_pixel_f(_unit_point(holder.id, Vector2(holder.pos))), maxf(holder.radius * _view.scale_px, UnitToken.MIN_BODY_PX) * 1.6, ring, 2.0)
	var font: Font = UiStyle.font(UiStyle.BOLD_FONT)
	# Words and rings are sized by less than a hex: hexes are big on the screen.
	var hex: float = _view.hex_px() * WORDS
	var stacked: Dictionary[String, int] = {}
	for fx: Fx in effects:
		var t: float = clampf((now - fx.start) / float(fx.end - fx.start), 0.0, 1.0)
		match fx.kind:
			Kind.SHOT:
				draw_circle(shot_at(fx, t), maxf(hex * 0.05, 3.0), fx.color)
			Kind.SWIPE:
				var lift: Vector2 = _lift(fx.unit_id, Lift.BODY)
				var target: Vector2 = _view.to_pixel_f(_unit_point(fx.unit_id, fx.from)) + lift
				var color: Color = fx.color
				color.a = 1.0 - t
				draw_line(_view.to_pixel_f(fx.from) + lift, target, color, maxf(hex * 0.04, 2.0), true)
			Kind.NUMBER:
				var slot: int = stacked.get(fx.unit_id, 0)
				stacked[fx.unit_id] = slot + 1
				var base: Vector2 = _view.to_pixel_f(_unit_point(fx.unit_id, fx.from)) + _lift(fx.unit_id, Lift.OVER_BARS)
				var size: int = int(hex * (0.36 if fx.big else 0.27))
				# Numbers on the same unit spread sideways, three abreast.
				var point: Vector2 = base + Vector2(hex * 0.3 + (slot % 3) * size * 1.4, -hex * 0.35 * t - (slot / 3) * size * 1.05)
				var color: Color = fx.color
				color.a = 1.0 - t * t
				draw_string_outline(font, point, fx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(UiStyle.UMBER_900, color.a))
				draw_string(font, point, fx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
			Kind.GHOST:
				if _falls(fx):
					continue
				var color: Color = fx.color
				color.a = 0.6 * (1.0 - t)
				_ring(self, _view.to_pixel_f(fx.from), hex * 0.4 * (1.0 + 0.3 * t), color, 3.0)
			Kind.PULSE:
				var color: Color = fx.color
				color.a = (1.0 - t) * _flash()
				_ring(self, _view.to_pixel_f(fx.from), hex * (0.4 + 0.4 * t), color, 3.0)
			Kind.POPUP:
				var base: Vector2 = _view.to_pixel_f(_unit_point(fx.unit_id, fx.from)) + _lift(fx.unit_id, Lift.OVER_BARS)
				var size: int = int(hex * (0.26 if fx.big else 0.2))
				var width: float = font.get_string_size(fx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				var point: Vector2 = base + Vector2(-width / 2.0, -hex * (0.45 + 0.15 * t))
				var color: Color = fx.color
				color.a = 1.0 - t * t
				draw_string_outline(font, point, fx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, color.a))
				draw_string(font, point, fx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# --- the ground (drawn under the tokens by ArenaView) ------------------------------

## Crumbled and warned ground, area warnings and flashes, target lines, and
## Engage links, on `canvas` (the ArenaView, from its _draw).
func draw_ground(canvas: CanvasItem) -> void:
	if _player == null:
		return
	var sim: CombatSim = _player.sim
	var now: float = _player.drawn_time()
	# The hexes' corners reach past the plane's board at the columns' ends;
	# they crumble with the edge they stand on.
	var standing: Rect2i = sim.safe
	if standing.position.x <= _view.board.position.x:
		standing = standing.grow_side(SIDE_LEFT, standing.position.x - _view.drawn_rect.position.x)
	if standing.end.x >= _view.board.end.x:
		standing = standing.grow_side(SIDE_RIGHT, _view.drawn_rect.end.x - standing.end.x)
	_draw_between(canvas, _view.drawn_rect, standing, CRUMBLED, "collapse_tile")
	if warned_safe.size != Vector2i.ZERO:
		_draw_between(canvas, sim.safe, warned_safe, WARNED, "collapse_warn_tile")
		_draw_broken_edge(canvas, warned_safe, Color(BROKEN_EDGE, 0.5))
	if not standing.encloses(_view.drawn_rect):
		# Out past the board the ground is only scorched, and unevenly.
		_draw_broken_edge(canvas, _view.drawn_rect, SCORCHED, 2.6)
		_draw_broken_edge(canvas, standing, BROKEN_EDGE)
	_draw_placed(canvas, sim)
	for fx: Fx in effects:
		if fx.kind == Kind.GHOST and _falls(fx):
			_draw_fall(canvas, fx, clampf((now - fx.start) / float(fx.end - fx.start), 0.0, 1.0))
	for fx: Fx in effects:
		if fx.kind == Kind.AREA or fx.kind == Kind.LANDED:
			var t: float = clampf((now - fx.start) / float(fx.end - fx.start), 0.0, 1.0)
			var fill: Color = fx.color
			fill.a = 0.06 + 0.2 * t if fx.kind == Kind.AREA else 0.35 * (1.0 - t) * _flash()
			var line: Color = fx.color
			line.a = 0.9 if fx.kind == Kind.AREA else 0.5 * (1.0 - t)
			_draw_shape(canvas, fx, fill, line)
	for unit: UnitState in sim.units:
		if not unit.alive:
			continue
		var from: Vector2 = _view.to_pixel_f(_unit_point(unit.id, Vector2(unit.pos)))
		var taunter: UnitState = Statuses.taunter(sim, unit)
		if taunter != null:
			canvas.draw_line(from, _view.to_pixel_f(_unit_point(taunter.id, Vector2(taunter.pos))), TAUNT_LINE, 2.0, true)
		elif unit.target != null and unit.target.alive and (all_targets or unit.id == hovered):
			canvas.draw_line(from, _view.to_pixel_f(_unit_point(unit.target.id, Vector2(unit.target.pos))), TARGET_LINE, 1.5, true)
		for state: StatusState in unit.statuses:
			if state.def.kind == StatusDef.Kind.ENGAGED and state.source != null:
				var engager: UnitState = sim.unit_by_id(state.source.unit_id)
				if engager != null and engager.alive:
					canvas.draw_line(from, _view.to_pixel_f(_unit_point(engager.id, Vector2(engager.pos))), ENGAGE_LINK, 4.0, true)


## How bright a flash is: dimmer with the calmer effects setting on.
static func _flash() -> float:
	return 0.35 if Settings.is_on("calm") else 1.0


## A fallen unit with a figure to fall.
func _falls(fx: Fx) -> bool:
	var token: UnitToken = _view.token(fx.unit_id)
	return token != null and token.has_figure()


## The figure falls over the first 60% of its time, then fades.
func _draw_fall(canvas: CanvasItem, fx: Fx, t: float) -> void:
	var token: UnitToken = _view.token(fx.unit_id)
	var scale_to: float = token.figure_scale
	canvas.draw_set_transform(_view.to_pixel_f(fx.from) + Vector2(token.aside, 0.0), 0.0, Vector2(-scale_to if token.facing_left else scale_to, scale_to))
	var tint := Color(1, 1, 1, clampf((1.0 - t) / 0.4, 0.0, 1.0))
	if token.sheet != null:
		var move: FigureSheet.Move = token.sheet.move(FigureSheet.FALL)
		var index: int = mini(int(t / 0.6 * move.frames), move.frames - 1)
		canvas.draw_texture_rect_region(token.sheet.texture, move.drawn, token.sheet.region(FigureSheet.FALL, index), tint)
	else:
		StillMotion.draw(canvas, token.figure, token.figure_canvas, token.figure_feet, StillMotion.pose(FigureSheet.FALL, minf(t / 0.6, 1.0)), tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## Zones, snares, and walls on the ground now (phase 4), from the sim.
func _draw_placed(canvas: CanvasItem, sim: CombatSim) -> void:
	for zone: Areas.Pending in sim.zones:
		if sim.tick >= zone.until_tick:
			continue
		var fx := Fx.new()
		# Its own shape: a growing zone is wider now (phase 8 part 6).
		fx.shape = ShapeDef.KIND_NAMES[zone.shape.kind]
		fx.size = zone.shape.size
		fx.width = zone.shape.width
		fx.from = Vector2(zone.origin)
		fx.to = Vector2(ArenaPlane.along(zone.origin, zone.dir, zone.shape.size * HexGrid.HEX))
		var color: Color = _side_color(sim, zone.unit.id)
		var fill: Color = color
		fill.a = 0.14
		var line: Color = color
		line.a = 0.7
		_draw_shape(canvas, fx, fill, line)
	for snare: Snares.Snare in sim.snares:
		var at: Vector2 = _view.to_pixel_f(Vector2(snare.pos))
		var reach: float = maxf(Snares.RADIUS * _view.scale_px, 6.0)
		ArenaView.draw_snare(canvas, at, reach, _side_color(sim, snare.unit.id))
	for wall: Walls.Wall in sim.walls:
		if sim.tick >= wall.until_tick:
			continue
		var color: Color = HERO_AREA if wall.side == EffectSource.Team.HEROES else ENEMY_AREA
		# A low wall of slabs: its shadow, its dark face, and its lit top.
		var a: Vector2 = _view.to_pixel_f(Vector2(wall.a))
		var b: Vector2 = _view.to_pixel_f(Vector2(wall.b))
		var tall: float = _view.hex_px() * 0.30
		UiStyle.drag_along(canvas, a + Vector2(0.0, 4.0), b + Vector2(0.0, 4.0), tall * 0.7, Color(UiStyle.UMBER_950, 0.55))
		var slabs: int = maxi(roundi(a.distance_to(b) / (_view.hex_px() * 0.42)), 1)
		for i: int in slabs:
			var from: Vector2 = a.lerp(b, float(i) / slabs)
			var to: Vector2 = a.lerp(b, float(i + 1) / slabs)
			var up := Vector2(0.0, -tall * (0.86 + 0.14 * float((i * 7) % 3)))
			var stone: Color = color.lerp(UiStyle.UMBER_950, 0.62 if i % 2 == 0 else 0.7)
			canvas.draw_colored_polygon(PackedVector2Array([from, to, to + up, from + up]), stone)
			for split: int in 3:
				# The knife's marks down its face.
				var foot: Vector2 = from.lerp(to, 0.2 + 0.3 * split)
				UiStyle.drag_along(canvas, foot + up * 0.92, foot + up * (0.12 + 0.2 * float((i + split) % 3)), tall * 0.16, stone.lightened(0.10) if (i + split) % 2 == 0 else stone.darkened(0.28))
			UiStyle.drag_along(canvas, from + up, to + up, tall * 0.30, color.lerp(UiStyle.UMBER_950, 0.30 + 0.10 * float(i % 2)))


## A ring lying on the ground.
static func _ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, width: float) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.TILT))
	canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, width, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shape(canvas: CanvasItem, fx: Fx, fill: Color, line: Color) -> void:
	var hex: float = HexGrid.HEX
	match fx.shape:
		"circle":
			var center: Vector2 = _view.to_pixel_f(fx.from)
			var radius: float = fx.size * hex * _view.scale_px
			canvas.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.TILT))
			canvas.draw_circle(Vector2.ZERO, radius, fill)
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
			_ring(canvas, center, radius, line, 2.0)
		"ring":
			var center: Vector2 = _view.to_pixel_f(fx.from)
			var outer: float = (fx.size * hex + HexGrid.HALF_HEX) * _view.scale_px
			var inner: float = maxf(fx.size * hex - HexGrid.HALF_HEX, 0.0) * _view.scale_px
			_ring(canvas, center, (outer + inner) / 2.0, fill, outer - inner)
			_ring(canvas, center, outer, line, 2.0)
			_ring(canvas, center, inner, line, 2.0)
		_:
			var along: Vector2 = (fx.to - fx.from).normalized()
			var across := Vector2(-along.y, along.x)
			var near_half: float = HexGrid.HALF_HEX * (fx.width if fx.shape == "line" else 1)
			var far_half: float = (near_half if fx.shape == "line" else 3.0 * HexGrid.HALF_HEX)
			var corners := PackedVector2Array([
				_view.to_pixel_f(fx.from + across * near_half), _view.to_pixel_f(fx.to + across * far_half),
				_view.to_pixel_f(fx.to - across * far_half), _view.to_pixel_f(fx.from - across * near_half)])
			canvas.draw_colored_polygon(corners, fill)
			var outline: PackedVector2Array = corners.duplicate()
			outline.append(corners[0])
			canvas.draw_polyline(outline, line, 2.0, true)


## The edge the ground has broken off at: short ember strokes, no two alike,
## so it never runs as a ruled line.
func _draw_broken_edge(canvas: CanvasItem, inner: Rect2i, color: Color, wide: float = 0.7) -> void:
	var on: Rect2 = _view.rect_to_pixels(inner)
	var step: float = _view.hex_px() * 0.36
	var corners: Array[Vector2] = [on.position, Vector2(on.end.x, on.position.y), on.end, Vector2(on.position.x, on.end.y)]
	for side: int in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var count: int = maxi(roundi(a.distance_to(b) / step), 1)
		var away: Vector2 = (b - a).normalized().orthogonal()
		var last: Vector2 = a
		for i: int in count:
			var next: Vector2 = a.lerp(b, float(i + 1) / count) + (away * (absf(sin((i + side * 5) * 2.4)) * step * 0.42) if i < count - 1 else Vector2.ZERO)
			UiStyle.drag_along(canvas, last, next, step * (0.14 + 0.16 * absf(sin(i * 1.7 + side))) * wide, color)
			last = next


## Covers what's in `outer` but not in `inner` (both on the plane) with a
## tile of the arena's art (Rift Collapse's crumbled ground, or the ring
## about to crumble), tinted `color`.
func _draw_between(canvas: CanvasItem, outer: Rect2i, inner: Rect2i, color: Color, tile: String) -> void:
	if inner.encloses(outer):
		return
	var bands: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, inner.position.y - outer.position.y),
		Rect2i(outer.position.x, inner.end.y, outer.size.x, outer.end.y - inner.end.y),
		Rect2i(outer.position.x, inner.position.y, inner.position.x - outer.position.x, inner.size.y),
		Rect2i(inner.end.x, inner.position.y, outer.end.x - inner.end.x, inner.size.y)]
	for band: Rect2i in bands:
		if band.size.x <= 0 or band.size.y <= 0:
			continue
		_view.draw_tiled(canvas, ArtFile.texture(ArenaView.ART_DIR + tile), _view.rect_to_pixels(band), ArenaView.COLLAPSE_TILE_HEXES * _view.hex_px(), color)
