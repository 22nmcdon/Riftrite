class_name Vanguard
extends RefCounted
## The vanguard (docs/plans/tuning/fun-pass.md): the hero placed farthest
## forward holds the line, with flat max HP and DEF from tuning.json's
## "vanguard" for the fight's act. Flat, so a hero with little of either
## gains the most: any three heroes have a front line, and who stands there
## is a placement decision. When two share the front row, the tougher base
## kit (HP x (100 + DEF)) takes it, then heroes.json's order.


## The hero of `hexes` (hero id -> hex) who's the vanguard ("": no heroes).
static func holder(content: ContentDb, hexes: Dictionary[String, Vector2i]) -> String:
	var best: String = ""
	for hero_id: String in content.hero_ids:
		if not hexes.has(hero_id):
			continue
		if best.is_empty() or hexes[hero_id].y > hexes[best].y or hexes[hero_id].y == hexes[best].y and _toughness(content, hero_id) > _toughness(content, best):
			best = hero_id
	return best


## What the vanguard gains in `act`, or null if that's nothing.
static func mod(content: ContentDb, act: int) -> KitMod:
	var gains: Vector2i = content.tuning.vanguard_for_act(act)
	if gains == Vector2i.ZERO:
		return null
	var made: KitMod = KitMod.make()
	made.stats_add[UnitStats.Stat.HP] = gains.x
	made.stats_add[UnitStats.Stat.DEF] = gains.y
	return made


static func _toughness(content: ContentDb, hero_id: String) -> int:
	var stats: UnitStats = content.heroes[hero_id].kit.stats
	return stats.get_stat(UnitStats.Stat.HP) * (100 + stats.get_stat(UnitStats.Stat.DEF))
