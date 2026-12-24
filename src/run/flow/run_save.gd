class_name RunSave
extends RefCounted
## The run's save (docs/plans/phases/rebuild-phase5-run.md, section 1): the
## RunState as JSON, written after every action, read back by the title's
## Continue. A save from another version, or one that won't parse, loads as
## nothing.

## (Not the old game's user://run.json, which the title drops on sight.)
const PATH: String = "user://rift_run.json"


static func save(state: RunState, path: String = PATH) -> bool:
	return JsonFile.write(path, state.to_dict())


## The saved run, or null.
static func load_state(path: String = PATH) -> RunState:
	var data: Variant = JsonFile.read(path)
	if typeof(data) != TYPE_DICTIONARY:
		return null
	return RunState.from_dict(data)


static func has_save(path: String = PATH) -> bool:
	return load_state(path) != null


static func erase(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
