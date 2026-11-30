extends AnimatableBody2D

var isVisible := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("v_pressed"):
		isVisible = !isVisible
		if isVisible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	
func _physics_process(_delta: float) -> void:
	global_position = get_global_mouse_position()
