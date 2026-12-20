extends Node2D
## Zona de granizo: mientras el perrito camina entre from_x y to_x, cae granizo lento en toda la pantalla.
## Algunas piedras le van a pegar al perrito y otras pasan de largo: cada una tiene su sombra en el piso
## que marca dónde cae. Solución (MOUSE): hacé clic en las piedras que le van a pegar para deshacerlas.

@export var from_x := 500.0
@export var to_x := 1100.0
## Cada cuántos segundos cae una piedra.
@export var interval := 0.28
## Segundos que tarda una piedra en caer (más = más tiempo para reaccionar).
@export var fall_time := 2.4
## Una de cada tantas piedras va justo adonde va a estar el perrito (las demás caen en cualquier lado).
@export var aim_every := 3
## Desde qué altura caen.
@export var height := 200.0
## Qué tan cerca de la piedra hay que hacer clic.
@export var click_radius := 20.0

var frozen := false
var rewind_props: Array[String] = ["frozen", "_stones", "_splashes", "_spawn_timer", "_count"]
var _stones: Array = []  # {"x": float, "t": float}
var _spawn_timer := 0.0
var _count := 0
var _splashes: Array = []  # {"x": float, "age": float}


func _ready() -> void:
	add_to_group("hazards")
	add_to_group("hail_zones")
	add_to_group("rewindable")
	z_index = 20


func set_frozen(value: bool) -> void:
	frozen = value


func is_active() -> bool:
	var dog := get_tree().get_first_node_in_group("dog")
	return dog != null and dog.is_alive() and dog.global_position.x >= from_x and dog.global_position.x <= to_x


## true mientras está activa o todavía quedan piedras cayendo.
func is_raining() -> bool:
	return is_active() or not _stones.is_empty()


func _physics_process(delta: float) -> void:
	var dog := get_tree().get_first_node_in_group("dog")
	if dog == null or frozen:
		queue_redraw()
		return
	if is_active():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = interval
			_count += 1
			var x: float
			if _count % aim_every == 0:
				x = dog.global_position.x + dog.current_speed() * fall_time + randf_range(-6.0, 6.0)
			else:
				# en cualquier lado de la pantalla (que se ve desde un poco antes hasta bastante después del perrito)
				x = dog.global_position.x + randf_range(-170.0, 240.0)
			_stones.append({"x": x, "t": 0.0})
	var god := get_tree().get_first_node_in_group("god")
	for stone in _stones:
		stone["t"] += delta / fall_time
		if stone["t"] >= 1.0:
			if dog.is_alive() and absf(stone["x"] - dog.global_position.x) < 16.0:
				dog.die()
			get_tree().call_group("hail_targets", "hit_by_hail", stone["x"])
			_splashes.append({"x": stone["x"], "y": global_position.y, "age": 0.0})
			stone["t"] = 99.0
	_stones = _stones.filter(func(s): return s["t"] < 2.0)
	for splash in _splashes:
		splash["age"] += delta
	_splashes = _splashes.filter(func(s): return s["age"] < 0.3)
	queue_redraw()


## Clic del dios: deshace la piedra más cercana al cursor. Devuelve true si le acertó a alguna.
func zap(world_pos: Vector2) -> bool:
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
	if best < 0:
		return false
	var hit: Dictionary = _stones[best]
	_splashes.append({"x": hit["x"], "y": _stone_y(hit["t"]), "age": 0.0})
	hit["t"] = 99.0
	return true


func stone_position(stone: Dictionary) -> Vector2:
	return Vector2(stone["x"], _stone_y(stone["t"]))


## La piedra que le va a pegar al perrito más pronto (o null).
func dangerous_stone(dog: Node2D):
	var best = null
	for stone in _stones:
		if stone["t"] >= 1.0:
			continue
		var speed: float = dog.current_speed() if dog.is_walking() else 0.0
		var landing_dog_x: float = dog.global_position.x + speed * (1.0 - stone["t"]) * fall_time
		if absf(stone["x"] - landing_dog_x) < 22.0 and (best == null or stone["t"] > best["t"]):
			best = stone
	return best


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
		for i in 40:
			var x := cx - 220.0 + fmod(i * 37.0 + ms * 30.0, 440.0)
			var y := -height + fmod(i * 53.0 + ms * 400.0, height)
			draw_line(Vector2(x, y), Vector2(x - 3, y + 10), Color(0.8, 0.85, 1.0, 0.35), 1.0)
	for stone in _stones:
		var p := to_local(Vector2(stone["x"], _stone_y(stone["t"])))
		draw_circle(p, 4.5, Color(0.9, 0.95, 1.0))
		draw_circle(p, 4.5, Color(0.5, 0.6, 0.8), false, 1.0)
		# sombra en el piso: marca dónde cae (se oscurece a medida que baja)
		draw_set_transform(Vector2(p.x, 0), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 3.0 + 7.0 * stone["t"], Color(0, 0, 0, 0.15 + 0.3 * stone["t"]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for splash in _splashes:
		var p := to_local(Vector2(splash["x"], splash["y"]))
		draw_arc(p, 4.0 + splash["age"] * 30.0, PI, TAU, 10, Color(0.9, 0.95, 1.0, 1.0 - splash["age"] / 0.3), 1.5)
