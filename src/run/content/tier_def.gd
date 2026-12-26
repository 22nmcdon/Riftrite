class_name TierDef
extends RefCounted
## A difficulty tier (data/run/tiers.json; docs/plans/phases/finish-plan.md,
## F-6; docs/plans/design/rebuild-enemies.md, section 8). The file lists them
## from the normal rift (tier 0, which changes nothing) up, and a tier adds
## its own change to every one below it. Each opens once the one before is
## won. A tier only makes the rift harder, never a hero stronger. Harder means
## new problems first; under them, enemies grow a little too (strength_bp),
## since the bots couldn't tell one tier from the next without it
## (docs/plans/tuning/fun-pass.md, section 2).

var name: String
var text: String
## Specialized enemies from this day of every act on (0: the act's own), and
## at least this share of a fight's enemies.
var specialized_from_day: int = 0
var specialized_share_pct: int = 0
## Every day's strength (ActDef.day_strength_bp) times this.
var strength_bp: int = FixedMath.BP_ONE
## This many more upgrades on every elite (never past EnemyUpgradeDef.PER_ENEMY).
var elite_upgrades_add: int = 0
## Deeds' thresholds times this.
var deed_bp: int = FixedMath.BP_ONE
## The encounter tiers the rift learns for, in every act.
var learns: Array[String] = []
## The days of every act whose fights carry a rift modifier (CampsDef.Modifier,
## drawn by Offers.tier_modifiers): one for each time a day is listed, here
## and in the tiers below, two at most.
var rift_days: Array[int] = []
## Beating an act's boss gives no loss back.
var losses_stay: bool = false
## The fight's card doesn't say what's specialized, upgraded, or learned.
var veiled: bool = false


static func read(reader: DataReader) -> TierDef:
	var def := TierDef.new()
	def.name = reader.req_string("name")
	def.text = reader.req_string("text")
	def.specialized_from_day = reader.opt_int("specialized_from_day", 0, 0)
	def.specialized_share_pct = reader.opt_int("specialized_share_pct", 0, 0, 100)
	def.elite_upgrades_add = reader.opt_int("elite_upgrades_add", 0, 0)
	def.strength_bp = reader.opt_int("strength_bp", FixedMath.BP_ONE, FixedMath.BP_ONE, 100000)
	def.deed_bp = reader.opt_int("deed_bp", FixedMath.BP_ONE, FixedMath.BP_ONE, 100000)
	if reader.has("learns"):
		def.learns = reader.req_string_array("learns")
		for tier: String in def.learns:
			if not ["elite", "boss"].has(tier):
				reader.error("\"learns\": \"%s\" is not \"elite\" or \"boss\"" % tier)
	if reader.has("rift_days"):
		def.rift_days = reader.req_int_array("rift_days")
		for day: int in def.rift_days:
			if day < 1:
				reader.error("\"rift_days\": there's no day %d" % day)
	def.losses_stay = reader.opt_bool("losses_stay", false)
	def.veiled = reader.opt_bool("veiled", false)
	reader.finish()
	return def


## This tier's change to an act's shape.
func change(act: ActDef) -> void:
	if specialized_from_day > 0:
		act.specialized_from_day = specialized_from_day if act.specialized_from_day <= 0 else mini(act.specialized_from_day, specialized_from_day)
	act.specialized_share_pct = maxi(act.specialized_share_pct, specialized_share_pct)
	act.elite_upgrades_min = mini(act.elite_upgrades_min + elite_upgrades_add, EnemyUpgradeDef.PER_ENEMY)
	act.elite_upgrades_max = mini(act.elite_upgrades_max + elite_upgrades_add, EnemyUpgradeDef.PER_ENEMY)
	for i: int in act.day_strength_bp.size():
		act.day_strength_bp[i] = FixedMath.apply_bp(act.day_strength_bp[i], strength_bp)
	act.rift_days.append_array(rift_days)
	for tier: String in learns:
		if not act.learns_for.has(tier):
			act.learns_for.append(tier)
