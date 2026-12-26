extends Node2D
## Zona de granizo: mientras el perrito camina entre from_x y to_x, cae granizo lento en toda la pantalla.
## Algunas piedras le van a pegar al perrito y otras pasan de largo: cada una tiene su sombra en el piso
## que marca dónde cae. Todas se ven iguales: darse cuenta de cuál le va a pegar es el juego.
## Solución (MOUSE): hacé clic en las piedras que le van a pegar para deshacerlas.

## Largo del tramo con granizo, desde la posición del nodo hacia la derecha.
@export var width := 600.0
## Salen de la posición en el editor y de width.
var from_x := 500.0
var to_x := 1100.0
## Cada cuántos segundos cae una piedra.
@export var interval := 0.28
## Segundos que tarda una piedra en caer (más = más tiempo para reaccionar).
@export var fall_time := 3.0
## Una de cada tantas piedras va justo adonde va a estar el perrito (las demás caen en cualquier lado).
@export var aim_every := 3
## Desde qué altura caen, como mínimo: si queda a la vista, sube hasta arriba del borde de la pantalla.
@export var height := 270.0
## Qué tan cerca de la piedra hay que hacer clic.
@export var click_radius := 28.0
## La enseñanza espera a que la piedra haya bajado esta parte de la caída (0 = arriba, 1 = el piso), así ya se ve bien.
@export_range(0.0, 0.7) var tutorial_at := 0.4

var rewind_props: Array[String] = ["_stones", "_splashes", "_spawn_timer", "_count"]
## Al romperse el paraguas: hasta cuántos segundos de caída y a qué distancia limpia las piedras.
const CLEAR_TIME := 2.0
const CLEAR_WIDTH := 100.0
const STONE := preload("res://art/objetos/granizo.png")
const PIECES := [preload("res://art/objetos/granizo_pedazo_1.png"), preload("res://art/objetos/granizo_pedazo_2.png"), preload("res://art/objetos/granizo_pedazo_3.png"), preload("res://art/objetos/granizo_pedazo_4.png")]
const STONE_SCALE := 0.2375
const UMBRELLA := preload("res://scripts/umbrella.gd")
var _umbrella: Node2D
var _stones: Array = []  # {"x": float, "t": float}
var _spawn_timer := 0.0
var _count := 0
var _splashes: Array = []  # {"x": float, "age": float}


func _ready() -> void:
	add_to_group("hazards")
	add_to_group("hail_zones")
	add_to_group("rewindable")
	z_index = 20
	_umbrella = UMBRELLA.new()
	_umbrella.zone = self
	add_child(_umbrella)


## La llama el nivel al empezar. La altura en el editor no importa.
func place_from_editor(floor_y: float) -> void:
	from_x = position.x
	to_x = from_x + width
	position = Vector2(0, floor_y)


func is_active() -> bool:
	var dog := get_tree().get_first_node_in_group("dog")
	return dog != null and dog.is_alive() and dog.global_position.x >= from_x and dog.global_position.x <= to_x


## true mientras está activa o todavía quedan piedras cayendo.
func is_raining() -> bool:
	return is_active() or not _stones.is_empty()


## La llama el nivel al volver a una banderita: las piedras que ya estaban cayendo se van.
func clear_for_retry(_dog: Node2D) -> void:
	_stones.clear()


func _physics_process(delta: float) -> void:
	var dog := get_tree().get_first_node_in_group("dog")
	if dog == null:
		queue_redraw()
		return
	if is_active():
		if _stones.is_empty():
			height = maxf(height, _height_above_screen())
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = interval
			_count += 1
			var x: float
			if _count % aim_every == 0:
				x = dog.predict_x(_time_to_back(0.0, dog)) + randf_range(-6.0, 6.0)
			else:
				# en cualquier lado de la pantalla (que se ve desde un poco antes hasta bastante después del perrito)
				x = dog.global_position.x + randf_range(-250.0, 330.0)
			_stones.append({"x": x, "t": 0.0})
	var god := get_tree().get_first_node_in_group("god")
	for stone in _stones:
		var old_height: float = height * (1.0 - stone["t"])
		stone["t"] += delta / fall_time
		if _umbrella.blocks(stone["x"], global_position.y - old_height, _stone_y(stone["t"])):
			_splashes.append({"x": stone["x"], "y": _stone_y(stone["t"]), "age": 0.0})
			stone["t"] = 99.0
		elif dog.hit_from_above(stone["x"], old_height, height * (1.0 - stone["t"])):
			# le pegó en el lomo: la piedra se rompe ahí mismo, así se ve qué lo lastimó
			_splashes.append({"x": stone["x"], "y": _stone_y(stone["t"]), "age": 0.0})
			stone["t"] = 99.0
			if _umbrella.protects():
				_umbrella.take_hit()  # entró por el borde de la tela mientras el perrito avanzaba
			else:
				dog.die()
		elif stone["t"] >= 1.0:
			_splashes.append({"x": stone["x"], "y": global_position.y, "age": 0.0})
			stone["t"] = 99.0
	_stones = _stones.filter(func(s): return s["t"] < 2.0)
	for splash in _splashes:
		splash["age"] += delta
	_splashes = _splashes.filter(func(s): return s["age"] < 0.3)
	queue_redraw()


## Altura sobre el piso a la que una piedra queda justo afuera de la pantalla, arriba.
func _height_above_screen() -> float:
	var screen_top := (get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO).y
	return global_position.y - screen_top + 8.0


## Clic del dios: deshace la piedra más cercana al cursor. Devuelve true si le acertó a alguna.
func zap(world_pos: Vector2) -> bool:
	var best := stone_at(world_pos)
	if best < 0:
		return false
	var hit: Dictionary = _stones[best]
	_splashes.append({"x": hit["x"], "y": _stone_y(hit["t"]), "age": 0.0})
	hit["t"] = 99.0
	return true


## La piedra que rompería un clic acá (-1 si ninguna).
func stone_at(world_pos: Vector2) -> int:
	var best := -1
	var best_distance := click_radius
	for i in _stones.size():
		var stone: Dictionary = _stones[i]
		if stone["t"] >= 1.0:
			continue
		var distance := world_pos.distance_to(stone_position(stone))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## Al romperse, el paraguas se lleva las piedras que tenía justo encima:
## no habría tiempo de deshacerlas.
func clear_above(x: float) -> void:
	for stone in _stones:
		if stone["t"] < 1.0 and (1.0 - stone["t"]) * fall_time < CLEAR_TIME and absf(stone["x"] - x) < CLEAR_WIDTH:
			_splashes.append({"x": stone["x"], "y": _stone_y(stone["t"]), "age": 0.0})
			stone["t"] = 99.0


func stone_position(stone: Dictionary) -> Vector2:
	return Vector2(stone["x"], _stone_y(stone["t"]))


## La piedra que le va a pegar al perrito más pronto (o null).
func dangerous_stone(dog: Node2D):
	var best = null
	for stone in _stones:
		if stone["t"] >= 1.0:
			continue
		if _will_hit(stone, dog) and (best == null or stone["t"] > best["t"]):
			best = stone
	return best


## true si ya hay una piedra peligrosa bastante abajo como para señalarla en la enseñanza.
func ready_to_teach(dog: Node2D) -> bool:
	var stone = dangerous_stone(dog)
	return stone != null and stone["t"] >= tutorial_at


## Segundos que le faltan a una piedra (que va por t) para llegar a la altura del lomo del perrito.
func _time_to_back(t: float, dog: Node2D) -> float:
	return (1.0 - dog.BACK_HEIGHT / height - t) * fall_time


## true si, como camina ahora, esta piedra le va a pegar al perrito (con un poquito de margen).
func _will_hit(stone: Dictionary, dog: Node2D) -> bool:
	var left := _time_to_back(stone["t"], dog)
	var offset: float = stone["x"] - dog.predict_x(left)
	return left > 0.0 and absf(offset) < dog.BODY_HALF + 3.0 and not _umbrella.protects()


## Las piedras que todavía están cayendo (para el bot de prueba).
func falling_stones() -> Array:
	return _stones.filter(func(s): return s["t"] < 1.0)


func _stone_y(t: float) -> float:
	return global_position.y - height * (1.0 - t)


func _draw() -> void:
	if is_active():
		# lluvia de fondo
		var dog := get_tree().get_first_node_in_group("dog")
		var cx: float = to_local(dog.global_position).x
		var ms := Time.get_ticks_msec() / 1000.0
		for i in 64:
			var x := cx - 330.0 + fmod(i * 37.0 + ms * 30.0, 720.0)
			var y := -height + fmod(i * 53.0 + ms * 400.0, height)
			draw_line(Vector2(x, y), Vector2(x - 3, y + 10), Color(0.8, 0.85, 1.0, 0.35), 1.0)
	for stone in _stones:
		var p := to_local(Vector2(stone["x"], _stone_y(stone["t"])))
		# sombra en el piso: marca dónde cae (se oscurece a medida que baja)
		draw_set_transform(Vector2(p.x, 0), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 3.0 + 7.0 * stone["t"], Color(0, 0, 0, 0.15 + 0.3 * stone["t"]))
		# cada piedra cae girando un poco, para su lado
		draw_set_transform(p, stone["x"] + stone["t"] * (3.0 if int(stone["x"]) % 2 == 0 else -3.0), Vector2.ONE * STONE_SCALE)
		draw_texture(STONE, -STONE.get_size() / 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for splash in _splashes:
		var p := to_local(Vector2(splash["x"], splash["y"]))
		var k: float = splash["age"] / 0.3
		for i in PIECES.size():  # los pedacitos saltan hacia los costados y se desvanecen
			var side := (i - 1.5) / 1.5
			draw_set_transform(p + Vector2(side * (4.0 + 15.0 * k), -14.0 * k * (1.4 - absf(side)) + 12.0 * k * k), side * k * 2.0, Vector2.ONE * STONE_SCALE)
			draw_texture(PIECES[i], -PIECES[i].get_size() / 2.0, Color(1, 1, 1, 1.0 - k * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
