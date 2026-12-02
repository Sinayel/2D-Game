extends Node

# Script générique pour tous les niveaux (main, main_house, ...).
# Au chargement, si on arrive par une porte, on place le joueur sur le spawn de la porte "door<tag>".

func _ready() -> void:
	var tag = NavigationManager.spawn_door_tag
	if tag == null:
		return
	NavigationManager.spawn_door_tag = null
	_on_level_spawn(tag)

func _on_level_spawn(destination_tag: String) -> void:
	var door_name := "door" + destination_tag
	# Cherche la porte partout dans la scène (même sous un Node parent)
	var door := find_child(door_name, true, false) as Door
	if door == null:
		push_error("Porte introuvable : " + door_name)
		return
	NavigationManager.trigger_player_spawn(door.spawn.global_position, door.spawn_destination)
