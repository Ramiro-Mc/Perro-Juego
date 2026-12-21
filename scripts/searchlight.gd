extends Node2D
## Reflector de la perrera: su luz barre el piso. Si ilumina al perrito, suena la alarma
## y sale un perrero de frente.
## Solución (MOUSE, "cover"): poner el cursor encima del reflector para taparlo con la mano. Solo uno por vez,
## y hay varios seguidos: aunque esté tapado se ve adónde apunta, así elegís cuál tapar y cuándo.
## Congelar también los frena.

## Hasta dónde barre la luz a cada lado.
@export var sweep := 110.0
## Segundos de una pasada de ida y vuelta.
@export var period := 4.0
@export var phase := 0.0
## Por dónde entra el perrero cuando suena la alarma (de frente).
@export var alarm_from_right := true
## Cuánto tiempo tiene que estar iluminado el perrito para que suene la alarma.
@export var notice_time := 0.25
@export var lamp_height := 120.0

const RUNNER := preload("res://scenes/objects/side_runner.tscn")

var frozen := false
var covered := false
var alarmed := false
var _clock := 0.0
var _seen := 0.0
var _flash := 0.0
var rewind_props: Array[String] = ["frozen", "covered", "alarmed", "_clock", "_seen", "_flash"]


func _ready() -> void:
	add_to_group("hazards")
	add_to_group("searchlights")
	add_to_group("rewindable")
	_clock = phase * period


func set_frozen(value: bool) -> void:
	frozen = value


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


## En cuántos segundos la luz va a tocar a un perrito que sigue caminando (99 si no lo toca pronto).
func time_to_hit(dog_x: float, speed: float) -> float:
	if alarmed:
		return 99.0
	var t := 0.0
	while t < 3.0:
		if absf(dog_x + speed * t - _spot_x_at(_clock + (0.0 if frozen else t))) < 24.0:
			return t
		t += 1.0 / 30.0
	return 99.0


func _physics_process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	var dog := get_tree().get_first_node_in_group("dog")
	var god := get_tree().get_first_node_in_group("god")
	covered = god != null and god.covers_light(lamp_position())
	if not frozen:
		_clock += delta
	if dog and dog.is_alive() and dog.goal_x - dog.global_position.x > 20.0 and not covered and not alarmed and absf(dog.global_position.x - spot_x()) < 22.0:
		_seen += delta
		if _seen >= notice_time:
			_alarm(dog)
	else:
		_seen = 0.0
	queue_redraw()


func _alarm(dog: Node2D) -> void:
	alarmed = true
	_flash = 1.0
	GameManager.play_sound("alarm")
	# Un solo perrero, que viene de frente: el error se castiga, pero sin efecto bola de nieve.
	var runner = RUNNER.instantiate()
	runner.kind = "perrero"
	runner.from_right = alarm_from_right
	runner.speed = 105.0
	runner.color = Color(0.35, 0.45, 0.35, 1)
	runner.trigger_x = -INF
	get_parent().add_child(runner)


func _draw() -> void:
	var lamp := Vector2(0, -lamp_height)
	var spot := Vector2(spot_x() - global_position.x, 0)
	# poste y lámpara
	draw_line(Vector2(0, 0), lamp + Vector2(0, 10), Color("555560"), 4.0)
	draw_rect(Rect2(lamp + Vector2(-12, -8), Vector2(24, 16)), Color("777784"))
	var beam := PackedVector2Array([lamp + Vector2(-5, 8), lamp + Vector2(5, 8), spot + Vector2(26, 0), spot + Vector2(-26, 0)])
	if covered:
		# tapado: solo se ve el contorno de adónde apunta
		draw_polyline(PackedVector2Array([beam[0], beam[3], beam[2], beam[1]]), Color(1, 1, 0.8, 0.35), 1.0)
		draw_set_transform(spot, 0.0, Vector2(1.0, 0.25))
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(1, 1, 0.8, 0.4), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# la mano divina tapando
		draw_circle(lamp + Vector2(0, -4), 18.0, Color(1, 0.95, 0.75, 0.85))
		for i in 4:
			draw_circle(lamp + Vector2(-12 + i * 8, -20), 5.0, Color(1, 0.95, 0.75, 0.85))
		return
	var on_dog := _seen > 0.0
	var col := Color(1, 0.3, 0.2, 0.35) if (on_dog or alarmed) else Color(1, 1, 0.75, 0.25)
	draw_colored_polygon(beam, col)
	draw_set_transform(spot, 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 26.0, Color(col, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(lamp + Vector2(0, 6), 5.0, Color(1, 1, 0.8) if not alarmed else Color(1, 0.3, 0.2))
	if _flash > 0.0 and int(_flash * 10) % 2 == 0:
		draw_string(ThemeDB.fallback_font, lamp + Vector2(-8, -14), "!!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.3, 0.2))
