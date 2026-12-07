extends Node2D

@export var layer: TileMapLayer
@export var day_progress = 0.25

@export var time = 0.0
@export var day_time = 300.0
@export var night_time = 100.0
@export_range(1.0, 15.0) var speed_time = 5

@export var max_angle: float = 0.2   # inclinaison maximale
@export var flat: float = 0.4    # aplatissement (0 = collee au sol)
@export var foot_offset: float = 16.0

@export var night_gradient: Gradient
@export var canva_module: CanvasModulate

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	time += delta * speed_time	# uniquement pour accelerer le temps en jeu
	time = fmod(time, day_time + night_time) # temps en jeu, time % day_time + night_time
	var total_time = day_time + night_time
	if time < day_time: # changement pour passer en "mode nuit"
		day_progress = time / day_time # temps restant avant le debut de la journée
	if canva_module and night_gradient:
		var cycle = time / total_time
		canva_module.color = night_gradient.sample(cycle)
	queue_redraw()

func _draw() -> void:
	if time >= day_time:
		return
	var fade_in = smoothstep(0.0, 0.1, day_progress)	# apparition sur les 10 % du début
	var fade_out = 1.0 - smoothstep(0.9, 1.0, day_progress)	# disparition sur les 10 % de la fin
	var alpha = 0.5 * fade_in * fade_out
	for cell in layer.get_used_cells():
		var position = layer.map_to_local(cell)	# position au centre de la tile
		var size = Vector2(layer.tile_set.tile_size)	# taille de la tile
		var id = layer.get_cell_source_id(cell)
		var atlas = layer.tile_set.get_source(id) as TileSetAtlasSource # recupe l'id de l'objet
		if atlas == null:
			continue
		var region = Rect2(atlas.get_tile_texture_region(layer.get_cell_atlas_coords(cell))) # la region/forme de l'objet
		var origin = Vector2(layer.get_cell_tile_data(cell).texture_origin) # position exacte de l'objet
		
		var dir = lerp(1, -1, day_progress) # savoir dans quelle direction aller, (1)droite/(-1)gauche
		var height = abs((day_progress - 0.5) * 2) # donne une intensite/fondu pour savoir si on ai proche du matin
		
		var lean = dir * height * max_angle	# angle de l'image selon "l'heure" de la journée
		
		var foot = position - origin + Vector2(0, region.size.y / 2) # positonne le rectangle au pied de l'objet
		if region.size.y > size.y * 3: # ajuste uniquement les image de plus de 3x16pixels en hauteur
			foot.y -= foot_offset
		
		draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-lean, flat), foot)) # deforme l'objet uniquement sur l'axe Y
		var dest = Rect2(-region.size.x / 2, -region.size.y, region.size.x, region.size.y)
		draw_texture_rect_region(atlas.texture, dest, region, Color(0.0, 0.0, 0.0, alpha))
		# draw_rect(Rect2(position - size / 2, size), Color(1, 0, 0, 0.5))
	
