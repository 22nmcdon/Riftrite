class_name ShopStage
extends Control
## A shop's keeper at camp (docs/plans/phases/rebuild-phase5b-art.md, section 6;
## finish-plan.md, F-4): the Pedlar or the Magpie (his own figure: the scenes
## are empty) standing in his scene, which is the screen's own
## (UiScreen.scene, art/ui/shops/<shop>_scene, drawn by Main to cover the
## window). This lies over the window and stands him where the scene keeps
## room for him, on the left; the wares are the screen's, on the right.

const SCENES: String = "res://art/ui/shops/%s_scene"
const KEEPERS: String = "res://art/ui/shops/%s"
## A keeper's canvas, and his feet on it.
const KEEPER_CANVAS := Vector2(300, 520)
const KEEPER_FEET := Vector2(150, 500)
## Where each keeper's feet stand in his scene, and how tall his canvas is
## drawn there (scene units).
const STANDS: Dictionary[String, Array] = {
	"pedlar": [Vector2(390, 850), 620.0],
	"magpie": [Vector2(330, 850), 620.0],
}
const SCENE_SIZE := Vector2(1920, 1080)

var keeper: String
var scene: Texture2D
var figure: Texture2D


static func make(shop: String) -> ShopStage:
	var stage := ShopStage.new()
	stage.keeper = shop
	stage.scene = ArtFile.texture(SCENES % shop)
	stage.figure = ArtFile.texture(KEEPERS % shop)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return stage


func _draw() -> void:
	var window: Vector2 = get_viewport_rect().size
	var scale_by: float = maxf(window.x / SCENE_SIZE.x, window.y / SCENE_SIZE.y)
	var origin: Vector2 = (window - SCENE_SIZE * scale_by) / 2.0 - global_position
	var stand: Array = STANDS[keeper]
	var keeper_scale: float = float(stand[1]) / KEEPER_CANVAS.y * scale_by
	var feet: Vector2 = origin + (stand[0] as Vector2) * scale_by
	draw_texture_rect(figure, Rect2(feet - KEEPER_FEET * keeper_scale, KEEPER_CANVAS * keeper_scale), false)
