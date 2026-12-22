extends Node2D
## Paraguas contra el granizo. Aparece mientras graniza: se agarra con el mouse y se suelta sobre el perrito.
## Queda puesto y lo sigue hasta que aguantó max_hits piedras; ahí se rompe y al rato aparece otro.
## Lo crea hail_zone.gd.
##
## ARTE: si existe res://art/paraguas.png se usa ese dibujo (64 x 48, el mango abajo al centro).

const HALF_WIDTH := 34.0
## Altura de la tela sobre el piso cuando está puesto.
const WORN_HEIGHT := 70.0
@export var max_hits := 3
## Segundos hasta que aparece otro.
@export var respawn_time := 7.0

enum State { HIDDEN, FLOATING, HELD, WORN }
var state := State.HIDDEN
var hits_left := 3
var _wait := 1.0
var _time := 0.0
var rewind_props: Array[String] = ["state", "hits_left", "_wait"]
var zone: Node2D


func _ready() -> void:
	add_to_group("grabbables")
	add_to_group("rewindable")
	z_index = 25
	visible = false


func grab_power() -> String:
	return "umbrella"


func grab_point() -> Vector2:
	return global_position


func visual_position() -> Vector2:
	return global_position


func _physics_process(delta: float) -> void:
	_time += delta
	var dog := get_tree().get_first_node_in_group("dog")
	if dog == null or zone == null:
		return
	match state:
		State.HIDDEN:
			if zone.is_active():
				_wait -= delta
				if _wait <= 0.0:
					state = State.FLOATING
					hits_left = max_hits
					global_position = dog.global_position + Vector2(150, -120)
		State.FLOATING:
			# acompaña al perrito para no quedar atrás
			global_position.x = maxf(global_position.x, dog.global_position.x + 90.0)
			global_position.y += sin(_time * 3.0) * 0.2
		State.WORN:
			global_position = dog.global_position + Vector2(0, -WORN_HEIGHT)
	if state != State.HIDDEN and not zone.is_raining():
		state = State.HIDDEN
	visible = state != State.HIDDEN
	queue_redraw()


## true si está puesto: ninguna piedra le pega al perrito.
func protects() -> bool:
	return state == State.WORN


## Una piedra bajó de old_y a new_y: ¿la frena la tela?
func blocks(x: float, old_y: float, new_y: float) -> bool:
	if state != State.WORN and state != State.HELD:
		return false
	if absf(x - global_position.x) > HALF_WIDTH or old_y > global_position.y or new_y < global_position.y:
		return false
	take_hit()
	return true


func take_hit() -> void:
	hits_left -= 1
	GameManager.play_sound("umbrella_hit")
	if hits_left <= 0:
		_break()


func _break() -> void:
	if state == State.HELD:
		var god := get_tree().get_first_node_in_group("god")
		if god:
			god.drop_held()
	state = State.HIDDEN
	_wait = respawn_time
	zone.clear_above(global_position.x)
	GameManager.play_sound("umbrella_break")


func can_grab(world: Vector2) -> bool:
	return state == State.FLOATING and world.distance_to(global_position + Vector2(0, 4)) < 38.0


func grab() -> void:
	state = State.HELD


func hold_at(world: Vector2) -> void:
	if state == State.HELD:
		global_position = world


func release(_velocity: Vector2) -> void:
	if state != State.HELD:
		return
	var dog := get_tree().get_first_node_in_group("dog")
	var near: bool = dog != null and absf(global_position.x - dog.global_position.x) < 60.0 and dog.global_position.y - global_position.y < 150.0
	state = State.WORN if near else State.FLOATING


func after_rewind() -> void:
	if state == State.HELD:
		state = State.FLOATING


func _draw() -> void:
	var path := "res://art/paraguas.png"
	if ResourceLoader.exists(path):
		draw_texture_rect(load(path), Rect2(-HALF_WIDTH, -20, HALF_WIDTH * 2.0, 51), false)
	else:
		var cloth := [Color("8a3b3b"), Color("b8483f"), Color("e0574a")][clampi(hits_left - 1, 0, 2)] as Color
		var points := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			points.append(Vector2(cos(a) * HALF_WIDTH, sin(a) * 20.0))
		draw_colored_polygon(points, cloth)
		draw_line(Vector2(0, -20), Vector2(0, 26), Color("5a4632"), 2.5)
		draw_arc(Vector2(4, 26), 4.0, 0.0, PI, 8, Color("5a4632"), 2.5)
		for i in max_hits - hits_left:  # tajos: cuánto le falta para romperse
			draw_line(Vector2(-14 + i * 22, -14), Vector2(-8 + i * 22, -2), Color(0.1, 0.1, 0.1), 2.0)
	if state == State.FLOATING:
		draw_arc(Vector2(0, 2), 38.0 + 2.0 * sin(_time * 5.0), 0.0, TAU, 32, Color(1, 1, 1, 0.6), 1.5)
