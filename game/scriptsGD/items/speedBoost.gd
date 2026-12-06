extends CollectableItem

func collect(player: Player) -> void:
	player.speed_boost()
	queue_free()
