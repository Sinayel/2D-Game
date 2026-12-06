extends Control

# Affiche "CHARGEMENT..." (dans l'image) puis, une fois prêt,
# remplace par "APPUIE SUR UNE TOUCHE" qui clignote.
# Reste affiché tant que le joueur n'a pas appuyé sur une touche.

const READY_DELAY := 1.0  # secondes avant d'accepter une touche

@onready var _prompt: Control = $Prompt
@onready var _prompt_label: Label = $Prompt/Label

var _ready_for_input := false
var _started := false

func _ready() -> void:
	_prompt.visible = false
	await get_tree().create_timer(READY_DELAY).timeout
	_prompt.visible = true
	_ready_for_input = true
	var tween := create_tween().set_loops()
	tween.tween_property(_prompt_label, "modulate:a", 0.2, 0.6)
	tween.tween_property(_prompt_label, "modulate:a", 1.0, 0.6)

func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input or _started:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_started = true
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_packed(NavigationManager.scene_main)
