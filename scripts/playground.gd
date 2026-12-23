extends Threat
## Juegos de la plaza que se mueven con un ritmo fijo: no se pueden empujar.
## Mientras se mueve, toda su zona golpea: hay que frenarlo con el mouse para cruzar.
## Funciona como un juguete a cuerda: cuanto más lo sostenés, más tiempo queda quieto después de soltarlo.
## Así se pueden dejar varios frenados y usar la mano en otra cosa.
## kind: "hamaca" (va y viene), "subeybaja" (un lado golpea el piso) o "calesita" (gira y barre el camino).

@export var kind := "hamaca"
## Segundos que tarda un ciclo completo.
@export var period := 3.0
## Corre el ritmo (0 a 1) para que dos juegos no vayan iguales.
@export var phase := 0.0

var _clock := 0.0
## Segundos que va a seguir quieto después de soltarlo (la "cuerda").
var _brake := 0.0
## Cuánta cuerda junta por segundo sostenido, y el máximo.
@export var brake_per_second := 2.5
@export var brake_max := 6.0
var _held := false  # el mouse lo tiene agarrado: queda quieto
var _grace := false  # se rebobinó con el perrito adentro o pegado: no le pega hasta que pase
## Hasta qué distancia (1 segundo caminando) se perdona después de rebobinar.
const GRACE_MARGIN := 45.0


func _init() -> void:
	rewind_props.append_array(["_clock", "_brake"])


func _ready() -> void:
	super()
	side = "rhythm"
	pushable = false


func _dangerous_now() -> bool:
	return false


func _on_activate(_dog: Node2D) -> void:
	_clock = phase * period


func _update(delta: float) -> void:
	if _held:
		_brake = minf(brake_max, _brake + brake_per_second * delta / maxf(Engine.time_scale, 0.25))
	elif _brake > 0.0:
		_brake = maxf(0.0, _brake - delta)
	else:
		_clock += delta
	var dog := get_dog()
	if _grace and (dog == null or not _in_zone(dog.global_position.x, GRACE_MARGIN)):
		_grace = false
	if dog and dog.is_alive() and hits_at(dog.global_position.x):
		dog.die()


## Después de rebobinar la mano ya no lo tiene. Si el perrito quedó adentro o pegado, lo deja pasar.
func after_rewind() -> void:
	super()
	_held = false
	var dog := get_dog()
	_grace = active and dog != null and _in_zone(dog.global_position.x, GRACE_MARGIN)


# --- frenarlo con el mouse (god.gd lo trata igual que agarrar lo que cae) --------

## Poder que hace falta para agarrarlo.
func grab_power() -> String:
	return "hold"


## Zona generosa: todo el juego, no solo la parte que se mueve.
func can_grab(world: Vector2) -> bool:
	return active and Rect2(-55, -120, 110, 128).has_point(world - global_position)


func grab() -> void:
	_held = true
	GameManager.play_sound("whistle")


func hold_at(_world: Vector2) -> void:
	pass


func release(_velocity: Vector2) -> void:
	_held = false


## Quieto: agarrado o con cuerda.
func is_stopped() -> bool:
	return _held or _brake > 0.0


func is_held() -> bool:
	return _held


## Centro y ancho de la franja que golpea, según el juego.
const ZONES := {"hamaca": [0.0, 56.0], "subeybaja": [34.0, 40.0], "calesita": [0.0, 40.0]}


## true si el juego golpea a un perrito parado en world_x. No depende del momento:
## si se mueve, no hay hueco para pasar; solo frenado es seguro.
func hits_at(world_x: float, margin := 0.0) -> bool:
	return not is_stopped() and not _grace and _in_zone(world_x, margin)


func _in_zone(world_x: float, margin := 0.0) -> bool:
	var zone: Array = ZONES[kind]
	return absf(world_x - global_position.x - zone[0]) < _zone_width() / 2.0 + margin


func _zone_width() -> float:
	return ZONES[kind][1]


## Para el que planea (y para el bot de prueba): ¿si el perrito sigue caminando, pasa sin que lo golpee?
func safe_to_cross(dog_x: float, speed: float) -> bool:
	var x := dog_x
	for i in 360:
		if not _held and not _grace and i / 60.0 >= _brake and _in_zone(x, 2.0):
			return false
		if x - global_position.x > 70.0:
			return true
		x += speed / 60.0
	return true


func blocks_checkpoint(_dog: Node2D) -> bool:
	return false  # se mueve siempre igual: no molesta


func about_to_hit(dog_position: Vector2) -> bool:
	return false


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return absf(global_position.x - dog_position.x) < reach


# --- movimientos ----------------------------------------------------------------

func _cycle(t: float) -> float:
	return fmod(t, period) / period  # 0..1


func _swing_seat(t: float) -> Vector2:
	var angle := 1.0 * sin(TAU * _cycle(t))
	return Vector2(0, -95) + Vector2(sin(angle), cos(angle)) * 80.0  # cadena de 80 colgada a 95 del piso


func _seesaw_down(t: float) -> float:
	# 0 = el lado de la derecha arriba, 1 = golpeando el piso. Se mueve SIEMPRE (nunca se queda quieto
	# un rato): si pareciera quieto, el jugador creería que está frenado y en realidad golpea.
	return 0.5 - 0.5 * cos(TAU * _cycle(t))


func _carousel_angle(t: float) -> float:
	return TAU * _cycle(t)



# --- dibujo provisorio ------------------------------------------------------------

func _draw() -> void:
	if has_art():
		return
	var metal := Color("9fc3e6") if is_stopped() else Color("6f7d8c")
	var t := _clock
	match kind:
		"hamaca":
			_draw_swing(t)
			_draw_ground_hint()
		"subeybaja":
			var down := _seesaw_down(t)
			var angle := lerpf(-0.32, 0.32, down)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(0, -22)]), metal)
			var dir := Vector2(cos(angle), sin(angle))
			draw_line(Vector2(0, -22) - dir * 46.0, Vector2(0, -22) + dir * 46.0, Color("9fc3e6") if is_stopped() else Color("e0a030"), 6.0)
			_draw_ground_hint()
		"calesita":
			var a := _carousel_angle(t)
			draw_rect(Rect2(-36, -14, 72, 10), Color("d9534f"))
			draw_line(Vector2(0, -4), Vector2(0, -60), metal, 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-40, -60), Vector2(0, -80), Vector2(40, -60)]), Color("f0c040"))
			for i in 2:
				var arm := a + i * PI
				var depth := cos(arm)  # 1 = hacia la pantalla
				var x := sin(arm) * 34.0
				var col := Color("3b6ea5").lerp(Color("1b2e45"), 0.5 - depth * 0.5)
				draw_line(Vector2(0, -40), Vector2(x, -40 + depth * 8.0), col, 3.0)
				draw_rect(Rect2(Vector2(x - 7, -46 + depth * 8.0), Vector2(14, 12)), col)
			_draw_ground_hint()
	if _held:
		_draw_held_hand()
	if _brake > 0.0:
		_draw_brake()


## Hamaca dibujada: la estructura quieta y el asiento girando desde los ganchos. Azulada si está frenada.
const SWING_FRAME := preload("res://art/objetos/hamaca_estructura.png")
const SWING_SEAT := preload("res://art/objetos/hamaca_asiento.png")
const SWING_SCALE := 0.2375
const SWING_PIVOT := Vector2(0, -95)

func _draw_swing(t: float) -> void:
	var tint := Color(0.75, 0.9, 1.25) if is_stopped() else Color.WHITE
	var size := Vector2.ONE * SWING_SCALE
	var angle := (_swing_seat(t) - SWING_PIVOT).angle() - PI / 2.0
	draw_set_transform(SWING_PIVOT, angle, size)
	draw_texture(SWING_SEAT, Vector2(-65, 6), tint)  # corrido para que los ganchos queden en el eje
	draw_set_transform(SWING_PIVOT, 0.0, size)
	for x in [-14.0, 16.0]:  # une cada soga con su gancho cuando se inclina
		draw_line(Vector2(x, -4), Vector2(x, 12).rotated(angle), Color(0.09, 0.07, 0.06, 0.9), 4.0)
	draw_texture(SWING_FRAME, Vector2(-190, -44), tint)
	draw_set_transform(Vector2.ZERO)


## Reloj de la cuerda: cuánto le queda quieto. Se pone rojo cuando está por arrancar.
func _draw_brake() -> void:
	var c := Vector2(0, -112)
	var ending := not _held and _brake < 1.5
	var col := Color(1, 0.35, 0.25) if ending else Color(0.5, 0.85, 1.0)
	draw_arc(c, 17.0, 0.0, TAU, 32, Color(0, 0, 0, 0.4), 6.0)
	draw_arc(c, 17.0, -PI / 2.0, -PI / 2.0 + TAU * _brake / brake_max, 32, col, 5.0)


## La mano divina agarrando el juego: así se ve que está frenado (y que se mueve en cuanto soltás).
func _draw_held_hand() -> void:
	var c := Vector2(0, -112)
	var skin := Color(1, 0.95, 0.75, 0.95)
	draw_circle(c, 10.0, skin)
	for i in 4:
		draw_circle(c + Vector2(-7.5 + i * 5.0, 9.0), 3.2, skin)
	draw_circle(c + Vector2(-11, 1), 3.2, skin)
	# "pausa" adentro de la mano
	draw_rect(Rect2(c + Vector2(-4, -4), Vector2(3, 8)), Color("3b6ea5"))
	draw_rect(Rect2(c + Vector2(1, -4), Vector2(3, 8)), Color("3b6ea5"))


## Franja en el piso que marca dónde golpea: roja mientras se mueve, clara si está frenado.
func _draw_ground_hint() -> void:
	var zone: Array = [ZONES[kind][0], _zone_width()]
	# roja y titilando mientras se mueve (golpea en cualquier momento), clara si está frenado
	var pulse := 0.35 + 0.2 * sin(Time.get_ticks_msec() / 120.0)
	var c := Color(1, 1, 1, 0.15) if is_stopped() or _grace else Color(1, 0.2, 0.2, pulse)
	draw_rect(Rect2(zone[0] - zone[1] / 2.0, -3, zone[1], 5), c)
