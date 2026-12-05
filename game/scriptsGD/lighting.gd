class_name Lighting extends Node2D

# Lumière et ombres de la map. À mettre en ENFANT de la TileMap.
#
#  - CYCLE : 5 min de jour puis 2 min de nuit, en boucle (réglable).
#           Aube et crépuscule orangés, le soleil se déplace : ombres longues
#           et penchées le matin, courtes à midi, penchées de l'autre côté le soir.
#  - JOUR : chaque objet de la TileMap a une ombre portée inclinée
#           (silhouette du sprite + shader drop_shadow.gdshader).
#           Les nœuds du groupe "cast_shadow" (joueur, grilles, items...) aussi :
#           leur ombre les suit et suit leur animation.
#  - NUIT : la map s'assombrit (CanvasModulate), les poteaux lumineux et les
#           bougies (voir light_tiles) s'allument et projettent de vraies
#           ombres derrière les objets (LightOccluder2D).
#
# Tout est généré au lancement à partir des pixels des tiles :
# pas besoin de dessiner des polygones d'occlusion ni de placer les lumières.
# Maintenir "fast_time" (N) pour accélérer le temps. L'heure est gardée quand
# on change de scène (porte), grâce à la variable static _shared_time.

signal day_started
signal night_started

const DROP_SHADOW_SHADER := preload("res://shaders/drop_shadow.gdshader")

@export_group("Cycle jour / nuit")
## Durée du jour en secondes (aube et crépuscule compris)
@export var day_duration := 300.0
## Durée de la nuit en secondes
@export var night_duration := 120.0
## Durée de l'aube et du crépuscule (au début et à la fin du jour)
@export var twilight_duration := 25.0
## Où commence le cycle au lancement : 0 = lever du soleil, 0.5 = midi, 1 = coucher
@export_range(0.0, 1.0) var start_day_progress := 0.15
## Vitesse du temps quand on maintient la touche "fast_time" (N)
@export var fast_time_multiplier := 20.0
@export var twilight_color := Color(1.0, 0.62, 0.42)

@export_group("Tiles concernées")
## Noms des layers de la TileMap qui projettent des ombres
@export var shadow_layers: PackedStringArray = ["ObjectOnGround"]
## La nuit, seules les tiles avec une collision (maisons, arbres, rochers...) bloquent la lumière.
## Sinon chaque fleur ferait une longue ombre.
@export var night_occluders_only_solid := true
## Sources du TileSet sans ombre portée de jour (ex : [3] pour ignorer les Maple Tree)
@export var no_drop_shadow_sources: Array[int] = []

## false à l'intérieur des maisons : pas de soleil, donc pas d'ombres portées
@export var drop_shadows := true

@export_group("Ombre portée (jour)")
@export var shadow_color := Color(0.05, 0.05, 0.15, 0.45)
## Inclinaison max de l'ombre (matin : penche à gauche, soir : à droite)
@export_range(0, 80) var sun_max_skew_deg := 55.0
## Longueur de l'ombre à midi (1 = aussi haute que l'objet)
@export_range(0.0, 1.5) var noon_shadow_length := 0.35
## Longueur de l'ombre au lever / coucher du soleil
@export_range(0.0, 1.5) var low_sun_shadow_length := 0.9
@export_range(0.0, 3.0) var shadow_softness := 1.0

@export_group("Nuit")
@export var night_color := Color(0.18, 0.2, 0.35)
## Si les objets deviennent noirs quand la lumière est DEVANT eux, inverse cette valeur
@export var occluder_cull: OccluderPolygon2D.CullMode = OccluderPolygon2D.CULL_CLOCKWISE

@export_group("Lumières (nuit)")
## Tiles qui émettent de la lumière : (id de la source dans le TileSet, x, y dans l'atlas).
## Main : (8, 4, 0) = poteau lumineux. Maison : (3, 1, 6) = bougie.
@export var light_tiles: Array[Vector3i] = [Vector3i(8, 4, 0)]
@export var light_color := Color(1.0, 0.8, 0.5)
@export var light_energy := 1.1
@export var light_radius := 80.0
@export var light_shadows := true
## Flou des ombres des lumières : plus c'est grand, plus le bord est doux
## (et il s'élargit en s'éloignant de l'objet, comme une vraie ombre)
@export_range(0.0, 20.0) var light_shadow_softness := 8.0
## Opacité des ombres des lumières : < 1 laisse passer un peu de lumière
## derrière les objets (lumière qui rebondit sur le décor)
@export_range(0.0, 1.0) var light_shadow_opacity := 0.65

# Temps écoulé dans le cycle (secondes), partagé entre toutes les scènes :
# l'heure continue quand on passe une porte
static var _shared_time = null

var time := 0.0             # 0 = lever du soleil ; day_duration = coucher
var is_night := false
var daylight := 1.0         # 0 = nuit noire, 1 = plein jour
var _shadow_skew := 0.0     # inclinaison actuelle des ombres (radians)
var _shadow_length := 0.5   # longueur actuelle des ombres
var _tile_shadows: Array[Sprite2D] = []

var map: TileMap
var canvas_modulate: CanvasModulate
var shadow_group: CanvasGroup
var shadow_material: ShaderMaterial
var occluders: Node2D
var lights: Array[PointLight2D] = []

var light_strength := 0.0  # 0 = éteintes, 1 = allumées
var _tile_cache := {}         # une seule analyse des pixels par type de tile
var _node_shadows := {}       # id du nœud -> { "sprite": son sprite, "shadow": son ombre }

const CAST_SHADOW_GROUP := "cast_shadow"

func _ready() -> void:
	map = get_parent() as TileMap
	if map == null:
		push_error("Lighting doit être un enfant de la TileMap")
		return
	# Y très négatif = "en premier" dans le tri par Y de la Map.
	# Sans effet sur les positions : tout est converti en coordonnées globales.
	position = Vector2(0, -100000)
	add_to_group("lighting")  # les LightPoint le trouvent pour savoir s'il fait nuit
	time = _shared_time if _shared_time != null else start_day_progress * day_duration
	_build_nodes()
	_update_sky()
	_build_tiles()

func _process(delta: float) -> void:
	var speed := fast_time_multiplier if Input.is_action_pressed("fast_time") else 1.0
	set_time(time + delta * speed)

	if drop_shadows:
		_update_node_shadows()
	# Légère vibration de chaque flamme, décalée pour qu'elles ne battent pas ensemble
	var t := Time.get_ticks_msec() / 1000.0
	for i in lights.size():
		var phase := i * 2.39
		var flicker := 1.0 + 0.05 * sin(t * 7.0 + phase) + 0.03 * sin(t * 13.0 + phase * 1.7)
		lights[i].energy = light_energy * light_strength * flicker
		lights[i].enabled = light_strength > 0.01

# --- Jour / nuit -------------------------------------------------------------

func cycle_duration() -> float:
	return day_duration + night_duration

# Change l'heure (en secondes depuis le lever du soleil) et met tout à jour.
func set_time(value: float) -> void:
	time = fposmod(value, cycle_duration())
	_shared_time = time
	_update_sky()

func _update_sky() -> void:
	var was_night := is_night
	is_night = time >= day_duration

	# Lumière du jour : monte pendant l'aube, descend pendant le crépuscule
	daylight = 0.0
	if not is_night:
		daylight = smoothstep(0.0, twilight_duration, time) \
			* (1.0 - smoothstep(day_duration - twilight_duration, day_duration, time))

	# Couleur ambiante : nuit -> orangé (aube/crépuscule) -> blanc (jour)
	var twilight := 4.0 * daylight * (1.0 - daylight)  # max quand daylight = 0.5
	canvas_modulate.color = night_color.lerp(Color.WHITE, daylight).lerp(twilight_color, twilight * 0.55)

	# Les lampes s'allument un peu avant la nuit noire
	light_strength = 1.0 - smoothstep(0.25, 0.75, daylight)
	shadow_material.set_shader_parameter("strength", daylight)

	# Course du soleil : 0 = lever (à droite), 1 = coucher (à gauche)
	var sun := clampf(time / day_duration, 0.0, 1.0)
	var low := pow(absf(sun * 2.0 - 1.0), 2.0)  # 0 à midi, 1 au lever/coucher
	var skew := deg_to_rad(lerpf(-sun_max_skew_deg, sun_max_skew_deg, sun))
	var length := lerpf(noon_shadow_length, low_sun_shadow_length, low)
	if absf(skew - _shadow_skew) > 0.002 or absf(length - _shadow_length) > 0.002:
		_shadow_skew = skew
		_shadow_length = length
		for sprite in _tile_shadows:
			sprite.skew = skew
			sprite.scale.y = length

	if is_night != was_night:
		if is_night:
			night_started.emit()
		else:
			day_started.emit()

# --- Construction ------------------------------------------------------------

func _build_nodes() -> void:
	canvas_modulate = CanvasModulate.new()
	add_child(canvas_modulate)

	occluders = Node2D.new()
	occluders.name = "Occluders"
	add_child(occluders)

	shadow_material = ShaderMaterial.new()
	shadow_material.shader = DROP_SHADOW_SHADER
	shadow_material.set_shader_parameter("shadow_color", shadow_color)
	shadow_material.set_shader_parameter("softness", shadow_softness)

	shadow_group = CanvasGroup.new()
	shadow_group.name = "DropShadows"
	shadow_group.material = shadow_material
	# Même z que les objets (2) pour passer AU-DESSUS des collines (z 1).
	# Comme la Map trie ses enfants par Y (y-sort), Lighting est placé tout en
	# haut (voir _ready) : les ombres sont donc dessinées avant tous les objets.
	shadow_group.z_index = 2
	add_child(shadow_group)

func _build_tiles() -> void:
	var tile_set := map.tile_set
	var has_physics := tile_set.get_physics_layers_count() > 0

	for layer in map.get_layers_count():
		var casts_shadows := map.get_layer_name(layer) in shadow_layers
		for cell in map.get_used_cells(layer):
			var data := map.get_cell_tile_data(layer, cell)
			if data == null:
				continue
			var solid := has_physics and data.get_collision_polygons_count(0) > 0
			var source_id := map.get_cell_source_id(layer, cell)
			var atlas := tile_set.get_source(source_id) as TileSetAtlasSource
			if atlas == null:
				continue
			var coords := map.get_cell_atlas_coords(layer, cell)
			var is_light := Vector3i(source_id, coords.x, coords.y) in light_tiles
			if not is_light and not casts_shadows:
				continue
			var info := _tile_info(atlas, source_id, coords)
			if info.is_empty():
				continue

			# Coin haut-gauche du sprite : la TileMap dessine la tile centrée sur sa cellule
			var region: Rect2i = info.region
			var top_left := map.map_to_local(cell) - Vector2(region.size) / 2.0 - Vector2(data.texture_origin)
			top_left = to_local(map.to_global(top_left))

			if is_light:
				_add_light(info, top_left)
			if not casts_shadows:
				continue
			# Une lampe ne bloque pas sa propre lumière (sinon elle serait dans le noir)
			if not is_light and (solid or not night_occluders_only_solid):
				_add_occluders(info, top_left)
			# z_index négatif = décor plat dessiné SOUS le sol (souche, terre...) :
			# l'ombre passerait par-dessus, donc pas d'ombre pour eux.
			if drop_shadows and data.z_index >= 0 and not source_id in no_drop_shadow_sources:
				_add_drop_shadow(info, top_left, _ground_line(info, data, solid))

# Ligne (en pixels dans l'image de la tile) où l'objet touche le sol.
# Avec une collision : le bas du polygone de collision = le bas des murs.
# (Le bas de l'image ne marche pas : pour une maison c'est la marche devant
#  la porte, et l'ombre des murs dépassait SOUS la maison.)
func _ground_line(info: Dictionary, data: TileData, solid: bool) -> float:
	if not solid:
		return info.base_y
	var region: Rect2i = info.region
	var bottom := -INF
	for i in data.get_collision_polygons_count(0):
		for point in data.get_collision_polygon_points(0, i):
			bottom = max(bottom, point.y)
	# Les polygones sont centrés sur la tile, l'image commence en haut à gauche
	return clampf(bottom + region.size.y / 2.0 + data.texture_origin.y, 0.0, region.size.y)

# Analyse les pixels d'une tile une seule fois : silhouette + ligne du sol.
func _tile_info(atlas: TileSetAtlasSource, source_id: int, coords: Vector2i) -> Dictionary:
	var key := Vector3i(source_id, coords.x, coords.y)
	if _tile_cache.has(key):
		return _tile_cache[key]

	var info := {}
	var region := atlas.get_tile_texture_region(coords)
	var image := atlas.texture.get_image()
	if image != null:
		if image.is_compressed():
			image.decompress()
		image = image.get_region(region)
		var used := image.get_used_rect()  # zone des pixels non transparents
		if used.has_area():
			var bitmap := BitMap.new()
			bitmap.create_from_image_alpha(image, 0.5)
			var polygons: Array[OccluderPolygon2D] = []
			for poly in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO, image.get_size()), 1.5):
				if poly.size() < 3:
					continue
				var points: PackedVector2Array = poly.duplicate()
				if not Geometry2D.is_polygon_clockwise(points):
					points.reverse()  # même sens partout pour que occluder_cull marche
				var occ_poly := OccluderPolygon2D.new()
				occ_poly.polygon = points
				occ_poly.cull_mode = occluder_cull
				polygons.append(occ_poly)

			var texture := AtlasTexture.new()
			texture.atlas = atlas.texture
			texture.region = Rect2(region)

			info = {
				"region": region,
				"polygons": polygons,
				"texture": texture,
				"base_y": used.end.y,  # le bas de l'objet = là où il touche le sol
				"glow": _find_glow(image, used),  # là où est la flamme / l'ampoule
			}
	_tile_cache[key] = info
	return info

func _add_occluders(info: Dictionary, top_left: Vector2) -> void:
	for occ_poly in info.polygons:
		var occ := LightOccluder2D.new()
		occ.occluder = occ_poly
		occ.position = top_left
		occluders.add_child(occ)

func _add_drop_shadow(info: Dictionary, top_left: Vector2, base_y: float) -> void:
	# Copie du sprite, "collée" au sol par sa base, écrasée et inclinée.
	# Le shader du CanvasGroup la repeint ensuite en couleur d'ombre.
	var sprite := Sprite2D.new()
	sprite.texture = info.texture
	sprite.centered = false
	sprite.offset = Vector2(0, -base_y)               # l'origine du sprite = sa base
	sprite.position = top_left + Vector2(0, base_y)
	sprite.skew = _shadow_skew
	sprite.scale = Vector2(1, _shadow_length)
	shadow_group.add_child(sprite)
	_tile_shadows.append(sprite)

# --- Ombres des nœuds qui bougent (groupe "cast_shadow") ---------------------

func _update_node_shadows() -> void:
	var alive := {}
	for node in get_tree().get_nodes_in_group(CAST_SHADOW_GROUP):
		var id := node.get_instance_id()
		var entry: Dictionary = _node_shadows.get(id, {})
		if entry.is_empty():
			var source := _find_sprite(node)
			if source == null:
				continue
			var shadow := Sprite2D.new()
			shadow_group.add_child(shadow)
			entry = {"sprite": source, "shadow": shadow}
			_node_shadows[id] = entry
		if not is_instance_valid(entry.sprite):
			continue
		alive[id] = true
		_sync_shadow(entry.shadow, entry.sprite)

	# Nœud supprimé (item ramassé...) ou retiré du groupe -> on enlève son ombre
	for id in _node_shadows.keys():
		if not alive.has(id):
			_node_shadows[id].shadow.queue_free()
			_node_shadows.erase(id)

# Le nœud lui-même s'il est un sprite, sinon son premier enfant sprite.
func _find_sprite(node: Node) -> Node2D:
	if node is Sprite2D or node is AnimatedSprite2D:
		return node
	for child in node.get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			return child
	return null

# Recopie l'image actuelle du sprite dans son ombre, collée au sol sous lui.
func _sync_shadow(shadow: Sprite2D, source: Node2D) -> void:
	var rect: Rect2  # rectangle du sprite, dans ses coordonnées locales
	var offset: Vector2
	var anim := source as AnimatedSprite2D
	var sprite := source as Sprite2D
	if anim:
		var texture: Texture2D = null
		if anim.sprite_frames:
			texture = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
		if texture == null:
			shadow.visible = false
			return
		shadow.texture = texture
		shadow.region_enabled = false
		shadow.hframes = 1
		shadow.vframes = 1
		shadow.frame = 0
		shadow.centered = anim.centered
		shadow.flip_h = anim.flip_h
		shadow.flip_v = anim.flip_v
		offset = anim.offset
		var size := texture.get_size()
		rect = Rect2(offset - size / 2.0 if anim.centered else offset, size)
	else:
		shadow.texture = sprite.texture
		shadow.region_enabled = sprite.region_enabled
		shadow.region_rect = sprite.region_rect
		shadow.hframes = sprite.hframes
		shadow.vframes = sprite.vframes
		shadow.frame = sprite.frame
		shadow.centered = sprite.centered
		shadow.flip_h = sprite.flip_h
		shadow.flip_v = sprite.flip_v
		offset = sprite.offset
		rect = sprite.get_rect()

	shadow.visible = source.is_visible_in_tree()
	# Le bas du sprite devient l'origine de l'ombre (là où elle touche le sol)
	shadow.offset = offset - Vector2(0, rect.end.y)
	shadow.skew = _shadow_skew
	shadow.global_position = source.to_global(Vector2(0, rect.end.y))
	shadow.scale = Vector2(source.global_scale.x, source.global_scale.y * _shadow_length)

# Centre des pixels les plus clairs de la tile (la flamme de la bougie,
# la vitre du poteau). Si rien ne ressort, le centre de l'objet.
func _find_glow(image: Image, used: Rect2i) -> Vector2:
	var brightest := 0.0
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				brightest = max(brightest, c.get_luminance())
	var sum := Vector2.ZERO
	var count := 0
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c := image.get_pixel(x, y)
			if c.a > 0.5 and c.r >= c.b and c.get_luminance() >= brightest * 0.85:
				sum += Vector2(x + 0.5, y + 0.5)
				count += 1
	return sum / count if count > 0 else Vector2(used.get_center())

var _light_texture: GradientTexture2D

func _add_light(info: Dictionary, top_left: Vector2) -> void:
	if _light_texture == null:
		# Un rond blanc qui s'estompe vers les bords, partagé par toutes les lumières
		var gradient := Gradient.new()
		# Décroissance douce (proche d'une vraie lumière) : forte au centre,
		# puis s'éteint progressivement sans faire de cercle visible au bord
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color.BLACK)
		gradient.add_point(0.2, Color(0.7, 0.7, 0.7))
		gradient.add_point(0.5, Color(0.3, 0.3, 0.3))
		gradient.add_point(0.8, Color(0.08, 0.08, 0.08))
		_light_texture = GradientTexture2D.new()
		_light_texture.gradient = gradient
		_light_texture.fill = GradientTexture2D.FILL_RADIAL
		_light_texture.fill_from = Vector2(0.5, 0.5)
		_light_texture.fill_to = Vector2(0.5, 0.0)
		_light_texture.width = 256
		_light_texture.height = 256

	var light := PointLight2D.new()
	light.texture = _light_texture
	light.texture_scale = light_radius * 2.0 / 256.0
	light.color = light_color
	light.energy = 0.0
	light.enabled = false
	light.shadow_enabled = light_shadows
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF13
	light.shadow_filter_smooth = light_shadow_softness
	light.shadow_color = Color(0, 0, 0, light_shadow_opacity)
	light.position = top_left + info.glow
	add_child(light)
	lights.append(light)
