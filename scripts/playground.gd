extends Threat
## Juegos de la plaza que se mueven con un ritmo fijo: no se pueden empujar.
## Solución: cruzar justo en el hueco, sentar al perrito (S) para esperar el momento, o congelar (Espacio).
## kind: "hamaca" (va y viene), "subeybaja" (un lado golpea el piso) o "calesita" (gira y barre el camino).

@export var kind := "hamaca"
## Segundos que tarda un ciclo completo.
@export var period := 3.0
## Corre el ritmo (0 a 1) para que dos juegos no vayan iguales.
@export var phase := 0.0

var _clock := 0.0


func _init() -> void:
	rewind_props.append_array(["_clock"])


func _ready() -> void:
	super()
	side = "rhythm"
	pushable = false


func _dangerous_now() -> bool:
	return false


func _on_activate(_dog: Node2D) -> void:
	_clock = phase * period


func _update(delta: float) -> void:
	_clock += delta
	var dog := get_dog()
	if dog and dog.is_alive() and hits_at(dog.global_position.x, _clock):
		dog.die()


## true si en el tiempo t el juego golpea a un perrito parado en world_x.
func hits_at(world_x: float, t: float, margin := 0.0) -> bool:
	var dx := world_x - global_position.x
	match kind:
		"hamaca":
			var seat := _swing_seat(t)
			return seat.y > -18.0 - margin and absf(dx - seat.x) < 10.0 + margin
		"subeybaja":
			return _seesaw_down(t) > 0.75 - margin * 0.02 and absf(dx - 34.0) < 20.0 + margin
		"calesita":
			return (_carousel_sweep(t) or (margin > 0.0 and _carousel_sweep(t + 0.05))) and absf(dx) < 20.0 + margin
	return false


## Para el que planea (y para el bot de prueba): ¿si el perrito sigue caminando, pasa sin que lo golpee?
## delay: segundos que espera quieto antes de seguir (por ejemplo, si lo sentás).
## start_factor: qué tan rápido va ahora (0 = quieto, 1 = normal); arranca de a poco como el perrito.
func safe_to_cross(dog_x: float, speed: float, delay := 0.0, start_factor := 1.0, rate := 2.5) -> bool:
	var t := _clock + delay
	var x := dog_x
	var factor := start_factor
	for i in 360:
		if hits_at(x, t, 2.0):
			return false
		if x - global_position.x > 70.0:
			return true
		factor = minf(1.0, factor + rate / 60.0)
		x += speed * factor / 60.0
		t += 1.0 / 60.0
	return true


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
	# 0 = el lado de la derecha arriba, 1 = golpeando el piso (rápido al bajar, lento al subir)
	var c := _cycle(t)
	if c < 0.55:
		return c / 0.55 * 0.3
	if c < 0.65:
		return 0.3 + (c - 0.55) / 0.1 * 0.7
	if c < 0.8:
		return 1.0
	return 1.0 - (c - 0.8) / 0.2


func _carousel_angle(t: float) -> float:
	return TAU * _cycle(t)


func _carousel_sweep(t: float) -> bool:
	# 2 brazos: barren el camino cuando uno apunta hacia la pantalla
	var a := fmod(_carousel_angle(t) + 0.225, PI)
	return a < 0.45


# --- dibujo provisorio ------------------------------------------------------------

func _draw() -> void:
	if has_art():
		return
	var metal := Color("6f7d8c")
	var t := _clock
	match kind:
		"hamaca":
			draw_line(Vector2(-40, 0), Vector2(-28, -100), metal, 4.0)
			draw_line(Vector2(40, 0), Vector2(28, -100), metal, 4.0)
			draw_line(Vector2(-30, -98), Vector2(30, -98), metal, 4.0)
			var seat := _swing_seat(t)
			draw_line(Vector2(-3, -95), seat + Vector2(-8, 0), Color("444"), 1.5)
			draw_line(Vector2(3, -95), seat + Vector2(8, 0), Color("444"), 1.5)
			draw_rect(Rect2(seat + Vector2(-12, -2), Vector2(24, 6)), Color("d9534f"))
			_draw_ground_hint(0.0, 56.0, seat.y > -18.0)
		"subeybaja":
			var down := _seesaw_down(t)
			var angle := lerpf(-0.32, 0.32, down)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(0, -22)]), metal)
			var dir := Vector2(cos(angle), sin(angle))
			draw_line(Vector2(0, -22) - dir * 46.0, Vector2(0, -22) + dir * 46.0, Color("e0a030"), 6.0)
			_draw_ground_hint(34.0, 22.0, down > 0.75)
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
			_draw_ground_hint(0.0, 40.0, _carousel_sweep(t))


## Franja en el piso que marca dónde golpea (roja cuando golpea).
func _draw_ground_hint(center: float, width: float, hitting: bool) -> void:
	var c := Color(1, 0.2, 0.2, 0.45) if hitting else Color(1, 1, 1, 0.12)
	draw_rect(Rect2(center - width / 2.0, -3, width, 5), c)
