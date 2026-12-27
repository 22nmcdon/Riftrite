class_name ArtPath
extends RefCounted
## Which file the game loads for an art path (docs/plans/art/asset-contract.md,
## sections 2 and 11). Art comes in layers:
##   - **Art packs** (res://art/packs/<pack>/), in the order packs.json
##     lists them, the first on top. A pack mirrors art/'s folders and may
##     hold any part of them, so a new look is a new folder and one line in
##     packs.json, and it can replace one figure or everything.
##   - Under them, art/ itself (the uploads and the first placeholders).
## In a layer, `<name>.png` wins over `<name>.webp`, and that over
## `<name>.svg`. A path may name any of them, or no extension. Shared by the
## UI (ArtFile, which loads and caches the textures) and the run (RunContent,
## which checks its data names art that exists), so neither reaches into the
## other.

const KINDS: Array[String] = ["png", "webp", "svg"]
const ROOT: String = "res://art/"
const PACKS: String = ROOT + "packs/"
const ORDER: String = PACKS + "packs.json"

## The packs' folders, the top one first (read once).
static var _packs: Array[String] = []
static var _read: bool = false


## Every pack's folder ("res://art/packs/riftkit/"), the top one first.
static func packs() -> Array[String]:
	if not _read:
		_read = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ORDER)) if FileAccess.file_exists(ORDER) else null
		if parsed is Dictionary:
			for pack: String in (parsed as Dictionary).get("packs", []):
				_packs.append("%s%s/" % [PACKS, pack])
	return _packs


## Uses these packs instead of packs.json's from now on (tests; use_packs
## with null reads the file again).
static func use_packs(folders: Variant) -> void:
	_packs.clear()
	_read = folders != null
	if folders != null:
		_packs.assign(folders)


## The file the game loads for `path`, or "" if no layer has it.
static func resolve(path: String) -> String:
	var stem: String = path.get_basename() if KINDS.has(path.get_extension()) else path
	if stem.begins_with(ROOT) and not stem.begins_with(PACKS):
		for pack: String in packs():
			var file: String = _in_layer(pack + stem.trim_prefix(ROOT))
			if not file.is_empty():
				return file
	return _in_layer(stem)


static func exists(path: String) -> bool:
	return not resolve(path).is_empty()


## Whether the file for `path` comes from a layer under the one `other`'s
## comes from: an older hand's picture, where a newer look has painted the
## other already.
static func is_under(path: String, other: String) -> bool:
	var file: String = resolve(path)
	var over: String = resolve(other)
	for pack: String in packs():
		if file.begins_with(pack):
			return false
		if over.begins_with(pack):
			return true
	return false


static func _in_layer(stem: String) -> String:
	for kind: String in KINDS:
		var file: String = "%s.%s" % [stem, kind]
		if ResourceLoader.exists(file):
			return file
	return ""
