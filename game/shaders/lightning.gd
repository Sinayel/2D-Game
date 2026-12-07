extends Node2D

@onready var group: CanvasGroup = get_parent()

@export var layer: TileMapLayer

# Le temps est géré par l'autoload DayNight (scriptsGD/day_night.gd)
# pour qu'il ne se réinitialise pas à chaque changement de scène.
var time := 0.0
var day_progress := 0.0

@export var max_angle: float = 0.4   # inclinaison maximale
@export var flat: float = 0.8        # aplatissement (0 = collée au sol)
@export var shadow_alpha: float = 0.5
@export var shadow_color := Color(0.05, 0.08, 0.15, 1.0)  # opaque, l'alpha est géré par le groupe

@export var night_gradient: Gradient
@export var canva_module: CanvasModulate

@export var shadow_x_offset: float = 0.0   # négatif = vers la gauche, positif = vers la droite
@export var shadow_shift := Vector2.ZERO   # x : gauche (-) / droite (+), y : haut (-) / bas (+)

func _ready() -> void:
	time = DayNight.time
	day_progress = DayNight.day_progress
	queue_redraw()

func _process(delta: float) -> void:
	time = DayNight.time
	day_progress = DayNight.day_progress

	if canva_module and night_gradient:
		canva_module.color = night_gradient.sample(time / DayNight.total_time())

	# fondu d'apparition / disparition, appliqué à tout le groupe d'un coup
	var fade_in = smoothstep(0.0, 0.1, day_progress)
	var fade_out = 1.0 - smoothstep(0.9, 1.0, day_progress)
	group.modulate.a = shadow_alpha * fade_in * fade_out

	queue_redraw()

func _draw() -> void:
	if not DayNight.is_day():
		return

	# calculé une seule fois par frame (identique pour toutes les tuiles)
	var dir = lerp(1.0, -1.0, day_progress)           # 1 = droite, -1 = gauche
	var height = abs((day_progress - 0.5) * 2.0)      # 1 au lever/coucher, 0 à midi
	var lean = dir * height * max_angle

	var tile_set = layer.tile_set
	var tile_size = Vector2(tile_set.tile_size)
	var has_offset = tile_set.has_custom_data_layer_by_name("shadow_offset")
	var has_no_shadow = tile_set.has_custom_data_layer_by_name("no_shadow")

	for cell in layer.get_used_cells():
		var data = layer.get_cell_tile_data(cell)
		if data == null:
			continue
		if has_no_shadow and data.get_custom_data("no_shadow"):
			continue

		var atlas = tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if atlas == null:
			continue

		var region = Rect2(atlas.get_tile_texture_region(layer.get_cell_atlas_coords(cell)))
		var origin = Vector2(data.texture_origin)
		var extra = Vector2.ZERO
		if has_offset:
			extra = data.get_custom_data("shadow_offset")

		var cell_pos = layer.map_to_local(cell)
		var foot = cell_pos - origin + Vector2(0, region.size.y / 2) + extra
		foot += shadow_shift
		foot.x += shadow_x_offset

		draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-lean, flat), foot))
		var dest = Rect2(-region.size.x / 2, -region.size.y, region.size.x, region.size.y)
		draw_texture_rect_region(atlas.texture, dest, region, shadow_color)
