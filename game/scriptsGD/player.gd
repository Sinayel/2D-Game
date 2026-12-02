class_name Player
extends CharacterBody2D

const TILE := 16.0

const MAX_SPEED := 4.3 * TILE
const BOOST_SPEED := 18.5 * TILE
const BOOST_DURATION := 15.0

const MAX_POINTS := 150

const ACCEL_SMOOTH := 8.5   # plus grand = plus réactif
const STOP_SMOOTH := 6.0     # plus petit = glisse plus longtemps

@onready var ANIMATED_SPRITE := $AnimatedSprite2D
var last_dir := "front"

var isStoped := true

var RUN := 6 * TILE
var current_max_speed := MAX_SPEED
var boost_timer := Timer.new()

@onready var trail: Line2D = $Line2D
@onready var vignette: ColorRect = $CanvasLayer/ColorRect

func _ready() -> void:
	motion_mode = MOTION_MODE_FLOATING
	trail.top_level = true
	boost_timer.one_shot = true
	boost_timer.timeout.connect(func(): current_max_speed = MAX_SPEED)
	NavigationManager.on_trigger_player_spawn.connect(_on_spawn)
	add_child(boost_timer)

func _on_spawn(spawn_pos: Vector2, direction: String) -> void:
	# On pose les PIEDS (la collision) sur le marker spawn, pas le centre du sprite
	global_position = spawn_pos - $CollisionShape2D.position
	velocity = Vector2.ZERO
	trail.clear_points()
	$Camera2D.reset_smoothing()  # sinon la caméra glisse depuis l'ancienne position
	match direction:
		"up": last_dir = "back"
		"down": last_dir = "front"
		"left":
			last_dir = "left"
			ANIMATED_SPRITE.flip_h = false
		"right":
			last_dir = "left"
			ANIMATED_SPRITE.flip_h = true

func _process(_delta: float) -> void:
	# L'origine du player est aux pieds : on centre la vignette sur le corps
	var screen_pos := get_global_transform_with_canvas() * Vector2(0, -16)
	var uv := screen_pos / get_viewport_rect().size
	vignette.material.set_shader_parameter("center", uv)
	
	if boost_timer.is_stopped():
		isStoped = true

func speed_boost() -> void:
	current_max_speed = BOOST_SPEED
	boost_timer.start(BOOST_DURATION)
	isStoped = false

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("LEFT", "RIGHT", "UP", "DOWN")
	var target := direction * current_max_speed
	var k := ACCEL_SMOOTH if direction != Vector2.ZERO else STOP_SMOOTH
	
	update_anim(direction)
	
	if Input.is_action_pressed("shift") and isStoped:
		current_max_speed = RUN
	elif isStoped:
		current_max_speed = MAX_SPEED

	velocity = velocity.lerp(target, 1.0 - exp(-k * delta))

	move_and_slide()

	#trail.add_point(global_position)
	#if trail.get_point_count() > MAX_POINTS:
		#trail.remove_point(0)

func update_anim(direction: Vector2) -> void:
	var moving := direction != Vector2.ZERO
	if moving:
		if abs(direction.x) > abs(direction.y):
			last_dir = "left"
			ANIMATED_SPRITE.flip_h = direction.x > 0   # droite = gauche en miroir
		else:
			ANIMATED_SPRITE.flip_h = false
			last_dir = "front" if direction.y > 0 else "back"
	var state := "walk" if moving else "idle"
	ANIMATED_SPRITE.play(state + "_" + last_dir)
