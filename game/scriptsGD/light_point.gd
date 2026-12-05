@tool
class_name LightPoint extends PointLight2D

# Source de lumière à glisser-déposer dans n'importe quelle scène
# (scenes/light_point.tscn). Elle suit le cycle jour / nuit de Lighting :
# éteinte le jour, allumée la nuit, avec une petite vibration de flamme.
# S'il n'y a pas de Lighting dans la scène, elle reste toujours allumée.
#
# Réglages hérités de PointLight2D utiles dans l'inspecteur :
#   Color (couleur), Shadow > Enabled / Color (opacité) / Filter Smooth (flou)

## Rayon éclairé, en pixels
@export var radius := 80.0:
	set(value):
		radius = value
		_update_scale()
## Puissance de la lumière
@export var light_energy := 1.1
## true : s'allume seulement la nuit. false : toujours allumée (feu de cheminée...)
@export var night_only := true
## Vibration de la flamme (0 = lumière stable, ex : lampe électrique)
@export_range(0.0, 0.3) var flicker := 0.05

var _phase := 0.0
var _lighting: Node

func _ready() -> void:
	_update_scale()
	if Engine.is_editor_hint():
		energy = light_energy  # visible dans l'éditeur pour la placer facilement
		return
	_phase = randf() * TAU  # chaque flamme vibre à son rythme
	_lighting = get_tree().get_first_node_in_group("lighting")

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		energy = light_energy
		return
	var strength := 1.0
	if night_only and is_instance_valid(_lighting):
		strength = _lighting.light_strength
	var t := Time.get_ticks_msec() / 1000.0
	var wave := 1.0 + flicker * (sin(t * 7.0 + _phase) + 0.6 * sin(t * 13.0 + _phase * 1.7))
	energy = light_energy * strength * wave
	enabled = strength > 0.01

# La texture fait 256 px de large : on l'agrandit / réduit pour obtenir le rayon voulu
func _update_scale() -> void:
	if texture:
		texture_scale = radius * 2.0 / texture.get_width()
