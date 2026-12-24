extends GutTest
## StillMotion: how a painted still moves.


func _pose(move: String, share: float) -> StillMotion.Pose:
	return StillMotion.pose(move, share)


func test_an_attack_leans_back_then_through_its_hit() -> void:
	assert_lt(_pose(FigureSheet.ATTACK, StillMotion.HIT_AT * 0.8).lean, 0.0)
	assert_gt(_pose(FigureSheet.ATTACK, StillMotion.HIT_AT).lean, 0.1)
	assert_almost_eq(_pose(FigureSheet.ATTACK, 1.0).lean, 0.0, 0.001)


func test_a_cast_draws_up_then_lets_go() -> void:
	assert_gt(_pose(FigureSheet.CAST, StillMotion.LEAVES_AT * 0.9).tall, 1.04)
	assert_gt(_pose(FigureSheet.CAST, StillMotion.LEAVES_AT).lean, 0.05)
	assert_almost_eq(_pose(FigureSheet.CAST, 1.0).tall, 1.0, 0.001)


func test_standing_and_walking_come_round() -> void:
	for move: String in [FigureSheet.IDLE, FigureSheet.WALK]:
		var first: StillMotion.Pose = _pose(move, 0.0)
		var last: StillMotion.Pose = _pose(move, 1.0)
		assert_almost_eq(first.lean, last.lean, 0.001, move)
		assert_almost_eq(first.lift, last.lift, 0.001, move)
		assert_almost_eq(first.tall, last.tall, 0.001, move)
		assert_lt(absf(first.lean), 0.08, "%s is a small move" % move)


func test_a_fall_ends_low() -> void:
	assert_almost_eq(_pose(FigureSheet.FALL, 0.0).tall, 1.0, 0.001)
	assert_lt(_pose(FigureSheet.FALL, 1.0).tall, 0.35)


## A token whose figure has no sheet still says which move it's in.
func test_a_still_goes_through_the_same_moves() -> void:
	var token: UnitToken = UnitToken.make("hero", "Hero", EffectSource.Team.HEROES, 200)
	assert_eq(token.shown_move()[0], FigureSheet.IDLE)
	token.in_fight = true
	token.clock = 1.0
	token.struck_at = 1.0
	assert_eq(token.shown_move(), [FigureSheet.ATTACK, UnitToken.WINDUP_SHARE])
	token.cast_share = 0.5
	assert_eq(token.shown_move(), [FigureSheet.CAST, 0.5 * UnitToken.CAST_SHARE])
	token.free()
