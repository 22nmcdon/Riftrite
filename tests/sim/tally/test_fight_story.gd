extends GutTest
## Why a fight was lost (FightStory), read from real lost fights.

var _content: ContentDb


func before_all() -> void:
	_content = ContentDb.load_dir("res://data")


func _lost(encounter: String) -> CombatSim:
	var formation: Dictionary[String, Vector2i] = {"maren": Vector2i(3, 2), "vell": Vector2i(4, 0), "aldous": Vector2i(3, 0)}
	var errors: Array[String] = []
	var setup: FightSetup = Encounters.setup(_content, encounter, formation, 3, errors)
	assert_eq(errors, [] as Array[String])
	var sim := CombatSim.new(setup, _content)
	while not sim.finished:
		sim.step()
	return sim


func test_a_loss_says_how_close_what_hurt_most_and_who_fell_first() -> void:
	for encounter: String in ["hollow_line", "witch_coven", "old_mother_ash"]:
		var sim: CombatSim = _lost(encounter)
		assert_eq(sim.outcome, FightResult.Outcome.DEFEAT, encounter)
		var lines: Array[String] = FightStory.of_loss(sim, {"maren": "Maren", "vell": "Vell", "aldous": "Aldous"} as Dictionary[String, String])
		gut.p("%s: %s" % [encounter, " ".join(lines)])
		assert_eq(lines.size(), 3, encounter)
		assert_string_contains(lines[0], "of their HP left")
		assert_string_contains(lines[1], "of the damage you took")
		assert_string_contains(lines[2], "fell first, at")


func test_a_win_has_no_story() -> void:
	var sim: CombatSim = _lost("hollow_line")
	sim.outcome = FightResult.Outcome.VICTORY
	assert_eq(FightStory.of_loss(sim, {} as Dictionary[String, String]), [] as Array[String])
