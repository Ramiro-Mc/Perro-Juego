extends Threat
## Amenaza que viene por la vereda desde la izquierda o la derecha (bici, carrito, skate...).
## Solución: empujarla con la tecla de su lado (o clic) cuando está cerca, o congelar el tiempo.

@export var from_right := false
@export var speed := 140.0
## Qué dibujo provisorio usar: "bici" o "carrito".
@export var kind := "bici"
@export var color := Color("3f7fd9")
## A qué distancia del perrito aparece (fuera de la pantalla).
@export var spawn_distance := 420.0

var _velocity := Vector2.ZERO
var _spin := 0.0
var _life := 0.0


func _ready() -> void:
	super()
	side = "right" if from_right else "left"


func _on_activate(dog: Node2D) -> void:
	var dir := -1.0 if from_right else 1.0
	global_position.x = dog.global_position.x - dir * spawn_distance
	global_position.y = dog.global_position.y
	_velocity = Vector2(dir * speed, 0)
	GameManager.play_sound("bike_bell" if kind == "bici" else "cart_rattle")


func _update(delta: float) -> void:
	_life += delta
	if pushed:
		_velocity.y += 500.0 * delta
		rotation += _spin * delta
	position += _velocity * delta
	if _life > 12.0:
		queue_free()


func _on_pushed() -> void:
	# Sale volando para atrás
	_velocity = Vector2(-_velocity.x * 1.2, -260)
	_spin = 8.0 if _velocity.x > 0 else -8.0
	GameManager.play_sound("hand_push")


func _draw() -> void:
	if not pushed:
		draw_offscreen_arrow()
	if has_art():
		return
	var flip := -1.0 if from_right else 1.0
	if kind == "bici":
		var wheel := Color("222222")
		draw_arc(Vector2(-14, -9), 9.0, 0, TAU, 20, wheel, 2.5)
		draw_arc(Vector2(14, -9), 9.0, 0, TAU, 20, wheel, 2.5)
		draw_line(Vector2(-14, -9), Vector2(0, -20), color, 3.0)
		draw_line(Vector2(0, -20), Vector2(14, -9), color, 3.0)
		draw_line(Vector2(0, -20), Vector2(10 * flip, -24), color, 3.0)
		# ciclista distraído
		draw_line(Vector2(-2, -22), Vector2(2 * flip, -40), Color("6b4b3a"), 4.0)
		draw_circle(Vector2(3 * flip, -46), 6.0, Color("f1c27d"))
		draw_line(Vector2(2 * flip, -36), Vector2(10 * flip, -26), Color("6b4b3a"), 3.0)
	else:
		var metal := Color("9aa3ad")
		draw_rect(Rect2(-16, -34, 32, 20), color)
		draw_rect(Rect2(-16, -34, 32, 20), metal, false, 2.0)
		draw_line(Vector2(16 * -flip, -34), Vector2(24 * -flip, -42), metal, 2.0)
		draw_circle(Vector2(-11, -5), 4.0, Color("222222"))
		draw_circle(Vector2(11, -5), 4.0, Color("222222"))
