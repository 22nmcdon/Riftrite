class_name ActDef
extends RefCounted
## An act's shape (data/acts/act1/act.json; docs/plans/phases/rebuild-phase5-run.md, sections
## 2 and 3): its days (normal, elite, or boss), the shards a won fight pays by
## its tier, the shards a run starts with, how many losses end it, and each
## hero's loadout slots, the after-fight pick's shards and wild cards, and
## the shops' prices and sizes. Phase 5c step 5a (economy.md, relics/):
## relics by tier, the shops' odds for each tier, the rerolls' climb, the
## Magpie's discount, the elite's chance of an epic, the boss relics offered,
## and the Shrine's price. Phase 5c step 6: the loadout's prices and ranks.

const DAY_KINDS: Array[String] = ["normal", "elite", "boss"]

var act: int
## The act whose encounters this act's days draw from (its own unless set):
## a stand-in act for tests reuses another act's fights (phase 8 part 3).
var fights_act: int
## One per day: "normal", "elite", or "boss".
var days: Array[String] = []
## Tier -> shards for a win or a tie.
var pay: Dictionary[String, int] = {}
var start_shards: int = 0
var losses_to_end: int = 2
## Loadout slots per hero (a relic may add one).
var slots: int = 3
## What "Take shards instead" pays on a pick.
var pick_shards: int = 3
## The chance (percent) that a pick has a wild card: one card for any hero.
var wild_card_pct: int = 0
## The chance (percent) that a hero's card in the pick comes from its path's
## own cards (Offers._favored).
var path_card_pct: int = 0
## How many relics the run's start offers, one to take (0: none; the first
## act's).
var start_relics: int = 0
## Each day's fights' enemies' HP and ATK, times this (basis points; empty:
## as the encounters have them). One fight can come on several days, and the
## heroes grow between them.
var day_strength_bp: Array[int] = []
## Shards to treat one wound, and a shop's first reroll (each after it costs
## 1 more); the boss shop's first reroll.
var wound_price: int = 4
var reroll_price: int = 1
var boss_reroll_price: int = 5
## Relic tier name -> its price (RelicDef.TIER_NAMES; boss relics are free).
var relic_prices: Dictionary[String, int] = {}
## The Magpie's relics, as a share of their price (75: 25% off, rounded down).
var magpie_relic_pct: int = 75
## The Pedlar's relic and the Magpie's: tier names and their weights, in
## order.
var relic_odds: Array[String] = []
var relic_weights: Array[int] = []
var magpie_odds: Array[String] = []
var magpie_weights: Array[int] = []
## The chance (percent) that one of an elite's 2 relics is an epic.
var elite_epic_pct: int = 0
## The chance a shop's relic draw is an on bond's relic (phase 5c step 5d,
## Decision 27).
var bond_relic_pct: int = 0
## How many boss relics a won boss fight offers.
var boss_relics: int = 3
## The Shrine's rare relic.
var shrine_price: int = 15
## How many wares the Pedlar lays out, and how many charms the Magpie does
## (at rank II, for magpie_charm_price each; phase 5c step 6e, magpie.md).
var pedlar_wares: int = 4
var magpie_wares: int = 2
var magpie_charm_price: int = 12
## What the Magpie pays for a relic, by tier (RelicDef.TIER_NAMES; a bond
## relic: nothing).
var relic_sell: Dictionary[String, int] = {}
## The loadout pool (phase 5c step 6, docs/plans/design/loadout/): an item's price
## by its kind (ItemDef.KIND_NAMES), and what ranks it up: for each kind,
## how much it must count to reach rank II, then how much more for rank III
## (the count starts again at each rank). Tactics count ms its hero stands
## in a fight with it (Decision 32), gambits fights, sigils casts of the
## signature, charms won fights; all only while it's equipped.
## Enemy specializations (phase 8 part 3): from this day of the act (0:
## never), each day fight's specialized enemies are this share of its
## enemies, rounded down (rebuild-phase8-act2.md, Decision 1).
var specialized_from_day: int = 0
var specialized_share_pct: int = 50
## Enemy upgrades (phase 8 part 3, rebuild-phase8-act3.md section 2): each
## elite day fight draws between these many upgrades (0 and 0: none), carried
## by every enemy in it they change.
var elite_upgrades_min: int = 0
var elite_upgrades_max: int = 0
## The rift learns (phase 8 part 3, rebuild-phase8-act3.md section 5): on
## this act's boss days (and its endless boss floors), the boss's adds carry
## what the rift learned from the run's last fights (RiftLearns).
var rift_learns: bool = false
## The encounter tiers a difficulty tier makes the rift learn for besides
## (TierDef; F-6).
var learns_for: Array[String] = []
## The days whose fights carry a rift modifier (a difficulty tier's;
## Offers.tier_modifiers), one for each time it's listed. Never in an act's own file.
var rift_days: Array[int] = []
var item_prices: Dictionary[String, int] = {}
var item_ranks: Dictionary[String, Array] = {}
## Endless after the act's boss (phase 8 part 1), or null if the act has none.
var endless: Endless = null


## Endless's numbers (docs/plans/phases/rebuild-phase8-endless.md, section 3): a
## floor is a day after the act's last. Enemies' HP and ATK grow growth_bp a
## floor (compounded), a rift modifier joins every modifier_every floors for
## good, Rift Collapse starts collapse_step_ms earlier a floor (never before
## collapse_floor_ms) and crumbled ground hits crumble_growth_bp harder a
## floor; every boss_every-th floor is the boss, every other elite_every-th
## an elite, the rest normal, drawn from the act's fights allowed from
## from_day on; from legendary_from_floor the shops' relic odds add
## legendary_weight for a legendary.
class Endless:
	var growth_bp: int = 11500
	var modifier_every: int = 3
	var collapse_step_ms: int = 1000
	var collapse_floor_ms: int = 10000
	var crumble_growth_bp: int = 11500
	var elite_every: int = 5
	var boss_every: int = 10
	var from_day: int = 4
	var legendary_from_floor: int = 10
	var legendary_weight: int = 5
	## Offered only in a testing run (phase 8 part 3, Decision 15): Act 1's
	## endless stays as a testing option once real endless follows Act 3.
	var testing: bool = false

	static func read(reader: DataReader) -> Endless:
		var def := Endless.new()
		def.growth_bp = reader.req_int("growth_bp", FixedMath.BP_ONE, 100000)
		def.modifier_every = reader.req_int("modifier_every", 1)
		def.collapse_step_ms = reader.req_int("collapse_step_ms", 0)
		def.collapse_floor_ms = reader.req_int("collapse_floor_ms", 0)
		def.crumble_growth_bp = reader.req_int("crumble_growth_bp", FixedMath.BP_ONE, 100000)
		def.elite_every = reader.req_int("elite_every", 1)
		def.boss_every = reader.req_int("boss_every", 1)
		def.from_day = reader.req_int("from_day", 1)
		def.legendary_from_floor = reader.req_int("legendary_from_floor", 1)
		def.legendary_weight = reader.req_int("legendary_weight", 0, 1000)
		def.testing = reader.opt_bool("testing", false)
		for key: String in ["collapse_step_ms", "collapse_floor_ms"]:
			if not FixedMath.is_whole_ticks(reader.opt_int(key, 0)):
				reader.error("%s: a whole number of ticks" % key)
		reader.finish()
		return def

	## A floor's kind: "boss", "elite", or "normal".
	func kind(floor_number: int) -> String:
		if floor_number % boss_every == 0:
			return "boss"
		if floor_number % elite_every == 0:
			return "elite"
		return "normal"

	## `per_floor_bp` compounded over `floor_number` floors (10000 at 0).
	static func compound(per_floor_bp: int, floor_number: int) -> int:
		var bp: int = FixedMath.BP_ONE
		for i: int in floor_number:
			bp = FixedMath.apply_bp(bp, per_floor_bp)
		return bp


## Whether the rift learns for this act's encounters of `tier`.
func learns_from(tier: String) -> bool:
	return (rift_learns and tier == "boss") or learns_for.has(tier)


## A copy with `tiers`' changes, for a run on a difficulty (TierDef). What
## the tiers don't change is shared.
func on_tiers(tiers: Array[TierDef]) -> ActDef:
	var def := ActDef.new()
	for property: Dictionary in get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			def.set(property["name"], get(property["name"]))
	def.learns_for = learns_for.duplicate()
	def.rift_days = rift_days.duplicate()
	def.day_strength_bp = day_strength_bp.duplicate()
	for tier: TierDef in tiers:
		tier.change(def)
	return def


static func read(reader: DataReader) -> ActDef:
	var def := ActDef.new()
	def.act = reader.req_int("act", 1)
	def.fights_act = reader.opt_int("fights_act", def.act, 1)
	def.specialized_from_day = reader.opt_int("specialized_from_day", 0, 0)
	def.specialized_share_pct = reader.opt_int("specialized_share_pct", 50, 0, 100)
	if reader.has("elite_upgrades"):
		var counts: Array[int] = reader.req_int_array("elite_upgrades")
		if counts.size() != 2 or counts[0] < 0 or counts[0] > counts[1] or counts[1] > EnemyUpgradeDef.PER_ENEMY:
			reader.error("\"elite_upgrades\" is [fewest, most], from 0 to %d" % EnemyUpgradeDef.PER_ENEMY)
		else:
			def.elite_upgrades_min = counts[0]
			def.elite_upgrades_max = counts[1]
	def.rift_learns = reader.opt_bool("rift_learns", false)
	def.start_shards = reader.req_int("start_shards", 0)
	def.losses_to_end = reader.req_int("losses_to_end", 1)
	def.slots = reader.req_int("slots", 0, 6)
	def.pick_shards = reader.req_int("pick_shards", 0)
	def.wild_card_pct = reader.req_int("wild_card_pct", 0, 100)
	def.path_card_pct = reader.opt_int("path_card_pct", 0, 0, 100)
	def.start_relics = reader.opt_int("start_relics", 0, 0, 3)
	if reader.has("day_strength_bp"):
		def.day_strength_bp = reader.req_int_array("day_strength_bp")
	var prices: DataReader = reader.req_object("prices")
	if prices != null:
		def.wound_price = prices.req_int("wound", 0)
		def.reroll_price = prices.req_int("reroll", 0)
		def.boss_reroll_price = prices.req_int("boss_reroll", 0)
		def.shrine_price = prices.req_int("shrine", 0)
		def.magpie_relic_pct = prices.req_int("magpie_relic_pct", 1, 100)
		var relics: DataReader = prices.req_object("relics")
		if relics != null:
			for tier: String in RelicDef.TIER_NAMES.slice(0, RelicDef.Tier.BOSS):
				def.relic_prices[tier] = relics.req_int(tier, 0)
			def.relic_prices["boss"] = 0
			def.relic_prices["bond"] = 0
			relics.finish()
		prices.finish()
	_read_odds(reader, "relic_odds", def.relic_odds, def.relic_weights)
	_read_odds(reader, "magpie_odds", def.magpie_odds, def.magpie_weights)
	def.elite_epic_pct = reader.req_int("elite_epic_pct", 0, 100)
	def.bond_relic_pct = reader.req_int("bond_relic_pct", 0, 100)
	def.boss_relics = reader.req_int("boss_relics", 0, 5)
	if reader.has("endless"):
		var endless_reader: DataReader = reader.req_object("endless")
		if endless_reader != null:
			def.endless = Endless.read(endless_reader)
	def.pedlar_wares = reader.req_int("pedlar_wares", 1, 8)
	def.magpie_wares = reader.req_int("magpie_wares", 1, 8)
	def.magpie_charm_price = reader.req_int("magpie_charm_price", 0)
	var sell: DataReader = reader.req_object("relic_sell")
	if sell != null:
		for tier: String in RelicDef.TIER_NAMES:
			if tier != "bond":
				def.relic_sell[tier] = sell.req_int(tier, 0)
		def.relic_sell["bond"] = 0
		sell.finish()
	var items: DataReader = reader.req_object("items")
	if items != null:
		var item_prices: DataReader = items.req_object("prices")
		var item_ranks: DataReader = items.req_object("ranks")
		for kind: String in ItemDef.KIND_NAMES:
			if item_prices != null:
				def.item_prices[kind] = item_prices.req_int(kind, 0)
			if item_ranks != null:
				var needs: Array[int] = item_ranks.req_int_array(kind)
				if needs.any(func(need: int) -> bool: return need < 1):
					item_ranks.error("%s: each count is at least 1" % kind)
				if needs.size() != ItemDef.RANKS - 1:
					item_ranks.error("%s: what reaches rank II and rank III" % kind)
				def.item_ranks[kind] = needs
		if item_prices != null:
			item_prices.finish()
		if item_ranks != null:
			item_ranks.finish()
		items.finish()
	var pay_reader: DataReader = reader.req_object("pay")
	if pay_reader != null:
		for tier: String in EncounterDef.TIERS:
			def.pay[tier] = pay_reader.req_int(tier, 0)
		pay_reader.finish()
	for day: String in reader.req_string_array("days"):
		if not DAY_KINDS.has(day):
			reader.error("days: \"%s\" isn't normal, elite, or boss" % day)
		def.days.append(day)
	if def.days.is_empty():
		reader.error("an act needs days")
	elif def.days.back() != "boss":
		reader.error("an act's last day is its boss")
	reader.finish()
	return def


## Tier name -> weight, in RelicDef's tier order (never boss).
static func _read_odds(reader: DataReader, key: String, tiers: Array[String], weights: Array[int]) -> void:
	var odds: DataReader = reader.req_object(key)
	if odds == null:
		return
	for tier: String in RelicDef.TIER_NAMES.slice(0, RelicDef.Tier.BOSS):
		var weight: int = odds.opt_int(tier, 0, 0, 1000)
		if weight > 0:
			tiers.append(tier)
			weights.append(weight)
	odds.finish()
	if tiers.is_empty():
		reader.error("%s needs a tier with a weight" % key)
