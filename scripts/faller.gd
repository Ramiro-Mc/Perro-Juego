extends Threat
## Algo que cae desde arriba (piña, rama, maceta, balde). Se avisa con una sombra que crece.
## Solución (MOUSE): agarrarlo en el aire con clic sostenido y soltarlo lejos del perrito.
## Si lo soltás cerca del perrito, vuelve a caer. También sirve sentar al perrito o congelar.

## "pina", "rama", "maceta" o "balde"
@export var kind := "pina"
## Segundos que tarda en caer.
@export var fall_time := 2.6
## Desde qué altura cae (píxeles sobre el piso).
@export var height := 230.0
## Corre el punto donde cae (0 = justo donde va a estar el perrito).
@export var land_offset := 0.0

## Dibujos: entero en el aire y roto en el piso.
const ART := {
	"pina": [preload("res://art/objetos/pina.png"), preload("res://art/objetos/pina_rota.png")],
	"maceta": [preload("res://art/objetos/maceta.png"), preload("res://art/objetos/maceta_rota.png")],
	"balde": [preload("res://art/objetos/balde.png"), preload("res://art/objetos/balde_caido.png")],
}
const ART_SCALE := 0.2375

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


## En el editor, la posición es donde cae si el perrito no se frena. Hasta que aparece espera escondida.
func place_from_editor(floor_y: float) -> void:
	super(floor_y)
	position = HIDDEN_PLACE


func slow_down(pace: float, _dog_speed: float) -> void:
	fall_time /= pace
	trigger_lead /= pace


func _on_activate(dog: Node2D) -> void:
	global_position = Vector2(dog.predict_x(fall_time) + land_offset, dog.global_position.y)
	_t = 0.0
	GameManager.play_sound("falling")


func _dangerous_now() -> bool:
	return false


func _update(delta: float) -> void:
	match state:
		State.FALLING:
			var old_height := height * (1.0 - _t * _t)
			_t += delta / fall_time
			_air_offset = Vector2(0, -height * (1.0 - _t * _t))
			var dog := get_dog()
			if dog and dog.hit_from_above(global_position.x, old_height, -_air_offset.y):
				GameManager.play_sound("crash")
				dog.die()  # le pegó en el lomo
				retire()
			elif _t >= 1.0:
				_land()
		State.THROWN:
			_velocity.y += 600.0 * delta
			_air_offset += _velocity * delta
			_hit_threats()
			if _air_offset.y > 120.0:
				retire()


func _land() -> void:
	state = State.LANDED
	_air_offset = Vector2.ZERO
	GameManager.play_sound("crash")


## Para el mouse
func can_grab(world_pos: Vector2) -> bool:
	return active and state == State.FALLING and world_pos.distance_to(visual_position()) < 36.0


func grab() -> void:
	state = State.HELD
	_held_time = 0.0
	var dog := get_dog()
	_grab_distance = absf(visual_position().x - dog.global_position.x) if dog else 0.0
	GameManager.play_sound("grab")


## Si lo llevás lejos del perrito, se suelta solo y sale volando: así la mano queda libre enseguida.
@export var auto_throw_distance := 95.0
var _held_time := 0.0
var _grab_distance := 0.0  # a qué distancia del perrito lo agarraste: si ya estaba lejos, no se suelta enseguida


func hold_at(world_pos: Vector2) -> void:
	_air_offset = world_pos - global_position
	_held_time += get_physics_process_delta_time()
	var dog := get_dog()
	if dog and _held_time > 0.12 and absf(global_position.x + _air_offset.x - dog.global_position.x) > maxf(auto_throw_distance, _grab_distance + 45.0):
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
		_aim(throw_velocity)
		GameManager.play_sound("throw")


## Ayuda para apuntar: si de ese lado hay una amenaza, el tiro va hacia ella.
func _aim(throw_velocity: Vector2) -> void:
	var target := throw_target(signf(throw_velocity.x) if absf(throw_velocity.x) > 40.0 else signf(_air_offset.x + global_position.x - get_dog().global_position.x))
	if target == null:
		return
	const FLIGHT := 0.4  # segundos que tarda en llegar
	var from := global_position + _air_offset
	var to: Vector2 = target.visual_position()
	if target.get("_velocity") != null:
		to.x += target._velocity.x * FLIGHT * target.slow
	_velocity = Vector2((to.x - from.x) / FLIGHT, (to.y - from.y) / FLIGHT - 0.5 * 600.0 * FLIGHT)


## La amenaza más cercana de ese lado (dir: -1 izquierda, 1 derecha) a la que se le puede tirar algo.
func throw_target(dir: float) -> Threat:
	var dog := get_dog()
	var best: Threat = null
	var best_d := 330.0
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.side in ["left", "right", "chase"] or not threat.active or threat.pushed or threat.retired:
			continue
		var dx: float = threat.global_position.x - dog.global_position.x
		if signf(dx) == dir and absf(dx) < best_d:
			best = threat
			best_d = absf(dx)
	return best


## Lo que tirás saca a la amenaza que toca, también a las pesadas. (La camioneta lo revisa en van.gd.)
func _hit_threats() -> void:
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.side in ["left", "right"] or not threat.can_be_pushed():
			continue
		if threat.visual_position().distance_to(visual_position()) < 40.0:
			threat.push()
			GameManager.play_sound("crash")
			retire()
			return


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
		if ART.has(kind):
			var broken: Vector2 = ART[kind][1].get_size() * ART_SCALE
			draw_texture_rect(ART[kind][1], Rect2(-broken.x / 2.0, -broken.y + 1.0, broken.x, broken.y), false)
			return
		for p in [Vector2(-9, -2), Vector2(7, -3), Vector2(1, -5)]:
			draw_rect(Rect2(p, Vector2(5, 4)), Color("8a5a3a"))
		return
	if has_art():
		for child in get_children():
			if child is Node2D and not child is CollisionShape2D:
				child.position = _air_offset + Vector2(0, -8)
		return
	var c := _air_offset + Vector2(0, -8)
	if ART.has(kind):
		var size: Vector2 = ART[kind][0].get_size() * ART_SCALE
		draw_texture_rect(ART[kind][0], Rect2(c - size / 2.0, size), false)
		return
	match kind:
		"rama":
			draw_line(c + Vector2(-16, 4), c + Vector2(16, -4), Color("6b4b2a"), 4.0)
			draw_line(c + Vector2(0, 0), c + Vector2(6, -10), Color("6b4b2a"), 3.0)
			draw_circle(c + Vector2(8, -12), 5.0, Color("4e9a3a"))
