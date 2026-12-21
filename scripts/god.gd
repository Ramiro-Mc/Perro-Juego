extends Node2D
## El dios (el jugador). Se juega a DOS MANOS:
##
## Mano izquierda (teclado):
##   A / flecha izquierda   empujar lo que viene de la izquierda
##   D / flecha derecha     empujar lo que viene de la derecha
##   W / flecha arriba      mandar al fondo lo que sale de atrás
##   S / flecha abajo       el perrito frena de a poco mientras la mantenés
##   Espacio                congelar las amenazas (el perrito no)
##
## Mano derecha (mouse):
##   clic sostenido sobre lo que cae      agarrarlo y tirarlo lejos ("catch")
##   arrastrar de un borde de un pozo al otro   tender un puente ("bridge")
##   el cursor ilumina en la oscuridad    linterna ("light", lo maneja el nivel)
##   mover el mouse encima del perrito    acariciarlo cuando está asustado ("pet")
##   clic en las piedras de granizo        deshacerlas ("cloud")
##
## No hay barra de Fe: cada poder de teclado tiene su recarga, y se gasta aunque no haya nada al alcance.

signal freeze_changed(active: bool)
signal hand_hit  ## la Mano empujó algo (para el temblorcito de cámara)

const KEYS := {"left": "A", "right": "D", "back": "W"}

## Distancia al perrito dentro de la cual la Mano divina alcanza a una amenaza.
@export var reach := 130.0
@export var hand_cooldown := 1.0
## Frenar (S): mientras la mantenés, el perrito frena de a poco y se queda quieto.
## Se suelta solo a los sit_duration segundos: hay que frenar en el momento justo, no de antes.
@export var sit_duration := 2.5
## La recarga empieza cuando soltás S.
@export var sit_cooldown := 1.5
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
var cooldowns := {"left": 0.0, "right": 0.0, "back": 0.0, "sit": 0.0, "freeze": 0.0}
var freeze_left := 0.0
## Cámara lenta de "casi": cada cuántos segundos puede volver a pasar.
@export var near_miss_every := 20.0
var _near_miss_ready_at := 3000
var _zap_cooldown := 0.0
var sitting := false  # S apretada: el perrito está frenando
var _sit_time := 0.0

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
var _effects: Array = []  # {"pos": Vector2, "age": float, "ok": bool}


func _ready() -> void:
	add_to_group("god")
	z_index = 100


func pointer_world() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * pointer_screen


func cooldown_max() -> Dictionary:
	return {"left": hand_cooldown, "right": hand_cooldown, "back": hand_cooldown, "sit": sit_cooldown, "freeze": freeze_cooldown}


func _process(delta: float) -> void:
	for key in cooldowns:
		cooldowns[key] = maxf(0.0, cooldowns[key] - delta)
	_zap_cooldown = maxf(0.0, _zap_cooldown - delta)
	if sitting:
		_sit_time += delta
		if _sit_time >= sit_duration or not dog.is_alive():
			release_sit()  # se le terminó el tiempo máximo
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
	_update_near_miss()
	_update_tutorial()
	for effect in _effects:
		effect["age"] += delta
	_effects = _effects.filter(func(e): return e["age"] < 0.5)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer_screen = event.position
	if not enabled or dog == null:
		return
	if event.is_action_released("sit"):
		release_sit()
	elif event.is_action_pressed("hand_left"):
		use_hand("left")
	elif event.is_action_pressed("hand_right"):
		use_hand("right")
	elif event.is_action_pressed("hand_back"):
		use_hand("back")
	elif event.is_action_pressed("sit"):
		sit()
	elif event.is_action_pressed("freeze_time"):
		activate_freeze()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_press(pointer_world())
		else:
			_mouse_release(pointer_world())
	elif event is InputEventMouseMotion:
		_mouse_motion(event.relative / get_viewport().get_canvas_transform().get_scale())


## La tecla que se muestra arriba de una amenaza.
func _draw_threat_keys(threat: Threat, pos: Vector2, height: float, ready: bool, close: bool) -> void:
	KeyCap.draw_key(self, pos, KEYS[threat.side], height, 1.0 if ready else 0.4, close)


# ------------------------------------------------------------------ teclado

func use_hand(side: String, target: Threat = null) -> void:
	if not side in unlocked or cooldowns[side] > 0.0:
		return
	cooldowns[side] = hand_cooldown
	_count_power()
	_learn(side)
	if target == null:
		target = _closest_threat(side)
	if target and target.can_be_pushed() and target.in_reach(dog.global_position, reach):
		_effects.append({"pos": target.visual_position(), "age": 0.0, "ok": true})
		target.push()
		hand_hit.emit()
		# (salvarlo "al límite" ya no lo asusta: es el momento heroico, no se castiga)
	else:
		var offsets := {"left": Vector2(-60, -20), "right": Vector2(60, -20), "back": Vector2(0, -50)}
		_effects.append({"pos": dog.global_position + offsets[side], "age": 0.0, "ok": false})
		GameManager.play_sound("miss", -6.0)


## Después de rebobinar unos segundos: la mano suelta todo y las recargas quedan listas.
func reset_after_rewind() -> void:
	_held = null
	_bridge_from = null
	_bridge_pit = null
	sitting = false
	if dog:
		dog.set_braking(false)
	for key in cooldowns:
		cooldowns[key] = 0.0
	if freeze_left > 0.0:
		freeze_left = 0.0
		_set_time_frozen(false)
	_recent_powers.clear()
	_near_miss_target = null
	tutorial_power = ""
	_tutorial_target = null


func sit() -> void:
	if not enabled or not "sit" in unlocked or cooldowns["sit"] > 0.0 or not dog.is_walking():
		return
	sitting = true
	_sit_time = 0.0
	_learn("sit")
	dog.set_braking(true)
	GameManager.play_sound("whistle")


## Soltaste S: el perrito se levanta y empieza la recarga.
func release_sit() -> void:
	if not sitting:
		return
	sitting = false
	cooldowns["sit"] = sit_cooldown
	dog.set_braking(false)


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


func _set_time_frozen(frozen: bool) -> void:
	get_tree().call_group("hazards", "set_frozen", frozen)
	freeze_changed.emit(frozen)


# ------------------------------------------------------------------ mouse

func _mouse_press(world: Vector2) -> void:
	# 1) agarrar algo que cae (si ya se presentó "catch") o un huesito
	for node in get_tree().get_nodes_in_group("threats") + get_tree().get_nodes_in_group("bones"):
		if node.has_method("can_grab") and node.can_grab(world):
			if node is Threat and not "catch" in unlocked:
				continue
			_held = node
			node.grab()
			_learn("catch" if node is Threat else "bone")
			return
	# 2) deshacer una piedra de granizo
	if "cloud" in unlocked and _zap_cooldown <= 0.0:
		for zone in get_tree().get_nodes_in_group("hail_zones"):
			if zone.is_raining() and zone.zap(world):
				_zap_cooldown = zap_cooldown
				_effects.append({"pos": world, "age": 0.0, "ok": true})
				GameManager.play_sound("hail_zap")
				_learn("cloud")
				return
	# 4) empezar a trazar un puente cerca del borde de un pozo
	if "bridge" in unlocked:
		for pit in get_tree().get_nodes_in_group("threats"):
			if pit.has_method("try_bridge") and pit.active and not pit.bridged:
				if world.distance_to(pit.left_edge()) < 30.0 or world.distance_to(pit.right_edge()) < 30.0:
					_bridge_from = world
					_bridge_pit = pit
					return


func _mouse_release(world: Vector2) -> void:
	if _held:
		_release_held()
	if _bridge_from != null:
		if is_instance_valid(_bridge_pit) and _bridge_pit.try_bridge(_bridge_from, world):
			_learn("bridge")
			_effects.append({"pos": _bridge_pit.visual_position(), "age": 0.0, "ok": true})
		_bridge_from = null
		_bridge_pit = null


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
	"sit": ["S", "Mantené S: el perrito frena. Soltá cuando haya un hueco"],
	"freeze": ["ESPACIO", "ESPACIO: congelá todo un momento"],
	"catch": ["CLIC", "Agarralo en el aire y tiralo lejos del perrito"],
	"bridge": ["CLIC", "Arrastrá de un borde del pozo al otro"],
	"light": ["CLIC", "Mové el mouse: es tu linterna"],
	"pet": ["CLIC", "Se asustó: pasale el mouse por encima para calmarlo"],
	"cover": ["CLIC", "Poné el mouse sobre el reflector para taparlo"],
	"cloud": ["CLIC", "Hacé clic en las piedras que le van a pegar"],
	"bone": ["CLIC", "¡Huesito! Arrastralo hasta el perrito antes de que se vaya"],
}
func tutorial_info(power: String) -> Array:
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
		elif threat.has_method("can_grab") and threat.state == 0 and threat.in_reach(dog.global_position, reach) and _needs_tutorial("catch"):
			return ["catch", threat]
		elif threat.has_method("try_bridge") and threat.in_reach(dog.global_position, reach) and _needs_tutorial("bridge"):
			return ["bridge", threat]
		elif threat.side == "rhythm" and _needs_tutorial("sit") and threat.in_reach(dog.global_position, reach) \
				and threat.global_position.x > dog.global_position.x and dog.is_walking() \
				and not threat.safe_to_cross(dog.global_position.x, dog.full_speed(), 0.0, dog.speed_factor):
			return ["sit", threat]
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
		"light", "pet", "freeze":
			return dog.global_position + Vector2(0, -50)
	if target.has_method("visual_position"):
		return target.visual_position()
	return target.global_position


func _draw_tutorial() -> void:
	if tutorial_power == "" or not is_instance_valid(_tutorial_target):
		return
	var info := tutorial_info(tutorial_power)
	var anchor := to_local(_tutorial_anchor())
	var canvas := get_viewport().get_canvas_transform()
	# que el cartel no se salga de la pantalla
	var screen := canvas * (_tutorial_anchor() + Vector2(0, -58))
	var font := ThemeDB.fallback_font
	var text: String = info[1]
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var half := (size.x / 2.0 + 12.0) * canvas.get_scale().x
	screen.x = clampf(screen.x, half, get_viewport_rect().size.x - half)
	screen.y = clampf(screen.y, 70.0, get_viewport_rect().size.y - 40.0)
	var box_center := to_local(canvas.affine_inverse() * screen)
	var rect := Rect2(box_center + Vector2(-size.x / 2.0 - 8, 6), Vector2(size.x + 16, 16))
	draw_line(anchor, box_center + Vector2(0, 22), Color(1, 0.85, 0.3, 0.8), 1.5)
	draw_circle(anchor, 4.0, Color(1, 0.85, 0.3))
	draw_rect(rect, Color(0.08, 0.08, 0.12, 0.9))
	draw_rect(rect, Color(1, 0.85, 0.3), false, 1.5)
	draw_string(font, rect.position + Vector2(8, 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	var pulse := 1.0 + 0.1 * sin(Time.get_ticks_msec() / 90.0)
	KeyCap.draw_key(self, box_center + Vector2(0, -8), info[0], 18.0 * pulse, 1.0, true)


# ------------------------------------------------------------------ cámara lenta de "casi"

## Una vez por nivel: si algo está por lastimar al perrito y se puede evitar ahora, el tiempo se frena.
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
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2(center.x, center.y / 0.45), reach, 0.0, TAU, 48, Color(1, 1, 0.8, alpha), 2.0)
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
			# Juegos de la plaza: si no pasa, la S para sentarlo y esperar
			elif threat.side == "rhythm" and "sit" in unlocked and threat.in_reach(dog.global_position, reach) and threat.global_position.x > dog.global_position.x:
				var safe: bool = threat.safe_to_cross(dog.global_position.x, dog.full_speed(), 0.0, dog.speed_factor)
				if sitting and safe:
					# "ya podés soltar"
					var p := to_local(threat.global_position + Vector2(0, -120))
					draw_circle(p, 14.0 * pulse, Color(0.2, 0.75, 0.3, 0.9))
					draw_string(ThemeDB.fallback_font, p + Vector2(-11, 4), "¡YA!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
				elif not safe and dog.is_walking() and not sitting:
					KeyCap.draw_key(self, to_local(threat.global_position + Vector2(0, -120)), "S", 16.0 * pulse, 1.0 if cooldowns["sit"] <= 0.0 else 0.4, true)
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

	# Freno: cuánto le queda antes de que se suelte solo
	if sitting and dog.is_alive():
		var c := to_local(dog.global_position + Vector2(0, -52))
		var left := 1.0 - _sit_time / sit_duration
		draw_arc(c, 9.0, 0.0, TAU, 24, Color(0, 0, 0, 0.5), 4.0)
		draw_arc(c, 9.0, -PI / 2, -PI / 2 + TAU * left, 24, Color(1, 0.85, 0.3) if left > 0.3 else Color(1, 0.35, 0.25), 3.0)
		KeyCap.draw_key(self, c, "S", 10.0, 1.0)

	# Puente que se está trazando
	if _bridge_from != null:
		draw_line(to_local(_bridge_from), to_local(pointer_world()), Color("a0703c"), 5.0)
	# Nube divina en el cursor
	if cloud_active():
		var c := to_local(pointer_world())
		for p in [Vector2(-11, 2), Vector2(-4, -5), Vector2(6, -4), Vector2(13, 2), Vector2(0, 4)]:
			draw_circle(c + p, 8.0, Color(1, 1, 1, 0.9))
	_draw_tutorial()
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
