@tool
extends Node2D
# Zone d'herbe procédurale : génère des brins dans un rectangle,
# les fait onduler au vent, et les écarte / couche quand le joueur marche dedans.
# @tool : l'herbe est visible (et animée) directement dans l'éditeur.

@export var size := Vector2(64, 32):            # taille de la zone (en pixels)
	set(v): size = v; _generate()
@export_range(0.0, 1.0) var density := 0.25:    # brins par pixel² (0.25 = 1 brin pour 4 px²)
	set(v): density = v; _generate()
@export var min_height := 3.0:
	set(v): min_height = v; _generate()
@export var max_height := 7.0:
	set(v): max_height = v; _generate()
@export var seed_value := 0:                    # change-le pour une autre disposition
	set(v): seed_value = v; _generate()
@export var round_shape := true:                # zone arrondie aux bords irréguliers (plus naturel)
	set(v): round_shape = v; _generate()

@export_group("Vent")
@export var wind_strength := 1.5                # amplitude du balancement (en pixels)
@export var wind_speed := 2.0                   # vitesse de l'oscillation
@export var wind_wave := 0.08                   # longueur de la "vague" qui traverse l'herbe

@export_group("Joueur")
@export var push_radius := 14.0                 # distance à laquelle le joueur touche l'herbe
@export var push_strength := 9.0                # écartement max des brins (en pixels)
@export_range(0.0, 1.0) var flatten := 0.8      # 0 = ne se couche pas, 1 = complètement à plat
@export var drag := 0.05                        # les brins sont entraînés dans le sens de la marche
@export var recover_time := 1.2                 # secondes pour qu'un brin piétiné se relève (sillage)
@export var stiffness := 140.0                  # force du ressort (retour à la position)
@export_range(0.0, 1.0) var damping := 0.07     # amorti : petit = rebondit plus longtemps
@export var front_width := 9.0                  # demi-largeur du joueur : brins dessinés devant lui

@export_group("Couleurs")
@export var color_base := Color("#347349")      # pied du brin (sombre)
@export var color_mid := Color("#3d993d")
@export var color_tip := Color("#9bd46a")       # pointe (claire)
@export var color_trampled := Color("#2d594f")  # couleur d'un brin écrasé

# données des brins (tableaux parallèles, triés par Y)
var _foot := PackedVector2Array()
var _height := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _tilt := PackedFloat32Array()
var _push := PackedFloat32Array()      # décalage horizontal dû au joueur
var _push_vel := PackedFloat32Array()
var _flat := PackedFloat32Array()      # 0 = debout, 1 = couché
var _in_front := PackedByteArray()     # 1 = dessiné devant le joueur

var _time := 0.0
var _player: Node2D
var _front: Node2D                     # calque au-dessus du joueur
var _active := false                   # des brins bougent encore suite au passage du joueur
var _front_count := 0                  # nombre de brins dessinés devant le joueur
var _notifier: VisibleOnScreenNotifier2D
var _last_p := Vector2.INF             # position du joueur à la frame précédente

func _ready() -> void:
	# Les brins situés juste sous les pieds du joueur doivent passer DEVANT lui.
	# On les dessine sur un nœud enfant avec un z_index plus élevé.
	_front = Node2D.new()
	_front.z_index = 1
	_front.draw.connect(_draw_front)
	add_child(_front)

	# Optimisation : une zone hors de l'écran ne calcule et ne redessine rien.
	if not Engine.is_editor_hint():
		_notifier = VisibleOnScreenNotifier2D.new()
		_notifier.screen_entered.connect(set_process.bind(true))
		_notifier.screen_exited.connect(set_process.bind(false))
		add_child(_notifier)
		set_process(false)  # le notifier le réactive si la zone est visible
	_generate()

func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := int(size.x * size.y * density)

	var blades: Array = []
	for i in count:
		var pos := Vector2(rng.randf_range(0.0, size.x), rng.randf_range(0.0, size.y))
		if round_shape:
			# distance normalisée au centre de l'ellipse : 0 au centre, 1 au bord
			var n := (pos - size / 2.0) / (size / 2.0)
			# seuil aléatoire -> bord irrégulier, et l'herbe se raréfie vers l'extérieur
			if n.length() > rng.randf_range(0.55, 1.0):
				continue
		blades.append([
			pos.round(),
			rng.randf_range(min_height, max_height),
			rng.randf_range(0.0, TAU) * 0.3,
			rng.randf_range(-1.0, 1.0),
		])
	# trier par Y : les brins du bas sont dessinés devant ceux du haut
	blades.sort_custom(func(a, b): return a[0].y < b[0].y)

	count = blades.size()
	_foot.resize(count); _height.resize(count); _phase.resize(count); _tilt.resize(count)
	_push.resize(count); _push_vel.resize(count); _flat.resize(count); _in_front.resize(count)
	for i in count:
		_foot[i] = blades[i][0]
		_height[i] = blades[i][1]
		_phase[i] = blades[i][2]
		_tilt[i] = blades[i][3]
		_push[i] = 0.0
		_push_vel[i] = 0.0
		_flat[i] = 0.0
		_in_front[i] = 0
	if _notifier:
		var margin := push_strength + wind_strength + 2.0
		_notifier.rect = Rect2(-margin, -max_height - margin, size.x + margin * 2.0, size.y + max_height + margin * 2.0)
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	delta = min(delta, 0.05)  # évite que le ressort explose si une frame est très longue

	if not is_instance_valid(_player) and not Engine.is_editor_hint():
		_player = get_tree().get_first_node_in_group("player")

	# position des pieds du joueur dans le repère de la zone
	var p := Vector2.INF
	if is_instance_valid(_player):
		p = to_local(_player.global_position)

	# vitesse du joueur (px/s), déduite de son déplacement depuis la frame précédente
	var vel := Vector2.ZERO
	if p != Vector2.INF and _last_p != Vector2.INF and delta > 0.0:
		vel = ((p - _last_p) / delta).limit_length(250.0)  # borne : téléportation / zone qui réapparaît
	_last_p = p

	# en plein saut, le joueur ne touche pas l'herbe
	var airborne: bool = is_instance_valid(_player) and _player.get("action_anim") == "jump"

	# Optimisation : on ne calcule la réaction que si le joueur est près de la zone
	# ou si des brins sont encore en train de revenir en place.
	var reach := maxf(push_radius, maxf(front_width, max_height))
	var near := Rect2(Vector2.ZERO, size).grow(reach).has_point(p)
	if near or _active:
		_update_blades(p, vel, airborne, delta)
		_front.queue_redraw()  # le calque avant ne change que dans ce cas

	queue_redraw()

func _update_blades(p: Vector2, vel: Vector2, airborne: bool, delta: float) -> void:
	_active = false
	_front_count = 0
	for i in _foot.size():
		var foot := _foot[i]
		var target_push := 0.0
		var target_flat := 0.0
		_in_front[i] = 0

		if p != Vector2.INF:
			var d := foot - p
			d.y *= 2.0  # vue de dessus en perspective : la zone de contact est une ellipse
			var dist := d.length()
			if dist < push_radius and not airborne:
				var t := 1.0 - dist / push_radius      # 1 au centre, 0 au bord
				t = sqrt(t)                             # contact plus franc, même vers le bord
				var side := signf(d.x) if d.x != 0.0 else 1.0
				target_push = side * t * push_strength  # écarte le brin loin du joueur
				target_push += vel.x * drag * t         # entraîné dans le sens de la marche
				target_flat = t * flatten

			# brin juste sous les pieds : il recouvre le bas du sprite
			if foot.y > p.y and foot.y < p.y + max_height and absf(foot.x - p.x) < front_width:
				_in_front[i] = 1
				_front_count += 1

		# ressort : le brin rejoint sa cible puis oscille un peu avant de se stabiliser
		var force := (target_push - _push[i]) * stiffness
		_push_vel[i] = (_push_vel[i] + force * delta) * (1.0 - damping)
		_push[i] += _push_vel[i] * delta
		if target_flat > _flat[i]:
			_flat[i] = lerpf(_flat[i], target_flat, 1.0 - exp(-15.0 * delta))  # s'écrase vite
		else:
			_flat[i] = move_toward(_flat[i], target_flat, delta / recover_time) # se relève lentement

		if absf(_push[i]) > 0.05 or absf(_push_vel[i]) > 0.05 or _flat[i] > 0.01:
			_active = true

func _draw() -> void:
	for i in _foot.size():
		if _in_front[i] == 0:
			_draw_blade(self, i)

func _draw_front() -> void:
	for i in _foot.size():
		if _in_front[i] == 1:
			_draw_blade(_front, i)

func _draw_blade(canvas: CanvasItem, i: int) -> void:
	var foot := _foot[i]
	var h := _height[i] * (1.0 - _flat[i])

	# vague : la phase dépend de la position X -> le vent "traverse" la zone
	var sway := sin(_time * wind_speed + foot.x * wind_wave + _phase[i]) * wind_strength
	sway *= 1.0 - _flat[i]  # un brin couché ne bouge presque plus avec le vent
	var bend := sway + _tilt[i] + _push[i]
	# un brin ne peut pas s'étirer plus loin que sa propre longueur
	bend = clampf(bend, -_height[i] * 1.1, _height[i] * 1.1)

	# arrondi au pixel pour garder un rendu pixel art net
	var mid := (foot + Vector2(bend * 0.35, -h * 0.55)).round()
	var tip := (foot + Vector2(bend, -h)).round()

	# un brin écrasé s'assombrit : on voit le sillage laissé par le joueur
	var f := _flat[i]
	canvas.draw_line(foot, mid, color_base.lerp(color_trampled, f), -1.0)
	canvas.draw_line(mid, tip, color_mid.lerp(color_trampled, f), -1.0)
	canvas.draw_rect(Rect2(tip, Vector2.ONE), color_tip.lerp(color_mid, f))
