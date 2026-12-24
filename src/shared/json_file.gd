class_name JsonFile
extends RefCounted
## The player's own files (saves, records, settings, the Codex, tips read) as
## JSON: a missing or broken one reads as null, quietly, and a write goes to
## a new file first, so a crash mid-write never loses the old one.


static func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null


static func write(path: String, data: Variant) -> bool:
	var fresh: String = path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(fresh, path) == OK
