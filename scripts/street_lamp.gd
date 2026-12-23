extends Node2D
## Farol de la calle (nivel de noche). Un clic lo prende, a los pocos segundos se apaga solo y se recarga:
## se puede prender todas las veces que haga falta, también después de que el perrito pasó.
## La lucecita del foco (se ve en la oscuridad) avisa: verde = listo para prender, roja con anillo = recargando.
## Si el perrito pasa por debajo y está apagado, se asusta (una sola vez por farol).
##
## ARTE: farol_poste.png y farol_vidrio.png (el vidrio está en blanco: acá se tiñe apagado o prendido).

## Segundos que queda prendido.
@export var on_time := 6.0
## Segundos que tarda en recargarse después de apagarse.
@export var recharge_time := 2.5
## Medio ancho de la luz en el piso, en unidades del nivel.
@export var light_radius := 120.0
## Altura del foco: bien por encima del perrito, para que alumbre un buen pedazo de vereda.
const HEIGHT := 170.0
const POST := preload("res://art/objetos/farol_poste.png")
const GLASS := preload("res://art/objetos/farol_vidrio.png")
## Los dibujos comparten recorte: esquina de arriba a la izquierda y tamaño, con la base en el piso.
const ART_RECT := Rect2(-13.5, -184.3, 25.65, 187.15)
const GLASS_OFF := Color(0.72, 0.78, 0.9, 0.45)
const GLASS_ON := Color(1.0, 0.9, 0.58, 1.0)

var _left := 0.0
var _recharge := 0.0
var _ready_light: Node2D
var _passed := false
var rewind_props: Array[String] = ["_left", "_recharge", "_passed"]


func _ready() -> void:
	add_to_group("street_lamps")
	add_to_group("rewindable")
	z_index = 2
	_ready_light = Node2D.new()
	_ready_light.z_as_relative = false
	_ready_light.z_index = 91  # por encima de la oscuridad (90)
	_ready_light.position = Vector2(0, -HEIGHT)
	_ready_light.draw.connect(_draw_ready_light)
	add_child(_ready_light)


func bulb_position() -> Vector2:
	return global_position + Vector2(0, -HEIGHT)


func is_on() -> bool:
	return _left > 0.0


## true si se puede prender ahora.
func can_turn_on() -> bool:
	return not is_on() and _recharge <= 0.0


func can_click(world: Vector2) -> bool:
	return can_turn_on() and world.distance_to(bulb_position()) < 40.0


func turn_on() -> void:
	_left = on_time
	_recharge = recharge_time
	GameManager.play_sound("lamp_on")


## true si todavía hay que ocuparse: está apagado, se puede prender y el perrito está llegando.
func needs_light(dog: Node2D) -> bool:
	var ahead := global_position.x - dog.global_position.x
	return not _passed and can_turn_on() and ahead > 0.0 and ahead < 230.0


## Cuánto alumbra ahora (0 a 1): titila antes de apagarse.
func brightness() -> float:
	if not is_on():
		return 0.0
	if _left < 1.5 and int(_left * 9.0) % 2 == 0:
		return 0.45
	return 1.0


func _physics_process(delta: float) -> void:
	if is_on():
		_left = maxf(0.0, _left - delta)
	else:
		_recharge = maxf(0.0, _recharge - delta)
	var dog := get_tree().get_first_node_in_group("dog")
	if dog and not _passed and dog.is_walking() and dog.global_position.x >= global_position.x:
		_passed = true
		if not is_on():
			dog.scare()
	queue_redraw()
	_ready_light.queue_redraw()


func _draw() -> void:
	var b := brightness()
	if b > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -HEIGHT + 4), Vector2(7, -HEIGHT + 4), Vector2(light_radius * 0.8, 0), Vector2(-light_radius * 0.8, 0)]), Color(1, 0.9, 0.55, 0.16 * b))
	draw_texture_rect(GLASS, ART_RECT, false, GLASS_OFF.lerp(GLASS_ON, b))
	draw_texture_rect(POST, ART_RECT, false)


## Verde y latiendo: listo. Roja con un anillo que se completa: recargando. Prendido: nada, ya se ve la luz.
func _draw_ready_light() -> void:
	if is_on():
		return
	if _recharge > 0.0:
		_ready_light.draw_circle(Vector2.ZERO, 2.5, Color(0.9, 0.3, 0.25))
		_ready_light.draw_arc(Vector2.ZERO, 7.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - _recharge / recharge_time), 24, Color(0.9, 0.3, 0.25, 0.8), 1.5)
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
	_ready_light.draw_circle(Vector2.ZERO, 7.0 + 2.0 * pulse, Color(0.4, 1.0, 0.5, 0.2 + 0.1 * pulse))
	_ready_light.draw_circle(Vector2.ZERO, 3.5, Color(0.5, 1.0, 0.55))
