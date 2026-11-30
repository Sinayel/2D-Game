class_name Player

extends CharacterBody2D

const TILE := 16.0
const SPEED = 7 * TILE
const JUMP_VELOCITY = -250.0
const DOWN_VELOCITY = 100.0
const JUMP_BOOST = -450.0
const BOOST_DURATION = 15.0

const GRAVITY := 710.0
const FALL_GRAVITY := 700.0     # plus forte en descente
const MAX_FALL_SPEED := 950.0

const MAX_SPEED := 8.0 * TILE
const SPEED_VELOCITY := 600.0      # vitesse gagnée par seconde quand on appuie
const FRICTION := 1050.0   # vitesse perdue par seconde quand on lache

var jump_force := JUMP_VELOCITY
var boost_timer := Timer.new()
@onready var camera := $Camera2D

@onready var trail: Line2D = $Line2D
const MAX_POINTS := 150   # ~2.5 secondes de trainee a 60 fps

@onready var vignette: ColorRect = $CanvasLayer/ColorRect

func _process(_delta: float) -> void:
	# position du perso a l'ecran avec la camera
	var screen_pos := get_global_transform_with_canvas().origin
	# ramener entre 0 et 1, comme SCREEN_UV
	var uv := screen_pos / get_viewport_rect().size
	vignette.material.set_shader_parameter("center", uv)

func jump_boost() -> void:
	jump_force = JUMP_BOOST
	boost_timer.start(BOOST_DURATION)
	await get_tree().create_timer(3.0).timeout
	velocity.y = JUMP_VELOCITY

func _ready() -> void:
	boost_timer.one_shot = true
	boost_timer.timeout.connect(func(): jump_force = JUMP_VELOCITY)
	trail.top_level = true
	
	add_child(boost_timer)

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		# en Godot, velocity.y > 0 veut dire qu'on descend (l'axe Y pointe vers le bas)
		var g := FALL_GRAVITY if velocity.y > 0 else GRAVITY
		velocity.y = min(velocity.y + g * delta, MAX_FALL_SPEED)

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
		velocity.x = move_toward(velocity.x, direction * MAX_SPEED, SPEED_VELOCITY * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	move_and_slide()
	
	# on efface l'ancienne courbe au début de chaque saut
	if (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("UP")):
		trail.clear_points()

	trail.add_point(global_position)
	if trail.get_point_count() > MAX_POINTS:
		trail.remove_point(0)   # on retire le plus vieux point
