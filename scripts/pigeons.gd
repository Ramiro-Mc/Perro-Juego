extends Node2D
## Palomas en el camino. Se espantan pasando el mouse rápido por encima.
## Si siguen ahí cuando llega el perrito, se frena a olerlas (y lo que viene, sigue viniendo).
##
## ARTE: art/objetos/paloma_*.png. Si le agregás un hijo Sprite2D, dejan de dibujarse estas palomas.

## Cuánto se queda oliéndolas el perrito.
@export var smell_time := 2.4
## Qué tan rápido hay que pasar el mouse (unidades del nivel por segundo) y cuánto recorrido hace falta.
@export var swipe_speed := 350.0
@export var swipe_amount := 90.0
const RADIUS := 46.0
const STAND := [preload("res://art/objetos/paloma_parada_1.png"), preload("res://art/objetos/paloma_parada_2.png")]
const FLY := [preload("res://art/objetos/paloma_vuela_1.png"), preload("res://art/objetos/paloma_vuela_2.png"), preload("res://art/objetos/paloma_vuela_3.png")]
## Más chicas que el resto de los objetos: son cuatro y tienen que entrar juntas.
const ART_SCALE := 0.15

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


## true mientras el perrito está parado oliéndolas.
func being_smelled() -> bool:
	return _gone and _fly < 0.0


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
		var p := Vector2(-33 + i * 22, 0)
		var look := -1.0 if i < 2 else 1.0  # dos miran para cada lado, y para ahí salen volando
		var art: Texture2D
		if _fly > 0.0:
			p += Vector2(look * (60.0 + i * 20.0) * _fly, -(150.0 + i * 25.0) * _fly)
			art = FLY[[0, 1, 2, 1][int(_time * 10.0 + i) % 4]]
		else:
			art = STAND[1 if fmod(_time + i * 0.7, 2.2) < 0.6 else 0]  # cada tanto picotea
		var size := art.get_size() * ART_SCALE
		draw_set_transform(p, 0.0, Vector2(look, 1.0))
		draw_texture_rect(art, Rect2(-size.x / 2.0, -size.y + 1.0, size.x, size.y), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
