extends Threat
## La camioneta de la perrera persigue al perrito desde la izquierda todo el nivel.
## Si la trompa lo toca, lo atrapa. NO se puede empujar: hay que tirarle cosas.
## Tiene tramos donde acelera: se ponen a mano en el nivel (scenes/objects/van_surge.tscn).
## La frenan:
##   - algo que cae, agarrado y tirado encima de ella: es lo que más la aleja, y le corta la acelerada,
##   - una bici, skate o carrito que venga de la izquierda, empujado (hoy no hay en ningún nivel): igual que lo anterior,
##   - el Muro: la aleja un poco y no la deja pasar mientras dura,
##   - el Lento: mientras dura va a la par del perrito, sin acercarse.
## El granizo no le hace nada.
## Si desde el último golpe no cayó nada para tirarle, se queda pisándole los talones (wait_distance) sin atraparlo:
## solo pierde el que tuvo con qué frenarla. Si el perrito se para a oler, ella sigue avanzando igual; con las palomas
## (que se podían espantar) también lo atrapa.
## Suelta perros en los lugares marcados a mano (scenes/objects/van_dog.tscn). Al rebotar no la chocan.

## Cuánto más rápido que el perrito avanza (píxeles por segundo).
@export var chase_gain := 26.0
## Con el perrito asustado (quieto) avanza más despacio: tiene que dar tiempo a acariciarlo.
@export var scared_chase_speed := 32.0
## A qué distancia arranca, detrás del perrito.
@export var start_distance := 340.0
## Cuánto la hace retroceder un choque (bici o lo que cae) y el Muro.
@export var crash_distance := 170.0
@export var wall_distance := 40.0
## Nunca queda más lejos que esto, por más cosas que le tiren: apenas afuera de la pantalla, siempre por volver.
@export var max_distance := 370.0
## Hasta dónde se acerca mientras no haya caído nada para tirarle.
@export var wait_distance := 170.0
## Parado a oler sin que haya caído nada: hasta acá se arrima sin atraparlo. Después afloja (píxeles por segundo) hasta wait_distance.
@export var sniff_distance := 70.0
@export var ease_off := 25.0
## Al volver a una banderita arranca por lo menos a esta distancia, para que siempre dé tiempo.
@export var retry_distance := 300.0
## Tamaño del dibujo (1 = unos 100 x 50 px). La trompa queda siempre en el mismo lugar: crece hacia atrás y hacia arriba.
@export var art_size := 1.8

## Los cuadros completos de Santiago: andando con la puerta cerrada y, cuando suelta un perro, con la puerta abierta.
const ART := [preload("res://art/objetos/camioneta_1.png"), preload("res://art/objetos/camioneta_2.png"), preload("res://art/objetos/camioneta_3.png"), preload("res://art/objetos/camioneta_4.png")]
const ART_OPEN := [preload("res://art/objetos/camioneta_abierta_1.png"), preload("res://art/objetos/camioneta_abierta_2.png"), preload("res://art/objetos/camioneta_abierta_3.png"), preload("res://art/objetos/camioneta_abierta_4.png")]
## El dibujo va a tamaño original, más grande que los demás, para que se vea bien en grande.
const ART_SCALE := 0.122
const ART_FPS := 6.0
## Acelerando, los dibujos pasan más rápido.
const SURGE_FPS := 14.0
## Dónde están la trompa y el piso en el dibujo, y cuánto miden la camioneta de largo y de alto (en píxeles del dibujo).
const ART_NOSE := Vector2(904, 434)
const ART_BODY := Vector2(841, 414)
## Dónde empieza el hueco de la puerta abierta, de atrás para adelante (en píxeles del dibujo).
const DOORWAY_X := 320.0
## Segundos que pasan entre que se abre la puerta y salta el perro.
const DOOR_TIME := 0.25
## La trompa va esta distancia adelante de la posición.
const NOSE := 36.0
## Lo atrapa cuando la trompa le toca la cola: a esta distancia entre la posición y el perrito.
const CATCH_DISTANCE := NOSE + 18.0

var _knockback := 0.0
var _knock_speed := 0.0
var _dizzy := 0.0
var _hit_by := {}  # lo que ya la chocó (para que no cuente dos veces)
var _bounce := 0.0
var _frame := 0.0
var _surge: Node2D = null  # el tramo donde está acelerando (null = va normal)
var _surge_done := ""  # el tramo que ya se cortó con un golpe: hasta el próximo no acelera
var _door_open := false
var _had_chance := false  # desde el último golpe cayó algo para tirarle: ya lo puede atrapar


func _init() -> void:
	rewind_props.append_array(["_knockback", "_knock_speed", "_dizzy", "_hit_by", "_surge_done", "_had_chance", "_door_open"])


func _ready() -> void:
	super()
	side = "chase"
	pushable = false
	push_priority = -1


## La golpea algo: retrocede `distance` píxeles en 0.6 s y queda mareada.
func knock(distance: float) -> void:
	_knockback = 0.6
	_knock_speed = distance / 0.6
	_dizzy = 1.2
	GameManager.play_sound("van_hit")


## La camioneta tal como se ve, en el mundo.
func _body() -> Rect2:
	var size := ART_BODY * ART_SCALE * art_size
	return Rect2(global_position + Vector2(NOSE - size.x, -size.y), size)


## Chocó contra el Muro: retrocede menos que con algo que le tiran.
func wall_hit() -> void:
	GameManager.play_sound("van_brake")
	knock(wall_distance)


func after_rewind() -> void:
	super()
	var dog := get_dog()
	if active and not retired and dog:
		global_position.x = minf(global_position.x, dog.global_position.x - retry_distance)


## Al volver a una banderita no se va: arranca más lejos (after_rewind). Lo que caía se despejó,
## así que no atrapa al perrito hasta que caiga otra cosa para tirarle.
func clear_for_retry(_dog: Node2D) -> void:
	_had_chance = false


## En el editor, la posición es donde está el perrito cuando arranca. Hasta entonces espera escondida.
func place_from_editor(floor_y: float) -> void:
	super(floor_y)
	position = HIDDEN_PLACE


func _on_activate(dog: Node2D) -> void:
	global_position = Vector2(dog.global_position.x - start_distance, dog.global_position.y)
	GameManager.play_sound("van_engine")


func _dangerous_now() -> bool:
	return false


func _update(delta: float) -> void:
	_bounce += delta
	_dizzy = maxf(0.0, _dizzy - delta)
	var dog := get_dog()
	if dog == null:
		return
	_check_crashes()
	_door_open = _dog_at_door()
	_update_surge(dog)
	_frame += delta * (SURGE_FPS if _surge else ART_FPS)
	if _knockback > 0.0:
		_knockback -= delta
		global_position.x -= _knock_speed * delta
		return
	var before := global_position.x
	if dog.is_scared():
		global_position.x += scared_chase_speed * delta
	elif slow < 1.0 and dog.is_walking():
		global_position.x += dog.walk_speed * delta / slow  # con el Lento va a la par: no se acerca ni se aleja
	else:
		global_position.x += (dog.walk_speed + current_gain()) * delta
	global_position.x = maxf(global_position.x, dog.global_position.x - max_distance)
	if not _had_chance:
		_had_chance = _something_to_throw(dog)
		global_position.x = minf(global_position.x, _wait_limit(dog, before, delta))
	if dog.is_alive() and dog.global_position.x - global_position.x < CATCH_DISTANCE:
		dog.die()


## true si uno de sus perros está por salir o saliendo: la puerta queda abierta hasta que pasó entero.
func _dog_at_door() -> bool:
	return get_tree().get_nodes_in_group("threats").any(func(t): return t.get("from_van") and t.active and not t.retired and t.leaving)


## La x donde empieza el hueco de la puerta, en el mundo: lo que está más atrás queda tapado por la camioneta.
func door_edge() -> float:
	return global_position.x + NOSE + (DOORWAY_X - ART_NOSE.x) * ART_SCALE * art_size


func door_open() -> bool:
	return _door_open


## Cuánto más rápido que el perrito va ahora.
func current_gain() -> float:
	return _surge.speed if _surge else chase_gain


## Hasta dónde puede avanzar mientras no haya caído nada para tirarle. Nunca se queda quieta.
func _wait_limit(dog: Node2D, before: float, delta: float) -> float:
	if dog.is_walking():
		return maxf(before + (dog.walk_speed - ease_off) * delta, dog.global_position.x - wait_distance)
	if get_tree().get_nodes_in_group("pigeons").any(func(p): return p.being_smelled()):
		return INF
	return maxf(before, dog.global_position.x - sniff_distance)


## true si está cayendo algo y ella está a tiro.
func _something_to_throw(dog: Node2D) -> bool:
	if dog.global_position.x - global_position.x > 300.0:
		return false
	return get_tree().get_nodes_in_group("threats").any(func(t): return t.has_method("can_grab") and t.active and not t.retired and t.state == t.State.FALLING)


## Acelera mientras el perrito camina por un tramo marcado, hasta que le pegan con algo.
func _update_surge(dog: Node2D) -> void:
	var before := _surge
	_surge = null
	if not dog.is_walking() or dog.is_scared():
		return  # frenado a oler no podría escaparse
	for surge in get_tree().get_nodes_in_group("van_surges"):
		if surge.contains(dog.global_position.x) and surge.name != _surge_done:
			_surge = surge
	if _surge and before == null and _knockback <= 0.0:
		GameManager.play_sound("van_engine")


## Bicis empujadas que salen volando y cosas tiradas que le pegan.
func _check_crashes() -> void:
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat == self or not threat.active or threat.retired or _hit_by.has(threat.name):
			continue
		var flying := false
		if threat.has_method("can_grab"):
			flying = threat.state == threat.State.THROWN
		elif threat.get("from_right") != null and threat.pushed and not threat.get("from_van"):  # sus perros pasan de largo
			flying = true
		if flying and _body().grow(10.0).has_point(threat.visual_position()):
			_hit_by[threat.name] = true
			if _surge:
				_surge_done = _surge.name
			_had_chance = false
			knock(crash_distance)
			GameManager.play_sound("object_hit")
			threat.retire()


func can_be_pushed() -> bool:
	return false


func about_to_hit(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < CATCH_DISTANCE + 14.0


func in_close_zone(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < CATCH_DISTANCE + 41.0


## El parabrisas: ahí va lo que le tiran.
func visual_position() -> Vector2:
	var body := _body()
	return Vector2(body.end.x - body.size.x * 0.28, body.end.y - body.size.y * 0.66)


func _draw() -> void:
	draw_offscreen_arrow()
	if has_art():
		return
	var y := -absf(sin(_bounce * 12.0)) * 1.5
	draw_set_transform(Vector2(NOSE, y), 0.0, Vector2.ONE * ART_SCALE * art_size)
	var art := ART_OPEN if _door_open else ART
	draw_texture(art[int(_frame) % art.size()], -ART_NOSE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var body := _body()
	body.position -= global_position
	if _surge and _knockback <= 0.0:
		# acelerando: rayitas de velocidad por encima del techo y del capó
		for i in 5:
			var t := fmod(_bounce * 2.2 + i * 0.37, 1.0)
			var from := Vector2(body.end.x - body.size.x * t, body.position.y - 4.0 - fmod(i * 7.0, 17.0))
			draw_line(from, from - Vector2(26, 0), Color(1, 1, 1, 0.75 * (1.0 - t)), 2.0)
	if _dizzy > 0.0:
		# estrellitas de mareo
		for i in 3:
			var a := _bounce * 6.0 + i * TAU / 3.0
			draw_circle(Vector2(body.end.x - body.size.x * 0.4 + cos(a) * 22.0, body.position.y - 8.0 + sin(a) * 5.0), 3.0, Color(1, 0.9, 0.3))
