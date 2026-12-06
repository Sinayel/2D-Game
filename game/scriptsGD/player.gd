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

const ACCEL_SMOOTH := 14.0  # plus grand = plus réactif (atteint sa vitesse en ~0,2 s)
const STOP_SMOOTH := 16.0    # plus petit = glisse plus longtemps (s'arrête en ~3 px)

@onready var ANIMATED_SPRITE := $AnimatedSprite2D
var last_dir := "front"
# Dernier sens gauche/droite pressé : sert au saut (dessiné de profil seulement),
# même quand on va en haut/bas ou en diagonale
var facing_right := false

var isStoped := true

# Animation "one shot" en cours (saut / attaque) : marche et idle ne la coupent pas
var action_anim := ""

# --- Collines : on monte et on descend uniquement en sautant
# La layer "Colline" de la Map est lue tuile par tuile :
#  - pas de tuile           -> SOL
#  - tuile ligne 0 à 2      -> PLATEAU (le dessus herbeux de la colline)
#  - tuile ligne 3          -> FALAISE (la paroi en pierre : on ne peut pas s'y tenir)
# Sans sauter, le joueur ne peut pas changer de niveau (sol <-> plateau).
const HILL_LAYER_NAME := "Colline"
const CLIFF_ATLAS_ROW := 3
const FEET_MARGIN := Vector2(3, 3)  # demi-taille des pieds (la capsule de collision)
enum Ground { SOL, PLATEAU, FALAISE }

var map: TileMap
var hill_layer := -1

var on_hill := false

var RUN := MAX_SPEED * 1.4  # même rapport marche / course qu'avant
var current_max_speed := MAX_SPEED
var boost_timer := Timer.new()

@onready var vignette: ColorRect = $CanvasLayer/ColorRect

func _ready() -> void:
	add_to_group("player")  # permet aux autres scripts de trouver le joueur
	motion_mode = MOTION_MODE_FLOATING
	boost_timer.one_shot = true
	boost_timer.timeout.connect(func(): current_max_speed = MAX_SPEED)
	NavigationManager.on_trigger_player_spawn.connect(_on_spawn)
	add_child(boost_timer)
	ANIMATED_SPRITE.animation_finished.connect(_on_action_finished)
	_find_hill_layer()
	_land.call_deferred()  # niveau de départ (sol ou plateau) selon la tuile sous les pieds

func _on_spawn(spawn_pos: Vector2, direction: String) -> void:
	# On pose les PIEDS (la collision) sur le marker spawn, pas le centre du sprite
	global_position = spawn_pos - $CollisionShape2D.position
	velocity = Vector2.ZERO
	action_anim = ""  # annule saut / attaque en cours (le sens est redéfini juste après)
	_land()
	$Camera2D.reset_smoothing()  # sinon la caméra glisse depuis l'ancienne position
	match direction:
		"up": last_dir = "back"
		"down": last_dir = "front"
		"left":
			last_dir = "left"
			facing_right = false
			ANIMATED_SPRITE.flip_h = false
		"right":
			last_dir = "left"
			facing_right = true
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

func _on_action_finished() -> void:
	if action_anim == "jump":
		# On remet le miroir normal : seules les anims de profil sont retournées
		ANIMATED_SPRITE.flip_h = facing_right and last_dir == "left"
		_land()  # on retombe : sur le plateau, au sol, ou on glisse en bas de la falaise
	action_anim = ""

func start_action(anim_name: String) -> void:
	action_anim = anim_name
	ANIMATED_SPRITE.speed_scale = 1.0
	if anim_name == "jump":
		# Le saut est dessiné tourné vers la DROITE (les autres anims vers la gauche)
		ANIMATED_SPRITE.flip_h = not facing_right
	ANIMATED_SPRITE.play(anim_name)

func _physics_process(delta: float) -> void:
	if action_anim == "":
		if Input.is_action_just_pressed("jump"):
			# Une seule anim de saut, dessinée de profil : de face / de dos on garde le profil actuel
			start_action("jump")
		elif Input.is_action_just_pressed("attack"):
			start_action("attack_" + last_dir)

	var direction := Input.get_vector("LEFT", "RIGHT", "UP", "DOWN")
	# Pendant l'attaque le joueur reste planté sur place
	if action_anim.begins_with("attack"):
		direction = Vector2.ZERO
	var target := direction * current_max_speed
	var k := ACCEL_SMOOTH if direction != Vector2.ZERO else STOP_SMOOTH
	
	if Input.is_action_pressed("shift") and isStoped:
		current_max_speed = RUN
	elif isStoped:
		current_max_speed = MAX_SPEED

	velocity = velocity.lerp(target, 1.0 - exp(-k * delta))
	# En l'air on passe par-dessus les bords de colline, sinon ils bloquent
	if action_anim != "jump":
		_block_hill_edges(delta)

	move_and_slide()
	# Vitesse RÉELLE (après collisions) : contre un mur, le joueur ne marche pas sur place
	update_anim(direction, get_real_velocity())

func update_anim(direction: Vector2, real_velocity: Vector2) -> void:
	# Saut / attaque en cours : on laisse l'animation se finir
	if action_anim != "":
		return

	# L'orientation suit la touche appuyée
	if direction.x != 0.0:
		facing_right = direction.x > 0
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


# --- Collines -------------------------------------------------------------

func _find_hill_layer() -> void:
	map = get_parent() as TileMap
	if map == null:
		return
	for i in map.get_layers_count():
		if map.get_layer_name(i) == HILL_LAYER_NAME:
			hill_layer = i
			return

func _ground_at(point: Vector2) -> Ground:
	if hill_layer < 0:
		return Ground.SOL
	var cell := map.local_to_map(map.to_local(point))
	if map.get_cell_source_id(hill_layer, cell) == -1:
		return Ground.SOL
	if map.get_cell_atlas_coords(hill_layer, cell).y == CLIFF_ATLAS_ROW:
		return Ground.FALAISE
	return Ground.PLATEAU

func _can_walk(point: Vector2) -> bool:
	return _ground_at(point) == (Ground.PLATEAU if on_hill else Ground.SOL)

# Annule la partie de la vitesse qui ferait changer de niveau (axe par axe : on glisse le long du bord)
func _block_hill_edges(delta: float) -> void:
	if hill_layer < 0:
		return
	var feet := global_position
	var step := velocity * delta
	if step.x != 0.0 and not _can_walk(feet + Vector2(step.x + signf(step.x) * FEET_MARGIN.x, 0)):
		velocity.x = 0.0
	if step.y != 0.0 and not _can_walk(feet + Vector2(0, step.y + signf(step.y) * FEET_MARGIN.y)):
		velocity.y = 0.0
	step = velocity * delta
	if step.x != 0.0 and step.y != 0.0 and not _can_walk(feet + step + step.sign() * FEET_MARGIN):
		velocity.y = 0.0  # coin pile en diagonale

# Fixe le niveau du joueur selon la tuile sous ses pieds
func _land() -> void:
	match _ground_at(global_position):
		Ground.PLATEAU:
			on_hill = true
		Ground.SOL:
			on_hill = false
		Ground.FALAISE:
			# Saut trop court (ou atterrissage sur la paroi) : on tombe au pied de la falaise
			on_hill = false
			var cell := map.local_to_map(map.to_local(global_position))
			for _i in 8:
				if map.get_cell_source_id(hill_layer, cell) == -1:
					break
				cell.y += 1
			global_position.y = map.to_global(map.map_to_local(cell)).y
			velocity = Vector2.ZERO
