class_name Credits
extends RefCounted
## The credits page's words, out of CREDITS.md itself, so the game and the
## repository can't disagree. The exports carry the file (`include_filter` in
## export_presets.cfg).

const PATH: String = "res://CREDITS.md"
## Sections that aren't in the game.
const LEFT_OUT: Array[String] = ["Tools (not in the builds)"]


## Every section with a table: [its name, its rows by column name].
static func read(path: String = PATH) -> Array[Array]:
	var sections: Array[Array] = []
	var name: String = ""
	var columns: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("## "):
			name = line.trim_prefix("## ").strip_edges()
			columns = []
		elif line.begins_with("|") and not name in LEFT_OUT:
			var cells: PackedStringArray = _cells(line)
			if columns.is_empty():
				columns = cells
				# The fonts' table calls its assets fonts.
				columns[0] = "Asset"
				sections.append([name, [] as Array[Dictionary]])
			elif not cells[0].begins_with("---"):
				var row: Dictionary[String, String] = {}
				for i: int in mini(columns.size(), cells.size()):
					row[columns[i]] = cells[i]
				(sections.back()[1] as Array[Dictionary]).append(row)
	return sections


## A table line's cells, without Markdown's marks or the notes in brackets
## about where a file is.
static func _cells(line: String) -> PackedStringArray:
	var cells: PackedStringArray = []
	var files := RegEx.create_from_string(" ?\\(`[^)]*`\\)|, recolored and outlined by `[^`]*`")
	for cell: String in line.strip_edges().trim_prefix("|").trim_suffix("|").split("|"):
		cells.append(files.sub(cell, "", true).replace("`", "").strip_edges())
	return cells
