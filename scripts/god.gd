extends Node2D
## El dios (el jugador). Se juega a DOS MANOS:
##
## Mano izquierda (teclado): A / W / D (o las flechas) son izquierda / fondo / derecha.
##   Doble toque (AA, WW, DD)  Empuje: saca lo liviano (bicis, skates, pelotas, perreros). Lo pesado no se mueve.
##   Mantener A, W o D         Muro: una pared de ese lado unos segundos; lo que choca rebota (también lo pesado).
##   E                         Lento: las amenazas de un lado van más lento unos segundos. El lado se apunta
##                             con el mouse: donde está el cursor respecto del perrito (pointer_side).
##   Los poderes se desbloquean de a uno (unlocks de cada nivel).
##
## Mano derecha (mouse):
##   clic sostenido sobre lo que cae      agarrarlo y tirarlo lejos, o contra una amenaza ("catch")
##   clic sostenido sobre un juego de la plaza   frenarlo; sigue quieto un rato al soltarlo ("hold")
##   clic en un reflector                 taparlo unos segundos ("cover")
##   clic en un farol                     prenderlo (se apaga solo)
##   pasar rápido el mouse                espantar palomas
##   arrastrar el paraguas al perrito     lo cubre del granizo
##   arrastrar de un borde de un pozo al otro   tender un puente ("bridge")
##   el cursor ilumina en la oscuridad    linterna ("light", lo maneja el nivel)
##   de qué lado del perrito está         hacia dónde sale el Lento (E)
##   mover el mouse (o mantener clic) encima del perrito    acariciarlo cuando está asustado ("pet")
##   clic en las piedras de granizo        deshacerlas ("cloud")
##
## Cada poder de teclado tiene su recarga. La del Empuje vuelve al instante si empujó algo; errar la gasta
## (push_refund = false vuelve a la regla anterior: la gasta el que pega y errar es gratis).

signal hand_hit  ## la Mano empujó algo (para el temblorcito de cámara)

## Teclas de dirección (lados de donde vienen las amenazas).
const KEYS := {"left": "A", "right": "D", "back": "W"}
const KEYBOARD_POWERS := ["push", "wall", "slow"]
const DIRECTIONS := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "back": Vector2.UP}
const TUTORIAL_COLOR := Color("fff8ec")
const WALL_COLOR := Color(1.0, 0.85, 0.4)
const SLOW_COLOR := Color(0.5, 0.75, 1.0)

## Distancia al perrito dentro de la cual la Mano divina alcanza a una amenaza.
@export var reach := 200.0
@export var push_cooldown := 0.8
## true: empujar algo devuelve la recarga y errar la gasta. false: al revés (la regla anterior).
@export var push_refund := true
@export var wall_cooldown := 5.0
## Cuánto dura el muro (segundos de juego).
@export var wall_time := 3.5
@export var slow_cooldown := 8.0
## Cuánto dura el tiempo lento y a qué velocidad van las amenazas de ese lado.
@export var slow_time := 4.0
@export var slow_factor := 0.3
## A qué distancia del centro del perrito se para el muro.
const WALL_DISTANCE := 58.0
## Cámara lenta de "casi": cuánto dura (segundos reales) y qué tan lento.
@export var near_miss_time := 0.7
@export var near_miss_scale := 0.2
## Cuánto hay que mover el mouse encima del perrito para calmarlo (en píxeles).
@export var pet_amount := 400.0
## Si en vez de mover el mouse mantiene clic encima del perrito, se calma en estos segundos (reales, sin contar la cámara lenta).
@export var pet_hold_time := 0.8
## Tiempo mínimo entre dos clics que deshacen granizo.
@export var zap_cooldown := 0.2

var dog: Node2D
var enabled := true
## Poderes de este nivel (los pone el nivel).
var unlocked: Array = []
var cooldowns := {"push": 0.0, "wall": 0.0, "slow": 0.0}
## Muros y tiempo lento activos: lado -> segundos que le quedan.
var walls := {}
var slows := {}
## Distingue el doble toque (Empuje) de mantener (Muro).
var keys := DirectionKeys.new()
var _van_walled := {}  # camionetas que ya chocaron contra este muro
## Cámara lenta de "casi": cada cuántos segundos puede volver a pasar.
@export var near_miss_every := 20.0
var _near_miss_ready_at := 3000
var _zap_cooldown := 0.0

var pointer_screen := Vector2(320, 180)  # dónde está el mouse en la pantalla
var _pointer_prev := Vector2.ZERO
var _pointer_velocity := Vector2.ZERO
var _held: Node2D = null  # lo que está agarrando el mouse
var _bridge_from = null  # Vector2 donde empezó a trazar un puente
var _bridge_pit: Node2D = null
var _pet_progress := 0.0
var _petting := false  # el clic está apretado y no agarró nada
var _last_motion := 0.0
var _near_miss_target: Node2D = null
var _near_miss_end := 0
var _ring_flash := 0.0  # > 0 mientras titila el círculo después de un empujón al vacío
var _effects: Array = []  # {"pos": Vector2, "age": float, "ok": bool}


## Capa de las teclas de las amenazas: por encima del mundo y debajo de la oscuridad (que está en 90).
const KEYS_Z := 89
var _keys_layer := Node2D.new()


func _ready() -> void:
	add_to_group("god")
	z_index = 100
	_keys_layer.z_as_relative = false
	_keys_layer.z_index = KEYS_Z
	_keys_layer.draw.connect(_draw_world_keys)
	add_child(_keys_layer)


func pointer_world() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * pointer_screen


func cooldown_max() -> Dictionary:
	return {"push": push_cooldown, "wall": wall_cooldown, "slow": slow_cooldown}


func _process(delta: float) -> void:
	for key in cooldowns:
		cooldowns[key] = maxf(0.0, cooldowns[key] - delta)
	_zap_cooldown = maxf(0.0, _zap_cooldown - delta)
	_update_hold()
	_update_walls(delta)
	_update_slows(delta)
	var world := pointer_world()
	if delta > 0.0:
		_pointer_velocity = _pointer_velocity.lerp((world - _pointer_prev) / delta, 0.5)
	_pointer_prev = world
	if _held:
		if not enabled or not is_instance_valid(_held):
			_release_held()
		else:
			_held.hold_at(world)
	_update_cursor(world)
	if _petting and enabled:
		_pet(pet_amount / pet_hold_time * delta / maxf(Engine.time_scale, 0.01))
	_update_near_miss()
	_update_tutorial()
	_ring_flash = maxf(_ring_flash - delta, 0.0)
	_update_hints(delta / maxf(Engine.time_scale, 0.01))
	for effect in _effects:
		effect["age"] += delta
	_effects = _effects.filter(func(e): return e["age"] < 0.5)
	queue_redraw()
	_keys_layer.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer_screen = event.position
	if not enabled or dog == null:
		return
	var side := DirectionKeys.side_pressed(event)
	if side != "":
		if keys.press(side):
			use_power("push", side)
	elif event.is_action_pressed("power_slow"):
		_use_slow()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_press(pointer_world())
			_petting = _held == null and _bridge_from == null
		else:
			_petting = false
			_mouse_release(pointer_world())
	elif event is InputEventMouseMotion:
		_mouse_motion(event.relative / get_viewport().get_canvas_transform().get_scale())


## Qué conviene usar ahora contra esta amenaza: lo que la saca o, si hace falta el Muro y todavía se está
## recargando, Lento para mantenerla a raya mientras tanto.
func suggested_power(threat: Threat) -> String:
	var power: String = threat.needed_power()
	if power != "wall" or cooldowns["wall"] <= WALL_ALMOST_READY or walls.has(threat.side):
		return power
	if "slow" in unlocked and cooldowns["slow"] <= 0.0 and not slows.has(threat.side):
		return "slow"
	return power


## Si al Muro le falta menos que esto (segundos), conviene esperarlo en vez de gastar Lento.
const WALL_ALMOST_READY := 0.8


## Lugares ocupados por teclas en este cuadro, para que los carteles de ayuda no las tapen.
var _key_spots: Array[Rect2] = []


## Las teclas que se muestran arriba de una amenaza: cómo se aprieta el poder que sirve ahora.
func _draw_threat_keys(threat: Threat, pos: Vector2, height: float, ready: bool, close: bool) -> void:
	_key_spots.append(Rect2(pos - Vector2(height * 1.2, height * 1.2), Vector2(height * 2.4, height * 2.4)))
	var power := suggested_power(threat)
	if power == "slow" and pointer_side() != threat.side:
		_draw_aim_prompt(_keys_layer, pos, threat.side, height, 1.0 if ready else 0.4)
		return
	draw_power_keys(_keys_layer, pos, power, KEYS[threat.side], height, 1.0 if ready else 0.4, close)
	if power != "slow":  # flechita debajo de las teclas: hacia dónde sale
		_draw_push_arrow(_keys_layer, pos + Vector2(0, height * 0.9), threat.side, ready, close)


## Cómo se usa cada poder, dibujado: Empuje = la dirección dos veces (se aprietan una atrás de la otra),
## Muro = la dirección hundida con una barra que se llena (mantener), Lento = E.
static func draw_power_keys(ci: CanvasItem, pos: Vector2, power: String, dir_key: String, height: float, alpha := 1.0, gold := false) -> void:
	var t := fmod(Time.get_ticks_msec() / 1000.0, 1.0)
	match power:
		"push":
			for i in 2:
				var down := t >= i * 0.22 and t < i * 0.22 + 0.14
				var at := pos + Vector2(height * (-0.66 if i == 0 else 0.66), height * 0.12 if down else 0.0)
				KeyCap.draw_key(ci, at, dir_key, height * (0.92 if down else 1.0), alpha, gold)
		"wall":
			var filled := clampf(t / 0.7, 0.0, 1.0)
			pos.y -= height * 0.5  # lugar para la barra
			KeyCap.draw_key(ci, pos + Vector2(0, height * 0.1), dir_key, height * 0.95, alpha, gold)
			var bar := Rect2(pos + Vector2(-height * 0.7, height * 0.8), Vector2(height * 1.4, height * 0.24))
			WoodSign.draw_bar(ci, bar, filled, WALL_COLOR, alpha)
		"slow":
			var down := t < 0.2
			KeyCap.draw_key(ci, pos + Vector2(0, height * 0.12 if down else 0.0), "E", height * (0.92 if down else 1.0), alpha, gold)


## Para el Lento con el mouse en otro lado: un mouse que se mueve hacia la amenaza ("primero apuntá acá").
## Cuando el cursor llega a ese lado, aparece la E.
func _draw_aim_prompt(ci: CanvasItem, pos: Vector2, side: String, height: float, alpha := 1.0) -> void:
	var dir: Vector2 = DIRECTIONS[side]
	var move := fmod(Time.get_ticks_msec() / 700.0, 1.0)
	KeyCap.draw_key(ci, pos + dir * (move * 12.0 - 6.0), "MOUSE", height, alpha)
	_draw_chevrons(ci, pos + dir * (height * 0.5 + 12.0), dir, alpha)


const SLOW_ARROWS := preload("res://art/ui/avisos/flechas_lento.png")
const SLOW_ARROWS_SIZE := Vector2(22.8, 20.0)

func _draw_chevrons(ci: CanvasItem, pos: Vector2, dir: Vector2, alpha: float) -> void:
	# el dibujo mira a la derecha: a la izquierda se espeja y hacia el fondo se gira
	ci.draw_set_transform(pos + dir * 4.0, -PI / 2.0 if dir == Vector2.UP else 0.0, Vector2(-1.0 if dir == Vector2.LEFT else 1.0, 1.0))
	ci.draw_texture_rect(SLOW_ARROWS, Rect2(-SLOW_ARROWS_SIZE / 2.0, SLOW_ARROWS_SIZE), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO)


## Flechita que sale de la tecla hacia donde la amenaza va a salir empujada.
func _draw_push_arrow(ci: CanvasItem, pos: Vector2, side: String, ready: bool, close: bool) -> void:
	var dir: Vector2 = DIRECTIONS[side]
	var start := pos - dir * 6.0 if side != "back" else pos + Vector2(0, 4)
	var end := start + dir * 12.0
	var arrow_color := Color(1, 0.8, 0.25) if close else Color(1, 1, 1, 0.9 if ready else 0.4)
	ci.draw_line(start, end, arrow_color, 3.0)
	ci.draw_colored_polygon(PackedVector2Array([end + dir * 6.0, end + dir.orthogonal() * 5.0, end - dir.orthogonal() * 5.0]), arrow_color)


# ------------------------------------------------------------------ teclado

## Se mantuvo una dirección: Muro de ese lado.
func _update_hold() -> void:
	if not enabled or dog == null:
		keys.clear()
		return
	var side := keys.update()
	if side != "":
		use_power("wall", side)


## E: Lento, hacia el lado donde está el mouse. Si de ese lado no viene nada, no gasta la recarga.
func _use_slow() -> void:
	if not "slow" in unlocked:
		return
	var side := pointer_side()
	# mientras se enseña, solo vale apuntando a la amenaza: si no, se aprende mal y se gasta
	var wrong: bool = tutorial_power == "slow" and _tutorial_target is Threat and side != power_side(_tutorial_target)
	if wrong or (cooldowns["slow"] <= 0.0 and not _something_comes(side)):
		var text := "aim with the mouse" if wrong else "nothing coming from there"
		_effects.append({"pos": dog.global_position + AIM_OFFSETS[side], "age": 0.0, "ok": false, "text": text})
		GameManager.play_sound("miss", -6.0)
		return
	use_power("slow", side)


## De qué lado del perrito está el mouse: "back" si está arriba de él (una franja que se abre hacia arriba),
## si no "left" o "right".
const AIM_CENTER := Vector2(0, -30)  # centro del cuerpo, desde los pies
const AIM_BACK_ABOVE := 45.0  # desde qué altura sobre el centro empieza la franja del fondo
const AIM_BACK_HALF := 45.0  # medio ancho mínimo de esa franja
const AIM_BACK_OPENING := 0.6  # cuánto se abre por cada píxel que sube
## Dónde se dibuja hacia dónde apunta el Lento, desde los pies del perrito.
const AIM_OFFSETS := {"left": Vector2(-84, -30), "right": Vector2(84, -30), "back": Vector2(0, -98)}


func pointer_side() -> String:
	var rel: Vector2 = pointer_world() - (dog.global_position + AIM_CENTER)
	if -rel.y > AIM_BACK_ABOVE and absf(rel.x) < maxf(AIM_BACK_HALF, -rel.y * AIM_BACK_OPENING):
		return "back"
	return "left" if rel.x < 0.0 else "right"


## true si hay alguna amenaza viniendo de ese lado (las que el Lento puede frenar).
func _something_comes(side: String) -> bool:
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.active and not threat.pushed and not threat.retired and power_side(threat) == side:
			return true
	return false


func use_power(power: String, side: String) -> void:
	if not power in unlocked or not side in unlocked_sides():
		return
	if cooldowns[power] > 0.0:
		_effects.append({"pos": dog.global_position + Vector2(0, -70), "age": 0.0, "ok": false, "text": "recharging"})
		GameManager.play_sound("miss", -6.0)
		return
	match power:
		"push":
			_push(side)
		"wall":
			cooldowns["wall"] = wall_cooldown
			walls[side] = wall_time
			slows.erase(side)  # si estaba en Lento, vuelve a su velocidad y choca contra el muro antes de que se vaya
			_van_walled.clear()
			_learn("wall")
			GameManager.play_sound("wall")
		"slow":
			cooldowns["slow"] = slow_cooldown
			slows[side] = slow_time
			_learn("slow")
			GameManager.play_sound("slow")


## Lados a los que se puede apuntar en este nivel (el fondo solo si hay cosas que salen de atrás).
func unlocked_sides() -> Array:
	return ["left", "right", "back"]


func _push(side: String) -> void:
	var target := _closest_threat(side, false)
	if target and target.in_reach(dog.global_position, reach):
		cooldowns["push"] = 0.0 if push_refund else push_cooldown  # acertar devuelve la recarga
		_learn("push")
		_effects.append({"pos": target.visual_position(), "age": 0.0, "ok": true})
		if target.in_close_zone(dog.global_position):
			GameManager.run_saves += 1  # salvada al límite (tecla dorada), para la pantalla final
		target.push()
		hand_hit.emit()
		_hitstop()
		return
	# Errar (al vacío o contra algo pesado) gasta la recarga. En las enseñanzas no: el tiempo va muy lento
	# y la recarga duraría varios segundos reales.
	if push_refund and tutorial_power == "":
		cooldowns["push"] = push_cooldown
	var heavy := _closest_threat(side, true)
	var offsets := {"left": Vector2(-60, -20), "right": Vector2(60, -20), "back": Vector2(0, -50)}
	if heavy and heavy.in_reach(dog.global_position, reach):
		_effects.append({"pos": heavy.visual_position(), "age": 0.0, "ok": false, "text": "Heavy! Hold %s" % KEYS[side] if "wall" in unlocked else "Heavy!"})
	else:
		_effects.append({"pos": dog.global_position + offsets[side], "age": 0.0, "ok": false})
		_ring_flash = 0.5  # el círculo titila: "solo alcanzo lo que está acá adentro"
	GameManager.play_sound("miss", -6.0)


## De qué lado viene una amenaza para los poderes (la camioneta viene por la izquierda).
static func power_side(threat: Threat) -> String:
	return "left" if threat.side == "chase" else threat.side


## El muro: lo que llega a la pared rebota (lo liviano y lo pesado). La camioneta choca y retrocede.
func _update_walls(delta: float) -> void:
	for side in walls.keys():
		walls[side] -= delta
		if walls[side] <= 0.0:
			walls.erase(side)
			continue
		for threat in get_tree().get_nodes_in_group("threats"):
			if not threat.active or threat.pushed or threat.retired or power_side(threat) != side:
				continue
			if threat.side == "chase":
				if dog.global_position.x - threat.global_position.x >= WALL_DISTANCE + 50.0:
					continue
				if _van_walled.has(threat):
					threat.global_position.x = dog.global_position.x - WALL_DISTANCE - 50.0  # el muro sigue: no pasa
				else:
					_van_walled[threat] = true
					threat.wall_hit()
					_effects.append({"pos": dog.global_position + Vector2(-WALL_DISTANCE, -30), "age": 0.0, "ok": true})
				continue
			if not threat.side in KEYS or not threat.pushable:
				continue
			if threat.hits_wall(dog.global_position, WALL_DISTANCE):
				threat.wall_hit()
				_effects.append({"pos": threat.visual_position(), "age": 0.0, "ok": true})
				hand_hit.emit()
				_hitstop()


## Tiempo lento: las amenazas del lado elegido van más lento.
func _update_slows(delta: float) -> void:
	for side in slows.keys():
		slows[side] -= delta
		if slows[side] <= 0.0:
			slows.erase(side)
	for threat in get_tree().get_nodes_in_group("threats"):
		threat.slow = slow_factor if slows.has(power_side(threat)) else 1.0


# ------------------------------------------------------------------ cursor
# El cursor cambia según lo que hace la mano. Dibujos en res://art/cursor/<nombre>.png
# (48 x 48, ver ASSETS.md). Con granizo no hay cursor del sistema: la nube dibujada es el cursor,
# salvo encima de algo que se agarra (mano), de un pozo (tabla) o de Corki asustado (acariciar).
const CURSOR_HOTSPOTS := {"mano": Vector2(28, 28), "agarrar": Vector2(28, 28), "acariciar": Vector2(25, 24),
		"tapar": Vector2(45, 46), "tabla": Vector2(8, 36)}
const CLOUD := preload("res://art/objetos/nube.png")
const CLOUD_SIZE := Vector2(46.0, 28.0)
var _cursor := ""


func _update_cursor(world: Vector2) -> void:
	var wanted := "mano"
	if not enabled:
		wanted = "mano"
	elif _bridge_from != null:
		wanted = "tabla"
	elif _held != null:
		wanted = "agarrar"
	elif cloud_active():
		wanted = _hail_cursor(world)
	elif "pet" in unlocked and dog != null and dog.is_scared() and world.distance_to(dog.global_position + Vector2(0, -25)) < 70.0:
		wanted = "acariciar"
	elif "cover" in unlocked and _over_light(world):
		wanted = "tapar"
	elif "bridge" in unlocked and _near_pit_edge(world):
		wanted = "tabla"
	_set_cursor(wanted)


## Con granizo: lo mismo que va a hacer el clic. Una piedra bajo el mouse le gana a todo (ver _mouse_press).
func _hail_cursor(world: Vector2) -> String:
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		if zone.is_raining() and zone.stone_at(world) >= 0:
			return "nube"
	var target := _grab_target(world)
	if target["pit"] != null:
		return "tabla"
	if target["node"] != null:
		return "mano"
	if "pet" in unlocked and dog != null and dog.is_scared() and world.distance_to(dog.global_position + Vector2(0, -25)) < 70.0:
		return "acariciar"
	return "nube"


func _set_cursor(cursor_name: String) -> void:
	if cursor_name == _cursor:
		return
	_cursor = cursor_name
	if cursor_name == "nube":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var path := "res://art/cursor/%s.png" % cursor_name
	if ResourceLoader.exists(path):
		Input.set_custom_mouse_cursor(load(path), Input.CURSOR_ARROW, CURSOR_HOTSPOTS.get(cursor_name, Vector2.ZERO))


func _over_light(world: Vector2) -> bool:
	for light in get_tree().get_nodes_in_group("searchlights"):
		if world.distance_to(light.lamp_position()) < 44.0:
			return true
	return false


func _near_pit_edge(world: Vector2) -> bool:
	for pit in get_tree().get_nodes_in_group("threats"):
		if pit.has_method("try_bridge") and pit.active and not pit.bridged:
			if world.distance_to(pit.left_edge()) < 30.0 or world.distance_to(pit.right_edge()) < 30.0:
				return true
	return false


## Al abrir la pausa: la mano suelta lo que tenía (el clic se va a soltar en el menú).
func release_all() -> void:
	if _held:
		_release_held()
	_bridge_from = null
	_bridge_pit = null
	keys.clear()


## Al cerrar la pausa o un cartel: vuelve a poner el cursor que corresponde.
func refresh_cursor() -> void:
	pointer_screen = get_viewport().get_mouse_position()  # pudo moverse mientras el juego estaba frenado
	_cursor = ""
	_update_cursor(pointer_world())


func _exit_tree() -> void:
	# fuera del nivel (menú, slides) vuelve la mano abierta
	GameManager.show_open_hand()


## Pausa cortita al empujar (hitstop): el golpe se siente. Solo si el tiempo va normal
## (no pisa la cámara lenta de la enseñanza ni la de "¡TE VIERON!").
const HITSTOP_TIME := 0.06
const HITSTOP_SCALE := 0.05


func _hitstop() -> void:
	if Engine.time_scale < 0.99:
		return
	Engine.time_scale = HITSTOP_SCALE
	get_tree().create_timer(HITSTOP_TIME, true, false, true).timeout.connect(func():
		if is_equal_approx(Engine.time_scale, HITSTOP_SCALE):
			Engine.time_scale = 1.0)


## Después de rebobinar unos segundos: la mano suelta todo y las recargas quedan listas.
func reset_after_rewind() -> void:
	_held = null
	_bridge_from = null
	_bridge_pit = null
	keys.clear()
	walls.clear()
	slows.clear()
	for key in cooldowns:
		cooldowns[key] = 0.0
	_near_miss_target = null
	tutorial_power = ""
	_tutorial_target = null


## La amenaza de ese lado que más conviene: liviana (heavy = false) o pesada (true).
func _closest_threat(side: String, heavy: bool) -> Threat:
	var best: Threat = null
	var best_key := -INF
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side != side or not threat.can_be_pushed() or threat.heavy != heavy:
			continue
		var distance: float = absf(threat.global_position.x - dog.global_position.x)
		# primero lo que está al alcance, después la prioridad, después lo más cerca
		var key: float = (100000.0 if threat.in_reach(dog.global_position, reach) else 0.0) + threat.push_priority * 10000.0 - distance
		if best == null or key > best_key:
			best = threat
			best_key = key
	return best


## Un juego de la plaza que está adelante, suelto, y le pegaría al perrito si sigue caminando.
func _playground_blocks(threat: Threat) -> bool:
	return threat.in_reach(dog.global_position, minf(reach, 150.0)) and threat.global_position.x > dog.global_position.x \
			and dog.is_walking() and not threat.is_held() \
			and not threat.safe_to_cross(dog.global_position.x, dog.current_speed())


# ------------------------------------------------------------------ mouse

## Prioridad del clic: de todo lo que se puede agarrar acá (lo que cae, huesitos, juegos de la plaza,
## bordes de pozos), gana lo que está más cerca del mouse. "pit" y "node": null si no hay.
func _grab_target(world: Vector2) -> Dictionary:
	var best = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("threats") + get_tree().get_nodes_in_group("bones") + get_tree().get_nodes_in_group("grabbables"):
		if not node.has_method("can_grab") or not node.can_grab(world):
			continue
		if node.has_method("grab_power"):
			if not node.grab_power() in unlocked and not node.grab_power() in ALWAYS:
				continue
		elif node is Threat and not "catch" in unlocked:
			continue
		var d: float = world.distance_to(_grab_point(node))
		if d < best_d:
			best = node
			best_d = d
	var best_pit = null
	if "bridge" in unlocked:
		for pit in get_tree().get_nodes_in_group("threats"):
			if pit.has_method("try_bridge") and pit.active and not pit.bridged:
				var d := minf(world.distance_to(pit.left_edge()), world.distance_to(pit.right_edge()))
				if d < 30.0 and d < best_d:
					best_pit = pit
					best_d = d
	return {"node": best, "pit": best_pit, "distance": best_d}


func _mouse_press(world: Vector2) -> void:
	var target := _grab_target(world)
	var best = target["node"]
	var best_pit = target["pit"]
	var best_d: float = target["distance"]
	# una piedra de granizo justo bajo el mouse le gana a todo (hay que reaccionar rápido)
	if "cloud" in unlocked and _zap_cooldown <= 0.0:
		for zone in get_tree().get_nodes_in_group("hail_zones"):
			if zone.is_raining() and zone.zap(world):
				_zap_cooldown = zap_cooldown
				_effects.append({"pos": world, "age": 0.0, "ok": true})
				GameManager.play_sound("hail_zap")
				_learn("cloud")
				return
	# clics sueltos: tapar un reflector o prender un farol
	var click_target = null
	if "cover" in unlocked:
		for light in get_tree().get_nodes_in_group("searchlights"):
			var d := world.distance_to(light.lamp_position())
			if d < 44.0 and d < best_d:
				click_target = light
				best_d = d
	for lamp in get_tree().get_nodes_in_group("street_lamps"):
		var d := world.distance_to(lamp.bulb_position())
		if lamp.can_click(world) and d < best_d:
			click_target = lamp
			best_d = d
	if click_target != null:
		_effects.append({"pos": world, "age": 0.0, "ok": true})
		if click_target.has_method("turn_on"):
			click_target.turn_on()
			_learn("lamp")
		else:
			click_target.cover()
			_learn("cover")
		return
	if best_pit != null:
		_bridge_from = world
		_bridge_pit = best_pit
		return
	if best != null:
		_held = best
		best.grab()
		if best.has_method("grab_power"):
			_learn(best.grab_power())
		else:
			_learn("catch" if best is Threat else "bone")


## Dónde "está" cada cosa para comparar distancias al clic.
func _grab_point(node: Node2D) -> Vector2:
	if node.has_method("grab_point"):
		return node.grab_point()
	if node.has_method("grab_power"):
		return node.global_position + Vector2(0, -60)  # el centro del juego de la plaza
	if node.has_method("visual_position"):
		return node.visual_position()
	return node.global_position


func _mouse_release(world: Vector2) -> void:
	if _held:
		_release_held()
	if _bridge_from != null:
		if is_instance_valid(_bridge_pit) and _bridge_pit.try_bridge(_bridge_from, world):
			_learn("bridge")
			_effects.append({"pos": _bridge_pit.visual_position(), "age": 0.0, "ok": true})
		_bridge_from = null
		_bridge_pit = null


## Suelta lo que tiene agarrado (lo usa lo que cae para soltarse solo cuando ya está lejos).
func drop_held() -> void:
	if _held:
		_release_held.call_deferred()


func _release_held() -> void:
	if is_instance_valid(_held):
		_held.release(_pointer_velocity)
	_held = null


func _mouse_motion(relative_world: Vector2) -> void:
	# Palomas: se espantan pasando el mouse rápido
	var now := Time.get_ticks_usec() / 1000000.0
	var swipe_speed := relative_world.length() / clampf(now - _last_motion, 0.004, 0.5)
	_last_motion = now
	for flock in get_tree().get_nodes_in_group("pigeons"):
		if flock.swipe(pointer_world(), relative_world.length(), swipe_speed):
			_learn("pigeons")
	_pet(absf(relative_world.x))


## Caricias: mover el mouse de un lado a otro, o mantener clic, encima del perrito asustado.
func _pet(amount: float) -> void:
	if dog == null or not "pet" in unlocked or not dog.is_scared():
		return
	if pointer_world().distance_to(dog.global_position + Vector2(0, -25)) < 52.0:
		_pet_progress += amount
		if _pet_progress >= pet_amount:
			_pet_progress = 0.0
			dog.calm()
			_learn("pet")


## Con granizo, el cursor es una nubecita que deshace piedras con clic.
func cloud_active() -> bool:
	if not "cloud" in unlocked:
		return false
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		if zone.is_raining():
			return true
	return false


# ------------------------------------------------------------------ enseñanza

## La primera vez que aparece algo que se resuelve con un control que todavía no usaste,
## el tiempo se pone muy lento y aparece la tecla (o el mouse) con un textito. Sigue lento hasta que lo usás.
## Cosas del mouse que no dependen de los poderes del nivel.
const ALWAYS := ["bone", "lamp", "umbrella", "pigeons"]

## Una frase corta por control: la tecla dibujada ya dice qué apretar.
## Las de los poderes de teclado dependen del lado: las dibuja draw_power_keys.
const TUTORIAL := {
	"push": ["", "Quick double tap!"],
	"wall": ["", "Yellow means heavy! Press and hold"],
	"slow": ["", "While your wall recharges, slow the threats on this side"],
	"hold": ["CLIC", "Hold it: then it stays still"],
	"catch": ["CLIC", "Grab it and throw it away"],
	"bridge": ["CLIC", "Connect both edges on holes to cover them"],
	"pet": ["CARICIA", "You can pet Corki when he gets scared"],
	"cover": ["CLIC", "With your mouse, cover the lights for a short time"],
	"cloud": ["CLIC", "Click the hailstones to break them"],
	"bone": ["CLIC", "Take it to him!"],
	"lamp": ["CLIC", "Click on light poles to turn them on"],
	"umbrella": ["CLIC", "Use the umbrella to block some of the hail"],
	"pigeons": ["MOUSE", "Shoo them! Move the mouse fast"],
}


## Tecla y texto de la enseñanza.
func tutorial_info(power: String) -> Array:
	return TUTORIAL[power].duplicate()


## Qué tan lento va el tiempo mientras enseña.
@export var tutorial_scale := 0.12
## Nivel a oscuras (lo pone el nivel).
var dark_level := false
var tutorial_power := ""
var _tutorial_target: Node2D = null


func _learn(power: String) -> void:
	GameManager.learned[power] = true
	if tutorial_power == power:
		_end_tutorial()


func _end_tutorial() -> void:
	tutorial_power = ""
	_tutorial_target = null
	if dog and dog.is_alive():
		Engine.time_scale = 1.0


func _start_tutorial(power: String, target: Node2D) -> void:
	tutorial_power = power
	_tutorial_target = target
	Engine.time_scale = tutorial_scale
	GameManager.play_sound("tutorial")


func _needs_tutorial(power: String) -> bool:
	return (power in unlocked or power in ALWAYS) and not GameManager.knows(power)


func _update_tutorial() -> void:
	if dog == null:
		return
	if tutorial_power != "":
		var gone: bool = not is_instance_valid(_tutorial_target) or not _tutorial_target.visible
		if _tutorial_target is Threat:
			gone = gone or _tutorial_target.pushed or _tutorial_target.retired
		if not dog.is_alive():
			tutorial_power = ""
			_tutorial_target = null
		elif tutorial_power == "cloud" and _tutorial_target.dangerous_stone(dog) == null:
			_end_tutorial()  # le pusieron el paraguas: ya no hay peligro, se enseña con la próxima
		elif tutorial_power == "pet" and not dog.is_scared():
			_end_tutorial()  # se le pasó solo: se enseña con el próximo susto
		elif gone:
			_end_tutorial()
		return
	if not enabled or not dog.is_alive() or _near_miss_target != null:
		return
	var candidate := _tutorial_candidate()
	if not candidate.is_empty():
		_start_tutorial(candidate[0], candidate[1])


func _tutorial_candidate() -> Array:
	if dog.is_covering_eyes() and _needs_tutorial("pet"):  # antes no: primero se ve cómo se asusta
		return ["pet", dog]
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.active or threat.pushed or threat.retired:
			continue
		if threat.side in KEYS and threat.can_be_pushed() and threat.in_reach(dog.global_position, reach):
			var power := suggested_power(threat)
			if _needs_tutorial(power):
				return [power, threat]
		elif threat.side == "mouse" and threat.has_method("can_grab") and threat.state == 0 and threat.in_reach(dog.global_position, reach) and _needs_tutorial("catch"):
			return ["catch", threat]
		elif threat.has_method("try_bridge") and threat.in_reach(dog.global_position, reach) and _needs_tutorial("bridge"):
			return ["bridge", threat]
		elif threat.side == "rhythm" and _needs_tutorial("hold") and _playground_blocks(threat):
			return ["hold", threat]
	if _needs_tutorial("cover"):
		for light in get_tree().get_nodes_in_group("searchlights"):
			if light.on_screen() and light.global_position.x > dog.global_position.x:
				return ["cover", light]
	if _needs_tutorial("cloud"):
		for zone in get_tree().get_nodes_in_group("hail_zones"):
			if zone.is_active() and zone.ready_to_teach(dog):
				return ["cloud", zone]
	if _needs_tutorial("lamp"):
		for lamp in get_tree().get_nodes_in_group("street_lamps"):
			if lamp.needs_light(dog):
				return ["lamp", lamp]
	if _needs_tutorial("pigeons"):
		for flock in get_tree().get_nodes_in_group("pigeons"):
			if flock.in_the_way(dog):
				return ["pigeons", flock]
	if _needs_tutorial("umbrella") and GameManager.knows("cloud"):
		for umbrella in get_tree().get_nodes_in_group("grabbables"):
			if umbrella.state == umbrella.State.FLOATING:
				return ["umbrella", umbrella]
	if _needs_tutorial("bone"):
		for bone in get_tree().get_nodes_in_group("bones"):
			if bone.state == 1:
				return ["bone", bone]
	return []


func _tutorial_anchor() -> Vector2:
	var target := _tutorial_target
	match tutorial_power:
		"cover":
			return target.lamp_position() + Vector2(0, -10)
		"cloud":
			var stone = target.dangerous_stone(dog)
			if stone != null:
				return target.stone_position(stone)
			return dog.global_position + Vector2(0, -60)
		"lamp":
			return target.bulb_position()
		"pigeons":
			return target.center()
		"hold":
			return target.global_position + Vector2(0, -60)
		"pet":
			return dog.global_position + Vector2(0, -50)
	if target.has_method("visual_position"):
		return target.visual_position()
	return target.global_position


## true si el cartel de la enseñanza ya muestra la tecla de esto: la de siempre no se dibuja, así no sale dos veces.
func is_teaching(target: Node2D) -> bool:
	return tutorial_power != "" and target == _tutorial_target


func _draw_tutorial() -> void:
	if tutorial_power == "" or not is_instance_valid(_tutorial_target):
		return
	var info := tutorial_info(tutorial_power)
	if tutorial_power == "bridge" and _tutorial_target.has_method("left_edge"):
		_draw_bridge_demo(_tutorial_target)
	var arrow_side := ""
	if tutorial_power in KEYBOARD_POWERS and _tutorial_target is Threat:
		arrow_side = power_side(_tutorial_target)
	_draw_callout(_tutorial_anchor(), info[1], info[0], arrow_side)


## Enseñanza del puente: marca los dos bordes y una manito que arrastra de uno al otro.
func _draw_bridge_demo(pit: Node2D) -> void:
	var a := to_local(pit.left_edge())
	var b := to_local(pit.right_edge())
	var t := fmod(Time.get_ticks_msec() / 1400.0, 1.0)
	for p in [a, b]:
		draw_arc(p, 8.0 + 2.0 * sin(Time.get_ticks_msec() / 150.0), 0.0, TAU, 20, TUTORIAL_COLOR, 2.0)
	var move := clampf((t - 0.15) / 0.6, 0.0, 1.0)
	var hand := a.lerp(b, move)
	if move > 0.0:
		draw_line(a, hand, Color("a0703c"), 4.0)  # la tablita que se va armando
	draw_texture_rect(preload("res://art/cursor/agarrar.png"), Rect2(hand + Vector2(-9.5, -10), Vector2(16, 16)), false)


# ------------------------------------------------------------------ avisos (sin cámara lenta)
# Cosas que conviene saber pero no se aprenden apretando algo: se muestran una vez por partida, un ratito.

const HINT_TIME := 4.0
var _hint_text := ""
var _hint_target: Node2D = null
var _hint_left := 0.0


func _show_hint(id: String, text: String, target: Node2D) -> void:
	if GameManager.knows(id) or tutorial_power != "":
		return
	GameManager.learned[id] = true
	_hint_text = text
	_hint_target = target
	_hint_left = HINT_TIME
	GameManager.play_sound("tutorial")


func _update_hints(real_delta: float) -> void:
	if _hint_left > 0.0:
		_hint_left -= real_delta
		if _hint_left <= 0.0 or not is_instance_valid(_hint_target) or _hint_item_gone():
			if is_instance_valid(_hint_target) and _hint_target.has_method("can_grab") and _hint_target.state == _hint_target.State.LANDED:
				GameManager.learned.erase("hint_van")  # se le cayó sin tirarla: se avisa otra vez con la próxima
			_hint_text = ""
			_hint_left = 0.0
		return
	if dog == null or not dog.is_alive():
		return
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "chase" and threat.active and dog.global_position.x - threat.global_position.x < 300.0:
			var item := _falling_item()
			if item != null:
				_show_hint("hint_van", "Throw things at the van to keep it away", item)
	if is_instance_valid(_held) and _held is Threat and _held.has_method("throw_target"):
		for dir in [-1.0, 1.0]:
			var target: Threat = _held.throw_target(dir)
			if target != null:
				_show_hint("hint_throw", "Throw it at them!", target)


## Lo que está cayendo y se puede agarrar: ahí apunta el aviso de la camioneta. Espera a que se vea en pantalla.
func _falling_item() -> Threat:
	var canvas := get_viewport().get_canvas_transform()
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.has_method("can_grab") and threat.active and not threat.retired and threat.in_reach(dog.global_position, reach) and (canvas * threat.visual_position()).y > 12.0:
			return threat
	return null


## true si el aviso apunta a algo que ya cayó al piso o desapareció.
func _hint_item_gone() -> bool:
	if not _hint_target.has_method("can_grab"):
		return false
	return not _hint_target.active or _hint_target.retired or _hint_target.state == _hint_target.State.LANDED


func _draw_hint() -> void:
	if _hint_text == "" or not is_instance_valid(_hint_target):
		return
	var anchor: Vector2 = _hint_target.global_position + Vector2(0, -45)
	if _hint_target.has_method("visual_position"):
		anchor = _hint_target.visual_position()
	_draw_callout(anchor, _hint_text)


## Cartelito con una línea que apunta a algo del mundo y, si hay, una tecla arriba.
## power_from: lado de la amenaza, si lo que se enseña es un poder de teclado.
func _draw_callout(anchor_world: Vector2, text: String, key := "", power_from := "") -> void:
	var anchor := to_local(anchor_world)
	var canvas := get_viewport().get_canvas_transform()
	# que el cartel no se salga de la pantalla
	var screen := canvas * (anchor_world + Vector2(0, -58))
	var font := ThemeDB.fallback_font
	var lines := text.split("\n")
	var size := Vector2.ZERO
	for line in lines:
		size.x = maxf(size.x, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	var half := (size.x / 2.0 + 12.0) * canvas.get_scale().x
	screen.x = clampf(screen.x, half, get_viewport_rect().size.x - half)
	screen.y = clampf(screen.y, 70.0, get_viewport_rect().size.y - 40.0)
	var box_center := to_local(canvas.affine_inverse() * screen)
	var rect := Rect2(box_center + Vector2(-size.x / 2.0 - 10, 6), Vector2(size.x + 20, 10 + 16 * lines.size()))
	# las teclas que salvan al perrito no se tapan nunca: el cartel sube y les deja lugar
	for spot in _key_spots:
		if rect.grow(3.0).intersects(spot):
			var lift := rect.end.y - spot.position.y + 6.0
			rect.position.y -= lift
			box_center.y -= lift
	draw_line(anchor, box_center + Vector2(0, 26), Color(TUTORIAL_COLOR, 0.8), 1.5)
	draw_circle(anchor, 4.0 + 1.5 * sin(Time.get_ticks_msec() / 120.0), TUTORIAL_COLOR)
	WoodSign.draw_wood(self, rect)
	for i in lines.size():
		draw_string(font, rect.position + Vector2(10, 17.5 + 16 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, SignButton.INK)
	if power_from != "":
		if tutorial_power == "slow" and pointer_side() != power_from:
			# primero apuntar y después la E: van las dos, porque el texto no nombra la tecla
			_draw_aim_prompt(self, box_center + Vector2(-22, -12), power_from, 24.0)
			draw_power_keys(self, box_center + Vector2(34, -12), "slow", "", 24.0)
			return
		draw_power_keys(self, box_center + Vector2(0, -12), tutorial_power, KEYS[power_from], 24.0)
		return
	if key == "":
		return
	# la tecla se "aprieta" sola, para que se entienda sin leer
	var pressed := fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.25
	var key_pos := box_center + Vector2(0, -12 + (3 if pressed else 0))
	KeyCap.draw_key(self, key_pos, key, 24.0 * (0.92 if pressed else 1.0), 1.0, false)


# ------------------------------------------------------------------ cámara lenta de "casi"

## Como mucho cada near_miss_every segundos: si algo está por lastimar al perrito y se puede evitar ahora, el tiempo se frena.
func _update_near_miss() -> void:
	if _near_miss_target != null:
		var done: bool = Time.get_ticks_msec() >= _near_miss_end or not is_instance_valid(_near_miss_target) or _near_miss_target.pushed or not dog.is_alive()
		if done:
			if dog.is_alive():
				Engine.time_scale = 1.0
			_near_miss_target = null
		return
	if Time.get_ticks_msec() < _near_miss_ready_at or not enabled or dog == null or not dog.is_alive() or tutorial_power != "":
		return
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.active or threat.pushed:
			continue
		if not threat.about_to_hit(dog.global_position):
			continue
		var can_fix := false
		if threat.side in KEYS:
			var power := suggested_power(threat)
			can_fix = power in unlocked and cooldowns[power] <= 0.0 and threat.can_be_pushed()
		elif threat.has_method("can_grab"):
			can_fix = "catch" in unlocked
		elif threat.has_method("try_bridge"):
			can_fix = "bridge" in unlocked
		if can_fix:
			_near_miss_ready_at = Time.get_ticks_msec() + int(near_miss_every * 1000.0)
			_near_miss_target = threat
			_near_miss_end = Time.get_ticks_msec() + int(near_miss_time * 1000.0)
			Engine.time_scale = near_miss_scale
			GameManager.play_sound("slowmo")
			return


# ------------------------------------------------------------------ dibujo

func _draw() -> void:
	if dog == null:
		return
	_key_spots.clear()
	var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 70.0)
	# Aura: hasta dónde llega la Mano divina. Brilla más si algo está al alcance (a oscuras no: lo delataría sin luz).
	var any_in_reach := false
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side in KEYS and threat.can_be_pushed() and threat.in_reach(dog.global_position, reach):
			any_in_reach = true
	if enabled and dog.is_alive():
		var center := to_local(dog.global_position + Vector2(0, -15))
		var alpha := 0.45 if any_in_reach and not dark_level else 0.12
		var ring_color := Color(1, 1, 0.8, alpha)
		if _ring_flash > 0.0 and int(_ring_flash * 12.0) % 2 == 0:
			ring_color = Color(1, 0.45, 0.35, 0.9)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2(center.x, center.y / 0.45), reach, 0.0, TAU, 48, ring_color, 3.0 if _ring_flash > 0.0 else 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if enabled and dog.is_alive():
		# Perrito asustado: mouse para acariciar
		if dog.is_scared() and tutorial_power != "pet" and not _needs_tutorial("pet"):
			KeyCap.draw_key(self, to_local(dog.global_position + Vector2(-16 if dog.sprite.flip_h else 20, -46)), "CARICIA", 19.0)
		# Huesitos flotando
		for bone in get_tree().get_nodes_in_group("bones"):
			if bone.state == 1 and not is_teaching(bone):
				KeyCap.draw_key(self, to_local(bone.global_position + Vector2(0, -28)), "CLIC", 17.0 * pulse)

	_draw_walls_and_slows()
	_draw_slow_aim()
	# Puente que se está trazando
	if _bridge_from != null:
		draw_line(to_local(_bridge_from), to_local(pointer_world()), Color("a0703c"), 5.0)
	# Nube divina en el cursor
	if _cursor == "nube":
		var c := to_local(pointer_world())
		draw_texture_rect(CLOUD, Rect2(c - CLOUD_SIZE / 2.0, CLOUD_SIZE), false)
	_draw_tutorial()
	_draw_hint()
	# Efectos de la mano
	for effect in _effects:
		var age: float = effect["age"]
		var pos := to_local(effect["pos"])
		var a := 1.0 - age / 0.5
		if effect["ok"]:
			draw_circle(pos, 6.0 + age * 50.0, Color(1, 1, 0.6, a * 0.5))
			draw_arc(pos, 8.0 + age * 60.0, 0.0, TAU, 32, Color(1, 1, 0.8, a), 3.0)
		else:
			draw_line(pos + Vector2(-6, -6), pos + Vector2(6, 6), Color(0.8, 0.8, 0.8, a), 2.0)
			draw_line(pos + Vector2(-6, 6), pos + Vector2(6, -6), Color(0.8, 0.8, 0.8, a), 2.0)
		if effect.has("text"):
			WoodSign.draw_tag(self, pos + Vector2(0, -18 - age * 20.0), effect["text"], 13, SignButton.INK, a)


## Teclas y marcas sobre las amenazas, los faroles y las palomas. Se dibujan en _keys_layer, debajo de la
## oscuridad: en la ciudad se ven solo donde hay luz (linterna, farol o rayo).
func _draw_world_keys() -> void:
	if dog == null or not enabled or not dog.is_alive():
		return
	var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 70.0)
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.active or threat.pushed:
			continue
		var big := 1.8 if threat == _near_miss_target else 1.0
		# Tecla en pantalla ("quick time event")
		if threat.side in KEYS and threat.needed_power() in unlocked and threat.can_be_pushed() and threat.in_reach(dog.global_position, reach) and not is_teaching(threat):
			var ready: bool = cooldowns[suggested_power(threat)] <= 0.0
			var pos := to_local(threat.visual_position() + Vector2(0, -34))
			_draw_threat_keys(threat, pos, 20.0 * pulse * big, ready, threat.in_close_zone(dog.global_position))
		# Mouse en pantalla para lo que cae y los pozos
		elif threat.side == "mouse" and threat.in_reach(dog.global_position, reach):
			if threat.has_method("can_grab") and threat.state == 0 and "catch" in unlocked and not is_teaching(threat):
				KeyCap.draw_key(_keys_layer, to_local(threat.visual_position() + Vector2(18, -18)), "CLIC", 18.0 * pulse * big)
			elif threat.has_method("try_bridge") and "bridge" in unlocked:
				var a := to_local(threat.left_edge())
				var b := to_local(threat.right_edge())
				for i in 6:
					var t0 := i / 6.0
					_keys_layer.draw_line(a.lerp(b, t0), a.lerp(b, t0 + 0.08), Color(1, 1, 1, 0.8), 2.0)
				if not is_teaching(threat):
					KeyCap.draw_key(_keys_layer, to_local(threat.visual_position() + Vector2(0, -30)), "CLIC", 18.0 * pulse * big)
		# Juegos de la plaza: si no pasa, CLIC encima para agarrarlo y frenarlo
		elif threat.side == "rhythm" and "hold" in unlocked and _playground_blocks(threat) and not is_teaching(threat):
			KeyCap.draw_key(_keys_layer, to_local(threat.global_position + Vector2(0, -122)), "CLIC", 19.0 * pulse * big)
	# Reflectores: el mouse encima para taparlos
	if "cover" in unlocked:
		for light in get_tree().get_nodes_in_group("searchlights"):
			if light.threatening() and not light.covered and not is_teaching(light):
				KeyCap.draw_key(_keys_layer, to_local(light.lamp_position() + Vector2(0, -24)), "CLIC", 17.0 * pulse)
	for lamp in get_tree().get_nodes_in_group("street_lamps"):
		if lamp.needs_light(dog) and not is_teaching(lamp):
			KeyCap.draw_key(_keys_layer, to_local(lamp.bulb_position() + Vector2(0, -26)), "CLIC", 17.0 * pulse)
	for flock in get_tree().get_nodes_in_group("pigeons"):
		if flock.in_the_way(dog) and not is_teaching(flock):
			var f := to_local(flock.center() + Vector2(0, -34))
			KeyCap.draw_key(_keys_layer, f + Vector2(5.0 * sin(Time.get_ticks_msec() / 60.0), 0), "MOUSE", 17.0)
			_keys_layer.draw_line(f + Vector2(-24, 0), f + Vector2(-14, 0), Color.WHITE, 2.0)
			_keys_layer.draw_line(f + Vector2(14, 0), f + Vector2(24, 0), Color.WHITE, 2.0)
	for umbrella in get_tree().get_nodes_in_group("grabbables"):
		if umbrella.state == umbrella.State.FLOATING and not is_teaching(umbrella):
			KeyCap.draw_key(_keys_layer, to_local(umbrella.global_position + Vector2(0, -34)), "CLIC", 17.0 * pulse)


## Con el Lento listo: flechitas celestes al lado del perrito, hacia donde saldría si apretás E.
## Suaves si de ese lado no viene nada, fuertes si viene algo.
func _draw_slow_aim() -> void:
	if not enabled or not dog.is_alive() or not "slow" in unlocked or cooldowns["slow"] > 0.0:
		return
	var side := pointer_side()
	var comes := not dark_level and _something_comes(side)  # a oscuras no se avisa
	var dir: Vector2 = DIRECTIONS[side]
	var nudge := 3.0 * sin(Time.get_ticks_msec() / 130.0) if comes else 0.0
	_draw_chevrons(self, to_local(dog.global_position + AIM_OFFSETS[side]) + dir * nudge, dir, 0.95 if comes else 0.35)


## Muro: una pared dorada de ese lado (para el fondo, un techito detrás del perrito).
## Lento: ondas celestes de ese lado.
func _draw_walls_and_slows() -> void:
	if dog == null:
		return
	var base := to_local(dog.global_position)
	# mientras se mantiene la dirección, la pared se va armando
	if "wall" in unlocked and cooldowns["wall"] <= 0.0 and keys.holding() != "":
		var grown := keys.hold_amount()
		var ghost := Color(WALL_COLOR, 0.5)
		if keys.holding() == "back":
			draw_rect(Rect2(base + Vector2(-40.0 * grown, -78), Vector2(80.0 * grown, 8)), ghost)
		else:
			var x := WALL_DISTANCE * (-1.0 if keys.holding() == "left" else 1.0)
			draw_rect(Rect2(base + Vector2(x - 4, -70.0 * grown), Vector2(8, 70.0 * grown)), ghost)
	for side in walls:
		var a := clampf(walls[side] / 0.5, 0.0, 1.0) * (0.7 + 0.15 * sin(Time.get_ticks_msec() / 90.0))
		if side == "back":
			var r := Rect2(base + Vector2(-40, -78), Vector2(80, 8))
			draw_rect(r, Color(WALL_COLOR, 0.35 * a))
			draw_rect(r, Color(WALL_COLOR, a), false, 2.0)
		else:
			var x := WALL_DISTANCE * (-1.0 if side == "left" else 1.0)
			var r := Rect2(base + Vector2(x - 4, -70), Vector2(8, 70))
			draw_rect(r, Color(WALL_COLOR, 0.35 * a))
			draw_rect(r, Color(WALL_COLOR, a), false, 2.0)
	for side in slows:
		var a := clampf(slows[side] / 0.5, 0.0, 1.0)
		var t := Time.get_ticks_msec() / 400.0
		for i in 3:
			var phase := fmod(t + i / 3.0, 1.0)
			if side == "back":
				draw_arc(base + Vector2(0, -40), 50.0 + phase * 40.0, PI * 1.1, PI * 1.9, 16, Color(SLOW_COLOR, a * (1.0 - phase)), 2.0)
			else:
				var dir := -1.0 if side == "left" else 1.0
				var c := base + Vector2(dir * (70.0 + phase * 90.0), -30)
				draw_arc(c, 26.0, -PI / 2.0 if dir < 0 else PI / 2.0, PI / 2.0 if dir < 0 else PI * 1.5, 12, Color(SLOW_COLOR, a * (1.0 - phase)), 2.0)
