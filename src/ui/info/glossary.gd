class_name Glossary
extends RefCounted
## What the game's own words mean, in a line each (docs/plans/phases/
## finish-plan.md, F-5): shown on hover over any card that uses them, and
## all together on How to play. The numbers are the content's own
## (data/core/), filled in from it, so they never drift.

## Each word, the forms a card may write it in, and its line. "{...}" is
## filled in by `line`.
const TERMS: Array[Array] = [
	["Burn", ["Burn", "Burning", "Burns"], "{burn_dps} damage a second for each stack. The stacks burn down over time, and a Shield takes only half of it."],
	["Poison", ["Poison", "Poisoned", "Poisons"], "{poison_dps} damage a second for each stack, straight past Shields. It lasts until a heal strips it."],
	["Bleed", ["Bleed", "Bleeding", "Bleeds"], "{bleed_dps} damage a second for each stack, and each stack takes 1 DEF off."],
	["Sunder", ["Sunder", "Sundered"], "Each stack takes 1 DEF off."],
	["Marked", ["Marked", "Mark", "Marks"], "Takes {marked}% more damage while it lasts."],
	["Root", ["Root", "Roots", "Rooted"], "It can't move, but it can still attack what's in reach."],
	["Stun", ["Stun", "Stuns", "Stunned"], "It can't move or attack, and its signature waits."],
	["Slow", ["Slow", "Slows", "Slowed"], "It moves and attacks {slow}% slower."],
	["Silence", ["Silence", "Silenced"], "It gains no mana, so its signature waits."],
	["Taunt", ["Taunt", "Taunts", "Taunted"], "It has to attack whoever taunted it."],
	["Engage", ["Engage", "Engages", "Engaged"], "An enemy beside an engager has to break free ({break_free}) before it can walk past."],
	["Stealth", ["Stealth", "Stealthed"], "No enemy can pick it as a target. Areas, and shots already flying, still hit it."],
	["Shield", ["Shield", "Shields", "Shielded"], "Takes damage before HP does."],
	["Undying", ["Undying"], "Its HP can't drop below 1 while it lasts."],
	["Lifesteal", ["Lifesteal", "lifesteal"], "Heals for that share of the damage it deals."],
	["Crit", ["Crit", "Crits", "CRIT", "crit", "crits"], "A crit hits for {crit}%. Each point of CRIT is a {crit_point}% chance."],
	["DEF", ["DEF"], "Takes damage off every hit: {def} DEF halves it."],
	["ATK", ["ATK"], "The strength of basic attacks and of what scales with them."],
	["MGK", ["MGK"], "The strength of magic: heals, Shields, and spells that scale with it."],
	["Signature", ["signature", "Signature", "signatures"], "A hero's big ability. It casts by itself when its mana is full."],
	["Mana", ["mana", "Mana"], "Fills as a hero attacks and takes hits. Full, it casts the signature."],
	["Rift Collapse", ["Rift Collapse", "crumbled", "crumbles"], "From {collapse} on, the board crumbles from its edge inward. Standing on crumbled ground hurts more every second."],
	["Deed", ["deed", "deeds", "Deed"], "What a path asks its hero to do in fights. Fill it, and the hero transforms."],
	["Wound", ["wound", "wounds", "Wound", "Wounds"], "Takes {wound}% off max HP. A hero who falls gets one, and every win heals one."],
	["Duo bond", ["duo bond", "bond", "bonds"], "Two paths that change each other. It wakes when both heroes have transformed."],
	["Rank", ["rank II", "rank III"], "Items rank up as you use them, and when you buy one you already own."],
]


## A term's line with the content's numbers in it.
static func line(term: Array, content: ContentDb) -> String:
	var tuning: TuningDef = content.tuning
	return (term[2] as String).format({
		"burn_dps": _per_second(content, "burn"), "poison_dps": _per_second(content, "poison"), "bleed_dps": _per_second(content, "bleed"),
		"marked": _percent(content.statuses["marked"].damage_taken_bp), "slow": _percent(content.statuses["slow"].slow_bp),
		"break_free": UnitInfo.seconds(tuning.break_free_ticks), "crit": _percent(tuning.crit_damage_bp), "crit_point": _percent(tuning.crit_bp_per_point),
		"def": tuning.defense_constant, "collapse": UnitInfo.seconds(tuning.collapse_start_ticks), "wound": _percent(tuning.wound_bp),
	})


static func _percent(bp: int) -> int:
	return roundi(bp / 100.0)


static func _per_second(content: ContentDb, status_id: String) -> int:
	var status: StatusDef = content.statuses[status_id]
	return roundi(float(status.damage_per_stack * FixedMath.TICKS_PER_SECOND) / maxf(status.interval_ticks, 1))


## The terms `text` uses, in TERMS' order.
static func terms_in(text: String) -> Array[Array]:
	var found: Array[Array] = []
	for term: Array in TERMS:
		for form: String in term[1]:
			if _holds(text, form):
				found.append(term)
				break
	return found


## Whether `text` has `word` as a whole word (its case counts, so "slow"
## in a sentence isn't Slow).
static func _holds(text: String, word: String) -> bool:
	var at: int = text.find(word)
	while at >= 0:
		var before: String = text.substr(at - 1, 1) if at > 0 else " "
		var after: String = text.substr(at + word.length(), 1)
		if not _is_letter(before) and not _is_letter(after):
			return true
		at = text.find(word, at + 1)
	return false


static func _is_letter(letter: String) -> bool:
	return not letter.is_empty() and letter.to_lower() != letter.to_upper()


## The lines for every term in `text`: a tooltip ("" for none). At most
## `most`, so it stays readable.
static func about(text: String, content: ContentDb, most: int = 5) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for term: Array in terms_in(text).slice(0, most):
		lines.append("%s: %s" % [term[0], line(term, content)])
	return "\n".join(lines)


## Gives every card under `root` its words' lines as a tooltip.
static func explain_cards(root: Node, content: ContentDb) -> void:
	for node: Node in root.find_children("*", "PanelContainer", true, false):
		var card := node as UiStyle.CardPanel
		if card == null or not card.tooltip_text.is_empty():
			continue
		var words: PackedStringArray = PackedStringArray()
		for label: Node in card.find_children("*", "Label", true, false):
			words.append((label as Label).text)
		card.tooltip_text = about("\n".join(words), content)
