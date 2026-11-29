class_name Player

extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const DOWN_VELOCITY = 400.0
const JUMP_BOOST = -700.0
const BOOST_DURATION = 3.0

var jump_force := JUMP_VELOCITY
var boost_timer := Timer.new()

func jump_boost() -> void:
	jump_force = JUMP_BOOST
	boost_timer.start(BOOST_DURATION)
	# await get_tree().create_timer(3.0).timeout
	# velocity.y = JUMP_VELOCITY

func _ready() -> void:
	boost_timer.one_shot = true
	boost_timer.timeout.connect(func(): jump_force = JUMP_VELOCITY)
	add_child(boost_timer)

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if (Input.is_action_just_pressed("UP") or Input.is_action_just_pressed("ui_accept")) and is_on_floor():
		velocity.y = jump_force

	if Input.is_action_just_pressed("DOWN"):
		if not is_on_floor():
			velocity.y = DOWN_VELOCITY
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("LEFT", "RIGHT")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
