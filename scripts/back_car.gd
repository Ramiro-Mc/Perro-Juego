extends Threat
## Amenaza que sale del fondo y cruza la vereda hacia la pantalla.
## kind: "auto" (se dibuja como un contenedor de basura con ruedas), "pelota", "carro" (carro de limpieza) o "perro_jaula"
## (en la perrera: se abre una jaula del fondo y sale un perro corriendo hacia la vereda).
## Aviso: se ve chiquito al fondo con un "!" y va creciendo.
## Le apunta al perrito: aparece ya en línea con el lugar donde el perrito va a estar y viene derecho. Si algo cambia
## en el camino (se asusta, se frena), dobla de a poco y llega en diagonal, sin correrse de costado de golpe.
## Fija el rumbo un ratito antes de cruzar. Así no se esquiva sola.
## Solución: lo liviano (pelota, perro de las jaulas) se manda al fondo con Empuje (WW).
## Lo pesado (auto, carro de limpieza) necesita el Muro de atrás (mantener W): choca con el techito y vuelve.

## Segundos que tarda desde que aparece al fondo hasta cruzar la vereda.
@export var approach_time := 3.2
@export var color := Color("d94f4f")
@export var kind := "auto"
## Hasta qué profundidad le apunta al perrito; después sigue con el rumbo que traía.
@export var aim_until := 0.75
## Cuánto se puede desviar como mucho para apuntarle (píxeles por segundo hacia el costado).
@export var aim_speed := 70.0
## Qué tan de a poco cambia el rumbo (menos = dobla más suave).
@export var aim_turn := 160.0

## 0 = al fondo, 1 = sobre la vereda, 1.5 = ya pasó (fuera de pantalla).
var depth := 0.0
## Dónde está la jaula de la que sale (se queda quieta aunque el perro corra hacia el costado).
var _home_x := 0.0
## Velocidad hacia el costado que lleva ahora (0 = viene derecho).
var _drift := 0.0


func _init() -> void:
	rewind_props.append_array(["depth", "_home_x", "_drift"])


const HEAVY_KINDS := ["auto", "carro"]
const BALL := preload("res://art/objetos/pelota.png")
const DUMPSTER := preload("res://art/objetos/contenedor.png")
const CAGE := preload("res://art/objetos/jaula.png")
const CAGE_DOG := [preload("res://art/objetos/perro_jaula_1.png"), preload("res://art/objetos/perro_jaula_2.png"), preload("res://art/objetos/perro_jaula_3.png"), preload("res://art/objetos/perro_jaula_4.png"), preload("res://art/objetos/perro_jaula_5.png"), preload("res://art/objetos/perro_jaula_6.png")]
## Dónde está el centro del cuerpo y el piso dentro de cada cuadro del perro (en píxeles del dibujo).
const CAGE_DOG_PIVOT := Vector2(65, 176)
const CAGE_DOG_FPS := 6.0
const ART_SCALE := 0.2375


func _ready() -> void:
	super()
	side = "back"
	_home_x = position.x
	if kind in HEAVY_KINDS:
		heavy = true


## El techito (muro de atrás) lo frena cuando ya está por llegar a la vereda.
func hits_wall(dog_position: Vector2, _wall_distance: float) -> bool:
	return depth >= 0.75 and absf(global_position.x - dog_position.x) < 70.0


func slow_down(pace: float, _dog_speed: float) -> void:
	approach_time /= pace
	trigger_lead /= pace


func _on_activate(dog: Node2D) -> void:
	depth = 0.0
	_drift = 0.0
	position.x = dog.predict_x(approach_time / slow, true)
	_home_x = position.x
	GameManager.play_sound({"auto": "trash_roll", "pelota": "ball_bounce", "carro": "trash_roll", "perro_jaula": "big_bark"}.get(kind, "trash_roll"), -4.0)


func about_to_hit(dog_position: Vector2) -> bool:
	return depth >= 0.72 and depth < 0.9 and absf(global_position.x - dog_position.x) < 36.0


func in_close_zone(dog_position: Vector2) -> bool:
	return depth >= 0.7 and absf(global_position.x - dog_position.x) < 60.0


func _update(delta: float) -> void:
	if pushed:
		_drift = move_toward(_drift, 0.0, aim_turn * delta)
		depth -= delta * 1.2
		if depth <= 0.0:
			retire()
	else:
		if depth < aim_until:
			_aim(delta)
		position.x += _drift * delta
		depth += delta / approach_time
		if depth >= 1.6:
			retire()
	z_index = 1 if depth > 1.0 else 0


## Dobla de a poco hacia el rumbo que lo lleva, en línea recta, a donde va a estar el perrito cuando esto llegue a la vereda.
func _aim(delta: float) -> void:
	var dog := get_dog()
	if dog == null:
		return
	var time_left := (1.0 - depth) * approach_time
	var target: float = dog.predict_x(time_left / slow, true)  # con el poder Lento tarda más en llegar
	var wanted := clampf((target - position.x) / time_left, -aim_speed, aim_speed)
	_drift = move_toward(_drift, wanted, aim_turn * delta)


## Inclinación del dibujo hacia donde dobla.
func _lean() -> float:
	return _drift * 0.0015


func _dangerous_now() -> bool:
	return depth >= 0.9 and depth <= 1.1


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return depth >= 0.4 and absf(global_position.x - dog_position.x) < reach


func _on_pushed() -> void:
	GameManager.play_sound("hand_push")
	if kind == "auto":  # el contenedor de basura con ruedas
		GameManager.play_sound("trash_fall")


func visual_position() -> Vector2:
	return global_position + _offset() + Vector2(0, -12 * _scale())


func click_radius() -> float:
	return 34.0 * _scale()


func _offset() -> Vector2:
	if depth <= 1.0:
		return Vector2(0, lerpf(-70.0, 0.0, depth))
	return Vector2(0, lerpf(0.0, 70.0, depth - 1.0))


func _scale() -> float:
	if depth <= 1.0:
		return lerpf(0.3, 1.0, depth)
	return lerpf(1.0, 1.4, depth - 1.0)


func _draw() -> void:
	var o := _offset()
	var s := _scale()
	if not pushed and depth < 0.9:
		draw_warning(o + Vector2(0, (-64 if kind == "auto" else -50) * s - 12))
	if has_art():
		for child in get_children():
			if child is Node2D and not child is CollisionShape2D:
				child.position = o
				child.scale = Vector2.ONE * s
		return
	draw_set_transform(o, 0.0, Vector2.ONE)
	if kind == "pelota":
		var bounce := -absf(sin(depth * 14.0)) * 20.0 * s
		var ball := BALL.get_size() * ART_SCALE * s
		draw_set_transform(o + Vector2(0, -ball.y / 2.0 + bounce), depth * 9.0 + (position.x - _home_x) / 12.0, Vector2.ONE)  # si se desvía, rueda para ese lado
		draw_texture_rect(BALL, Rect2(-ball / 2.0, ball), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "perro_jaula":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# la jaula del fondo, abierta
		var cage := Vector2(_home_x - position.x, -70)
		var cage_size := CAGE.get_size() * ART_SCALE
		draw_texture_rect(CAGE, Rect2(cage + Vector2(-17, -cage_size.y + 1.5), cage_size), false)
		# el perro, de frente
		var dog_art: Texture2D = CAGE_DOG[int(maxf(depth, 0.0) * approach_time * CAGE_DOG_FPS) % CAGE_DOG.size()]
		draw_set_transform(o, _lean(), Vector2.ONE * ART_SCALE * s)
		draw_texture(dog_art, -CAGE_DOG_PIVOT)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "carro":
		draw_rect(Rect2(-22 * s, -34 * s, 44 * s, 26 * s), color)
		draw_rect(Rect2(-22 * s, -34 * s, 44 * s, 26 * s), Color("555555"), false, 2.0 * s)
		draw_rect(Rect2(-14 * s, -44 * s, 6 * s, 12 * s), Color("888888"))  # escoba
		draw_circle(Vector2(-14 * s, -4 * s), 4.0 * s, Color("222222"))
		draw_circle(Vector2(14 * s, -4 * s), 4.0 * s, Color("222222"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# Contenedor de frente, con un tembleque al rodar
	var size := DUMPSTER.get_size() * ART_SCALE * s
	draw_set_transform(o, sin(depth * 45.0) * 0.025 + _lean(), Vector2.ONE)
	draw_texture_rect(DUMPSTER, Rect2(-size.x / 2.0, -size.y + 1.0 * s, size.x, size.y), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
