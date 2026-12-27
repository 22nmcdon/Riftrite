class_name TipCard
extends PanelContainer
## Short tips, each shown once, the first time the thing it explains comes up
## (docs/plans/phases/finish-plan.md, F-5): a small card in the corner that
## stops nothing, closed with Got it. A screen asks for one by name
## (UiScreen.tip); Main shows them one at a time. What's been read is kept
## in user://tips.json; Settings can turn tips off, or show them all again.

signal closed

const PATH: String = "user://tips.json"
const WIDTH: float = 420.0
## Each tip: its title and its lines.
const TIPS: Dictionary[String, Array] = {
	"draft": ["Your first team", "The three heroes drafted for you work well together. A vow is only a taste: you can switch it between fights until the hero transforms."],
	"route": ["The day's fight", "Click a fight on today's island to read what it does. The harder one pays more. A tank and a guarded back line go a long way."],
	"loadout": ["Slots", "Any hero can hold any item. Hover a card to read what its words mean."],
	"placement": ["Place, then fight", "Drag heroes on your side of the board. Put a tank between the enemy and your back line, and hover enemies to see who they go for."],
	"fight": ["One command", "They fight by themselves, but once a fight you can call on a hero to use their signature right now: Q, W, or E. Wait for the moment that turns it. Space pauses."],
	"collapse": ["Rift Collapse", "The board crumbles from its edge inward, and standing on it hurts more every second. Fights that drag on end here."],
	"pick": ["Upgrades", "One card for the whole run. Look for one that starts another: what does it set off?"],
	"deed": ["Deeds", "The bar on a hero's card below is its deed. When it's full, the hero transforms. Lost fights fill it too."],
	"transform": ["Transformed", "A new form and a new signature. This path's own cards now turn up in your picks."],
	"shop": ["The Pedlar", "He comes after every fight. Buying an item you already own ranks it up."],
	"nodes": ["Before tomorrow", "Pick one place. Camp is safe; a Rift Tear makes tomorrow harder, for relics."],
	"wound": ["Wounded", "A hero who falls loses max HP until the wound heals. A won fight heals one, and Rest at camp clears them all."],
	"lost": ["The day again", "That was the loss you can afford: the next one ends the run. Try the other fight, or place your heroes another way."],
	"apex": ["The apex vow", "A transformed hero can go one step further. Vow to an apex and fill its deed."],
}

## Tips about the step the player is on: the next step's puts the last one
## away.
const STEPS: Array[String] = ["draft", "route", "lost", "loadout", "placement", "fight", "pick", "shop", "nodes"]

## Where a tip lies over the screen: out of the way of what it's about.
const PLACE := Vector2(28, 96)
const PLACES: Dictionary[String, Vector2] = {"draft": Vector2(1460, 96), "route": Vector2(1470, 640), "lost": Vector2(1470, 640)}

## Tests point it somewhere harmless.
static var path: String = PATH
static var _seen: Array[String] = []
static var _read: bool = false

var tip: String = ""


static func seen(id: String) -> bool:
	if not _read:
		_read = true
		_seen.clear()
		var parsed: Variant = JsonFile.read(path)
		if parsed is Array:
			for each: Variant in parsed:
				_seen.append(str(each))
	return _seen.has(id)


static func mark(id: String) -> void:
	if not seen(id):
		_seen.append(id)
		_write()


## Every tip shows again.
static func forget() -> void:
	_read = true
	_seen.clear()
	_write()


## Reads and writes `file` from now on (tests).
static func use(file: String) -> void:
	path = file
	_read = false


static func _write() -> void:
	JsonFile.write(path, _seen)


static func make(id: String) -> TipCard:
	var card := TipCard.new()
	card.tip = id
	card.custom_minimum_size = Vector2(WIDTH, 0)
	card.add_theme_stylebox_override("panel", UiStyle.frame("panel", 26, 20))
	card.z_index = 20
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	column.add_child(UiStyle.heading(TIPS[id][0], 24))
	column.add_child(UiStyle.wrapped(TIPS[id][1], 18, UiStyle.TEXT))
	var button: Button = UiStyle.button("Got it", func() -> void: card.closed.emit())
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(button)
	# Its wrapped lines only know their height once laid out.
	card.minimum_size_changed.connect(card.reset_size, CONNECT_DEFERRED)
	return card
