extends Node2D
## Fondo del nivel. scenery: "parque", "ciudad", "perrera" o "barrio".
## Si están los dibujos en res://art/escenarios/<scenery>/, usa los de esa carpeta (ver LAYERS),
## repetidos a lo largo del nivel y con profundidad. Si no están, dibuja un fondo provisorio por código.

const ART_FOLDER := "res://art/escenarios/"
## Los dibujos se hacen a 1920x1080 y el juego mide 640x360.
const ART_SCALE := 1.0 / 3.0
## Altura del nivel donde cae el borde de arriba del dibujo (así las patitas quedan en y 852 del dibujo).
const ART_TOP := 16.0
## Capas de atrás para adelante: [archivo, y del recorte en el dibujo, cuánto acompaña a la cámara].
## Con "carpeta/archivo" se reutiliza un dibujo de otro escenario (el barrio usa el piso del parque, y el parque las nubes del barrio).
const LAYERS := {
	"parque": [["cielo", 0.0, 0.1], ["barrio/nubes", 0.0, 0.2], ["lejos", 300.0, 0.6], ["piso", 420.0, 1.0]],
	"ciudad": [["cielo", 0.0, 0.05], ["nubes", 0.0, 0.15], ["lejos", 60.0, 0.45], ["edificios", 120.0, 0.85], ["piso", 760.0, 1.0]],
	"perrera": [["cielo", 0.0, 0.05], ["arboles", 90.0, 0.35], ["alambrado", 270.0, 0.6], ["jaulas", 280.0, 0.85], ["piso", 630.0, 1.0]],
	"barrio": [["cielo", 0.0, 0.05], ["nubes", 0.0, 0.15], ["parque/lejos", 300.0, 0.6], ["parque/piso", 420.0, 1.0], ["casitas", 390.0, 1.0]],
}
## Color de arriba y de abajo, por si la pantalla es más alta que el dibujo.
const EDGE_COLORS := {"parque": ["76d1ca", "9bb960"], "ciudad": ["2b2d52", "5f6485"], "perrera": ["2b2d52", "7b8388"], "barrio": ["ce997a", "aeac45"]}
## Luz del ambiente: tiñe todas las capas menos el cielo y las nubes (el barrio es al atardecer).
const LIGHT := {"barrio": Color(1.12, 0.93, 0.72)}
## Las nubes además se mueven solas (unidades por segundo).
const CLOUD_SPEED := -4.0

@export var length := 3000.0
@export var ground_y := 300.0
@export var scenery := "barrio"
## De noche (para la ciudad con tormenta).
@export var night := false


var _has_art := false
var _buildings: Sprite2D
## Mapa de las ventanas prendidas (ventanas.png, del mismo recorte que edificios.png). Lo usa la oscuridad.
var window_lights: Texture2D


func _ready() -> void:
	_has_art = LAYERS.has(scenery) and ResourceLoader.exists(_path(LAYERS[scenery][0][0]))
	if _has_art:
		for layer in LAYERS[scenery]:
			_add_layer(layer[0], layer[1], layer[2])
		var lights := ART_FOLDER + scenery + "/ventanas.png"
		if _buildings and ResourceLoader.exists(lights):
			window_lights = load(lights)
			add_to_group("window_lights")


## Dónde se ven los edificios en la pantalla (se repiten hacia los costados cada un ancho).
func window_lights_rect() -> Rect2:
	return _buildings.get_global_transform_with_canvas() * _buildings.get_rect()


func _path(file: String) -> String:
	return ART_FOLDER + (file if "/" in file else scenery + "/" + file) + ".png"


func _add_layer(file: String, art_y: float, follow: float) -> void:
	var path := _path(file)
	if not ResourceLoader.exists(path):
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = false
	sprite.scale = Vector2.ONE * ART_SCALE
	sprite.position.y = ART_TOP + art_y * ART_SCALE
	var parallax := Parallax2D.new()
	parallax.name = file.get_file().capitalize()
	if file != "cielo" and file != "nubes":
		parallax.modulate = LIGHT.get(scenery, Color.WHITE)
		if file == "casitas":  # un tinte más suave, para que no compitan con los huesitos y las amenazas
			parallax.modulate = parallax.modulate.lerp(Color.WHITE, 0.7)
	parallax.scroll_scale = Vector2(follow, 1.0)
	parallax.repeat_size = Vector2(sprite.texture.get_width() * ART_SCALE, 0.0)
	parallax.repeat_times = 3
	if file.get_file() == "nubes":
		parallax.autoscroll.x = CLOUD_SPEED
	if file == "edificios":
		_buildings = sprite
	parallax.add_child(sprite)
	add_child(parallax)


func _draw() -> void:
	if _has_art:  # color liso por si la pantalla es más alta que el dibujo
		var edges: Array = EDGE_COLORS.get(scenery, EDGE_COLORS["parque"])
		_sky(Color(edges[0]))
		draw_rect(Rect2(-400, ground_y, length + 800, 400), Color(edges[1]))
		return
	match scenery:
		"parque":
			_draw_park()
		"ciudad":
			_draw_city()
		"perrera":
			_draw_pound()
		_:
			_draw_neighborhood()


func _sky(color: Color) -> void:
	draw_rect(Rect2(-400, -400, length + 800, ground_y + 400), color)


func _ground(top: Color, bottom: Color, top_h := 22.0) -> void:
	draw_rect(Rect2(-400, ground_y - top_h, length + 800, top_h), top)
	draw_rect(Rect2(-400, ground_y, length + 800, 300), bottom)


func _draw_park() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_sky(Color("a8dcf5"))
	var x := -400.0
	while x < length + 400:  # lomas
		var r := rng.randf_range(120, 220)
		draw_circle(Vector2(x, ground_y - 30 + r * 0.6), r, Color("9cc97a"))
		x += r * 1.2
	x = -400.0
	while x < length + 400:  # árboles
		var h := rng.randf_range(70, 110)
		draw_rect(Rect2(x - 5, ground_y - 22 - h, 10, h), Color("7a5232"))
		draw_circle(Vector2(x, ground_y - 22 - h), rng.randf_range(26, 38), Color("4f9a4a"))
		draw_circle(Vector2(x - 18, ground_y - 12 - h), 20, Color("5aa852"))
		x += rng.randf_range(110, 200)
	_ground(Color("d9c38f"), Color("6fae55"))


func _draw_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_sky(Color("1c2233") if night else Color("b9cfe0"))
	var far := Color("2c3447") if night else Color("98a8ba")
	var x := -400.0
	while x < length + 400:
		var w := rng.randf_range(50, 90)
		var h := rng.randf_range(120, 220)
		draw_rect(Rect2(x, ground_y - 40 - h, w, h), far)
		x += w + rng.randf_range(0, 12)
	x = -400.0
	while x < length + 400:
		var w := rng.randf_range(80, 130)
		var h := rng.randf_range(140, 200)
		var base := ground_y - 22
		var wall := Color("c7b8a3").darkened(rng.randf_range(0, 0.25))
		if night:
			wall = wall.darkened(0.6)
		draw_rect(Rect2(x, base - h, w, h), wall)
		var wy := base - h + 14
		while wy < base - 40:  # ventanas
			var wx := x + 10
			while wx < x + w - 18:
				var window := Color("e9f2f7")
				if night:
					window = Color("f3d57a") if rng.randf() < 0.3 else Color("39405a")
				draw_rect(Rect2(wx, wy, 12, 14), window)
				wx += 22
			wy += 26
		draw_rect(Rect2(x + w / 2 - 12, base - 36, 24, 36), Color("5a4a3a").darkened(0.5 if night else 0.0))
		x += w + rng.randf_range(6, 30)
	if night:
		_ground(Color("5c5a55"), Color("26262e"))
	else:
		_ground(Color("bdb7ab"), Color("45454f"))
	var dash := -400.0
	while dash < length + 400:
		draw_rect(Rect2(dash, ground_y + 30, 30, 4), Color("f2e69a").darkened(0.4 if night else 0.0))
		dash += 60.0


func _draw_pound() -> void:
	_sky(Color("2a2a35"))
	var x := -400.0
	while x < length + 400:  # jaulas
		draw_rect(Rect2(x, ground_y - 140, 110, 118), Color("3a3a46"))
		var bx := x + 6
		while bx < x + 106:
			draw_rect(Rect2(bx, ground_y - 136, 3, 112), Color("6a6a78"))
			bx += 12
		draw_rect(Rect2(x, ground_y - 142, 110, 5), Color("6a6a78"))
		x += 140
	x = -300.0
	while x < length + 400:  # lamparitas
		draw_line(Vector2(x, -200), Vector2(x, ground_y - 190), Color("555"), 1.0)
		draw_circle(Vector2(x, ground_y - 186), 5, Color("f5e6a0"))
		x += 420
	_ground(Color("5b5b66"), Color("3b3b44"))


func _draw_neighborhood() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_sky(Color("ffd6a0"))  # atardecer
	var x := -400.0
	while x < length + 400:
		var w := rng.randf_range(90, 140)
		var h := rng.randf_range(70, 110)
		var c: Color = [Color("e8b98a"), Color("d98f7a"), Color("c9d6a3"), Color("f0d58c")][rng.randi() % 4]
		var base := ground_y - 22
		draw_rect(Rect2(x, base - h, w, h), c)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, base - h), Vector2(x + w / 2, base - h - 30), Vector2(x + w + 6, base - h)]), c.darkened(0.35))
		draw_rect(Rect2(x + w / 2 - 10, base - 34, 20, 34), c.darkened(0.45))
		draw_rect(Rect2(x + 12, base - h + 18, 22, 18), Color("fff1c0"))
		draw_rect(Rect2(x + w - 34, base - h + 18, 22, 18), Color("fff1c0"))
		draw_rect(Rect2(x + w + 4, base - 16, rng.randf_range(30, 60), 16), Color("5f9a4a"))  # cerco/arbusto
		x += w + rng.randf_range(40, 90)
	_ground(Color("d8cdb0"), Color("4a4a55"))
	var dash := -400.0
	while dash < length + 400:
		draw_rect(Rect2(dash, ground_y + 30, 30, 4), Color("f2e69a"))
		dash += 60.0
