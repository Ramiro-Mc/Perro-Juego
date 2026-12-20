extends Node2D
## Zona de granizo: mientras el perrito camina entre from_x y to_x, cae granizo sobre él.
## Solución (MOUSE): el cursor se vuelve una nube divina; mantenela arriba del perrito.

@export var from_x := 500.0
@export var to_x := 1100.0
## Cada cuántos segundos cae una piedra.
@export var interval := 0.6
@export var fall_time := 1.0
## Ancho de la nube (cuánto tapa).
@export var cloud_half_width := 42.0

var frozen := false
var rewind_props: Array[String] = ["frozen", "_stones", "_splashes", "_spawn_timer"]
var _stones: Array = []  # {"x": float, "t": float}
var _spawn_timer := 0.0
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
			var x: float = dog.global_position.x + dog.current_speed() * fall_time + randf_range(-14.0, 14.0)
			_stones.append({"x": x, "t": 0.0})
	var god := get_tree().get_first_node_in_group("god")
	for stone in _stones:
		stone["t"] += delta / fall_time
		var y := _stone_y(stone["t"])
		if god and god.cloud_covers(Vector2(stone["x"], y)):
			stone["t"] = 99.0
			_splashes.append({"x": stone["x"], "y": y, "age": 0.0})
		elif stone["t"] >= 1.0:
			if dog.is_alive() and absf(stone["x"] - dog.global_position.x) < 18.0:
				dog.die()
			_splashes.append({"x": stone["x"], "y": global_position.y, "age": 0.0})
			stone["t"] = 99.0
	_stones = _stones.filter(func(s): return s["t"] < 2.0)
	for splash in _splashes:
		splash["age"] += delta
	_splashes = _splashes.filter(func(s): return s["age"] < 0.3)
	queue_redraw()


func _stone_y(t: float) -> float:
	return global_position.y - 220.0 * (1.0 - t)


func _draw() -> void:
	if is_active():
		# lluvia de fondo
		var dog := get_tree().get_first_node_in_group("dog")
		var cx: float = to_local(dog.global_position).x
		var ms := Time.get_ticks_msec() / 1000.0
		for i in 40:
			var x := cx - 220.0 + fmod(i * 37.0 + ms * 30.0, 440.0)
			var y := -220.0 + fmod(i * 53.0 + ms * 400.0, 220.0)
			draw_line(Vector2(x, y), Vector2(x - 3, y + 10), Color(0.8, 0.85, 1.0, 0.35), 1.0)
	for stone in _stones:
		var p := to_local(Vector2(stone["x"], _stone_y(stone["t"])))
		draw_circle(p, 4.0, Color(0.9, 0.95, 1.0))
		draw_set_transform(Vector2(p.x, 0), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 3.0 + 6.0 * stone["t"], Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for splash in _splashes:
		var p := to_local(Vector2(splash["x"], splash["y"]))
		draw_arc(p, 4.0 + splash["age"] * 30.0, PI, TAU, 10, Color(0.9, 0.95, 1.0, 1.0 - splash["age"] / 0.3), 1.5)
