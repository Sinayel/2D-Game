extends Node2D
# Traces de pas laissées par le joueur sur le sol.
# Un seul nœud dessine toutes les empreintes (léger), elles s'effacent avec le temps.
# À placer juste après "Ground" dans la scène, avec le même z_index (-1) :
# les traces passent au-dessus du sol mais sous tout le reste (herbe, joueur, objets).

@export var step_distance := 7.0                # distance parcourue entre deux empreintes (px)
@export var foot_spacing := 2.0                 # écart gauche / droite entre les deux pieds (px)
@export var foot_offset := Vector2(0, -1)       # décalage par rapport à l'origine du joueur (ses pieds)
@export var lifetime := 6.0                     # durée de vie d'une empreinte (s)
@export_range(0.0, 1.0) var fade_start := 0.5   # moment (fraction de la vie) où elle commence à s'effacer
@export var max_prints := 120                   # limite pour ne jamais surcharger
@export var color := Color(0.12, 0.28, 0.2, 0.55)

# chaque empreinte : [position, horizontale (bool), âge]
var _prints: Array = []
var _player: Node2D
var _last_pos := Vector2.INF
var _travelled := 0.0
var _left_foot := true
var _was_airborne := false

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		_last_pos = Vector2.INF
	if is_instance_valid(_player):
		_track_player()

	# vieillissement et suppression des empreintes trop vieilles
	if _prints.is_empty():
		return
	for p in _prints:
		p[2] += delta
	while not _prints.is_empty() and _prints[0][2] >= lifetime:
		_prints.pop_front()
	queue_redraw()

func _track_player() -> void:
	var pos := to_local(_player.global_position) + foot_offset
	var airborne: bool = _player.get("action_anim") == "jump"

	if _last_pos == Vector2.INF:
		_last_pos = pos
		return
	var move := pos - _last_pos
	_last_pos = pos

	if airborne:
		_was_airborne = true
		_travelled = 0.0
		return
	if _was_airborne:
		# atterrissage : les deux pieds marquent le sol en même temps
		_was_airborne = false
		var dir := move.normalized() if move.length() > 0.01 else Vector2.DOWN
		_add_print(pos, dir, true)
		_add_print(pos, dir, false)
		return

	_travelled += move.length()
	# move.length() > 20 : téléportation (porte, spawn) -> pas de trace
	if move.length() > 20.0:
		_travelled = 0.0
		return
	if _travelled >= step_distance:
		_travelled = 0.0
		_add_print(pos, move.normalized(), _left_foot)
		_left_foot = not _left_foot

func _add_print(pos: Vector2, dir: Vector2, left: bool) -> void:
	# décalage perpendiculaire à la marche : pied gauche d'un côté, pied droit de l'autre
	var side := Vector2(-dir.y, dir.x) * (foot_spacing if left else -foot_spacing)
	var horizontal := absf(dir.x) > absf(dir.y)
	_prints.append([(pos + side).round(), horizontal, 0.0])
	if _prints.size() > max_prints:
		_prints.pop_front()

func _draw() -> void:
	for p in _prints:
		var life: float = p[2] / lifetime
		var a := 1.0 - smoothstep(fade_start, 1.0, life)
		# empreinte allongée dans le sens de la marche (pixel art)
		var size := Vector2(3, 2) if p[1] else Vector2(2, 3)
		draw_rect(Rect2(p[0] - (size / 2.0).floor(), size), Color(color, color.a * a))
