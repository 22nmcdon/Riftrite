class_name HeroSpecs
extends RefCounted
## Every hero's forms (Person specs): the base, the three paths, and the two
## apexes of each. A form says only what differs from the one it grows from
## ("from"); an apex grows from its path. The looks are the style guide's
## (docs/plans/art/art-style-guide.md, section 5): each hero keeps a color
## pair and a prop through every form, and the rift shows more in each.
##
## Atlas cells ("col,row"), by kit:
##   Knight     0,1 tabard  1,0 hair  3,0 7,0 steel  7,1 dark steel  6,0 leather
##   Rogue      0,1 1,1 cloth  1,0 hair  3,0 steel  5,0 5,2 6,0 leather  7,1 boots  3,2 legs
##   Mage       0,1 1,1 7,1 robe  2,1 cape and trim  1,0 hair  5,0 band  3,0 4,0 grey
##   Barbarian  0,1 1,1 shirt  2,1 fur  7,0 pelt  1,0 beard  6,0 leather  7,2 cloth
##   0,0 is skin in every one.

const MOSS: String = "1f7a68"
const WINE: String = "a8323f"
const PLUM: String = "5a3f78"
const BONE: String = "f0e4c8"
const IRON: String = "8a95a8"
const GOLD: String = "ffd66e"
const AQUA: String = "62f2df"
const EMBER: String = "ff9a3c"

const BOW_CLIPS: Dictionary = {"idle": "Idle", "attack": "2H_Ranged_Shoot", "cast": "1H_Ranged_Shoot"}
const STAB: Dictionary = {"attack": "1H_Melee_Attack_Stab@0.1-0.8"}
const HEAVY: Dictionary = {"attack": "2H_Melee_Attack_Chop", "cast": "2H_Melee_Attack_Spin"}
const CASTER: Dictionary = {"attack": "Spellcast_Shoot", "cast": "Spellcast_Raise@0.1-0.7"}
const FISTS: Dictionary = {"attack": "Unarmed_Melee_Attack_Punch_A", "cast": "Throw@0.1-0.9"}
const THROWER: Dictionary = {"attack": "Throw@0.1-0.9", "cast": "Throw@0.1-0.9"}


static func robe(cloth: String, trim: String = "", sleeve: String = "") -> Dictionary:
	var made: Dictionary = {"0,1": cloth, "1,1": cloth if sleeve.is_empty() else sleeve, "7,1": Color(cloth).darkened(0.35).to_html(false), "3,1": Color(cloth).darkened(0.35).to_html(false)}
	if not trim.is_empty():
		made.merge({"2,1": trim, "3,0": trim, "4,0": trim})
	return made


static func tunic(cloth: String, second: String = "") -> Dictionary:
	return {"1,1": cloth, "0,1": Color(cloth).darkened(0.25).to_html(false) if second.is_empty() else second}


static func all() -> Dictionary:
	var out: Dictionary = {}
	var raw: Dictionary = _raw()
	for hero: String in raw:
		for form: String in raw[hero]:
			out["heroes/%s/%s" % [hero, form]] = _grown(raw[hero], form)
	return out


## A form's whole spec: what it grows from, with its own on top. "on" adds
## to a bone's props; "drop" takes pieces off.
static func _grown(forms: Dictionary, form: String) -> Dictionary:
	var own: Dictionary = forms[form]
	if form == "base":
		return own
	var made: Dictionary = _grown(forms, own.get("from", "base")).duplicate(true)
	for field: String in own:
		match field:
			"from":
				pass
			"drop":
				for piece: String in own["drop"]:
					(made.get("wear", []) as Array).erase(piece)
					(made.get("on", {}) as Dictionary).erase(piece)
					made.erase(piece)
			"wear":
				var worn: Array = made.get("wear", [])
				worn.append_array(own["wear"])
				made["wear"] = worn
			"on":
				var fixed: Dictionary = made.get("on", {})
				for bone: String in own["on"]:
					var there: Array = fixed.get(bone, [])
					there.append_array(own["on"][bone])
					fixed[bone] = there
				made["on"] = fixed
			"colors":
				var colors: Dictionary = made.get("colors", {})
				for part: String in own["colors"]:
					var cells: Dictionary = colors.get(part, {})
					cells.merge(own["colors"][part], true)
					colors[part] = cells
				made["colors"] = colors
			"clips":
				var clips: Dictionary = made.get("clips", {})
				clips.merge(own["clips"], true)
				made["clips"] = clips
			_:
				made[field] = own[field]
	return made


static func _raw() -> Dictionary:
	return {
		"brannoc": {
			"base": {"body": "Knight", "head": "Barbarian", "wear": ["Knight_Helmet"], "left": "Round_Shield", "right": "1H_Sword",
				"colors": {"head": {"1,0": "8a4a26"}, "body": {"0,1": GOLD, "3,0": WINE, "2,1": WINE}, "Round_Shield": {"3,2": WINE, "3,3": IRON}},
				"clips": {"attack": "Block_Attack", "cast": "Blocking@0-1"}},
			"hearthwall": {"left": {"make": "tower_shield", "face": WINE, "glow": EMBER, "size": 1.12, "at": [0, 0, 0.12]}, "wear": ["Knight_Cape"], "colors": {"Knight_Cape": {"0,2": WINE, "0,3": WINE}},
				"on": {"head": [{"make": "slabcrest", "at": [0, 0, 0]}]}},
			"ironbrand": {"left": "Badge_Shield", "right": {"make": "hammer", "glow": EMBER, "size": 1.0}, "clips": {"attack": "2H_Melee_Attack_Chop", "cast": "2H_Melee_Attack_Spin"}, "drop": ["left"],
				"on": {"chest": [{"make": "spikes", "count": 3, "from": -100, "span": 40, "long": 0.42, "at": [-0.22, 0.20, 0], "color": "6c7686"}, {"make": "spikes", "count": 3, "from": 60, "span": 40, "long": 0.42, "at": [0.22, 0.20, 0], "color": "6c7686"}]}},
			"last_watch": {"on": {"chest": [{"make": "banner", "at": [-0.30, 0.0, -0.36], "turn": [0, 200, 0], "size": 0.95, "color": "8a2430", "mark": EMBER}]}, "drop": ["Knight_Helmet"], "colors": {"body": {"0,1": "7c2230", "7,0": "5a6070", "3,0": "5a6070"}, "head": {"1,0": "d8d0c8"}}},
			"unbroken_gate": {"from": "hearthwall", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "plate", "count": 4, "radius": 1.0, "color": GOLD, "bright": true, "at": [0, 0.9, 0], "spin": 1}]}},
			"hearthkeeper": {"from": "hearthwall", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "flame", "count": 5, "radius": 0.95, "at": [0, 0.5, 0], "spin": 1}], "head": [{"make": "halo", "at": [0, 1.15, -0.1], "color": EMBER, "radius": 0.42}]}},
			"forgebreaker": {"from": "ironbrand", "size": 1.1, "on": {"head": [{"make": "flame", "at": [0, 0.95, -0.1], "size": 1.25}], "chest": [{"make": "flame", "at": [-0.42, 0.28, 0], "size": 0.8}, {"make": "flame", "at": [0.42, 0.28, 0], "size": 0.8}]}},
			"warlord": {"from": "ironbrand", "size": 1.12, "on": {"chest": [{"make": "banner", "at": [-0.25, 0.1, -0.36], "turn": [0, 200, 0]}], "head": [{"make": "crown", "at": [0, 0.72, 0], "color": GOLD}]}},
			"undying_oath": {"from": "last_watch", "size": 1.1, "on": {"head": [{"make": "halo", "at": [0, 1.15, 0]}, {"make": "crown", "at": [0, 0.62, 0], "bright": true}]}},
			"martyrs_pyre": {"from": "last_watch", "size": 1.1, "on": {"head": [{"make": "flame", "at": [0, 0.85, -0.05], "size": 1.5}], "root": [{"make": "orbit", "of": "flame", "count": 6, "radius": 0.8, "at": [0, 0.12, 0], "spin": 1}]}},
		},
		"maren": {
			"base": {"body": "Rogue", "head": "Rogue_Hooded", "wear": ["Rogue_Cape"], "left": {"make": "bow", "turn": [0, 0, 0]}, "clips": BOW_CLIPS,
				"colors": {"body": tunic(MOSS), "arms": tunic(MOSS), "head": {"1,1": MOSS, "1,0": "8a3b1c"}, "Rogue_Cape": {"1,1": MOSS}},
				"on": {"chest": [{"make": "quiver", "at": [-0.12, 0.12, -0.36], "turn": [0, 0, 28]}]}},
			"deadeye": {"head": "Rogue", "colors": {"head": {"1,0": "9c3f1c"}}, "left": {"make": "bow", "glow": AQUA, "arrow": true, "size": 1.3}, "on": {"head": [{"make": "gem", "at": [0.19, 0.46, 0.46], "tall": 0.16, "wide": 0.05}]}},
			"trapper": {"left": {"make": "bow", "size": 0.8, "color": "5a7a3a"}, "colors": {"body": tunic("4f7a36"), "arms": tunic("4f7a36"), "head": {"1,1": "4f7a36"}, "Rogue_Cape": {"1,1": "3d5f2c"}},
				"on": {"hips": [{"make": "spikes", "count": 7, "from": 90, "span": 180, "long": 0.42, "wide": 0.05, "color": "8fbf5a", "at": [0, 0.1, 0.1]}], "chest": [{"make": "spikes", "count": 5, "from": -60, "span": 120, "long": 0.55, "wide": 0.05, "color": "8fbf5a", "at": [0, 0.1, -0.32]}]}},
			"volley": {"head": "Rogue", "drop": ["Rogue_Cape"], "colors": {"head": {"1,0": "b04a20"}, "body": tunic("2f9a80", MOSS)}, "left": {"make": "bow", "size": 0.9, "glow": AQUA}, "on": {"chest": [{"make": "wings", "at": [0, 0.05, -0.34], "size": 0.55}]}, "clips": {"attack": "2H_Ranged_Shooting"}},
			"eagle_eye": {"from": "deadeye", "size": 1.08, "on": {"head": [{"make": "halo", "at": [0, 0.48, 0.62], "turn": [90, 0, 0], "radius": 0.26, "thick": 0.02, "color": AQUA}], "chest": [{"make": "wings", "at": [0, 0.15, -0.34], "size": 0.95, "color": GOLD}]}},
			"stormline": {"from": "deadeye", "size": 1.08, "on": {"root": [{"make": "orbit", "of": "gem", "count": 6, "radius": 0.95, "at": [0, 1.1, 0], "spin": 1}]}},
			"warden_of_thorns": {"from": "trapper", "size": 1.1, "on": {"head": [{"make": "antlers", "at": [0, 0.78, 0], "size": 1.1}], "root": [{"make": "orbit", "of": "leaf", "count": 7, "radius": 0.9, "at": [0, 0.9, 0], "spin": 1}]}},
			"huntmaster": {"from": "trapper", "size": 1.1, "wear": ["Barbarian_Hat"], "head": "Rogue", "on": {"root": [{"make": "orbit", "of": "blade", "count": 5, "radius": 0.95, "at": [0, 1.0, 0], "spin": 1}]}},
			"hailstorm": {"from": "volley", "size": 1.08, "on": {"root": [{"make": "orbit", "of": "gem", "count": 8, "radius": 1.0, "color": "bfe8ff", "at": [0, 1.7, 0], "spin": 1}]}},
			"windrunner": {"from": "volley", "size": 1.08, "on": {"chest": [{"make": "wings", "at": [0, 0.2, -0.36], "size": 1.0, "color": "bff0e2"}], "root": [{"make": "halo", "at": [0, 0.35, 0], "radius": 0.6, "color": "bff0e2"}]}},
		},
		"vell": {
			"base": {"body": "Mage", "head": "Rogue_Hooded", "wear": ["Mage_Cape"], "right": {"make": "lantern"}, "clips": CASTER,
				"colors": {"body": robe(BONE, PLUM), "arms": robe(BONE, PLUM), "legs": {"7,1": PLUM}, "head": {"1,1": BONE, "1,0": "3a2a4a"}, "Mage_Cape": {"2,1": BONE}}},
			"lanternbearer": {"right": {"make": "staff", "top": "lantern"}, "colors": {"body": robe("fff4d8", "d99a3c"), "arms": robe("fff4d8", "d99a3c"), "head": {"1,1": "fff4d8"}, "Mage_Cape": {"2,1": "d99a3c"}}, "on": {"head": [{"make": "halo", "at": [0, 0.52, -0.42], "turn": [90, 0, 0], "radius": 0.62}]}},
			"wardweaver": {"right": {"make": "staff", "top": "gem"}, "left": "Badge_Shield", "colors": {"body": robe(IRON, AQUA), "arms": robe("6c7a90", AQUA), "Mage_Cape": {"2,1": "3fc8b8"}}},
			"vigil_keeper": {"right": {"make": "censer"}, "colors": {"body": robe("4a2f6c", GOLD), "arms": robe("3a2458", GOLD), "head": {"1,1": "3a2458"}, "Mage_Cape": {"2,1": "3a2458"}}, "on": {"chest": [{"make": "spikes", "count": 5, "from": -65, "span": 130, "long": 0.62, "wide": 0.16, "color": "3a2458", "at": [0, 0.05, -0.26]}], "head": [{"make": "gem", "at": [0, 0.80, 0.48], "tall": 0.24, "wide": 0.07, "color": GOLD}]}},
			"the_beacon": {"from": "lanternbearer", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "flame", "count": 6, "radius": 1.0, "color": GOLD, "at": [0, 1.2, 0], "spin": 1}]}},
			"dawnbringer": {"from": "lanternbearer", "size": 1.1, "on": {"chest": [{"make": "wings", "at": [0, 0.15, -0.36], "color": GOLD}], "head": [{"make": "crown", "at": [0, 0.72, 0], "bright": true}]}},
			"loomwarden": {"from": "wardweaver", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "plate", "count": 5, "radius": 1.0, "color": AQUA, "bright": true, "at": [0, 1.0, 0], "spin": 1}, {"make": "halo", "at": [0, 1.0, 0], "radius": 1.0, "thick": 0.018, "color": AQUA}]}},
			"thornweave": {"from": "wardweaver", "size": 1.1, "on": {"chest": [{"make": "spikes", "count": 7, "from": -90, "span": 180, "long": 0.75, "wide": 0.07, "color": "8fbf5a", "at": [0, 0.05, -0.3]}], "head": [{"make": "crown", "at": [0, 0.72, 0], "color": "8fbf5a"}]}},
			"inquisitor": {"from": "vigil_keeper", "size": 1.1, "right": {"make": "hammer", "glow": GOLD, "color": "4a3f5a"}, "clips": HEAVY, "on": {"head": [{"make": "halo", "at": [0, 1.15, 0], "color": GOLD}]}},
			"sanctifier": {"from": "vigil_keeper", "size": 1.1, "on": {"root": [{"make": "halo", "at": [0, 0.06, 0], "radius": 0.95, "thick": 0.03}, {"make": "orbit", "of": "gem", "count": 6, "radius": 0.95, "color": GOLD, "at": [0, 0.55, 0], "spin": 1}]}},
		},
		"garrow": {
			"base": {"body": "Barbarian", "head": "Barbarian", "right": {"make": "chain", "count": 5}, "clips": FISTS,
				"colors": {"head": {"0,0": "a06a48", "1,0": "2c2226"}, "body": {"0,1": "a0522d", "1,1": "a0522d", "2,1": "6c7686"}, "arms": {"1,1": "a06a48", "0,0": "a06a48", "2,1": "6c7686", "7,2": "a06a48"}, "legs": {"2,1": "5a4a40"}},
				"on": {"lowerarm.l": [{"make": "chains"}], "lowerarm.r": [{"make": "chains"}], "chest": [{"make": "strap", "at": [0, -0.05, 0], "turn": [0, 0, 32], "radius": 0.42, "thick": 0.05, "color": IRON}]}},
			"aegisfang": {"left": "Spike_Shield", "colors": {"Spike_Shield": {"0,1": "a0522d"}}, "on": {"chest": [{"make": "shell", "at": [0.36, 0.26, 0], "turn": [0, 0, -40]}, {"make": "shell", "at": [-0.36, 0.26, 0], "turn": [0, 0, 40]}]}},
			"chainwarden": {"left": {"make": "chain", "count": 6}, "right": {"make": "chain", "count": 6, "weight": true, "hook": false}, "on": {"chest": [{"make": "strap", "at": [0, -0.05, 0], "turn": [0, 0, -32], "radius": 0.42, "thick": 0.05, "color": AQUA}], "head": [{"make": "mask", "at": [0, 0.24, 0.05], "color": "6c7686"}]}},
			"spitemail": {"body": "Knight", "colors": {"body": {"0,1": "7c3a22", "7,0": "6c5a58", "3,0": "6c5a58", "7,1": "4a3a3c"}}, "on": {"chest": [{"make": "spikes", "count": 6, "from": -100, "span": 200, "long": 0.66, "wide": 0.09, "color": "c8a090", "at": [0, 0.1, -0.2]}], "head": [{"make": "spikes", "count": 5, "from": -50, "span": 100, "long": 0.62, "wide": 0.08, "color": "c8a090", "at": [0, 0.42, 0]}]}},
			"endless_bulwark": {"from": "aegisfang", "size": 1.12, "on": {"root": [{"make": "orbit", "of": "plate", "count": 5, "radius": 1.05, "color": IRON, "at": [0, 0.9, 0], "spin": 1}]}},
			"shatterburst": {"from": "aegisfang", "size": 1.12, "on": {"root": [{"make": "orbit", "of": "gem", "count": 8, "radius": 1.05, "color": EMBER, "at": [0, 1.0, 0], "spin": 1}]}},
			"grinder": {"from": "chainwarden", "size": 1.12, "on": {"root": [{"make": "strap", "at": [0, 0.6, 0], "radius": 0.95, "thick": 0.05, "color": IRON}, {"make": "orbit", "of": "blade", "count": 7, "radius": 0.98, "at": [0, 0.6, 0], "spin": 1}]}},
			"undertow": {"from": "chainwarden", "size": 1.12, "on": {"root": [{"make": "halo", "at": [0, 0.08, 0], "radius": 0.95, "color": AQUA}, {"make": "halo", "at": [0, 0.3, 0], "radius": 0.72, "color": AQUA}, {"make": "halo", "at": [0, 0.52, 0], "radius": 0.5, "color": AQUA}]}},
			"thorned_king": {"from": "spitemail", "size": 1.14, "on": {"head": [{"make": "crown", "at": [0, 0.55, 0], "tall": 0.55, "color": "c8d0d8"}]}},
			"vengeance": {"from": "spitemail", "size": 1.14, "colors": {"body": {"0,1": "5a1a20"}}, "on": {"head": [{"make": "horns", "at": [0, 0.55, 0], "color": EMBER, "bright": true}], "chest": [{"make": "flame", "at": [0, 0.1, -0.42], "size": 1.7}]}},
		},
		"tamsin": {
			"base": {"body": "Rogue", "head": "Rogue_Hooded", "right": "Knife", "left": "Knife_Offhand", "clips": {"idle": "Unarmed_Idle", "walk": "Running_B", "attack": "Dualwield_Melee_Attack_Slice", "cast": "Dualwield_Melee_Attack_Stab"},
				"colors": {"body": tunic("574a78", "42365e"), "arms": tunic("574a78", "42365e"), "head": {"1,1": "42365e", "0,0": "d89a78", "1,0": "2a2030"}},
				"on": {"head": [{"make": "mask", "at": [0, 0.20, 0.05]}]}},
			"nightblade": {"wear": ["Rogue_Cape"], "colors": {"Rogue_Cape": {"1,1": "2a2144"}, "body": tunic("362c58", "2a2144"), "arms": tunic("362c58", "2a2144"), "head": {"1,1": "2a2144"}, "Knife": {"3,2": AQUA, "2,3": AQUA}}, "on": {"handslot.r": [{"make": "gem", "at": [0, 0.7, 0], "tall": 0.9, "wide": 0.05}], "handslot.l": [{"make": "gem", "at": [0, 0.7, 0], "tall": 0.9, "wide": 0.05}]}},
			"headhunter": {"clips": {"idle": "Idle"}, "head": "Rogue", "colors": {"head": {"1,0": "2a2030", "0,0": "d89a78"}, "body": tunic("7a3550", "42365e")}, "right": "1H_Axe", "left": "1H_Axe_Offhand", "on": {"head": [{"make": "strap", "at": [0, 0.60, 0], "radius": 0.50, "thick": 0.06, "color": WINE}], "hips": [{"make": "ball", "at": [0.36, 0, 0.1], "radius": 0.12, "color": BONE}, {"make": "ball", "at": [-0.36, 0, 0.1], "radius": 0.12, "color": BONE}]}},
			"garrote": {"right": {"make": "cord"}, "left": {"make": "cord"}, "colors": {"body": tunic("3f5a78", "42365e"), "arms": tunic("3f5a78", "42365e")}, "clips": {"attack": "Unarmed_Melee_Attack_Punch_A", "cast": "Spellcasting"}},
			"phantom": {"from": "nightblade", "size": 1.06, "on": {"root": [{"make": "orbit", "of": "blade", "count": 6, "radius": 0.95, "color": AQUA, "bright": true, "at": [0, 1.0, 0], "spin": 1}]}},
			"veilmaster": {"from": "nightblade", "size": 1.06, "on": {"chest": [{"make": "wings", "at": [0, 0.1, -0.34], "color": "8a78d0"}], "head": [{"make": "halo", "at": [0, 1.12, 0], "color": "b79cf0"}]}},
			"executioner": {"from": "headhunter", "size": 1.1, "drop": ["left"], "right": "2H_Axe", "clips": HEAVY, "on": {"head": [{"make": "horns", "at": [0, 0.60, 0], "color": "3a2a3c"}]}},
			"bloodtrail": {"from": "headhunter", "size": 1.08, "on": {"root": [{"make": "orbit", "of": "drop", "count": 7, "radius": 0.9, "at": [0, 0.8, 0], "spin": 1}]}},
			"strangler": {"from": "garrote", "size": 1.08, "on": {"root": [{"make": "halo", "at": [0, 0.7, 0], "radius": 0.85, "thick": 0.02, "color": AQUA}, {"make": "halo", "at": [0, 1.0, 0], "radius": 0.95, "thick": 0.02, "color": AQUA, "turn": [14, 0, 0]}, {"make": "halo", "at": [0, 1.3, 0], "radius": 0.85, "thick": 0.02, "color": AQUA, "turn": [-14, 0, 0]}]}},
			"pinmaster": {"from": "garrote", "size": 1.08, "on": {"root": [{"make": "orbit", "of": "blade", "count": 8, "radius": 0.9, "color": "c8d0d8", "at": [0, 1.4, 0], "spin": 1}]}},
		},
		"aldous": {
			"base": {"body": "Mage", "head": "Barbarian", "wear": ["Mage_Cape"], "right": {"make": "bell", "at": [0, 0.05, 0]}, "clips": {"attack": "1H_Melee_Attack_Slice_Horizontal", "cast": "Spellcast_Raise@0.1-0.7"},
				"colors": {"body": robe("56657e", "c9963f"), "arms": robe("56657e", "c9963f").merged({"7,2": "c88f6a"}), "head": {"1,0": "c4c4cc", "0,0": "c88f6a"}, "legs": {"7,1": "3a4558"}, "Mage_Cape": {"2,1": "3f4c62"}}},
			"chorister": {"colors": {"body": robe("6f86a8", BONE), "arms": robe("6f86a8", BONE)}, "left": "Spellbook_open", "on": {"head": [{"make": "halo", "at": [0, 1.0, 0], "color": AQUA, "radius": 0.4}], "chest": [{"make": "cloth", "at": [0, 0.12, 0.37], "wide": 0.22, "long": 0.75, "color": BONE}]}},
			"windcaller": {"colors": {"body": robe("5f9a94", BONE), "arms": robe("5f9a94", BONE), "Mage_Cape": {"2,1": "8fd0c8"}}, "right": {"make": "staff", "top": "crook", "light": "c9963f"}, "on": {"handslot.r": [{"make": "bell", "handle": false, "at": [0, 1.2, 0.3], "size": 0.75}], "chest": [{"make": "wings", "at": [0, 0.1, -0.36], "size": 0.6, "color": "bff0e2"}]}},
			"bellwarden": {"wear": ["Mage_Hat"], "colors": {"body": robe("39415a", "c9963f"), "arms": robe("39415a", "c9963f"), "Mage_Hat": {"0,1": "39415a", "7,1": "2c3348", "5,0": "c9963f", "1,1": "39415a", "2,1": "c9963f", "4,3": "39415a"}}, "right": {"make": "bell", "size": 1.7, "glow": AQUA, "at": [0, 0.1, 0]}},
			"grand_chorus": {"from": "chorister", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "bell", "count": 5, "radius": 1.0, "at": [0, 1.4, 0], "spin": 1}]}},
			"wellspring": {"from": "chorister", "size": 1.1, "on": {"root": [{"make": "halo", "at": [0, 0.08, 0], "radius": 0.9, "color": "7aa7ff"}, {"make": "orbit", "of": "drop", "count": 7, "radius": 0.9, "color": "7aa7ff", "at": [0, 0.9, 0], "spin": 1}]}},
			"long_wind": {"from": "windcaller", "size": 1.1, "on": {"chest": [{"make": "wings", "at": [0, 0.2, -0.38], "size": 1.1, "color": "bff0e2"}]}},
			"singing_arrows": {"from": "windcaller", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "blade", "count": 7, "radius": 0.95, "color": GOLD, "bright": true, "at": [0, 1.2, 0], "spin": 1}]}},
			"the_great_bell": {"from": "bellwarden", "size": 1.12, "on": {"chest": [{"make": "bell", "handle": false, "at": [0, 0.55, -0.55], "size": 2.6, "glow": AQUA}]}},
			"requiem": {"from": "bellwarden", "size": 1.1, "on": {"head": [{"make": "halo", "at": [0, 0.5, -0.5], "turn": [90, 0, 0], "radius": 0.75, "color": "b79cf0"}], "root": [{"make": "orbit", "of": "bell", "count": 4, "radius": 1.0, "color": "6b5a8a", "at": [0, 0.8, 0], "spin": 1}]}},
		},
		"severine": {
			"base": {"body": "Mage", "head": "Rogue", "wear": ["Mage_Cape"], "right": {"make": "claws"}, "left": {"make": "claws"}, "clips": {"attack": "Unarmed_Melee_Attack_Punch_A", "cast": "Spellcast_Shoot"},
				"colors": {"body": robe("3c2a48", "c22a3a"), "arms": robe("3c2a48", "c22a3a").merged({"7,2": "ecd6d0"}), "head": {"1,0": "1f1826", "0,0": "ecd6d0"}, "legs": {"7,1": "2a1c34"}, "Mage_Cape": {"2,1": "8c1f30"}}},
			"bloodglut": {"size": 1.06, "colors": {"body": robe("7c1a2a", GOLD), "arms": robe("7c1a2a", GOLD)}, "on": {"head": [{"make": "crown", "at": [0, 0.62, 0], "color": "d1303f", "points": 5}], "chest": [{"make": "gem", "at": [0, 0.02, 0.42], "tall": 0.34, "wide": 0.12, "color": "ff4a5a"}]}},
			"plaguebearer": {"head": "Rogue_Hooded", "colors": {"body": robe("4a5a34", "7ed14f"), "arms": robe("4a5a34", "7ed14f"), "head": {"1,1": "35432a", "0,0": "ecd6d0"}, "Mage_Cape": {"2,1": "35432a"}}, "right": {"make": "staff", "top": "skull", "light": "7ed14f"}, "clips": CASTER, "drop": ["left"]},
			"hemomancer": {"colors": {"body": robe("8c1f30", "3c2a48"), "arms": robe("5a1424", "3c2a48")}, "on": {"root": [{"make": "orbit", "of": "drop", "count": 4, "radius": 0.8, "at": [0, 1.0, 0], "spin": 1}], "head": [{"make": "gem", "at": [0, 0.62, 0.46], "tall": 0.2, "wide": 0.06, "color": "ff4a5a"}]}},
			"leviathan": {"from": "bloodglut", "size": 1.2, "on": {"chest": [{"make": "spikes", "count": 7, "from": -90, "span": 180, "long": 0.85, "wide": 0.10, "color": "d1303f", "at": [0, 0.05, -0.32]}]}},
			"sanguine_nova": {"from": "bloodglut", "size": 1.12, "on": {"root": [{"make": "orbit", "of": "drop", "count": 9, "radius": 1.0, "color": "ff4a5a", "at": [0, 1.0, 0], "spin": 1}, {"make": "halo", "at": [0, 1.0, 0], "radius": 1.0, "color": "ff4a5a", "thick": 0.02}]}},
			"gravecaller": {"from": "plaguebearer", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "blade", "count": 6, "radius": 0.95, "color": BONE, "at": [0, 0.5, 0], "spin": 1}], "head": [{"make": "antlers", "at": [0, 0.78, 0]}]}},
			"pestilence": {"from": "plaguebearer", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "drop", "count": 9, "radius": 0.95, "color": "7ed14f", "at": [0, 1.1, 0], "spin": 1}]}},
			"blood_tide": {"from": "hemomancer", "size": 1.1, "on": {"root": [{"make": "halo", "at": [0, 0.08, 0], "radius": 0.95, "color": "d1303f"}, {"make": "halo", "at": [0, 0.3, 0], "radius": 0.75, "color": "ff4a5a"}]}},
			"blood_rite": {"from": "hemomancer", "size": 1.1, "on": {"head": [{"make": "horns", "at": [0, 0.58, 0], "color": "8c1f30"}], "chest": [{"make": "wings", "at": [0, 0.15, -0.38], "color": "d1303f", "size": 0.9}]}},
		},
		"edric": {
			"base": {"body": "Knight", "head": "Knight", "wear": ["Knight_Cape"], "right": {"make": "staff", "top": "crook"}, "left": "Spellbook", "clips": CASTER,
				"colors": {"body": {"0,1": "3f6fae", "7,0": BONE, "3,0": BONE, "7,1": "a89878"}, "arms": {"7,0": BONE, "3,0": BONE, "7,1": "a89878"}, "legs": {"7,0": BONE, "3,0": BONE, "7,1": "a89878"}, "head": {"1,0": "6b4a2a", "0,0": "8a5a3c"}, "Knight_Cape": {"0,2": "3f6fae", "0,3": "3f6fae"}},
				"on": {"chest": [{"make": "seal", "at": [0, 0.04, 0.42]}]}},
			"aegis": {"left": "Rectangle_Shield", "colors": {"Rectangle_Shield": {"3,2": "3f6fae"}}, "on": {"head": [{"make": "halo", "at": [0, 1.0, 0], "radius": 0.42}]}},
			"tithe_collector": {"right": {"make": "hammer", "color": "c9963f", "size": 0.85}, "clips": {"attack": "1H_Melee_Attack_Chop"}, "colors": {"body": {"0,1": "c9963f"}, "Knight_Cape": {"0,2": "8a6424", "0,3": "8a6424"}}, "on": {"hips": [{"make": "ball", "at": [0.36, -0.02, 0.12], "radius": 0.17, "color": "8a6a3c"}, {"make": "coin", "at": [0.36, 0.14, 0.18], "size": 0.6}], "chest": [{"make": "coin", "at": [0, 0.04, 0.47]}]}},
			"psalmist": {"left": "Spellbook_open", "head": "Mage", "colors": {"head": {"0,0": "8a5a3c", "1,0": "3a2a20"}, "body": {"0,1": "6f5ab0"}, "Knight_Cape": {"0,2": "6f5ab0", "0,3": "6f5ab0"}}, "on": {"chest": [{"make": "cloth", "at": [0, 0.0, 0.42], "wide": 0.2, "long": 0.75, "color": GOLD}], "head": [{"make": "halo", "at": [0, 0.5, -0.45], "turn": [90, 0, 0], "radius": 0.6}]}},
			"bastion_of_saints": {"from": "aegis", "size": 1.12, "on": {"root": [{"make": "orbit", "of": "plate", "count": 6, "radius": 1.05, "color": GOLD, "bright": true, "at": [0, 1.0, 0], "spin": 1}]}},
			"reforged_ward": {"from": "aegis", "size": 1.12, "on": {"root": [{"make": "orbit", "of": "gem", "count": 6, "radius": 1.0, "color": "7ab8ff", "at": [0, 1.0, 0], "spin": 1}, {"make": "halo", "at": [0, 1.0, 0], "radius": 1.0, "thick": 0.02, "color": "7ab8ff"}]}},
			"golden_aegis": {"from": "tithe_collector", "size": 1.12, "left": "Badge_Shield", "colors": {"body": {"7,0": GOLD, "3,0": GOLD, "7,1": "b07a24"}, "Badge_Shield": {"0,1": GOLD}}, "on": {"head": [{"make": "crown", "at": [0, 0.62, 0]}]}},
			"collector_of_debts": {"from": "tithe_collector", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "coin", "count": 9, "radius": 0.95, "at": [0, 1.1, 0], "spin": 1}]}},
			"choir_of_wards": {"from": "psalmist", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "plate", "count": 5, "radius": 1.0, "color": "b79cf0", "bright": true, "at": [0, 1.2, 0], "spin": 1}]}},
			"evensong": {"from": "psalmist", "size": 1.1, "on": {"chest": [{"make": "wings", "at": [0, 0.15, -0.38], "color": "b79cf0"}]}},
		},
		"ilse": {
			"base": {"body": "Rogue", "head": "Rogue", "right": {"make": "flame", "at": [0, 0.05, 0]}, "clips": CASTER,
				"colors": {"body": tunic("5a4a50", "d8622a"), "arms": tunic("5a4a50", "d8622a"), "head": {"1,0": "d8421c", "0,0": "f0c4a4"}, "legs": {"7,1": "3a2e34"}}},
			"furnace": {"colors": {"body": tunic("3c3238", EMBER), "arms": tunic("3c3238", EMBER)}, "on": {"chest": [{"make": "gem", "at": [0, 0.02, 0.40], "tall": 0.34, "wide": 0.13, "color": EMBER}], "head": [{"make": "flame", "at": [0, 0.68, -0.05], "size": 1.2}], "handslot.l": [{"make": "flame", "size": 0.8}]}},
			"wildfire": {"wear": ["Rogue_Cape"], "colors": {"Rogue_Cape": {"1,1": "d8622a"}, "body": tunic("b8401c", "5a4a50")}, "right": {"make": "staff", "top": "fire"}, "on": {"root": [{"make": "orbit", "of": "flame", "count": 4, "radius": 0.7, "at": [0, 0.1, 0], "spin": 1}]}},
			"ember_choir": {"body": "Mage", "wear": ["Mage_Cape"], "colors": {"body": robe("c8502a", GOLD), "arms": robe("c8502a", GOLD), "Mage_Cape": {"2,1": "7a2a1c"}, "legs": {"7,1": "3a2e34"}}, "left": "Spellbook_open", "on": {"head": [{"make": "halo", "at": [0, 0.98, 0], "color": EMBER, "radius": 0.42}]}},
			"blast_furnace": {"from": "furnace", "size": 1.12, "on": {"chest": [{"make": "flame", "at": [-0.42, 0.24, 0], "size": 1.0}, {"make": "flame", "at": [0.42, 0.24, 0], "size": 1.0}, {"make": "flame", "at": [0, 0.2, -0.4], "size": 1.8}]}},
			"crucible": {"from": "furnace", "size": 1.1, "on": {"root": [{"make": "halo", "at": [0, 0.9, 0], "radius": 0.95, "color": EMBER, "thick": 0.045}, {"make": "halo", "at": [0, 0.9, 0], "radius": 0.95, "color": GOLD, "thick": 0.025, "turn": [60, 0, 0]}]}},
			"living_flame": {"from": "wildfire", "size": 1.1, "on": {"chest": [{"make": "wings", "at": [0, 0.15, -0.36], "color": EMBER}], "head": [{"make": "flame", "at": [0, 0.70, -0.05], "size": 1.4}]}},
			"ring_of_fire": {"from": "wildfire", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "flame", "count": 9, "radius": 1.05, "at": [0, 0.25, 0], "spin": 1}, {"make": "halo", "at": [0, 0.06, 0], "radius": 1.05, "color": EMBER}]}},
			"cinder_saint": {"from": "ember_choir", "size": 1.1, "on": {"head": [{"make": "halo", "at": [0, 0.5, -0.45], "turn": [90, 0, 0], "radius": 0.72, "color": GOLD}], "root": [{"make": "orbit", "of": "blade", "count": 6, "radius": 1.0, "color": EMBER, "bright": true, "at": [0, 1.1, 0], "spin": 1}]}},
			"kindred_flame": {"from": "ember_choir", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "flame", "count": 5, "radius": 1.0, "color": "ff8fa0", "at": [0, 1.2, 0], "spin": 1}]}},
		},
		"ottilie": {
			"base": {"body": "Rogue", "head": "Mage", "right": {"make": "vial", "at": [0, 0.12, 0]}, "clips": THROWER,
				"colors": {"body": tunic("7a4a86", "5c3568"), "arms": tunic("7a4a86", "5c3568"), "head": {"1,0": "8a5a30", "0,0": "e8b890"}},
				"on": {"head": [{"make": "goggles", "at": [0, 0.74, 0.44], "turn": [-22, 0, 0]}, {"make": "strap", "at": [0, 0.70, 0], "turn": [-8, 0, 0], "radius": 0.51, "thick": 0.035}]}},
			"catalyst": {"right": {"make": "vial", "color": EMBER, "at": [0, 0.12, 0]}, "left": {"make": "vial", "color": "7ed14f", "at": [0, 0.12, 0]}, "colors": {"body": tunic("4a6a40", "5c3568"), "arms": tunic("4a6a40", "5c3568")}, "on": {"hips": [{"make": "vial", "at": [0.36, 0, 0.16], "size": 0.75, "color": EMBER}, {"make": "vial", "at": [-0.36, 0, 0.16], "size": 0.75, "color": "7ed14f"}]}},
			"transmuter": {"right": {"make": "vial", "color": GOLD, "at": [0, 0.12, 0], "size": 1.2}, "wear": ["Rogue_Cape"], "colors": {"Rogue_Cape": {"1,1": "b07a24"}, "body": tunic("b07a24", "5c3568"), "arms": tunic("b07a24", "5c3568")}, "on": {"root": [{"make": "orbit", "of": "coin", "count": 4, "radius": 0.8, "at": [0, 1.1, 0], "spin": 1}]}},
			"apothecary": {"right": {"make": "vial", "color": "7aa7ff", "at": [0, 0.12, 0]}, "wear": ["Mage_Hat"], "colors": {"Mage_Hat": {"0,1": "5c3568", "1,1": "5c3568", "7,1": "432650", "5,0": "7aa7ff", "2,1": "5c3568"}, "body": tunic("e4dcc8", "5c3568"), "arms": tunic("e4dcc8", "5c3568")}, "drop": ["head_none"], "on": {"chest": [{"make": "pack", "at": [0, -0.15, -0.55], "size": 0.75, "color": "5c3568", "roll": "7aa7ff"}]}},
			"grand_reaction": {"from": "catalyst", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "flame", "count": 4, "radius": 0.95, "at": [0, 1.2, 0], "spin": 1}, {"make": "orbit", "of": "drop", "count": 4, "radius": 0.95, "color": "7ed14f", "at": [0, 0.7, 0], "spin": 1}]}},
			"solvent": {"from": "catalyst", "size": 1.1, "on": {"root": [{"make": "halo", "at": [0, 0.08, 0], "radius": 0.9, "color": "7ed14f"}, {"make": "halo", "at": [0, 0.2, 0], "radius": 0.75, "color": EMBER}, {"make": "orbit", "of": "drop", "count": 6, "radius": 0.9, "color": "c8e85a", "at": [0, 0.8, 0], "spin": 1}]}},
			"midas_touch": {"from": "transmuter", "size": 1.1, "colors": {"arms": {"1,1": GOLD, "0,1": GOLD, "0,0": GOLD, "5,0": GOLD, "5,2": GOLD}}, "on": {"head": [{"make": "crown", "at": [0, 0.76, 0], "size": 0.95}]}},
			"grand_transmutation": {"from": "transmuter", "size": 1.1, "on": {"root": [{"make": "halo", "at": [0, 1.0, 0], "radius": 0.98, "color": GOLD, "turn": [70, 0, 0]}, {"make": "halo", "at": [0, 1.0, 0], "radius": 0.98, "color": GOLD, "turn": [-70, 0, 0]}, {"make": "orbit", "of": "gem", "count": 5, "radius": 0.95, "color": GOLD, "at": [0, 1.0, 0], "spin": 1}]}},
			"panacea": {"from": "apothecary", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "leaf", "count": 8, "radius": 0.95, "at": [0, 1.0, 0], "spin": 1}]}},
			"mana_flood": {"from": "apothecary", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "drop", "count": 8, "radius": 0.95, "color": "7aa7ff", "at": [0, 1.0, 0], "spin": 1}, {"make": "halo", "at": [0, 0.08, 0], "radius": 0.9, "color": "7aa7ff"}]}},
		},
		"kestra": {
			"base": {"body": "Barbarian", "head": "Rogue", "right": {"make": "staff", "top": "spear", "trim": "d8622a"}, "clips": {"attack": "2H_Melee_Attack_Stab", "cast": "Cheer@0-0.6"},
				"colors": {"body": {"0,1": "7a5a3c", "1,1": "7a5a3c", "2,1": "d8c8a0"}, "arms": {"1,1": "7a5a3c", "0,0": "a86c48", "2,1": "d8c8a0"}, "head": {"1,0": "4a2e20", "0,0": "a86c48"}}},
			"cinderhound": {"wear": ["Barbarian_Cape"], "colors": {"Barbarian_Cape": {"7,0": "b8401c", "7,1": "b8401c"}, "body": {"0,1": "8a3a22", "1,1": "8a3a22"}}, "right": {"make": "staff", "top": "fire"}},
			"serpent_keeper": {"right": {"make": "staff", "top": "crook", "light": "7ed14f"}, "colors": {"body": {"0,1": "3f6a4a", "1,1": "3f6a4a", "2,1": "a8c878"}, "arms": {"1,1": "3f6a4a", "2,1": "a8c878"}}, "on": {"chest": [{"make": "cord", "color": "7ed14f", "bright": false, "at": [0.34, 0.32, 0.1], "size": [2.2, 0.8, 2.2]}], "head": [{"make": "strap", "at": [0, 0.60, 0], "radius": 0.50, "thick": 0.05, "color": "7ed14f"}]}},
			"packleader": {"wear": ["Barbarian_Hat", "Barbarian_Cape"], "colors": {"Barbarian_Hat": {"7,0": "8a8a94"}, "Barbarian_Cape": {"7,0": "8a8a94"}}},
			"hellhound": {"from": "cinderhound", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "flame", "count": 6, "radius": 0.95, "at": [0, 0.3, 0], "spin": 1}], "head": [{"make": "horns", "at": [0, 0.58, 0], "color": EMBER, "bright": true}]}},
			"firestarter": {"from": "cinderhound", "size": 1.1, "on": {"head": [{"make": "flame", "at": [0, 0.70, -0.05], "size": 1.3}], "chest": [{"make": "flame", "at": [0, 0.1, -0.42], "size": 1.7}]}},
			"brood_mother": {"from": "serpent_keeper", "size": 1.12, "on": {"chest": [{"make": "spikes", "count": 6, "from": -90, "span": 180, "long": 0.8, "wide": 0.09, "color": "7ed14f", "at": [0, 0.05, -0.32]}]}},
			"viper_queen": {"from": "serpent_keeper", "size": 1.1, "on": {"head": [{"make": "crown", "at": [0, 0.64, 0], "color": "7ed14f", "bright": true}]}},
			"alpha": {"from": "packleader", "size": 1.14, "on": {"head": [{"make": "crown", "at": [0, 0.98, 0]}], "root": [{"make": "halo", "at": [0, 0.08, 0], "radius": 0.9}]}},
			"wild_hunt": {"from": "packleader", "size": 1.12, "on": {"head": [{"make": "antlers", "at": [0, 0.95, 0], "size": 1.4, "color": AQUA}], "root": [{"make": "orbit", "of": "blade", "count": 6, "radius": 1.0, "color": AQUA, "bright": true, "at": [0, 0.9, 0], "spin": 1}]}},
		},
		"lucan": {
			"base": {"body": "Mage", "head": "Knight", "wear": ["Mage_Cape"], "right": {"make": "mirror"}, "clips": CASTER,
				"colors": {"body": robe("6a5a98", "c8d0d8"), "arms": robe("6a5a98", "c8d0d8"), "head": {"1,0": "e8e4ee", "0,0": "f4d0b8"}, "legs": {"7,1": "3a3258"}, "Mage_Cape": {"2,1": "4a3f74"}}},
			"mirrorwright": {"left": {"make": "mirror"}, "colors": {"body": robe("8fa8c8", "e8f0f8"), "arms": robe("8fa8c8", "e8f0f8")}, "on": {"root": [{"make": "orbit", "of": "plate", "count": 3, "radius": 0.85, "color": "c9f4ee", "bright": true, "at": [0, 1.0, 0], "spin": 1}]}},
			"veilweaver": {"head": "Rogue_Hooded", "colors": {"head": {"1,1": "3f3a6c", "0,0": "f4d0b8", "1,0": "e8e4ee"}, "body": robe("3f3a6c", "b79cf0"), "arms": robe("3f3a6c", "b79cf0"), "Mage_Cape": {"2,1": "2c2850"}}, "right": {"make": "staff", "top": "orb", "light": "b79cf0"}},
			"puppeteer": {"wear": ["Mage_Hat"], "colors": {"Mage_Hat": {"0,1": "7c2a5c", "1,1": "7c2a5c", "7,1": "5a1c42", "5,0": "c8d0d8", "2,1": "7c2a5c"}, "body": robe("7c2a5c", "c8d0d8"), "arms": robe("7c2a5c", "c8d0d8"), "Mage_Cape": {"2,1": "5a1c42"}}, "right": {"make": "strings"}, "left": {"make": "strings"}},
			"thousand_faces": {"from": "mirrorwright", "size": 1.08, "on": {"root": [{"make": "orbit", "of": "plate", "count": 7, "radius": 1.05, "color": "c9f4ee", "bright": true, "at": [0, 1.4, 0], "spin": 1}]}},
			"true_reflection": {"from": "mirrorwright", "size": 1.08, "on": {"head": [{"make": "halo", "at": [0, 0.5, -0.5], "turn": [90, 0, 0], "radius": 0.78, "color": "c9f4ee"}, {"make": "crown", "at": [0, 0.62, 0], "color": "e8f0f8"}]}},
			"unseen_host": {"from": "veilweaver", "size": 1.08, "on": {"root": [{"make": "orbit", "of": "gem", "count": 7, "radius": 1.0, "color": "b79cf0", "at": [0, 1.0, 0], "spin": 1}]}},
			"night_veil": {"from": "veilweaver", "size": 1.08, "on": {"chest": [{"make": "wings", "at": [0, 0.15, -0.38], "color": "6a5ac0"}], "head": [{"make": "crown", "at": [0, 0.76, 0], "color": "b79cf0", "bright": true}]}},
			"grand_puppeteer": {"from": "puppeteer", "size": 1.1, "on": {"root": [{"make": "orbit", "of": "gem", "count": 8, "radius": 0.95, "color": "ff8fd0", "at": [0, 0.8, 0], "spin": 1}, {"make": "halo", "at": [0, 0.8, 0], "radius": 0.95, "thick": 0.016, "color": "ff8fd0"}]}},
			"marionette": {"from": "puppeteer", "size": 1.1, "on": {"head": [{"make": "strings", "at": [0, 1.75, 0], "size": 1.4, "color": "ff8fd0"}]}},
		},
		"hob": {
			"base": {"body": "Rogue", "head": "Rogue_Hooded", "right": {"make": "sling"}, "size": 0.9, "clips": THROWER,
				"colors": {"body": tunic("9a7a3a", "6b5a34"), "arms": tunic("9a7a3a", "6b5a34"), "head": {"1,1": "7a6a3c", "1,0": "c8a070", "0,0": "e0a07c"}},
				"on": {"chest": [{"make": "pack", "at": [0, -0.05, -0.62]}]}},
			"hoarder": {"on": {"chest": [{"make": "pack", "at": [0, 0.0, -0.66], "size": 1.25, "gold": true, "color": "a8823c", "roll": GOLD}]}, "colors": {"body": tunic("c9963f", "6b5a34")}, "right": {"make": "sling", "stone": GOLD}},
			"fence": {"head": "Rogue", "wear": ["Mage_Hat"], "colors": {"head": {"1,0": "a86a3c", "0,0": "e0a07c"}, "Mage_Hat": {"0,1": "4a5a4c", "1,1": "4a5a4c", "7,1": "36443a", "5,0": GOLD, "2,1": "4a5a4c"}, "body": tunic("4a5a4c", "6b5a34"), "arms": tunic("4a5a4c", "6b5a34")}, "right": {"make": "coin", "at": [0, 0.12, 0]}},
			"bounty_hunter": {"right": "1H_Crossbow", "colors": {"body": tunic("7a3a2a", "4a3a30"), "arms": tunic("7a3a2a", "4a3a30"), "head": {"1,1": "4a3a30"}}, "clips": {"attack": "1H_Ranged_Shoot", "cast": "Throw@0.1-0.9"}, "on": {"chest": [{"make": "cloth", "at": [0.12, 0.04, 0.37], "turn": [0, 0, -8], "wide": 0.26, "long": 0.34, "color": BONE}], "head": [{"make": "mask", "at": [0, 0.20, 0.05], "color": "7a2a24"}]}},
			"dragons_hoard": {"from": "hoarder", "size": 1.05, "on": {"root": [{"make": "orbit", "of": "coin", "count": 10, "radius": 0.95, "at": [0, 0.6, 0], "spin": 1}], "head": [{"make": "horns", "at": [0, 0.62, 0], "color": GOLD}]}},
			"golden_idol": {"from": "hoarder", "size": 1.05, "colors": {"body": tunic(GOLD, "d99a3c"), "arms": {"1,1": GOLD, "0,1": GOLD, "0,0": GOLD, "5,0": GOLD, "5,2": GOLD}, "head": {"1,1": GOLD, "0,0": "ffe9a0"}, "legs": {"7,1": GOLD, "3,2": GOLD}}, "on": {"head": [{"make": "halo", "at": [0, 1.1, 0]}]}},
			"black_market": {"from": "fence", "size": 1.02, "wear": ["Rogue_Cape"], "colors": {"Rogue_Cape": {"1,1": "2a2438"}, "body": tunic("2a2438", "4a3f5a"), "arms": tunic("2a2438", "4a3f5a")}, "on": {"root": [{"make": "orbit", "of": "gem", "count": 5, "radius": 0.9, "color": "b79cf0", "at": [0, 1.0, 0], "spin": 1}]}},
			"silver_tongue": {"from": "fence", "size": 1.02, "colors": {"body": tunic("c8d0d8", "6c7686"), "arms": tunic("c8d0d8", "6c7686")}, "on": {"root": [{"make": "orbit", "of": "coin", "count": 6, "radius": 0.9, "color": "e8f0f8", "at": [0, 1.2, 0], "spin": 1}]}},
			"manhunter": {"from": "bounty_hunter", "size": 1.02, "left": {"make": "chain", "count": 4}, "on": {"root": [{"make": "orbit", "of": "blade", "count": 6, "radius": 0.9, "at": [0, 1.0, 0], "spin": 1}]}},
			"price_on_their_heads": {"from": "bounty_hunter", "size": 1.02, "on": {"root": [{"make": "orbit", "of": "coin", "count": 5, "radius": 0.9, "color": "d1303f", "at": [0, 1.2, 0], "spin": 1}], "head": [{"make": "crown", "at": [0, 0.80, 0], "color": "d1303f"}]}},
		},
	}
