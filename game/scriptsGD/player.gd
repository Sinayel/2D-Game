class_name Player
extends CharacterBody2D

const TILE := 16.0

# --- Vitesse calée sur l'animation de marche
# vitesse = longueur d'un pas x nombre de pas par seconde.
# Dans les sprites actuels, un pas fait ~7,5 px (3 images). Avec 7,5 les pieds
# ne glissent pas du tout, mais l'anim doit aller très vite pour avancer.
# 9,5 = compromis : anim calme, bonne vitesse, et une glisse
# d'environ 0,7 px par image (quasi invisible en pixel art).
# -> Si tu redessines la marche avec des pas plus grands, mets ici leur vraie longueur.
const STEP_LENGTH := 9.5          # px parcourus par pas
const FRAMES_PER_STEP := 3.0      # images d'animation par pas
const ANIM_BASE_FPS := 10.0       # vitesse des anims walk_* dans le SpriteFrames
const WALK_ANIM_FPS := 15.0       # vitesse de l'anim en marchant
const PX_PER_FRAME := STEP_LENGTH / FRAMES_PER_STEP   # ~3,2 px par image

const MAX_SPEED := PX_PER_FRAME * WALK_ANIM_FPS       # 47,5 px/s (~3 tiles/s)
const BOOST_SPEED := MAX_SPEED * 4.3                  # même rapport qu'avant
const BOOST_DURATION := 15.0

const MAX_POINTS := 150

const ACCEL_SMOOTH := 14.0  # plus grand = plus réactif (atteint sa vitesse en ~0,2 s)
const STOP_SMOOTH := 16.0    # plus petit = glisse plus longtemps (s'arrête en ~3 px)

@onready var ANIMATED_SPRITE := $AnimatedSprite2D
var last_dir := "front"

var isStoped := true

var RUN := MAX_SPEED * 1.4  # même rapport marche / course qu'avant
var current_max_speed := MAX_SPEED
var boost_timer := Timer.new()

@onready var trail: Line2D = $Line2D
@onready var vignette: ColorRect = $CanvasLayer/ColorRect

func _ready() -> void:
	add_to_group("player")  # permet aux autres scripts de trouver le joueur
	add_to_group("cast_shadow")  # Lighting lui dessine une ombre portée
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
	
	if Input.is_action_pressed("shift") and isStoped:
		current_max_speed = RUN
	elif isStoped:
		current_max_speed = MAX_SPEED

	velocity = velocity.lerp(target, 1.0 - exp(-k * delta))

	move_and_slide()
	# Vitesse RÉELLE (après collisions) : contre un mur, le joueur ne marche pas sur place
	update_anim(direction, get_real_velocity())

	#trail.add_point(global_position)
	#if trail.get_point_count() > MAX_POINTS:
		#trail.remove_point(0)

func update_anim(direction: Vector2, real_velocity: Vector2) -> void:
	# L'orientation suit la touche appuyée
	if direction != Vector2.ZERO:
		if abs(direction.x) > abs(direction.y):
			last_dir = "left"
			ANIMATED_SPRITE.flip_h = direction.x > 0   # droite = gauche en miroir
		else:
			ANIMATED_SPRITE.flip_h = false
			last_dir = "front" if direction.y > 0 else "back"

	# On marche tant qu'on avance vraiment (même pendant la glissade de l'arrêt)
	var speed := real_velocity.length()
	if speed > 4.0:
		ANIMATED_SPRITE.play("walk_" + last_dir)
		# L'animation va exactement aussi vite que le joueur :
		# images par seconde = px par seconde / px par image
		ANIMATED_SPRITE.speed_scale = speed / PX_PER_FRAME / ANIM_BASE_FPS
	else:
		ANIMATED_SPRITE.play("idle_" + last_dir)
		ANIMATED_SPRITE.speed_scale = 1.0
