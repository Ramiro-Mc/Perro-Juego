extends Threat
## Amenaza que sale del fondo y cruza la vereda hacia la pantalla.
## kind (dibujo provisorio): "auto", "pelota", "carro" (carro de limpieza) o "perro_jaula"
## (en la perrera: se abre una jaula del fondo y sale un perro corriendo hacia la vereda).
## Aviso: se ve chiquito al fondo con un "!" y va creciendo.
## Le apunta al perrito: mientras se acerca se corre hacia donde el perrito va a estar (aunque esté asustado
## o se frene a oler), y fija el rumbo un ratito antes de cruzar. Así no se esquiva sola.
## Solución: lo liviano (pelota, perro de las jaulas) se manda al fondo con Empuje (WW).
## Lo pesado (auto, carro de limpieza) necesita el Muro de atrás (mantener W): choca con el techito y vuelve.

## Segundos que tarda desde que aparece al fondo hasta cruzar la vereda.
@export var approach_time := 3.2
@export var color := Color("d94f4f")
@export var kind := "auto"
## Hasta qué profundidad le apunta al perrito; después sigue derecho.
@export var aim_until := 0.75
## Qué tan rápido se corre de costado para apuntarle (píxeles por segundo).
@export var aim_speed := 140.0

## 0 = al fondo, 1 = sobre la vereda, 1.5 = ya pasó (fuera de pantalla).
var depth := 0.0
## Dónde está la jaula de la que sale (se queda quieta aunque el perro corra hacia el costado).
var _home_x := 0.0


func _init() -> void:
	rewind_props.append_array(["depth"])


const HEAVY_KINDS := ["auto", "carro"]


func _ready() -> void:
	super()
	side = "back"
	_home_x = position.x
	if kind in HEAVY_KINDS:
		heavy = true


## El techito (muro de atrás) lo frena cuando ya está por llegar a la vereda.
func hits_wall(dog_position: Vector2, _wall_distance: float) -> bool:
	return depth >= 0.75 and absf(global_position.x - dog_position.x) < 70.0


func _on_activate(_dog: Node2D) -> void:
	depth = 0.0
	GameManager.play_sound({"auto": "car_horn", "pelota": "ball_bounce", "carro": "cart_rattle", "perro_jaula": "big_bark"}.get(kind, "car_horn"), -4.0)


func about_to_hit(dog_position: Vector2) -> bool:
	return depth >= 0.72 and depth < 0.9 and absf(global_position.x - dog_position.x) < 36.0


func in_close_zone(dog_position: Vector2) -> bool:
	return depth >= 0.7 and absf(global_position.x - dog_position.x) < 60.0


func _update(delta: float) -> void:
	if pushed:
		depth -= delta * 1.2
		if depth <= 0.0:
			retire()
	else:
		if depth < aim_until:
			_aim(delta)
		depth += delta / approach_time
		if depth >= 1.6:
			retire()
	z_index = 1 if depth > 1.0 else 0


## Se corre hacia donde va a estar el perrito cuando esto llegue a la vereda.
func _aim(delta: float) -> void:
	var dog := get_dog()
	if dog == null:
		return
	var time_left := (1.0 - depth) * approach_time / slow  # con el poder Lento tarda más en llegar
	position.x = move_toward(position.x, dog.predict_x(time_left), aim_speed * delta)


func _dangerous_now() -> bool:
	return depth >= 0.9 and depth <= 1.1


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return depth >= 0.4 and absf(global_position.x - dog_position.x) < reach


func _on_pushed() -> void:
	GameManager.play_sound("hand_push")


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
		draw_warning(o + Vector2(0, -50 * s - 12))
	if has_art():
		for child in get_children():
			if child is Node2D and not child is CollisionShape2D:
				child.position = o
				child.scale = Vector2.ONE * s
		return
	draw_set_transform(o, 0.0, Vector2.ONE)
	if kind == "pelota":
		var bounce := -absf(sin(depth * 14.0)) * 20.0 * s
		draw_circle(Vector2(0, -10 * s + bounce), 10.0 * s, color)
		draw_arc(Vector2(0, -10 * s + bounce), 10.0 * s, 0.3, 2.2, 12, Color.WHITE, 2.0 * s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "perro_jaula":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# la jaula del fondo, abierta
		var cage := Vector2(_home_x - position.x, -70)
		draw_rect(Rect2(cage + Vector2(-16, -22), Vector2(32, 22)), Color("3a3f48"))
		for i in 5:
			draw_line(cage + Vector2(-14 + i * 7, -22), cage + Vector2(-14 + i * 7, 0), Color("9aa3ad"), 1.5)
		draw_line(cage + Vector2(16, -22), cage + Vector2(26, -14), Color("9aa3ad"), 2.0)  # puerta abierta
		draw_set_transform(o, 0.0, Vector2.ONE)
		var fur := Color("7a5a3a")
		var run := sin(depth * 30.0) * 3.0 * s
		draw_rect(Rect2(-12 * s, -24 * s, 24 * s, 14 * s), fur)
		draw_circle(Vector2(0, -28 * s), 9.0 * s, fur)  # cabeza de frente
		draw_circle(Vector2(-4 * s, -30 * s), 1.8 * s, Color(1, 0.25, 0.2))
		draw_circle(Vector2(4 * s, -30 * s), 1.8 * s, Color(1, 0.25, 0.2))
		draw_line(Vector2(-8 * s, -10 * s), Vector2(-8 * s, run), fur.darkened(0.2), 3.0 * s)
		draw_line(Vector2(8 * s, -10 * s), Vector2(8 * s, -run), fur.darkened(0.2), 3.0 * s)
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
	# Auto de frente
	var w := 64.0 * s
	var h := 34.0 * s
	draw_set_transform(o, 0.0, Vector2.ONE)
	draw_rect(Rect2(-w / 2, -h, w, h * 0.75), color)
	draw_rect(Rect2(-w * 0.35, -h * 1.45, w * 0.7, h * 0.5), color.darkened(0.15))
	draw_rect(Rect2(-w * 0.3, -h * 1.38, w * 0.6, h * 0.36), Color("bfe3f5"))  # parabrisas
	draw_circle(Vector2(-w * 0.32, -h * 0.62), 4.0 * s, Color(1, 1, 0.7))  # faros
	draw_circle(Vector2(w * 0.32, -h * 0.62), 4.0 * s, Color(1, 1, 0.7))
	draw_rect(Rect2(-w / 2 + 3 * s, -h * 0.25, 10 * s, h * 0.3), Color("222222"))  # ruedas
	draw_rect(Rect2(w / 2 - 13 * s, -h * 0.25, 10 * s, h * 0.3), Color("222222"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
