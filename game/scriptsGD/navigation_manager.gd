extends Node

const scene_main = preload("res://scenes/main.tscn")
const scene_main_house = preload("res://scenes/batiment_interior/main_house.tscn")

signal on_trigger_player_spawn

var spawn_door_tag
var _last_spawn_time := -1000.0
const SPAWN_COOLDOWN := 0.5  # secondes pendant lesquelles les portes sont ignorées après un tp

func can_use_door() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _last_spawn_time > SPAWN_COOLDOWN

func go_to_level(level_tag, destination_tag):
	var scene_to_load
	
	match level_tag:
		"main":
			scene_to_load = scene_main
		"main_house":
			scene_to_load = scene_main_house
			
	if scene_to_load != null:
		spawn_door_tag = destination_tag
		get_tree().change_scene_to_packed(scene_to_load)

func trigger_player_spawn(position: Vector2, direction: String):
	_last_spawn_time = Time.get_ticks_msec() / 1000.0
	on_trigger_player_spawn.emit(position, direction)
