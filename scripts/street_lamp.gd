extends Node2D
## Farol de la calle (nivel de noche). Un clic lo prende y a los pocos segundos se apaga solo.
## Si el perrito pasa por debajo y está apagado, se asusta. Prenderlo muy temprano no alcanza: hay que volver.
##
## ARTE: si le agregás un hijo Sprite2D, deja de dibujarse el poste provisorio.

## Segundos que queda prendido.
@export var on_time := 6.0
## Radio de luz, en unidades del nivel.
@export var light_radius := 85.0
const HEIGHT := 104.0

var _left := 0.0
var _passed := false
var rewind_props: Array[String] = ["_left", "_passed"]


func _ready() -> void:
	add_to_group("street_lamps")
	add_to_group("rewindable")
	z_index = 2


func bulb_position() -> Vector2:
	return global_position + Vector2(0, -HEIGHT)


func is_on() -> bool:
	return _left > 0.0


func can_click(world: Vector2) -> bool:
	return not _passed and world.distance_to(bulb_position()) < 36.0


func turn_on() -> void:
	_left = on_time
	GameManager.play_sound("lamp_on")


## true si todavía hay que ocuparse: está apagado y el perrito está llegando.
func needs_light(dog: Node2D) -> bool:
	var ahead := global_position.x - dog.global_position.x
	return not _passed and not is_on() and ahead > 0.0 and ahead < 230.0


## Cuánto alumbra ahora (0 a 1): titila antes de apagarse.
func brightness() -> float:
	if not is_on():
		return 0.0
	if _left < 1.5 and int(_left * 9.0) % 2 == 0:
		return 0.45
	return 1.0


func _physics_process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	var dog := get_tree().get_first_node_in_group("dog")
	if dog and not _passed and dog.is_walking() and dog.global_position.x >= global_position.x:
		_passed = true
		if not is_on():
			dog.scare()
	queue_redraw()


func _draw() -> void:
	for child in get_children():
		if child is Sprite2D:
			return
	var post := Color("4a4d5a")
	draw_line(Vector2.ZERO, Vector2(0, -HEIGHT + 8), post, 4.0)
	draw_rect(Rect2(-8, -6, 16, 6), post)
	draw_rect(Rect2(-9, -HEIGHT - 12, 18, 5), post)
	var b := brightness()
	if b > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -HEIGHT + 4), Vector2(7, -HEIGHT + 4), Vector2(52, 0), Vector2(-52, 0)]), Color(1, 0.9, 0.55, 0.16 * b))
	draw_circle(Vector2(0, -HEIGHT), 8.0, Color("3a3c46").lerp(Color("ffe9a0"), b))
