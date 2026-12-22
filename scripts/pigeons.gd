extends Node2D
## Palomas en el camino. Se espantan pasando el mouse rápido por encima.
## Si siguen ahí cuando llega el perrito, se frena a olerlas (y lo que viene, sigue viniendo).
##
## ARTE: si le agregás un hijo Sprite2D, dejan de dibujarse las palomas provisorias.

## Cuánto se queda oliéndolas el perrito.
@export var smell_time := 2.4
## Qué tan rápido hay que pasar el mouse (unidades del nivel por segundo) y cuánto recorrido hace falta.
@export var swipe_speed := 350.0
@export var swipe_amount := 90.0
const RADIUS := 46.0

var _gone := false
var _fly := 0.0
var _swipe := 0.0
var _time := 0.0
var rewind_props: Array[String] = ["_gone", "_fly"]


func _ready() -> void:
	add_to_group("pigeons")
	add_to_group("rewindable")
	z_index = 3


func center() -> Vector2:
	return global_position + Vector2(0, -10)


## true si están en el camino y el perrito está llegando.
func in_the_way(dog: Node2D) -> bool:
	var ahead := global_position.x - dog.global_position.x
	return not _gone and ahead > 0.0 and ahead < 210.0


## Lo llama el dios cuando se mueve el mouse. Devuelve true si se espantaron.
func swipe(world: Vector2, amount: float, speed: float) -> bool:
	if _gone or world.distance_to(center()) > RADIUS or speed < swipe_speed:
		return false
	_swipe += minf(amount, 60.0)  # un solo salto del mouse no alcanza
	if _swipe < swipe_amount:
		return false
	fly_away()
	return true


func fly_away() -> void:
	_gone = true
	_fly = 0.0
	GameManager.play_sound("pigeons_fly")


func after_rewind() -> void:
	_swipe = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	_swipe = maxf(0.0, _swipe - 120.0 * delta)  # hay que hacerlo de una: si te quedás corto, se vacía
	if _gone:
		_fly += delta
	else:
		var dog := get_tree().get_first_node_in_group("dog")
		if dog and dog.is_walking() and absf(global_position.x - dog.global_position.x - 34.0) < 6.0:
			dog.smell(smell_time)
			_gone = true  # después de olerlas se van solas
			_fly = -smell_time
	visible = _fly < 1.4
	queue_redraw()


func _draw() -> void:
	for child in get_children():
		if child is Sprite2D:
			return
	for i in 4:
		var p := Vector2(-24 + i * 16, 0)
		var flying := _fly > 0.0
		if flying:
			var side := -1.0 if i < 2 else 1.0
			p += Vector2(side * (60.0 + i * 20.0) * _fly, -(150.0 + i * 25.0) * _fly)
		else:
			p.y -= absf(sin(_time * 5.0 + i * 1.7)) * 2.0
		var body := [Color("8d95a8"), Color("a9afbd"), Color("757d92"), Color("c9ccd4")][i] as Color
		draw_set_transform(p + Vector2(0, -7), 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, 8.0, body)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(p + Vector2(7, -13), 4.0, body.darkened(0.2))
		draw_line(p + Vector2(10, -13), p + Vector2(14, -12), Color("e8a33d"), 2.0)
		if flying:
			var flap := sin(_time * 30.0 + i) * 9.0
			draw_line(p + Vector2(-2, -9), p + Vector2(-10, -12 - flap), body.darkened(0.1), 3.0)
			draw_line(p + Vector2(2, -9), p + Vector2(10, -12 - flap), body.darkened(0.1), 3.0)
		else:
			draw_line(p + Vector2(-2, -2), p + Vector2(-2, 1), Color("d9705a"), 1.5)
			draw_line(p + Vector2(2, -2), p + Vector2(2, 1), Color("d9705a"), 1.5)
