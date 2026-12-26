extends Node2D
## Reflector de la perrera: su luz barre el piso (lento). Si ilumina al perrito, "SPOTTED!", suena la alarma
## y salta de todo: dos perreros (uno de cada lado), un perro bravo y un perro de las jaulas del fondo.
## Solución (MOUSE, "cover"): un clic en el reflector lo tapa cover_time segundos. Hay varios a la vez y se destapan
## solos: aunque esté tapado se ve adónde apunta, así elegís cuál tapar y cuándo.

## Hasta dónde barre la luz a cada lado.
@export var sweep := 110.0
## Segundos de una pasada de ida y vuelta.
@export var period := 4.0
@export var phase := 0.0
## Cuánto tiempo tiene que estar iluminado el perrito para que suene la alarma.
@export var notice_time := 0.1
## false (lo normal): si la luz lo ve, suena la alarma y salta de todo (perreros de los dos lados, un perro bravo
## y un perro de las jaulas). true: lo atrapan directamente (vuelve a la última banderita).
@export var catch_on_sight := false
## Ancho (a cada lado del centro de la luz) en el que ve al perrito: igual a lo que se dibuja más el cuerpo del perro.
const SEE_HALF_WIDTH := 34.0
@export var lamp_height := 120.0

const RUNNER := preload("res://scenes/objects/side_runner.tscn")
const BACK := preload("res://scenes/objects/back_car.tscn")
## El palo va detrás de la luz y la cabeza, adelante. Los dos dibujos comparten recorte.
const ART := preload("res://art/objetos/reflector.png")
const ART_HEAD := preload("res://art/objetos/reflector_cabeza.png")
## La mano que lo tapa (el mismo dibujo que el cursor), y su tamaño en el juego.
const ART_COVER := preload("res://art/objetos/reflector_tapado.png")
const COVER_SIZE := 60.0
## Dónde va el dibujo (dibujado sobre el escenario, a 1/3), con la base en el piso y la lámpara a lamp_height 120.
const ART_RECT := Rect2(-15.3, -134.0, 32.67, 136.0)

var covered := false
## Segundos que queda tapado con un clic.
@export var cover_time := 3.0
var _cover_left := 0.0
var alarmed := false
var _clock := 0.0
var _seen := 0.0
var _flash := 0.0
## Segundos que quedan del aviso "SPOTTED!" con las líneas hacia los bordes por donde entran los perreros.
var _spotted := 0.0
var rewind_props: Array[String] = ["covered", "_cover_left", "alarmed", "_clock", "_seen", "_flash", "_spotted"]
const SPOTTED_TIME := 1.8
const SPOTTED_SCALE := 0.12


func _ready() -> void:
	add_to_group("hazards")
	add_to_group("searchlights")
	add_to_group("rewindable")
	_clock = phase * period


## Clic en la lámpara: la tapa un rato.
func cover() -> void:
	_cover_left = cover_time
	covered = true
	GameManager.play_sound("cover")


## La llama el nivel al volver a una banderita: si la luz está por ver al perrito, arranca tapada.
func clear_for_retry(dog: Node2D) -> void:
	if threatening() and time_to_hit(dog.global_position.x, dog.walk_speed) < 1.5:
		_seen = 0.0
		_cover_left = cover_time
		covered = true


func lamp_position() -> Vector2:
	return global_position + Vector2(0, -lamp_height)


func spot_x() -> float:
	return _spot_x_at(_clock)


func _spot_x_at(t: float) -> float:
	return global_position.x + sin(TAU * t / period) * sweep


## true si el perrito está cerca: es cuando importa taparlo.
func threatening() -> bool:
	var dog := get_tree().get_first_node_in_group("dog")
	return dog != null and dog.is_alive() and not alarmed and absf(dog.global_position.x - global_position.x) < sweep + 60.0


## true si el poste ya se ve entero en la pantalla: ahí se enseña a taparlo.
func on_screen() -> bool:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	return global_position.x + ART_RECT.position.x >= view.position.x and global_position.x + ART_RECT.end.x <= view.end.x


## En cuántos segundos la luz va a tocar a un perrito que sigue caminando (99 si no lo toca pronto).
func time_to_hit(dog_x: float, speed: float) -> float:
	if alarmed:
		return 99.0
	var t := _cover_left  # mientras está tapado no ve
	while t < _cover_left + 3.0:
		if absf(dog_x + speed * t - _spot_x_at(_clock + t)) < SEE_HALF_WIDTH + 2.0:
			return t
		t += 1.0 / 30.0
	return 99.0


func _physics_process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	if _spotted > 0.0:
		_spotted = maxf(0.0, _spotted - delta / maxf(Engine.time_scale, 0.01))
	var dog := get_tree().get_first_node_in_group("dog")
	_cover_left = maxf(0.0, _cover_left - delta)
	covered = _cover_left > 0.0
	_clock += delta
	if dog and dog.is_alive() and dog.goal_x - dog.global_position.x > 20.0 and not covered and not alarmed and absf(dog.global_position.x - spot_x()) < SEE_HALF_WIDTH:
		_seen += delta
		if _seen >= notice_time:
			_alarm(dog)
	else:
		_seen = 0.0
	queue_redraw()


func _alarm(dog: Node2D) -> void:
	alarmed = true
	_flash = 1.0
	_spotted = SPOTTED_TIME
	GameManager.play_sound("alarm")
	# Que se entienda la causa: el tiempo se frena un momento, "SPOTTED!" sobre la lámpara,
	# líneas hasta los bordes por donde entran, y la primera vez un aviso que lo explica.
	var god := get_tree().get_first_node_in_group("god")
	if god:
		god._show_hint("hint_light", "Cover the light", self)
	if catch_on_sight:
		# lo atrapan: el tiempo se frena un instante con "SPOTTED!" y después vuelve a la banderita
		Engine.time_scale = SPOTTED_SCALE
		await get_tree().create_timer(0.7, true, false, true).timeout
		Engine.time_scale = 1.0
		if is_instance_valid(dog) and dog.is_alive():
			dog.die()
		return
	if Engine.time_scale >= 0.99:
		Engine.time_scale = SPOTTED_SCALE
		get_tree().create_timer(0.6, true, false, true).timeout.connect(func():
			if is_equal_approx(Engine.time_scale, SPOTTED_SCALE):
				Engine.time_scale = 1.0)
	# Salta de todo: dos perreros (uno de cada lado, con la flecha en el borde que avisa por dónde entran),
	# un perro de las jaulas del fondo y, un toque después, un perro bravo de frente.
	for from_right in [false, true]:
		_spawn_runner("perrero", from_right, 115.0, Color(0.35, 0.45, 0.35, 1))
	var cage = BACK.instantiate()
	cage.kind = "perro_jaula"
	cage.color = Color(0.48, 0.35, 0.23, 1)
	cage.trigger_x = -INF
	cage.position = Vector2(dog.global_position.x + 95.0 - get_parent().global_position.x, position.y)
	get_parent().add_child(cage)
	await get_tree().create_timer(1.2, false).timeout
	if alarmed and is_instance_valid(dog) and dog.is_alive():
		_spawn_runner("perro_bravo", true, 110.0, Color(0.4, 0.3, 0.25, 1))


func _spawn_runner(kind: String, from_right: bool, speed: float, color: Color) -> void:
	var runner = RUNNER.instantiate()
	runner.kind = kind
	runner.from_right = from_right
	runner.speed = speed
	runner.color = color
	runner.trigger_x = -INF
	get_parent().add_child(runner)


func _draw() -> void:
	var lamp := Vector2(0, -lamp_height)
	if _spotted > 0.0:
		_draw_spotted(lamp)
	var spot := Vector2(spot_x() - global_position.x, 0)
	# poste y lámpara
	draw_texture_rect(ART, ART_RECT, false)
	var beam := PackedVector2Array([lamp + Vector2(-5, 5), lamp + Vector2(5, 5), spot + Vector2(26, 0), spot + Vector2(-26, 0)])
	if covered:
		# tapado: solo se ve el contorno de adónde apunta
		draw_polyline(PackedVector2Array([beam[0], beam[3], beam[2], beam[1]]), Color(1, 1, 0.8, 0.35), 1.0)
		draw_set_transform(spot, 0.0, Vector2(1.0, 0.25))
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(1, 1, 0.8, 0.4), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_texture_rect(ART_HEAD, ART_RECT, false)
		# la mano divina tapando
		draw_texture_rect(ART_COVER, Rect2(lamp + Vector2(0, -6) - Vector2.ONE * COVER_SIZE / 2.0, Vector2.ONE * COVER_SIZE), false)
		# cuánto falta para que se destape
		var ring := Color(1, 0.35, 0.25) if _cover_left < 1.0 else Color(0.5, 0.85, 1.0)
		draw_arc(lamp + Vector2(0, -6), 33.0, -PI / 2.0, -PI / 2.0 + TAU * _cover_left / cover_time, 32, ring, 4.0)
		return
	var on_dog := _seen > 0.0
	var col := Color(1, 0.3, 0.2, 0.35) if (on_dog or alarmed) else Color(1, 1, 0.75, 0.25)
	draw_colored_polygon(beam, col)
	draw_set_transform(spot, 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 26.0, Color(col, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(lamp + Vector2(0, 8), 6.0, Color(1, 1, 0.8) if not alarmed else Color(1, 0.3, 0.2))
	draw_texture_rect(ART_HEAD, ART_RECT, false)
	if _flash > 0.0 and _spotted <= 0.0 and int(_flash * 10) % 2 == 0:  # con el cartel "SPOTTED!" se pisarían
		for x in [-7.0, 7.0]:
			draw_texture_rect(WARNING, Rect2(lamp + Vector2(x - 5.7, -34), Vector2(11.4, 22.0)), false)


const WARNING := preload("res://art/ui/avisos/exclamacion.png")
const RED_LINE := preload("res://art/ui/avisos/linea_roja.png")
const RED_ARROW := preload("res://art/ui/avisos/flecha_roja.png")

func _draw_spotted(lamp: Vector2) -> void:
	var a := clampf(_spotted / 0.5, 0.0, 1.0)
	# bordes visibles de la pantalla, en coordenadas del reflector
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var y := -20.0
	for edge_x in ([] if catch_on_sight else [view.position.x + 6.0, view.end.x - 6.0]):
		var target := Vector2(edge_x - global_position.x, y)
		var dashes := 14
		for i in dashes:
			if i % 2 == 0:
				var dash := (target - lamp) / dashes
				var dash_size := Vector2(dash.length() * RED_LINE.get_width() / RED_LINE.get_height(), dash.length())
				draw_set_transform(lamp + dash * (i + 0.5), dash.angle() + PI / 2.0)  # el dibujo está parado
				draw_texture_rect(RED_LINE, Rect2(-dash_size / 2.0, dash_size), false, Color(1, 1, 1, 0.9 * a))
		# flecha en el borde: de acá sale un perrero
		var dir := signf(target.x - lamp.x)
		draw_set_transform(target, 0.0, Vector2(-dir, 1.0))  # el dibujo apunta a la izquierda
		draw_texture_rect(RED_ARROW, Rect2(0.0, -14.0, 23.6, 28.0), false, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)
	WoodSign.draw_tag(self, lamp + Vector2(0, -34), "SPOTTED!", 22, Color("c4331f"), a)
