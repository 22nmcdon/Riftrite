class_name ThreadsDef
extends RefCounted
## Threads (data/run/threads.json; docs/plans/tuning/fun-pass.md): the things
## a team can build around (Burn, Shields, Crits, ...). Each path names the
## ones it runs on, and each item and relic the ones it feeds or pays off.
## Shops and relic choices lean toward what the team shares (Offers), so a
## build comes together; nothing is ever ruled out.

## Thread ids, in the file's order, and their names.
var ids: Array[String] = []
var names: Dictionary[String, String] = {}
## Path id -> its threads.
var paths: Dictionary[String, PackedStringArray] = {}
## Item or relic id -> its threads (one not here belongs to none).
var offers: Dictionary[String, PackedStringArray] = {}
## How likely an offer is: sharing a thread with the team, belonging to no
## thread, or only to threads the team doesn't run on.
var shared_weight: int = 1
var plain_weight: int = 1
var foreign_weight: int = 1


static func read(reader: DataReader) -> ThreadsDef:
	var def := ThreadsDef.new()
	var weights: DataReader = reader.req_object("weights")
	if weights != null:
		def.shared_weight = weights.req_int("shared", 1, 100)
		def.plain_weight = weights.req_int("plain", 1, 100)
		def.foreign_weight = weights.req_int("foreign", 1, 100)
		weights.finish()
	for thread: DataReader in reader.opt_object_array("threads"):
		var id: String = thread.req_string("id")
		def.ids.append(id)
		def.names[id] = thread.req_string("name")
		thread.finish()
	_read_map(reader, "paths", def, def.paths)
	_read_map(reader, "offers", def, def.offers)
	reader.finish()
	return def


static func _read_map(reader: DataReader, key: String, def: ThreadsDef, into: Dictionary[String, PackedStringArray]) -> void:
	var map: DataReader = reader.req_object(key)
	if map == null:
		return
	for id: String in map.map_keys():
		var threads: Array[String] = map.req_string_array(id)
		for thread: String in threads:
			if not def.names.has(thread):
				map.error("%s: unknown thread \"%s\"" % [id, thread])
		into[id] = PackedStringArray(threads)
	map.finish()


## The threads the team runs on, in the file's order: its paths', and those
## two or more of its equipped items and relics share (a build the player
## started counts too).
func of_team(state: RunState) -> Array[String]:
	var count: Dictionary[String, int] = {}
	for hero: RunState.Hero in state.heroes:
		for thread: String in paths.get(hero.path, PackedStringArray()):
			count[thread] = count.get(thread, 0) + 2
		for item: String in hero.slots:
			for thread: String in offers.get(item, PackedStringArray()):
				count[thread] = count.get(thread, 0) + 1
	for relic: String in state.relics:
		for thread: String in offers.get(relic, PackedStringArray()):
			count[thread] = count.get(thread, 0) + 1
	return ids.filter(func(id: String) -> bool: return count.get(id, 0) >= 2)


## The threads `offer` shares with the team, in the file's order.
func shared(state: RunState, offer: String) -> Array[String]:
	var its: PackedStringArray = offers.get(offer, PackedStringArray())
	return of_team(state).filter(func(id: String) -> bool: return its.has(id))


## The heroes who run on `thread` by their path, in the team's order.
func heroes_on(state: RunState, thread: String) -> Array[String]:
	var found: Array[String] = []
	for hero: RunState.Hero in state.heroes:
		if paths.get(hero.path, PackedStringArray()).has(thread):
			found.append(hero.id)
	return found


## Offer id -> how likely it is for this team, for every one of `pool`.
func weights(state: RunState, pool: Array[String]) -> Dictionary[String, int]:
	var team: Array[String] = of_team(state)
	var found: Dictionary[String, int] = {}
	for id: String in pool:
		var its: PackedStringArray = offers.get(id, PackedStringArray())
		if its.is_empty():
			found[id] = plain_weight
		else:
			found[id] = shared_weight if team.any(func(thread: String) -> bool: return its.has(thread)) else foreign_weight
	return found
