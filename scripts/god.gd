extends Node2D
## El dios (el jugador). Se juega a DOS MANOS:
##
## Mano izquierda (teclado):
##   A / flecha izquierda   empujar lo que viene de la izquierda
##   D / flecha derecha     empujar lo que viene de la derecha
##   W / flecha arriba      mandar al fondo lo que sale de atrás
##   S / flecha abajo       el perrito se queda sentado mientras la mantenés
##   Espacio                congelar las amenazas (el perrito no)
##
## Mano derecha (mouse):
##   clic sostenido sobre lo que cae      agarrarlo y tirarlo lejos ("catch")
##   arrastrar de un borde de un pozo al otro   tender un puente ("bridge")
##   el cursor ilumina en la oscuridad    linterna ("light", lo maneja el nivel)
##   mover el mouse encima del perrito    acariciarlo cuando está asustado ("pet")
##   el cursor es una nube con granizo    taparlo ("cloud")
##
## No hay barra de Fe: cada poder de teclado tiene su recarga, y se gasta aunque no haya nada al alcance.

signal freeze_changed(active: bool)
signal close_push  ## empujó algo "al límite" (para el huesito)
signal big_miracle_used(kind: String)  ## usó sentarse ("sit"), congelar ("freeze") o la cámara lenta de "casi" ("near_miss")

const KEYS := {"left": "A", "right": "D", "back": "W"}

## Distancia al perrito dentro de la cual la Mano divina alcanza a una amenaza.
@export var reach := 130.0
@export var hand_cooldown := 1.0
## Sentarse: el perrito se queda sentado MIENTRAS mantenés S (hasta sit_duration segundos).
@export var sit_duration := 3.0
## La recarga empieza cuando soltás S.
@export var sit_cooldown := 2.0
@export var freeze_duration := 2.5
@export var freeze_cooldown := 10.0
## Cámara lenta de "casi": cuánto dura (segundos reales) y qué tan lento.
@export var near_miss_time := 0.7
@export var near_miss_scale := 0.2
## Cuánto hay que mover el mouse encima del perrito para calmarlo (en píxeles).
@export var pet_amount := 260.0

var dog: Node2D
var enabled := true
## Poderes de este nivel (los pone el nivel).
var unlocked: Array = []
var cooldowns := {"left": 0.0, "right": 0.0, "back": 0.0, "sit": 0.0, "freeze": 0.0}
var freeze_left := 0.0
var near_miss_used := false
var sitting := false  # S apretada y el perrito sentado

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
	if sitting and dog and dog.state != dog.State.STOPPED:
		sitting = false  # se le terminó el tiempo máximo
		cooldowns["sit"] = sit_cooldown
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


# ------------------------------------------------------------------ teclado

func use_hand(side: String, target: Threat = null) -> void:
	if not side in unlocked or cooldowns[side] > 0.0:
		return
	cooldowns[side] = hand_cooldown
	_count_power()
	if target == null:
		target = _closest_threat(side)
	if target and target.can_be_pushed() and target.in_reach(dog.global_position, reach):
		var close: bool = target.in_close_zone(dog.global_position)
		_effects.append({"pos": target.visual_position(), "age": 0.0, "ok": true})
		target.push()
		if close:
			close_push.emit()
			if "pet" in unlocked:
				dog.scare()  # le pasó muy cerca: se asusta
	else:
		var offsets := {"left": Vector2(-60, -20), "right": Vector2(60, -20), "back": Vector2(0, -50)}
		_effects.append({"pos": dog.global_position + offsets[side], "age": 0.0, "ok": false})
		GameManager.play_sound("miss", -6.0)


func sit() -> void:
	if not enabled or not "sit" in unlocked or cooldowns["sit"] > 0.0 or not dog.is_walking():
		return
	sitting = true
	dog.stop_for(sit_duration)
	big_miracle_used.emit("sit")
	_count_power()
	GameManager.play_sound("whistle")


## Soltaste S: el perrito se levanta y empieza la recarga.
func release_sit() -> void:
	if not sitting:
		return
	sitting = false
	cooldowns["sit"] = sit_cooldown
	if dog.state == dog.State.STOPPED:
		dog.stop_for(0.0)


func activate_freeze() -> void:
	if not enabled or not "freeze" in unlocked or cooldowns["freeze"] > 0.0:
		return
	cooldowns["freeze"] = freeze_cooldown
	freeze_left = freeze_duration
	_set_time_frozen(true)
	big_miracle_used.emit("freeze")
	_count_power()
	GameManager.play_sound("freeze")


## Muchos poderes seguidos cerca del perrito lo asustan (desde que se puede acariciar).
func _count_power() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_recent_powers.append(now)
	_recent_powers = _recent_powers.filter(func(t): return now - t < 2.5)
	if _recent_powers.size() >= 4 and "pet" in unlocked:
		dog.scare()
		_recent_powers.clear()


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
			return
	# 2) empezar a trazar un puente cerca del borde de un pozo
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


## La mano tapa un reflector cuando el cursor está encima (la usa searchlight.gd).
func covers_light(lamp: Vector2) -> bool:
	return enabled and "cover" in unlocked and pointer_world().distance_to(lamp) < 34.0


## La nube divina tapa el granizo (la usa hail_zone.gd).
func cloud_active() -> bool:
	if not "cloud" in unlocked:
		return false
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		if zone.is_raining():
			return true
	return false


func cloud_covers(world_pos: Vector2) -> bool:
	if not cloud_active():
		return false
	var cloud := pointer_world()
	return absf(world_pos.x - cloud.x) < 42.0 and world_pos.y >= cloud.y - 6.0 and world_pos.y <= cloud.y + 14.0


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
	if near_miss_used or not enabled or dog == null or not dog.is_alive():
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
			near_miss_used = true
			_near_miss_target = threat
			_near_miss_end = Time.get_ticks_msec() + int(near_miss_time * 1000.0)
			Engine.time_scale = near_miss_scale
			big_miracle_used.emit("near_miss")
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
				KeyCap.draw_key(self, pos, KEYS[threat.side], 16.0 * pulse * big, 1.0 if ready else 0.4, threat.in_close_zone(dog.global_position))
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
				var safe: bool = threat.safe_to_cross(dog.global_position.x, dog.current_speed())
				if not safe and dog.is_walking():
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

	# Puente que se está trazando
	if _bridge_from != null:
		draw_line(to_local(_bridge_from), to_local(pointer_world()), Color("a0703c"), 5.0)
	# Nube divina en el cursor
	if cloud_active():
		var c := to_local(pointer_world())
		for p in [Vector2(-24, 4), Vector2(-10, -4), Vector2(8, -6), Vector2(24, 3), Vector2(0, 6)]:
			draw_circle(c + p, 14.0, Color(1, 1, 1, 0.9))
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
