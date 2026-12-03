class_name hookItem extends CollectableItem

func collect(_player: Player) -> void:
	print("recup")
	queue_free()
