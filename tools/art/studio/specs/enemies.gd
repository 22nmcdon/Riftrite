class_name EnemySpecs
extends RefCounted
## Every enemy: people on the kits' skeleton (Person) and creatures made in
## code (Beasts). They read cool, dark, and rift-touched, with aquamarine
## eyes (docs/plans/art/art-style-guide.md, section 5). "from" copies
## another and changes it.

const DUSK: String = "56407e"
const TIDE: String = "2a6570"
const STONE: String = "6f7b86"
const ASH: String = "4a3f4a"
const BOG: String = "3f5f48"
const GLASS: String = "8fc9d2"
const CRAG: String = "8a7a6a"
const CROWN: String = "9c88d8"
const AQUA: String = "62f2df"
const EMBER: String = "ff9a3c"

const EYES: Dictionary = {"7,3": AQUA}


static func all() -> Dictionary:
	var out: Dictionary = {}
	var raw: Dictionary = _raw()
	for id: String in raw:
		out[id if "/" in id else "enemies/%s" % id] = _grown(raw, id)
	return out


static func _grown(raw: Dictionary, id: String) -> Dictionary:
	var own: Dictionary = raw[id]
	if not own.has("from"):
		return own
	var made: Dictionary = _grown(raw, own["from"]).duplicate(true)
	for field: String in own:
		if field == "from":
			continue
		if field in ["colors", "on"] and made.has(field):
			var held: Dictionary = made[field]
			for part: String in own[field]:
				if held.get(part) is Array:
					(held[part] as Array).append_array(own[field][part])
				else:
					held[part] = own[field][part]
		else:
			made[field] = own[field]
	return made


## A bone figure's colors: dark bone, a cloth, and glowing eyes.
static func bones(bone: String, cloth: String, metal: String = STONE) -> Dictionary:
	var one: Dictionary = {"1,1": bone, "2,2": cloth, "3,0": metal, "7,3": AQUA, "7,0": Color(cloth).darkened(0.3).to_html(false), "7,1": Color(cloth).darkened(0.4).to_html(false), "5,0": cloth, "6,0": Color(cloth).darkened(0.2).to_html(false)}
	return {"body": one, "head": one, "arms": one, "legs": one, "Skeleton_Mage_Hat": one, "Skeleton_Warrior_Helmet": one, "Skeleton_Warrior_Cloak": one, "Skeleton_Rogue_Hood": one, "Skeleton_Rogue_Cape": one, "Skeleton_Minion_Cloak": one}


## A robe's sleeves with other hands (the Mage's skin cell).
static func hands(sleeves: Dictionary, skin: String) -> Dictionary:
	sleeves["7,2"] = skin
	return sleeves


static func _raw() -> Dictionary:
	return {
		# Act 1
		"rift_pup": {"beast": "hound", "size": 0.62, "bulk": 1.1, "spines": 3, "spine": 0.24, "colors": {"skin": "6a52a0", "belly": "9a86c8", "glow": AQUA}},
		"ashling": {"beast": "hound", "size": 0.66, "bulk": 0.95, "flames": EMBER, "colors": {"skin": "4a3a42", "belly": "d8622a", "glow": EMBER}},
		"rift_hound": {"beast": "hound", "size": 1.05, "spines": 6, "spine": 0.42, "colors": {"skin": "2f7480", "belly": "1f4a56", "glow": AQUA}},
		"cinder_moth": {"beast": "moth", "colors": {"skin": "56407e", "wing": "7a5ab0", "belly": EMBER, "glow": AQUA}},
		"hollow_archer": {"body": "Skeleton_Rogue", "wear": ["Skeleton_Rogue_Hood", "Skeleton_Rogue_Cape"], "left": {"make": "bow", "glow": AQUA, "color": "4a3f6a", "size": 1.1}, "colors": bones("b8b0c8", DUSK), "clips": {"idle": "Idle", "attack": "2H_Ranged_Shoot", "cast": "2H_Ranged_Shoot"}},
		"rift_worn_sentinel": {"body": "Knight", "wear": ["Knight_Helmet"], "left": {"make": "tower_shield", "color": "4f5a66", "face": STONE, "glow": AQUA, "at": [0, 0, 0.12]}, "right": "1H_Sword", "size": 1.18, "clips": {"attack": "1H_Melee_Attack_Chop", "cast": "Block_Attack", "walk": "Walking_A"},
			"colors": {"body": {"0,1": AQUA, "3,0": STONE, "7,0": "8a96a2"}, "head": {"0,0": "2a2f3a", "2,0": AQUA, "1,0": "2a2f3a"}, "arms": {"6,0": "4f5a66"}, "Knight_Helmet": {"6,0": "4f5a66"}}, "on": {"chest": [{"make": "gem", "at": [0, 0.02, 0.42], "tall": 0.4, "wide": 0.09}]}},
		"cairn_guardian": {"beast": "hound", "head": "ram", "size": 1.32, "bulk": 1.45, "standing_stones": true, "plates": "8a93a0", "colors": {"skin": "6f7b86", "belly": "4f5a66", "horn": "c8c0a8", "stone": "9aa3ae", "glow": AQUA, "paw": "4f5a66"}},
		"bog_lurker": {"body": "Barbarian", "head": "Rogue_Hooded", "arms": "Barbarian", "size": 1.15, "right": {"make": "chain", "count": 5, "color": "6b7a4a"}, "clips": {"attack": "Unarmed_Melee_Attack_Punch_A", "cast": "Throw@0.1-0.9", "walk": "Walking_C"},
			"colors": {"body": {"0,1": BOG, "1,1": BOG, "2,1": "8fbf5a", "6,0": "2f4a36"}, "arms": {"0,0": "4f7a5a", "1,1": BOG, "2,1": "8fbf5a", "7,2": "4f7a5a", "5,0": "2f4a36", "5,2": "2f4a36"}, "legs": {"7,1": "2f4a36", "3,2": "4f7a5a", "2,1": "8fbf5a"}, "head": {"1,1": "2f4a36", "0,0": "4f7a5a", "2,0": AQUA, "1,0": "2f4a36"}}, "on": {"chest": [{"make": "spikes", "count": 6, "from": -80, "span": 160, "long": 0.6, "wide": 0.07, "color": "8fbf5a", "at": [0, 0.05, -0.3]}]}},
		"gloam_witch": {"body": "Skeleton_Mage", "wear": ["Skeleton_Mage_Hat"], "right": {"make": "staff", "top": "orb", "light": "b79cf0", "color": "3a2c56"}, "colors": bones("a89cc0", "4a2f7c"), "clips": {"attack": "Spellcast_Shoot", "cast": "Spellcast_Raise@0.1-0.7"}},
		"hound_alpha": {"from": "rift_hound", "size": 1.35, "bulk": 1.15, "spines": 8, "spine": 0.6, "mane": "1f4a56", "colors": {"skin": "3f5fa0", "belly": "26406e", "glow": AQUA}},
		"hunt_hound": {"from": "rift_hound", "size": 1.0, "spines": 5, "colors": {"skin": "4a6a9c", "belly": "2c4470", "glow": AQUA}},
		"gloam_totem": {"beast": "totem", "colors": {"skin": "5a4a78", "glow": "b79cf0", "horn": "c8c0a8"}},
		"ash_hound": {"beast": "hound", "size": 1.05, "flames": EMBER, "spines": 5, "colors": {"skin": "3c3238", "belly": "8a3a22", "glow": EMBER, "spine": EMBER}},
		"old_mother_ash": {"beast": "mother", "size": 1.5, "colors": {"skin": "5a4a56", "glow": EMBER}},
		# Act 2, the Glassmere
		"mire_eel": {"beast": "snake", "fin": true, "size": 1.15, "colors": {"skin": "1f5a66", "belly": "8fd0c8", "glow": AQUA}},
		"reedline_slinger": {"body": "Rogue", "head": "Skeleton_Rogue", "wear": ["Skeleton_Rogue_Hood"], "right": {"make": "sling", "stone": "8fc9d2"}, "size": 0.95, "clips": {"attack": "Throw@0.1-0.9", "cast": "Throw@0.1-0.9"}, "colors": {"body": {"1,1": "5a7a4a", "0,1": "3f5f48"}, "arms": {"1,1": "5a7a4a", "0,1": "3f5f48", "5,0": "7a9a88"}, "legs": {"3,2": "7a9a88"}, "head": {"1,1": "a8c8b8", "7,3": AQUA}, "Skeleton_Rogue_Hood": {"2,2": "4a6a3a"}},
			"on": {"chest": [{"make": "spikes", "count": 5, "from": -40, "span": 80, "long": 0.9, "wide": 0.035, "color": "a8b86a", "at": [0, 0.0, -0.34]}]}},
		"tidecaller": {"body": "Mage", "head": "Skeleton_Mage", "wear": ["Mage_Cape"], "right": {"make": "staff", "top": "gem", "light": AQUA, "color": "2c4a56"}, "clips": {"attack": "Spellcast_Shoot", "cast": "Spellcast_Raise@0.1-0.7"}, "colors": {"body": HeroSpecs.robe(TIDE, AQUA), "arms": hands(HeroSpecs.robe(TIDE, "8fd0c8"), "9ac0c0"), "legs": {"7,1": "1f4a56"}, "Mage_Cape": {"2,1": "1f4a56"}, "head": {"1,1": "9ac0c0", "7,3": AQUA}}, "on": {"head": [{"make": "crown", "at": [0, 0.70, 0], "color": "8fc9d2", "tall": 0.3, "size": 0.85}]}},
		"drowned_warden": {"from": "rift_worn_sentinel", "right": {"make": "chain", "count": 5, "weight": true, "hook": false, "color": "4f7a7a"}, "left": "Round_Shield", "clips": {"attack": "1H_Melee_Attack_Chop", "cast": "Block_Attack", "walk": "Walking_A"}, "colors": {"body": {"0,1": AQUA, "3,0": "3f7a80", "7,0": "5a9a9a", "7,1": "24505a"}, "arms": {"3,0": "3f7a80", "7,0": "5a9a9a", "7,1": "24505a"}, "legs": {"3,0": "3f7a80", "7,0": "5a9a9a", "7,1": "24505a"}, "Knight_Helmet": {"3,0": "3f7a80", "7,0": "5a9a9a", "6,0": "24505a"}, "Round_Shield": {"3,2": "3f7a80", "3,3": "24505a"}, "head": {"0,0": "1a2f36", "2,0": AQUA, "1,0": "1a2f36"}}, "on": {"head": [{"make": "spikes", "count": 5, "from": -60, "span": 120, "long": 0.4, "wide": 0.05, "color": "6fae7a", "at": [0, 0.7, -0.1]}]}},
		"drowned_bellringer": {"body": "Skeleton_Mage", "head": "Skeleton_Mage", "wear": ["Skeleton_Warrior_Cloak"], "right": {"make": "bell", "size": 1.4, "color": "5a9a8a", "glow": AQUA}, "colors": bones("9ac0b8", "2c5a5a"), "clips": {"attack": "1H_Melee_Attack_Slice_Horizontal", "cast": "Spellcast_Raise@0.1-0.7"}},
		"drowned_thrall": {"body": "Skeleton_Minion", "wear": ["Skeleton_Minion_Cloak"], "size": 0.86, "colors": bones("8fb8ac", "3f6a5a"), "clips": {"attack": "Unarmed_Melee_Attack_Punch_A", "cast": "Unarmed_Melee_Attack_Punch_B", "walk": "Walking_C"}},
		"glass_shambler": {"beast": "glass", "size": 1.12, "colors": {"skin": "a8dce2", "deep": "4f9aae", "glow": AQUA}},
		"glass_shard": {"beast": "glass", "shard": true, "size": 0.9, "colors": {"skin": "a8dce2", "deep": "4f9aae", "glow": AQUA}},
		"jagged_shard": {"beast": "glass", "shard": true, "size": 0.95, "colors": {"skin": "e0a8b8", "deep": "a04f6a", "glow": "ffd0dc"}},
		"clouded_shard": {"beast": "glass", "shard": true, "size": 0.9, "colors": {"skin": "c8c8dc", "deep": "7a7a9a", "glow": "e8e8ff"}},
		"glass_matron": {"beast": "glass", "size": 1.55, "crown": true, "colors": {"skin": "8fe0d8", "deep": "2f7a94", "glow": "e8fffb"}},
		"brood_shambler": {"beast": "glass", "size": 1.05, "colors": {"skin": "8fd0c8", "deep": "2f7a94", "glow": AQUA}},
		"matron_shard": {"beast": "glass", "shard": true, "size": 0.95, "colors": {"skin": "8fe0d8", "deep": "2f7a94", "glow": "e8fffb"}},
		"choir_tidecaller": {"from": "tidecaller", "size": 1.25, "colors": {"body": HeroSpecs.robe("3f5aa0", AQUA), "Mage_Cape": {"2,1": "26406e"}}, "on": {"root": [{"make": "orbit", "of": "drop", "count": 6, "radius": 1.0, "color": AQUA, "at": [0, 1.2, 0], "spin": 1}], "head": [{"make": "halo", "at": [0, 0.5, -0.5], "turn": [90, 0, 0], "radius": 0.72, "color": AQUA}]}},
		"mournwater": {"beast": "mourn", "size": 1.5, "colors": {"skin": "1f5a66", "glow": AQUA}},
		# Act 3, the Shattered Crown
		"cliffmite": {"beast": "mite", "size": 0.95, "colors": {"skin": CRAG, "glow": CROWN}},
		"cragram": {"beast": "hound", "head": "ram", "size": 1.12, "bulk": 1.2, "plates": "a89884", "colors": {"skin": "7a6a5e", "belly": "5a4c48", "horn": "c8b8e8", "glow": CROWN, "paw": "4a3f4a"}},
		"gulf_angler": {"body": "Skeleton_Rogue", "wear": ["Skeleton_Rogue_Cape", "Skeleton_Mage_Hat"], "right": {"make": "chain", "count": 7, "color": "b8a8e0"}, "colors": bones("b0a8c8", "4a3a72"), "clips": {"attack": "Throw@0.1-0.9", "cast": "Throw@0.1-0.9"}},
		"spire_chanter": {"body": "Mage", "head": "Rogue_Hooded", "wear": ["Mage_Cape"], "right": {"make": "staff", "top": "gem", "light": "e8e0ff", "color": "5e4c78"}, "left": "Spellbook_open", "clips": {"idle": "Idle", "attack": "Spellcast_Shoot", "cast": "Spellcast_Raise@0.1-0.7"}, "colors": {"body": HeroSpecs.robe(CROWN, "e8e0ff"), "arms": hands(HeroSpecs.robe("7a68b8", "e8e0ff"), "5e4c98"), "legs": {"7,1": "3a2c66"}, "Mage_Cape": {"2,1": "5e4c98"}, "head": {"1,1": "7a68b8", "0,0": "4a3c78", "2,0": AQUA, "1,0": "3a2c66"}}, "on": {"head": [{"make": "crown", "at": [0, 0.76, 0], "color": "e8e0ff", "bright": true, "size": 0.9}]}},
		"mirrorwight": {"body": "Mage", "head": "Skeleton_Rogue", "wear": ["Skeleton_Rogue_Hood"], "right": {"make": "mirror", "size": 1.25}, "clips": {"attack": "Spellcast_Shoot", "cast": "Spellcast_Raise@0.1-0.7"}, "colors": {"body": HeroSpecs.robe("c8d4e8", "9c88d8"), "arms": hands(HeroSpecs.robe("a8b8d8", "9c88d8"), "e8f0f8"), "legs": {"7,1": "5e6c98"}, "head": {"1,1": "e8f0f8", "7,3": AQUA}, "Skeleton_Rogue_Hood": {"2,2": "8a9ac8"}}, "on": {"root": [{"make": "orbit", "of": "plate", "count": 3, "radius": 0.85, "color": "e8f8ff", "bright": true, "at": [0, 1.0, 0], "spin": 1}]}},
		"unbinder": {"body": "Skeleton_Warrior", "wear": ["Skeleton_Warrior_Helmet", "Skeleton_Warrior_Cloak"], "right": "2H_Axe", "size": 1.2, "colors": bones("a89cc8", "6a3a8c", "7a6a9c"), "clips": {"idle": "2H_Melee_Idle", "attack": "2H_Melee_Attack_Chop", "cast": "2H_Melee_Attack_Spin"}},
		"great_cragram": {"from": "cragram", "size": 1.6, "bulk": 1.4, "mane": "4a3c66", "standing_stones": true, "colors": {"skin": "6a5a78", "belly": "4a3f5a", "horn": "e8e0ff", "glow": AQUA, "stone": CROWN, "paw": "3a2e4a"}},
		"herd_cragram": {"from": "cragram", "size": 1.05, "colors": {"skin": "6a5a78", "belly": "4a3f5a", "horn": "c8b8e8", "glow": CROWN, "paw": "3a2e4a"}},
		"mirror_queen": {"from": "mirrorwight", "size": 1.4, "head": "Rogue", "wear": ["Mage_Cape"], "right": {"make": "staff", "top": "gem", "light": "e8f8ff", "color": "c8d4e8"}, "colors": {"body": HeroSpecs.robe("e8f0f8", CROWN), "arms": hands(HeroSpecs.robe("e8f0f8", CROWN), "c8c0e8"), "head": {"1,0": "e8e4ff", "0,0": "c8c0e8", "2,0": AQUA}, "Mage_Cape": {"2,1": "7a68b8"}}, "on": {"head": [{"make": "crown", "at": [0, 0.60, 0], "color": "e8f8ff", "bright": true, "tall": 0.6}], "root": [{"make": "orbit", "of": "plate", "count": 4, "radius": 1.0, "color": "e8f8ff", "bright": true, "at": [0, 1.6, 0], "spin": 1}]}},
		"heart_of_the_rift": {"beast": "heart", "size": 1.35, "colors": {"skin": CROWN, "glow": AQUA}},
		# Kestra's companions stand as heroes' figures.
		"heroes/brindle/base": {"beast": "hound", "size": 0.95, "mane": "5a3a24", "colors": {"skin": "9a6236", "belly": "d8b88a", "glow": "ffd66e", "paw": "5a3a24"}},
		"heroes/viper/base": {"beast": "snake", "hood": true, "size": 0.95, "colors": {"skin": "4f8a4a", "belly": "d8e0a0", "glow": "ffd66e"}},
		"heroes/nestling/base": {"beast": "snake", "size": 0.6, "colors": {"skin": "7ab85a", "belly": "e8f0b8", "glow": "ffd66e"}},
		"heroes/grit/base": {"beast": "hound", "size": 0.8, "bulk": 1.15, "mane": "6a6a74", "colors": {"skin": "8a8a94", "belly": "c8c8d0", "glow": "ffd66e", "paw": "4a4a54"}},
	}
