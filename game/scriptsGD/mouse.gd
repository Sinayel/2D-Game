class_name Mouse extends Area2D

var isVisible := false
var is_grabbing := false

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
	elif not pressed and is_grabbing:
		is_grabbing = false
		hand.play("release")   # finit sur la 1ère frame (main ouverte)

func _physics_process(_delta: float) -> void:
	global_position = get_global_mouse_position()
