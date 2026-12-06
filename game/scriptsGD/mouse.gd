class_name Mouse extends Area2D

var isVisible := false
var is_grabbing := false
var held: Draggable = null       # objet actuellement tenu
var grab_offset := Vector2.ZERO  # garde l'objet au même endroit sous la main

@onready var hand: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	hand.play("idle")

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("v_pressed"):
		isVisible = !isVisible
		if isVisible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	# Lu directement sur l'état du bouton : marche aussi quand on clique
	# sur l'inventaire (l'UI "mange" les events mais pas cet état).
	var pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if pressed and not is_grabbing:
		is_grabbing = true
		hand.play("grab")      # pas de loop -> reste sur la dernière frame tant qu'on tient
		_try_grab()
	elif not pressed and is_grabbing:
		is_grabbing = false
		hand.play("release")   # finit sur la 1ère frame (main ouverte)
		_drop()

func _physics_process(_delta: float) -> void:
	global_position = get_global_mouse_position()
	if held:
		held.global_position = global_position + grab_offset

func _try_grab() -> void:
	# Prend l'objet déplaçable le plus "devant" (le plus bas à l'écran) sous la souris
	var best: Draggable = null
	for area in get_overlapping_areas():
		if area is Draggable and (best == null or area.global_position.y > best.global_position.y):
			best = area
	if best == null:
		return
	held = best
	grab_offset = held.global_position - global_position
	held.start_drag()

func _drop() -> void:
	if held:
		held.end_drag()
		held = null
