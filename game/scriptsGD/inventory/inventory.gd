extends Node2D

const MOUSE_OFFSET := Vector2.ZERO

func follow_mouse(item) -> void:
	item.position = get_local_mouse_position() - item.size / 2

const SlotClass = preload("res://scriptsGD/inventory/Slot.gd")
@onready var inventory_slots = $TextureRect/GridSlotInventory
var holding_item = null

func _ready() -> void:
	for inv_slot in inventory_slots.get_children():
		inv_slot.gui_input.connect(slot_gui_input.bind(inv_slot))

func slot_gui_input(event: InputEvent, slot: SlotClass):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if holding_item != null:
				if !slot.item:	# Si le slot et vide
					left_click_empty_slot(slot)
				elif holding_item.item_name != slot.item.item_name:# Si c'est un item different pour le switch
					left_click_different_item(event, slot)
				else:	# Si c'est le meme item
					left_click_same_item(slot)
			elif slot.item:
				left_click_not_holding(slot)	# Si la main et vide et qu'un recupere un item

func pick_from_slot(slot):
	var item = slot.item
	slot.item = null
	slot.remove_child(item)
	add_child(item)
	item.set_anchors_preset(Control.PRESET_TOP_LEFT)
	item.size = slot.size
	follow_mouse(item)
	return item

func put_into_slot(item, slot):
	item.get_parent().remove_child(item)
	slot.add_child(item)
	slot.item = item
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func left_click_not_holding(slot):
	holding_item = pick_from_slot(slot)

func left_click_empty_slot(slot):
	put_into_slot(holding_item, slot)
	holding_item = null

func left_click_different_item(event, slot):
	var temp = pick_from_slot(slot)
	put_into_slot(holding_item, slot)
	holding_item = temp

func left_click_same_item(slot):
	pass  # plus tard stack les items

func _input(event):
	if event.is_action_pressed("inventory"):
		visible = !visible
	if holding_item:
		follow_mouse(holding_item)
