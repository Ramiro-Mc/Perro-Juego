extends Threat
## Algo que cae desde arriba (piña, rama, maceta, balde). Se avisa con una sombra que crece.
## Solución (MOUSE): agarrarlo en el aire con clic sostenido y soltarlo lejos del perrito.
## Si lo soltás cerca del perrito, vuelve a caer. También sirve sentar al perrito o congelar.

## "pina", "rama", "maceta" o "balde"
@export var kind := "pina"
## Segundos que tarda en caer.
@export var fall_time := 1.9
## Desde qué altura cae (píxeles sobre el piso).
@export var height := 150.0
## Corre el punto donde cae (0 = justo donde va a estar el perrito).
@export var land_offset := 0.0

enum State { FALLING, HELD, THROWN, LANDED }
var state := State.FALLING
var _t := 0.0  # 0 = arriba, 1 = en el piso
var _velocity := Vector2.ZERO
var _air_offset := Vector2.ZERO  # posición del objeto respecto del nodo (el nodo queda en el piso)


func _init() -> void:
	rewind_props.append_array(["state", "_t", "_velocity", "_air_offset"])


func _ready() -> void:
	super()
	side = "mouse"
	pushable = false


func _on_activate(dog: Node2D) -> void:
	global_position = Vector2(dog.global_position.x + dog.current_speed() * fall_time + land_offset, dog.global_position.y)
	_t = 0.0
	GameManager.play_sound("falling")


func _dangerous_now() -> bool:
	return false


func _update(delta: float) -> void:
	match state:
		State.FALLING:
			_t += delta / fall_time
			_air_offset = Vector2(0, -height * (1.0 - _t * _t))
			if _t >= 1.0:
				_land()
		State.THROWN:
			_velocity.y += 600.0 * delta
			_air_offset += _velocity * delta
			if _air_offset.y > 120.0:
				retire()


func _land() -> void:
	state = State.LANDED
	_air_offset = Vector2.ZERO
	GameManager.play_sound("crash")
	var dog := get_dog()
	if dog and dog.is_alive() and absf(dog.global_position.x - global_position.x) < 24.0:
		dog.die()


## Para el mouse
func can_grab(world_pos: Vector2) -> bool:
	return active and not frozen and state == State.FALLING and world_pos.distance_to(visual_position()) < 26.0


func grab() -> void:
	state = State.HELD
	_held_time = 0.0
	GameManager.play_sound("grab")


## Si lo llevás lejos del perrito, se suelta solo y sale volando: así la mano queda libre enseguida.
@export var auto_throw_distance := 95.0
var _held_time := 0.0


func hold_at(world_pos: Vector2) -> void:
	_air_offset = world_pos - global_position
	_held_time += get_physics_process_delta_time()
	var dog := get_dog()
	if dog and _held_time > 0.12 and absf(global_position.x + _air_offset.x - dog.global_position.x) > auto_throw_distance:
		var god := get_tree().get_first_node_in_group("god")
		if god:
			god.drop_held()


func release(throw_velocity: Vector2) -> void:
	var dog := get_dog()
	var item_pos := global_position + _air_offset
	if dog and absf(item_pos.x - dog.global_position.x) < 45.0:
		# Muy cerca del perrito: vuelve a caer desde donde lo soltaste
		global_position.x = item_pos.x
		_t = clampf(1.0 - sqrt(maxf(0.0, -_air_offset.y / height)), 0.0, 0.9)
		_air_offset.x = 0.0
		state = State.FALLING
	else:
		state = State.THROWN
		_velocity = throw_velocity.limit_length(900.0) + Vector2(0, -80)
		GameManager.play_sound("throw")


func blocks_checkpoint(dog: Node2D) -> bool:
	return super(dog) and (state == State.FALLING or state == State.HELD)


func after_rewind() -> void:
	super()
	if state == State.HELD:
		state = State.FALLING  # la mano ya no lo tiene: sigue cayendo desde donde estaba
		global_position.x += _air_offset.x
		_air_offset.x = 0.0
		_t = clampf(1.0 - sqrt(maxf(0.0, -_air_offset.y / height)), 0.0, 0.9)


func visual_position() -> Vector2:
	return global_position + _air_offset + Vector2(0, -8)


func about_to_hit(dog_position: Vector2) -> bool:
	return state == State.FALLING and _t > 0.7 and absf(global_position.x - dog_position.x) < 30.0


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return state == State.FALLING and absf(global_position.x - dog_position.x) < reach * 1.5


func _draw() -> void:
	if state == State.FALLING:
		# sombra que crece
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 6.0 + 12.0 * _t, Color(0, 0, 0, 0.2 + 0.35 * _t))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == State.LANDED:
		for p in [Vector2(-9, -2), Vector2(7, -3), Vector2(1, -5)]:
			draw_rect(Rect2(p, Vector2(5, 4)), Color("8a5a3a"))
		return
	if has_art():
		for child in get_children():
			if child is Node2D and not child is CollisionShape2D:
				child.position = _air_offset + Vector2(0, -8)
		return
	var c := _air_offset + Vector2(0, -8)
	match kind:
		"pina":
			draw_set_transform(c, 0.0, Vector2(0.8, 1.0))
			draw_circle(Vector2.ZERO, 8.0, Color("8a5a2b"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_line(c + Vector2(-5, -3), c + Vector2(5, 3), Color("5e3d1c"), 1.5)
			draw_line(c + Vector2(-5, 3), c + Vector2(5, -3), Color("5e3d1c"), 1.5)
		"rama":
			draw_line(c + Vector2(-16, 4), c + Vector2(16, -4), Color("6b4b2a"), 4.0)
			draw_line(c + Vector2(0, 0), c + Vector2(6, -10), Color("6b4b2a"), 3.0)
			draw_circle(c + Vector2(8, -12), 5.0, Color("4e9a3a"))
		"balde":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -9), c + Vector2(9, -9), c + Vector2(7, 8), c + Vector2(-7, 8)]), Color("4a7fb5"))
			draw_arc(c + Vector2(0, -9), 9.0, PI, TAU, 12, Color("333333"), 1.5)
		_:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -4), c + Vector2(8, -4), c + Vector2(6, 8), c + Vector2(-6, 8)]), Color("c9643f"))
			draw_circle(c + Vector2(0, -8), 7.0, Color("4e9a3a"))
