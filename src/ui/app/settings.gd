class_name Settings
extends RefCounted
## The player's settings (docs/plans/phases/finish-plan.md, F-3), kept in
## user://settings.json. None of them ever changes a fight's outcome or a
## run: how the window sits, how fast fights play, what's shown.
##   - `testing_tools`: what's only for testers (the seed, target lines, the
##     combo readout, pixel art, endless after Act 1). Off by default.

const PATH: String = "user://settings.json"
const DEFAULTS: Dictionary = {
	"fullscreen": false, "fight_speed": 1.0, "tips": true, "numbers": true, "calm": false, "testing_tools": false,
}

## Tests point it somewhere harmless.
static var path: String = PATH
static var _values: Dictionary = {}
static var _read: bool = false


## Reads and writes `file` from now on (tests).
static func use(file: String) -> void:
	path = file
	_read = false


static func value(id: String) -> Variant:
	if not _read:
		_read = true
		_values = DEFAULTS.duplicate()
		var parsed: Variant = JsonFile.read(path)
		if parsed is Dictionary:
			for key: String in DEFAULTS:
				if typeof((parsed as Dictionary).get(key)) == typeof(DEFAULTS[key]):
					_values[key] = parsed[key]
	return _values[id]


static func change(id: String, to: Variant) -> void:
	if value(id) == to:
		return
	_values[id] = to
	JsonFile.write(path, _values)


static func is_on(id: String) -> bool:
	return bool(value(id))


static func testing_tools() -> bool:
	return is_on("testing_tools")


## Puts the window as the settings have it (never when headless).
static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full: bool = is_on("fullscreen")
	var now: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if full != (now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
