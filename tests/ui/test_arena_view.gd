extends GutTest
## ArenaView and UnitToken (docs/plans/phases/rebuild-phase3-fight-sandbox.md,
## section 2): the plane-to-pixel mapping, the board, and a token per unit.

const GUARDED: Dictionary[String, Vector2i] = {"brannoc": Vector2i(3, 2), "maren": Vector2i(3, 0), "vell": Vector2i(4, 0)}

var _content: ContentDb


func before_all() -> void:
	_content = ContentDb.load_dir("res://data")


func _view(encounter_id: String = "sentinel_gate", view_size: Vector2 = Vector2(1200, 900)) -> ArenaView:
	var view := ArenaView.new()
	add_child_autofree(view)
	view.size = view_size
	var errors: Array[String] = []
	view.show_setup(Encounters.setup(_content, encounter_id, GUARDED, 1, errors), _content)
	return view


func test_the_plane_maps_to_pixels_and_back() -> void:
	var view: ArenaView = _view()
	for point: Vector2i in [Vector2i(0, 0), Vector2i(3098, 3000), Vector2i(6562, 7500), Vector2i(1234, 5678)]:
		var back: Vector2i = view.to_plane(view.to_pixel(point))
		assert_lte((back - point).length(), 1.0 / view.scale_px + 1.0, "%s comes back as %s" % [point, back])
	assert_lt(view.to_pixel(view.grid.center(3, 0)).x, view.to_pixel(view.grid.center(3, 6)).x, "the heroes' rows are on the left")
	assert_almost_eq(view.to_pixel(view.grid.center(2, 0)).y, view.to_pixel(view.grid.center(2, 6)).y, 0.01, "a column runs across")
	assert_almost_eq(view.to_pixel(view.grid.center(2, 3)).x, view.to_pixel(view.grid.center(4, 3)).x, 0.01, "a row runs toward the viewer")
	assert_lt(view.to_pixel(view.grid.center(0, 3)).y, view.to_pixel(view.grid.center(7, 3)).y, "the first column is the farthest")


func test_every_hex_is_found_under_its_center_and_near_its_edge() -> void:
	var view: ArenaView = _view()
	for index: int in view.grid.size():
		var hex := Vector2i(view.grid.col_of(index), view.grid.row_of(index))
		var middle: Vector2 = view.to_pixel(view.grid.center(hex.x, hex.y))
		assert_eq(view.hex_at(middle), hex)
		assert_eq(view.hex_at(middle + Vector2(view.hex_px() * 0.45, 0.0)), hex, "just inside its flat edge")
	assert_eq(view.hex_at(Vector2(-50, -50)), Vector2i(-1, -1), "off the board")


func test_the_whole_board_lies_on_the_shelf() -> void:
	for view_size: Vector2 in [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1600, 700)]:
		var view: ArenaView = _view("sentinel_gate", view_size)
		var seat: Rect2 = view.seat().grow(0.5)
		for index: int in view.grid.size():
			for corner: Vector2 in view.hex_corners(view.grid.center(view.grid.col_of(index), view.grid.row_of(index))):
				assert_true(seat.has_point(corner), "%s: a corner at %s" % [view_size, corner])
		var drawn: Rect2 = view.rect_to_pixels(view.drawn_rect)
		assert_almost_eq(drawn.get_center(), view.seat().get_center(), Vector2(1.0, 1.0), "in the middle of it")
		assert_true(is_equal_approx(drawn.size.x, view.seat().size.x) or is_equal_approx(drawn.size.y, view.seat().size.y), "it fills one way")


## The heroes on the left and the enemies on the right, and a pixel finds its
## way back to the plane.
func test_side_to_side() -> void:
	var view: ArenaView = _view()
	assert_lt(view.to_pixel(view.grid.center(3, 0)).x, view.to_pixel(view.grid.center(3, 7)).x, "ours on the left")
	for hex: Vector2i in [Vector2i(0, 0), Vector2i(5, 2), Vector2i(3, 7)]:
		var point: Vector2i = view.grid.center(hex.x, hex.y)
		var back: Vector2i = view.to_plane(view.to_pixel(point))
		assert_almost_eq(Vector2(back), Vector2(point), Vector2(2.0, 2.0))


## The hex under a dragged hero says whether it takes them.
func test_the_hex_under_a_dragged_hero() -> void:
	var view: ArenaView = _view()
	view.may_stand = func(_hero: String, hex: Vector2i) -> bool: return hex.y < 3
	for each: Array in [[Vector2i(4, 1), true], [Vector2i(4, 6), false]]:
		var hex: Vector2i = each[0]
		assert_true(view._can_drop_data(view.to_pixel(view.grid.center(hex.x, hex.y)), {"hero": "maren"}))
		assert_eq([view.over_hex, view.over_takes], [hex, each[1]])
	view.notification(Node.NOTIFICATION_DRAG_END)
	assert_eq(view.over_hex, Vector2i(-1, -1), "gone once it's let go")


func test_every_unit_gets_a_token_on_its_hex() -> void:
	var view: ArenaView = _view()
	var encounter: EncounterDef = _content.encounters["sentinel_gate"]
	assert_eq(view.tokens.map(func(token: UnitToken) -> String: return token.unit_id), ["brannoc", "maren", "vell", "rift_worn_sentinel", "hollow_archer", "hollow_archer#2"])
	assert_eq(view.tokens.map(func(token: UnitToken) -> String: return token.label_text), ["Brannoc", "Maren", "Vell", "Sentinel", "Archer", "Archer"])
	var hexes: Array[Vector2i] = [GUARDED["brannoc"], GUARDED["maren"], GUARDED["vell"]]
	for placed: EncounterDef.Placed in encounter.enemies:
		hexes.append(placed.hex)
	for i: int in view.tokens.size():
		var token: UnitToken = view.tokens[i]
		assert_eq(token.plane_pos, view.grid.center(hexes[i].x, hexes[i].y), token.unit_id)
		assert_almost_eq(token.center(), view.to_pixel(token.plane_pos), Vector2(0.01, 0.01))
		assert_almost_eq(token.radius_px, _content.tuning.unit_radius * view.scale_px, 0.001)
		assert_eq(token.is_hero(), i < 3)
	assert_eq(view.rocks.size(), 2)
	assert_eq(view.token("vell"), view.tokens[2])
	assert_null(view.token("nobody"))


func test_tokens_follow_a_resize_and_fliers_are_marked() -> void:
	var view: ArenaView = _view("moth_cloud")
	var moth: UnitToken = view.token("cinder_moth")
	assert_true(moth.flying)
	assert_false(view.token("rift_pup").flying)
	var before: Vector2 = moth.center()
	view.size = Vector2(800, 600)
	assert_ne(moth.center(), before)
	assert_almost_eq(moth.center(), view.to_pixel(moth.plane_pos), Vector2(0.01, 0.01))


func test_showing_another_setup_replaces_the_tokens() -> void:
	var view: ArenaView = _view("pup_warren")
	assert_eq(view.tokens.size(), 7, "3 heroes, 4 pups (easy-start.md ES-2)")
	var errors: Array[String] = []
	view.show_setup(Encounters.setup(_content, "the_pack", GUARDED, 1, errors), _content)
	assert_eq(view.tokens.size(), 5, "3 heroes, 2 hounds")
	await wait_process_frames(1)
	assert_eq(view.get_children().filter(func(child: Node) -> bool: return child is UnitToken).size(), 5, "the old tokens are gone")
	assert_eq(view.rocks.size(), 1)


func test_every_kit_has_a_short_label() -> void:
	var labels: Array = []
	for enemy_id: String in _content.enemy_ids:
		labels.append(ArenaView.label_for((_content.enemies[enemy_id] as EnemyDef).kit, _content))
	assert_eq(labels, ["Pup", "Ashling", "Hound", "Moth", "Archer", "Sentinel", "Guardian", "Lurker", "Witch", "Alpha", "Hound", "Totem", "Hound", "Ash",
		"Eel", "Slinger", "Tidecaller", "Warden", "Bellringer", "Thrall", "Shambler", "Shard", "Shard", "Shard", "Matron", "Shambler", "Shard", "Tidecaller", "Mournwater",
		"Cliffmite", "Cragram", "Angler", "Chanter", "Mirrorwight", "Unbinder", "Cragram", "Cragram", "Queen", "Heart"])
	assert_eq(ArenaView.label_for((_content.heroes["vell"] as HeroDef).kit, _content), "Vell", "a hero by their id, not \"Sister\"")


func test_modes_switch() -> void:
	var view: ArenaView = _view()
	assert_eq(view.mode, ArenaView.Mode.PLACEMENT)
	view.set_mode(ArenaView.Mode.FIGHT)
	assert_eq(view.mode, ArenaView.Mode.FIGHT)


## The painting the fight stands in (docs/plans/art/painted-look.md, section
## 5), and each rock is a ruin picked by its hex.
func test_the_board_has_its_ground_and_ruins() -> void:
	var view: ArenaView = _view()
	for name: String in ["stage", "collapse_tile", "collapse_warn_tile", "backdrop"]:
		assert_not_null(ArtFile.texture(ArenaView.ART_DIR + name), name)
	assert_eq(view.rock_props.size(), view.rocks.size())
	for i: int in view.rocks.size():
		var prop: ArenaView.RockProp = view.rock_props[i]
		assert_not_null(prop.texture, prop.prop)
		assert_almost_eq(prop.center(), view.to_pixel(view.rocks[i].center), Vector2(0.01, 0.01), "the ruin stands on the rock's point")
		assert_eq(prop.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it takes no clicks")
	assert_eq(ArenaView.prop_for(Vector2i(3, 3)), ArenaView.prop_for(Vector2i(3, 3)), "the same hex, the same ruin")
	var seen: Dictionary[String, bool] = {}
	for col: int in 8:
		for row: int in 7:
			seen[ArenaView.prop_for(Vector2i(col, row))] = true
	assert_eq(seen.size(), ArenaView.PROPS.size(), "every ruin turns up")
	# A ruin stacks with the units: a unit behind it (higher on the screen)
	# is drawn under it.
	var maren: UnitToken = view.token("maren")
	var prop: ArenaView.RockProp = view.rock_props[0]
	maren.place_at(view, Vector2(prop.plane_pos + Vector2i(0, 200)))
	view._stack_tokens()
	assert_lt(maren.get_index(), prop.get_index())


func test_water_is_drawn_from_the_setup_then_the_fight() -> void:
	var errors: Array[String] = []
	var setup: FightSetup = Encounters.setup(_content, "sentinel_gate", GUARDED, 1, errors)
	setup.water = [Vector2i(3, 0), Vector2i(3, 3)] as Array[Vector2i]
	var view := ArenaView.new()
	add_child_autofree(view)
	view.size = Vector2(1200, 900)
	view.show_setup(setup, _content)
	assert_eq(view.water, setup.water, "placing: the setup's water")
	assert_true(view.token("maren").in_water, "a hero placed on water shows its ripple")
	assert_false(view.token("brannoc").in_water)
	var player: FightPlayer = FightPlayer.make(setup, _content)
	player.advance(0.5)
	view.set_mode(ArenaView.Mode.FIGHT)
	view.sync_fight(player)
	assert_eq(view.water, player.sim.water.hexes, "fighting: the fight's water")
	assert_eq(view.token("maren").in_water, player.sim.unit_by_id("maren").on_water)


## The void (phase 8 part 3): open sky between the islands, from the setup
## while placing and from the fight's islands once it runs.
func test_the_void_is_drawn_from_the_setup_then_the_fight() -> void:
	var errors: Array[String] = []
	var setup: FightSetup = Encounters.setup(_content, "sentinel_gate", GUARDED, 1, errors)
	setup.void_hexes = [Vector2i(0, 3), Vector2i(1, 3)] as Array[Vector2i]
	var view := ArenaView.new()
	add_child_autofree(view)
	view.size = Vector2(1200, 900)
	view.show_setup(setup, _content)
	assert_eq(view.void_hexes, setup.void_hexes, "placing: the setup's void")
	var player: FightPlayer = FightPlayer.make(setup, _content)
	player.advance(0.5)
	view.set_mode(ArenaView.Mode.FIGHT)
	view.sync_fight(player)
	assert_eq(view.void_hexes, player.sim.islands.hexes, "fighting: the fight's void")
	view.queue_redraw()
	await wait_process_frames(1)
