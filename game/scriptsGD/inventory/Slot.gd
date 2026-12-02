extends Panel

const ItemScene = preload("res://scenes/items/string_item.tscn")
var item = null

func _ready():
	if randi() % 2 == 0:
		item = ItemScene.instantiate()
		add_child(item)

		item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
