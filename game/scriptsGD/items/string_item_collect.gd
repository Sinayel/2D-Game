extends Area2D

var item_name = ""

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		queue_free()
		
