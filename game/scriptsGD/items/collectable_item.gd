class_name CollectableItem extends Area2D

# Classe de base pour tous les items posés au sol :
#  - ramassé quand le joueur marche dessus
#  - déplaçable avec un clic gauche maintenu (drag & drop)
# Pour un nouvel item : `extends CollectableItem`, et surcharger collect() si besoin.
# Les signaux sont connectés ici en code : ne pas les reconnecter dans l'éditeur.

@export var item_name := ""
@export var draggable := true

var mouse_over := false  # true tant que le curseur (Mouse) est sur l'item
var dragging := false    # true tant qu'on tient l'item avec le clic gauche
var grab_offset := Vector2.ZERO  # écart item <-> souris au moment du grab

func _ready() -> void:
	add_to_group("cast_shadow")  # Lighting lui dessine une ombre portée
	body_entered.connect(_on_collectable_body_entered)
	area_entered.connect(_on_collectable_area_entered)
	area_exited.connect(_on_collectable_area_exited)

# À surcharger dans les items qui font quelque chose de spécial au ramassage.
func collect(_player: Player) -> void:
	queue_free()

func _on_collectable_body_entered(body: Node2D) -> void:
	if body is Player:
		collect(body)

func _on_collectable_area_entered(area: Area2D) -> void:
	if area is Mouse:
		mouse_over = true

func _on_collectable_area_exited(area: Area2D) -> void:
	if area is Mouse:
		mouse_over = false

func _unhandled_input(event: InputEvent) -> void:
	if not draggable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and mouse_over:
			# Appui sur l'item -> on l'attrape
			dragging = true
			# On garde l'endroit exact où on a attrapé l'item
			grab_offset = global_position - get_global_mouse_position()
			get_viewport().set_input_as_handled()  # un seul item attrapé si superposés
		elif not event.pressed and dragging:
			# Relâchement (n'importe où) -> on le pose
			dragging = false
			get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if dragging:
		global_position = get_global_mouse_position() + grab_offset
