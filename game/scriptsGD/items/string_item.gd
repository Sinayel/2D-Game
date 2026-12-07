extends Control

var item_name = ""

func _ready():
	$TextureRect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	$TextureRect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	$TextureRect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$TextureRect.offset_left = 1
	$TextureRect.offset_top = 1
	$TextureRect.offset_right = -1
	$TextureRect.offset_bottom = -1

	if randi() % 2 == 0:
		item_name = "fishing_line"
		$TextureRect.texture = load("res://sprites/Sunnyside_World_ASSET_PACK_V2.1/Items/fishing_line.png")
	else:
		item_name = "banane"
		$TextureRect.texture = load("res://sprites/Sunnyside_World_ASSET_PACK_V2.1/Items/banane.png")
