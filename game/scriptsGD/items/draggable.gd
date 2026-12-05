class_name Draggable extends Area2D

# Objet qu'on peut attraper et déplacer avec la souris (voir mouse.gd).
# L'origine du nœud doit être à la BASE de l'objet pour que le y-sort marche.

var is_dragged := false

func _ready() -> void:
	add_to_group("draggable")
	add_to_group("cast_shadow")  # Lighting lui dessine une ombre qui le suit

func start_drag() -> void:
	is_dragged = true
	modulate = Color(1, 1, 1, 0.8)

func end_drag() -> void:
	is_dragged = false
	modulate = Color.WHITE
