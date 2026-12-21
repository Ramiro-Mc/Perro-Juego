extends Node2D
## El dios (el jugador). Se juega a DOS MANOS:
##
## Mano izquierda (teclado):
##   A / flecha izquierda   empujar lo que viene de la izquierda
##   D / flecha derecha     empujar lo que viene de la derecha
##   W / flecha arriba      mandar al fondo lo que sale de atrás
##   Espacio                congelar las amenazas (el perrito no)
##
## Mano derecha (mouse):
##   clic sostenido sobre lo que cae      agarrarlo y tirarlo lejos ("catch")
##   clic sostenido sobre un juego de la plaza   frenarlo mientras lo tenés agarrado ("hold")
##   arrastrar de un borde de un pozo al otro   tender un puente ("bridge")
##   el cursor ilumina en la oscuridad    linterna ("light", lo maneja el nivel)
##   mover el mouse encima del perrito    acariciarlo cuando está asustado ("pet")
##   clic en las piedras de granizo        deshacerlas ("cloud")
##
## No hay barra de Fe: cada poder de teclado tiene su recarga. El empujón solo la gasta si pega.

signal freeze_changed(active: bool)
signal hand_hit  ## la Mano empujó algo (para el temblorcito de cámara)

const KEYS := {"left": "A", "right": "D", "back": "W"}
const TUTORIAL_COLOR := Color(0.45, 0.85, 1.0)
const ARROW_KEYS := {"left": "LEFT", "right": "RIGHT", "back": "UP"}

## Distancia al perrito dentro de la cual la Mano divina alcanza a una amenaza.
@export var reach := 130.0
@export var hand_cooldown := 1.0
@export var freeze_duration := 2.5
@export var freeze_cooldown := 10.0
## Cámara lenta de "casi": cuánto dura (segundos reales) y qué tan lento.
@export var near_miss_time := 0.7
@export var near_miss_scale := 0.2
## Cuánto hay que mover el mouse encima del perrito para calmarlo (en píxeles).
@export var pet_amount := 260.0
## Tiempo mínimo entre dos clics que deshacen granizo.
@export var zap_cooldown := 0.2

var dog: Node2D
var enabled := true
## Poderes de este nivel (los pone el nivel).
var unlocked: Array = []
var cooldowns := {"left": 0.0, "right": 0.0, "back": 0.0, "freeze": 0.0}
var freeze_left := 0.0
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
var _recent_powers: Array = []  # tiempos de los últimos poderes (para asustar al perrito)
var _near_miss_target: Node2D = null
var _near_miss_end := 0
var _ring_flash := 0.0  # > 0 mientras titila el círculo después de un empujón al vacío
var _effects: Array = []  # {"pos": Vector2, "age": float, "ok": bool}


func _ready() -> void:
	add_to_group("god")
	z_index = 100


func pointer_world() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * pointer_screen


func cooldown_max() -> Dictionary:
	return {"left": hand_cooldown, "right": hand_cooldown, "back": hand_cooldown, "freeze": freeze_cooldown}


func _process(delta: float) -> void:
	for key in cooldowns:
		cooldowns[key] = maxf(0.0, cooldowns[key] - delta)
	_zap_cooldown = maxf(0.0, _zap_cooldown - delta)
	if freeze_left > 0.0:
		freeze_left -= delta
		if freeze_left <= 0.0:
			_set_time_frozen(false)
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
	_update_near_miss()
	_update_tutorial()
	_ring_flash = maxf(_ring_flash - delta, 0.0)
	_update_hints(delta / maxf(Engine.time_scale, 0.01))
	for effect in _effects:
		effect["age"] += delta
	_effects = _effects.filter(func(e): return e["age"] < 0.5)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer_screen = event.position
	if not enabled or dog == null:
		return
	var mode := GameManager.control_mode
	if mode == "mouse":
		_mouse_mode_input(event)
		return
	if mode == "combo" and event is InputEventKey and event.pressed and not event.echo and _combo_key(event):
		pass
	elif mode == "normal" and event.is_action_pressed("hand_left"):
		use_hand("left")
	elif mode == "normal" and event.is_action_pressed("hand_right"):
		use_hand("right")
	elif mode == "normal" and event.is_action_pressed("hand_back"):
		use_hand("back")
	elif event.is_action_pressed("freeze_time"):
		activate_freeze()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_press(pointer_world())
		else:
			_mouse_release(pointer_world())
	elif event is InputEventMouseMotion:
		_mouse_motion(event.relative / get_viewport().get_canvas_transform().get_scale())


# ------------------------------------------------------------------ modo "solo mouse"
# Empujar = agarrar la amenaza con clic y arrastrar hacia donde tiene que salir
# (izquierda, derecha o arriba para las del fondo). Rueda = congelar.

const SWIPE_DIRECTIONS := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "back": Vector2.UP}
## Cuánto hay que arrastrar (en píxeles del mundo) para que cuente el empujón.
@export var swipe_distance := 22.0
var _swipe_target: Threat = null
var _swipe_from := Vector2.ZERO


func _mouse_mode_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_mouse_press(pointer_world())
				else:
					_swipe_target = null
					_mouse_release(pointer_world())
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					activate_freeze()
	elif event is InputEventMouseMotion:
		_mouse_motion(event.relative / get_viewport().get_canvas_transform().get_scale())
		_update_swipe()


## Empieza un arrastre si el clic cayó sobre algo empujable.
func _try_start_swipe(world: Vector2) -> bool:
	var best: Threat = null
	var best_distance := INF
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.side in KEYS or not threat.can_be_pushed():
			continue
		var distance := world.distance_to(threat.visual_position())
		if distance < threat.click_radius() and distance < best_distance:
			best = threat
			best_distance = distance
	if best == null:
		return false
	_swipe_target = best
	_swipe_from = world
	return true


func _update_swipe() -> void:
	if _swipe_target == null:
		return
	if not is_instance_valid(_swipe_target) or not _swipe_target.can_be_pushed():
		_swipe_target = null
		return
	var moved := pointer_world() - _swipe_from
	if moved.length() < swipe_distance:
		return
	var target := _swipe_target
	_swipe_target = null
	if moved.normalized().dot(SWIPE_DIRECTIONS[target.side]) > 0.7:
		use_hand(target.side, target)
	else:
		_effects.append({"pos": target.visual_position(), "age": 0.0, "ok": false})
		GameManager.play_sound("miss", -6.0)


# ------------------------------------------------------------------ modo "combinaciones"
# Cada amenaza pide una secuencia corta de teclas (la primera es la de su lado: A, D o W).
# Las más bravas piden una tecla más. Una tecla equivocada borra lo que venías tocando.

const COMBO_EXTRA_KEYS := ["Q", "E", "Z", "X", "C"]
var _combos := {}  # amenaza -> {"keys": Array, "done": int}


func combo_of(threat: Threat) -> Dictionary:
	if not _combos.has(threat):
		var keys: Array = [KEYS[threat.side]]
		var length := 3 if (threat.get("kind") in ["perro_bravo", "perrero"] or threat.push_priority < 0) else 2
		while keys.size() < length:
			keys.append(COMBO_EXTRA_KEYS[randi() % COMBO_EXTRA_KEYS.size()])
		_combos[threat] = {"keys": keys, "done": 0}
	return _combos[threat]


## Devuelve true si la tecla es parte del juego de combinaciones (y la usa).
func _combo_key(event: InputEventKey) -> bool:
	var key := OS.get_keycode_string(event.physical_keycode).to_upper()
	if event.is_action("hand_left"):
		key = "A"
	elif event.is_action("hand_right"):
		key = "D"
	elif event.is_action("hand_back"):
		key = "W"
	if not (key in KEYS.values() or key in COMBO_EXTRA_KEYS):
		return false
	var best: Threat = null
	var best_score := -INF
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.side in KEYS or not threat.side in unlocked or not threat.can_be_pushed():
			continue
		if not threat.in_reach(dog.global_position, reach):
			continue
		var combo := combo_of(threat)
		var keys: Array = combo["keys"]
		if keys[combo["done"]] != key:
			continue
		var score: float = combo["done"] * 1000.0 - absf(threat.global_position.x - dog.global_position.x)
		if score > best_score:
			best = threat
			best_score = score
	if best == null:
		for combo in _combos.values():
			combo["done"] = 0
		_effects.append({"pos": dog.global_position + Vector2(0, -60), "age": 0.0, "ok": false})
		GameManager.play_sound("miss", -6.0)
		return true
	var chosen := combo_of(best)
	chosen["done"] += 1
	GameManager.play_sound("combo_key", -6.0)
	if chosen["done"] >= chosen["keys"].size():
		chosen["done"] = 0
		cooldowns[best.side] = 0.0  # en este modo la dificultad está en la combinación, no en la recarga
		use_hand(best.side, best)
	return true


## Las teclas que se muestran arriba de una amenaza, según el modo de control.
func _draw_threat_keys(threat: Threat, pos: Vector2, height: float, ready: bool, close: bool) -> void:
	match GameManager.control_mode:
		"mouse":
			KeyCap.draw_key(self, pos, "CLIC", height * 0.9, 1.0 if ready else 0.4)
			_draw_push_arrow(pos, threat.side, ready, close)
		"combo":
			var combo := combo_of(threat)
			var keys: Array = combo["keys"]
			var gap := height * 1.15
			var x0 := pos.x - gap * (keys.size() - 1) / 2.0
			for i in keys.size():
				var done: bool = i < combo["done"]
				KeyCap.draw_key(self, Vector2(x0 + gap * i, pos.y), keys[i], height * 0.85, 0.35 if done else 1.0, close and not done)
		_:
			# La letra, la flecha del teclado que hace lo mismo y hacia dónde sale empujado.
			var alpha := 1.0 if ready else 0.4
			KeyCap.draw_key(self, pos, KEYS[threat.side], height, alpha, close)
			KeyCap.draw_key(self, pos + Vector2(height * 0.95, height * 0.55), ARROW_KEYS[threat.side], height * 0.6, alpha * 0.8, close)
			_draw_push_arrow(pos, threat.side, ready, close)


## Flechita que sale de la tecla hacia donde la amenaza va a salir empujada.
func _draw_push_arrow(pos: Vector2, side: String, ready: bool, close: bool) -> void:
	var dir: Vector2 = SWIPE_DIRECTIONS[side]
	var start := pos + dir * 14.0
	if side == "right":
		start = pos + Vector2(30, -4)  # del otro lado de la flecha del teclado
	var end := start + dir * 14.0
	var arrow_color := Color(1, 0.8, 0.25) if close else Color(1, 1, 1, 0.9 if ready else 0.4)
	draw_line(start, end, arrow_color, 3.0)
	draw_colored_polygon(PackedVector2Array([end + dir * 6.0, end + dir.orthogonal() * 5.0, end - dir.orthogonal() * 5.0]), arrow_color)


# ------------------------------------------------------------------ teclado

func use_hand(side: String, target: Threat = null) -> void:
	if not side in unlocked or cooldowns[side] > 0.0:
		return
	if target == null:
		target = _closest_threat(side)
	if target and target.can_be_pushed() and target.in_reach(dog.global_position, reach):
		# Solo un empujón que pega gasta la recarga: apretar al vacío no castiga.
		cooldowns[side] = hand_cooldown
		_count_power()
		_learn(side)
		_effects.append({"pos": target.visual_position(), "age": 0.0, "ok": true})
		if target.in_close_zone(dog.global_position):
			GameManager.run_saves += 1  # salvada al límite (tecla dorada), para la pantalla final
		target.push()
		hand_hit.emit()
		_hitstop()
		# (salvarlo "al límite" ya no lo asusta: es el momento heroico, no se castiga)
	else:
		var offsets := {"left": Vector2(-60, -20), "right": Vector2(60, -20), "back": Vector2(0, -50)}
		_effects.append({"pos": dog.global_position + offsets[side], "age": 0.0, "ok": false})
		_ring_flash = 0.5  # el círculo titila: "solo alcanzo lo que está acá adentro"
		GameManager.play_sound("miss", -6.0)


# ------------------------------------------------------------------ cursor
# El cursor cambia según lo que hace la mano. Dibujos provisorios en res://art/cursor/<nombre>.png
# (48 x 48, ver ASSETS.md). Con granizo no hay cursor del sistema: la nube dibujada es el cursor.
const CURSOR_HOTSPOTS := {"mano": Vector2(24, 20), "agarrar": Vector2(24, 24), "acariciar": Vector2(22, 28),
		"tapar": Vector2(23, 24), "tabla": Vector2(8, 36)}
var _cursor := ""


func _update_cursor(world: Vector2) -> void:
	var wanted := "mano"
	if not enabled:
		wanted = "mano"
	elif cloud_active():
		wanted = "nube"
	elif _bridge_from != null:
		wanted = "tabla"
	elif _held != null or _swipe_target != null:
		wanted = "agarrar"
	elif "pet" in unlocked and dog != null and dog.is_scared() and world.distance_to(dog.global_position + Vector2(0, -25)) < 60.0:
		wanted = "acariciar"
	elif "cover" in unlocked and _over_light(world):
		wanted = "tapar"
	elif "bridge" in unlocked and _near_pit_edge(world):
		wanted = "tabla"
	_set_cursor(wanted)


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
		if world.distance_to(light.lamp_position()) < 34.0:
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
	_swipe_target = null


## Al cerrar la pausa: vuelve a poner el cursor que corresponde.
func refresh_cursor() -> void:
	_cursor = ""
	_update_cursor(pointer_world())


func _exit_tree() -> void:
	# fuera del nivel (menú, slides) vuelve la flecha normal
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.set_custom_mouse_cursor(null)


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
	_swipe_target = null
	for combo in _combos.values():
		combo["done"] = 0
	for key in cooldowns:
		cooldowns[key] = 0.0
	if freeze_left > 0.0:
		freeze_left = 0.0
		_set_time_frozen(false)
	_recent_powers.clear()
	_near_miss_target = null
	tutorial_power = ""
	_tutorial_target = null


func activate_freeze() -> void:
	if not enabled or not "freeze" in unlocked or cooldowns["freeze"] > 0.0:
		return
	cooldowns["freeze"] = freeze_cooldown
	freeze_left = freeze_duration
	_learn("freeze")
	_set_time_frozen(true)
	_count_power()
	GameManager.play_sound("freeze")


## Muchos poderes seguidos cerca del perrito lo asustan (desde que se puede acariciar).
## Antes de asustarse avisa: se pone nervioso ("?!") con 3 seguidos, y se asusta con 5.
const NERVOUS_AT := 3
const SCARED_AT := 5
const POWER_WINDOW := 2.5


func _count_power() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_recent_powers.append(now)
	_recent_powers = _recent_powers.filter(func(t): return now - t < POWER_WINDOW)
	if not "pet" in unlocked:
		return
	if _recent_powers.size() >= SCARED_AT:
		dog.scare()
		_recent_powers.clear()
	elif _recent_powers.size() >= NERVOUS_AT:
		dog.make_nervous()


func _closest_threat(side: String) -> Threat:
	var best: Threat = null
	var best_key := -INF
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side != side or not threat.can_be_pushed():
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
	return threat.in_reach(dog.global_position, reach) and threat.global_position.x > dog.global_position.x \
			and dog.is_walking() and not threat.is_held() \
			and not threat.safe_to_cross(dog.global_position.x, dog.current_speed())


func _set_time_frozen(frozen: bool) -> void:
	get_tree().call_group("hazards", "set_frozen", frozen)
	freeze_changed.emit(frozen)


# ------------------------------------------------------------------ mouse

func _mouse_press(world: Vector2) -> void:
	# Prioridad del clic: de todo lo que se puede agarrar acá (lo que cae, huesitos, juegos de la plaza,
	# bordes de pozos), gana lo que está más cerca del mouse.
	var best = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("threats") + get_tree().get_nodes_in_group("bones"):
		if not node.has_method("can_grab") or not node.can_grab(world):
			continue
		if node.has_method("grab_power"):
			if not node.grab_power() in unlocked:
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
	# una piedra de granizo justo bajo el mouse le gana a todo (hay que reaccionar rápido)
	if "cloud" in unlocked and _zap_cooldown <= 0.0:
		for zone in get_tree().get_nodes_in_group("hail_zones"):
			if zone.is_raining() and zone.zap(world):
				_zap_cooldown = zap_cooldown
				_effects.append({"pos": world, "age": 0.0, "ok": true})
				GameManager.play_sound("hail_zap")
				_learn("cloud")
				return
	if best_pit != null:
		_bridge_from = world
		_bridge_pit = best_pit
		return
	# modo solo mouse: agarrar una amenaza para arrastrarla (si no había algo para agarrar más cerca)
	if best == null and GameManager.control_mode == "mouse" and _try_start_swipe(world):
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
	# Caricias: mover el mouse de un lado a otro encima del perrito asustado
	if "pet" in unlocked and dog.is_scared():
		if pointer_world().distance_to(dog.global_position + Vector2(0, -25)) < 40.0:
			_pet_progress += absf(relative_world.x)
			if _pet_progress >= pet_amount:
				_pet_progress = 0.0
				dog.calm()
				_learn("pet")


## La mano tapa un reflector cuando el cursor está encima (la usa searchlight.gd).
func covers_light(lamp: Vector2) -> bool:
	var covering: bool = enabled and "cover" in unlocked and pointer_world().distance_to(lamp) < 34.0
	if covering:
		_learn("cover")
	return covering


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
const TUTORIAL := {
	"left": ["A", "A: empujá lo que viene de la izquierda"],
	"right": ["D", "D: empujá lo que viene de la derecha"],
	"back": ["W", "W: mandalo de vuelta al fondo"],
	"hold": ["CLIC", "Mantené el clic sobre el juego: queda quieto\nhasta que soltás (aunque muevas el mouse)"],
	"freeze": ["ESPACIO", "ESPACIO: congelá todo un momento"],
	"catch": ["CLIC", "Agarralo en el aire y tiralo lejos del perrito"],
	"bridge": ["CLIC", "Mantené el clic en un borde del pozo\ny soltá en el otro borde"],
	"light": ["CLIC", "Mové el mouse: es tu linterna"],
	"pet": ["CLIC", "Se asustó (por un trueno o por muchos poderes seguidos).\nPasale el mouse por encima para calmarlo"],
	"cover": ["CLIC", "Poné el mouse sobre el reflector para taparlo"],
	"cloud": ["CLIC", "Hacé clic en las piedras que le van a pegar"],
	"bone": ["CLIC", "¡Huesito! Arrastralo hasta el perrito antes de que se vaya"],
}
const TUTORIAL_MOUSE := {
	"left": ["CLIC", "Agarrá lo que viene y arrastralo hacia la izquierda"],
	"right": ["CLIC", "Agarrá lo que viene y arrastralo hacia la derecha"],
	"back": ["CLIC", "Agarralo y arrastralo hacia arriba"],
	"freeze": ["RUEDA", "Girá la rueda del mouse: congelá todo un momento"],
}
const TUTORIAL_COMBO := {
	"left": ["A", "Tocá las teclas que aparecen arriba, en orden"],
	"right": ["D", "Tocá las teclas que aparecen arriba, en orden"],
	"back": ["W", "Tocá las teclas que aparecen arriba, en orden"],
}


func tutorial_info(power: String) -> Array:
	match GameManager.control_mode:
		"mouse":
			if TUTORIAL_MOUSE.has(power):
				return TUTORIAL_MOUSE[power]
		"combo":
			if TUTORIAL_COMBO.has(power):
				return TUTORIAL_COMBO[power]
	return TUTORIAL[power]


## Qué tan lento va el tiempo mientras enseña.
@export var tutorial_scale := 0.12
## Nivel a oscuras (lo pone el nivel): enseña la linterna.
var dark_level := false
var tutorial_power := ""
var _tutorial_target: Node2D = null
var _tutorial_pointer := Vector2.ZERO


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
	_tutorial_pointer = pointer_screen
	Engine.time_scale = tutorial_scale
	GameManager.play_sound("tutorial")


func _needs_tutorial(power: String) -> bool:
	return (power in unlocked or power == "bone") and not GameManager.learned.has(power)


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
		elif gone:
			_end_tutorial()
		elif tutorial_power == "light" and pointer_screen.distance_to(_tutorial_pointer) > 40.0:
			_learn("light")
		return
	if not enabled or not dog.is_alive() or _near_miss_target != null:
		return
	var candidate := _tutorial_candidate()
	if not candidate.is_empty():
		_start_tutorial(candidate[0], candidate[1])


func _tutorial_candidate() -> Array:
	# la linterna se enseña cuando ya caminó un poco (no todo junto al empezar)
	if dark_level and _needs_tutorial("light") and dog.is_walking() and dog.position.x > 450.0:
		return ["light", dog]
	if dog.is_scared() and _needs_tutorial("pet"):
		return ["pet", dog]
	var keys_in_reach := 0
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.active or threat.pushed or threat.retired:
			continue
		if threat.side in KEYS and threat.can_be_pushed() and threat.in_reach(dog.global_position, reach):
			keys_in_reach += 1
			if _needs_tutorial(threat.side):
				return [threat.side, threat]
		elif threat.side == "mouse" and threat.has_method("can_grab") and threat.state == 0 and threat.in_reach(dog.global_position, reach) and _needs_tutorial("catch"):
			return ["catch", threat]
		elif threat.has_method("try_bridge") and threat.in_reach(dog.global_position, reach) and _needs_tutorial("bridge"):
			return ["bridge", threat]
		elif threat.side == "rhythm" and _needs_tutorial("hold") and _playground_blocks(threat):
			return ["hold", threat]
	if keys_in_reach >= 2 and _needs_tutorial("freeze"):
		return ["freeze", dog]
	if _needs_tutorial("cover"):
		for light in get_tree().get_nodes_in_group("searchlights"):
			if light.threatening() and light.time_to_hit(dog.global_position.x, dog.current_speed()) < 1.5:
				return ["cover", light]
	if _needs_tutorial("cloud"):
		for zone in get_tree().get_nodes_in_group("hail_zones"):
			if zone.is_active() and zone.dangerous_stone(dog) != null:
				return ["cloud", zone]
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
		"hold":
			return target.global_position + Vector2(0, -60)
		"light", "pet", "freeze":
			return dog.global_position + Vector2(0, -50)
	if target.has_method("visual_position"):
		return target.visual_position()
	return target.global_position


func _draw_tutorial() -> void:
	if tutorial_power == "" or not is_instance_valid(_tutorial_target):
		return
	var info := tutorial_info(tutorial_power)
	if tutorial_power == "bridge" and _tutorial_target.has_method("left_edge"):
		_draw_bridge_demo(_tutorial_target)
	_draw_callout(_tutorial_anchor(), info[1], info[0], tutorial_power)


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
	var skin := Color(1, 0.95, 0.75)
	draw_circle(hand + Vector2(0, -10), 6.0, skin)
	draw_circle(hand + Vector2(0, -3), 2.5, skin)  # dedo apretando


# ------------------------------------------------------------------ avisos (sin cámara lenta)
# Cosas que conviene saber pero no se aprenden apretando algo: se muestran una vez por partida, un ratito.

const HINT_TIME := 4.0
var _hint_text := ""
var _hint_target: Node2D = null
var _hint_left := 0.0


func _show_hint(id: String, text: String, target: Node2D) -> void:
	if GameManager.learned.has(id) or tutorial_power != "":
		return
	GameManager.learned[id] = true
	_hint_text = text
	_hint_target = target
	_hint_left = HINT_TIME
	GameManager.play_sound("tutorial")


func _update_hints(real_delta: float) -> void:
	if _hint_left > 0.0:
		_hint_left -= real_delta
		if _hint_left <= 0.0 or not is_instance_valid(_hint_target):
			_hint_text = ""
		return
	if dog == null or not dog.is_alive():
		return
	if dog._nervous > 0.0 and not dog.is_scared():
		_show_hint("hint_nervous", "?! = está nervioso: usaste muchos poderes seguidos.\nSi seguís, se asusta", dog)
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.has_method("hit_by_hail") and threat.active and dog.global_position.x - threat.global_position.x < 230.0:
			_show_hint("hint_van", "La camioneta no se empuja. Empujale bicis encima,\ntirale macetas o dejá que le pegue el granizo", threat)
	if is_instance_valid(_held) and not _held is Threat:
		_show_hint("hint_bone", "Con el huesito en la mano, el perrito\nlo huele y apura el paso", dog)


func _draw_hint() -> void:
	if _hint_text == "" or not is_instance_valid(_hint_target):
		return
	var anchor: Vector2 = _hint_target.global_position + Vector2(0, -45)
	if _hint_target.has_method("visual_position"):
		anchor = _hint_target.visual_position()
	_draw_callout(anchor, _hint_text, "?!")


## Cartelito con una línea que apunta a algo del mundo y una tecla arriba.
func _draw_callout(anchor_world: Vector2, text: String, key: String, push_side := "") -> void:
	var anchor := to_local(anchor_world)
	var canvas := get_viewport().get_canvas_transform()
	# que el cartel no se salga de la pantalla
	var screen := canvas * (anchor_world + Vector2(0, -58))
	var font := ThemeDB.fallback_font
	var lines := text.split("\n")
	var size := Vector2.ZERO
	for line in lines:
		size.x = maxf(size.x, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	var half := (size.x / 2.0 + 12.0) * canvas.get_scale().x
	screen.x = clampf(screen.x, half, get_viewport_rect().size.x - half)
	screen.y = clampf(screen.y, 70.0, get_viewport_rect().size.y - 40.0)
	var box_center := to_local(canvas.affine_inverse() * screen)
	var rect := Rect2(box_center + Vector2(-size.x / 2.0 - 8, 8), Vector2(size.x + 16, 6 + 14 * lines.size()))
	# celeste: el dorado queda solo para "al límite"
	draw_line(anchor, box_center + Vector2(0, 26), Color(TUTORIAL_COLOR, 0.8), 1.5)
	draw_circle(anchor, 4.0 + 1.5 * sin(Time.get_ticks_msec() / 120.0), TUTORIAL_COLOR)
	draw_rect(rect, Color(0.08, 0.08, 0.12, 0.9))
	draw_rect(rect, TUTORIAL_COLOR, false, 1.5)
	for i in lines.size():
		draw_string(font, rect.position + Vector2(8, 14 + 14 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	# la tecla se "aprieta" sola, para que se entienda sin leer
	var pressed := fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.25
	var key_pos := box_center + Vector2(0, -12 + (3 if pressed else 0))
	KeyCap.draw_key(self, key_pos, key, 24.0 * (0.92 if pressed else 1.0), 1.0, false)
	if push_side != "" and SWIPE_DIRECTIONS.has(push_side):
		_draw_push_arrow(key_pos + SWIPE_DIRECTIONS[push_side] * 8.0, push_side, true, false)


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
		if not threat.active or threat.pushed or threat.frozen:
			continue
		if not threat.about_to_hit(dog.global_position):
			continue
		var can_fix := false
		if threat.side in KEYS:
			can_fix = threat.side in unlocked and cooldowns[threat.side] <= 0.0 and threat.can_be_pushed()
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
	var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 70.0)
	# Aura: hasta dónde llega la Mano divina.
	var any_in_reach := false
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side in KEYS and threat.can_be_pushed() and threat.in_reach(dog.global_position, reach):
			any_in_reach = true
	if enabled and dog.is_alive():
		var center := to_local(dog.global_position + Vector2(0, -15))
		var alpha := 0.45 if any_in_reach else 0.12
		var ring_color := Color(1, 1, 0.8, alpha)
		if _ring_flash > 0.0 and int(_ring_flash * 12.0) % 2 == 0:
			ring_color = Color(1, 0.45, 0.35, 0.9)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2(center.x, center.y / 0.45), reach, 0.0, TAU, 48, ring_color, 3.0 if _ring_flash > 0.0 else 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if enabled and dog.is_alive():
		for threat in get_tree().get_nodes_in_group("threats"):
			if not threat.active or threat.pushed:
				continue
			var big := 1.8 if threat == _near_miss_target else 1.0
			# Tecla en pantalla ("quick time event")
			if threat.side in KEYS and threat.side in unlocked and threat.can_be_pushed() and threat.in_reach(dog.global_position, reach):
				var ready: bool = cooldowns[threat.side] <= 0.0
				var pos := to_local(threat.visual_position() + Vector2(0, -34))
				_draw_threat_keys(threat, pos, 16.0 * pulse * big, ready, threat.in_close_zone(dog.global_position))
			# Mouse en pantalla para lo que cae y los pozos
			elif threat.side == "mouse" and threat.in_reach(dog.global_position, reach):
				if threat.has_method("can_grab") and threat.state == 0 and "catch" in unlocked:
					KeyCap.draw_key(self, to_local(threat.visual_position() + Vector2(18, -18)), "CLIC", 14.0 * pulse * big)
				elif threat.has_method("try_bridge") and "bridge" in unlocked:
					var a := to_local(threat.left_edge())
					var b := to_local(threat.right_edge())
					for i in 6:
						var t0 := i / 6.0
						draw_line(a.lerp(b, t0), a.lerp(b, t0 + 0.08), Color(1, 1, 1, 0.8), 2.0)
					KeyCap.draw_key(self, to_local(threat.visual_position() + Vector2(0, -30)), "CLIC", 14.0 * pulse * big)
			# Juegos de la plaza: si no pasa, CLIC encima para agarrarlo y frenarlo
			elif threat.side == "rhythm" and "hold" in unlocked and _playground_blocks(threat):
				KeyCap.draw_key(self, to_local(threat.global_position + Vector2(0, -122)), "CLIC", 15.0 * pulse * big)
		# Reflectores: el mouse encima para taparlos
		if "cover" in unlocked:
			for light in get_tree().get_nodes_in_group("searchlights"):
				if light.threatening() and not light.covered:
					KeyCap.draw_key(self, to_local(light.lamp_position() + Vector2(0, -24)), "CLIC", 13.0 * pulse)
		# Perrito asustado: mouse para acariciar
		if dog.is_scared():
			KeyCap.draw_key(self, to_local(dog.global_position + Vector2(0, -78)), "CLIC", 14.0 * pulse)
			var c := to_local(dog.global_position + Vector2(0, -78))
			draw_line(c + Vector2(-22, 0), c + Vector2(-14, 0), Color.WHITE, 2.0)
			draw_line(c + Vector2(14, 0), c + Vector2(22, 0), Color.WHITE, 2.0)
		# Huesitos flotando
		for bone in get_tree().get_nodes_in_group("bones"):
			if bone.state == 1:
				KeyCap.draw_key(self, to_local(bone.global_position + Vector2(0, -28)), "CLIC", 13.0 * pulse)

	# Puente que se está trazando
	if _bridge_from != null:
		draw_line(to_local(_bridge_from), to_local(pointer_world()), Color("a0703c"), 5.0)
	# Nube divina en el cursor
	if cloud_active():
		var c := to_local(pointer_world())
		for p in [Vector2(-11, 2), Vector2(-4, -5), Vector2(6, -4), Vector2(13, 2), Vector2(0, 4)]:
			draw_circle(c + p, 8.0, Color(1, 1, 1, 0.9))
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
