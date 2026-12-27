class_name BossBar
extends VBoxContainer
## A boss's or an elite's HP, wide across the top of a fight with their name
## over it, so the one that matters reads at a glance. It only reads the
## fight; with nobody of rank in it, it isn't there.

const WIDTH: float = 600.0
const RANKS: Array[String] = ["boss", "elite"]

var name_label: Label
var bar: UiStyle.Meter
var hp_text: Label


static func make() -> BossBar:
	var made := BossBar.new()
	made.custom_minimum_size.x = WIDTH
	made.add_theme_constant_override("separation", 2)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.visible = false
	made.name_label = UiStyle.over_scene(UiStyle.heading("", 26, UiStyle.TEXT), 6)
	made.name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_child(made.name_label)
	made.bar = UiStyle.bar(1.0, UnitToken.ENEMY_HP, 26) as UiStyle.Meter
	made.add_child(made.bar)
	made.hp_text = UiStyle.over_scene(UiStyle.strong("", 16, UiStyle.TEXT), 5)
	made.hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	made.hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.bar.add_child(made.hp_text)
	return made


## The one it's for: the highest rank among the enemies, the most HP of
## those (null: nobody of rank).
static func leader(sim: CombatSim) -> UnitState:
	var best: UnitState = null
	for unit: UnitState in sim.units:
		if unit.side == EffectSource.Team.HEROES or not RANKS.has(unit.def.rank) or unit.mirror_of != null:
			continue
		if best == null or RANKS.find(unit.def.rank) < RANKS.find(best.def.rank) or (unit.def.rank == best.def.rank and unit.max_hp > best.max_hp):
			best = unit
	return best


func refresh(sim: CombatSim) -> void:
	var unit: UnitState = leader(sim) if sim != null else null
	visible = unit != null
	if unit == null:
		return
	var hp: int = unit.hp if unit.alive else 0
	name_label.text = unit.def.name
	bar.set_share(float(hp) / maxf(unit.max_hp, 1))
	hp_text.text = "%s / %s" % [UiStyle.short_number(hp), UiStyle.short_number(unit.max_hp)]
