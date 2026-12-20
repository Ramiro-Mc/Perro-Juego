extends Node2D
## El dios (el jugador). Lee teclado y mouse y usa los poderes. No hay barra de Fe:
## cada poder tiene su tiempo de recarga, y si lo usás cuando no hay nada al alcance
## igual se gasta (así no sirve apretar todo el tiempo).
##
##   Mano divina:  ← / A  (amenaza de la izquierda)   → / D  (derecha)   ↑ / W  (del fondo)
##                 o clic sobre la amenaza
##   Sentarse:     ↓ / S  o clic sobre el perrito: se queda quieto un momento
##   Congelar:     Espacio o el botón: se congelan las amenazas (no el perrito)

signal freeze_changed(active: bool)

## Distancia al perrito dentro de la cual la Mano divina alcanza a una amenaza.
@export var reach := 130.0
@export var hand_cooldown := 1.0
@export var sit_duration := 1.5
@export var sit_cooldown := 3.5
@export var freeze_duration := 2.5
@export var freeze_cooldown := 10.0

var dog: Node2D
var enabled := true
## Poderes que se pueden usar en este nivel (los pone el nivel).
var unlocked: Array = ["left", "right", "back", "sit", "freeze"]
var cooldowns := {"left": 0.0, "right": 0.0, "back": 0.0, "sit": 0.0, "freeze": 0.0}
var freeze_left := 0.0
var _effects: Array = []  # {"pos": Vector2, "age": float, "ok": bool}


func _ready() -> void:
	z_index = 100  # los efectos se dibujan arriba de todo


## Tiempo de recarga total de cada poder (para el HUD).
func cooldown_max() -> Dictionary:
	return {"left": hand_cooldown, "right": hand_cooldown, "back": hand_cooldown, "sit": sit_cooldown, "freeze": freeze_cooldown}


func _process(delta: float) -> void:
	for key in cooldowns:
		cooldowns[key] = maxf(0.0, cooldowns[key] - delta)
	if freeze_left > 0.0:
		freeze_left -= delta
		if freeze_left <= 0.0:
			_set_time_frozen(false)
	for effect in _effects:
		effect["age"] += delta
	_effects = _effects.filter(func(e): return e["age"] < 0.5)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or dog == null:
		return
	if event.is_action_pressed("hand_left"):
		use_hand("left")
	elif event.is_action_pressed("hand_right"):
		use_hand("right")
	elif event.is_action_pressed("hand_back"):
		use_hand("back")
	elif event.is_action_pressed("sit"):
		sit()
	elif event.is_action_pressed("freeze_time"):
		activate_freeze()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(get_global_mouse_position())


## Mano divina hacia un lado. Si target es null, busca la amenaza más cercana de ese lado.
func use_hand(side: String, target: Threat = null) -> void:
	if not side in unlocked or cooldowns[side] > 0.0:
		return
	cooldowns[side] = hand_cooldown
	if target == null:
		target = _closest_threat(side)
	if target and target.can_be_pushed() and target.in_reach(dog.global_position, reach):
		_effects.append({"pos": target.visual_position(), "age": 0.0, "ok": true})
		target.push()
	else:
		# No había nada al alcance: el poder se gasta igual.
		var offsets := {"left": Vector2(-60, -20), "right": Vector2(60, -20), "back": Vector2(0, -50)}
		_effects.append({"pos": dog.global_position + offsets[side], "age": 0.0, "ok": false})
		GameManager.play_sound("miss", -6.0)


func sit() -> void:
	if not enabled or not "sit" in unlocked or cooldowns["sit"] > 0.0 or not dog.is_walking():
		return
	cooldowns["sit"] = sit_cooldown
	dog.stop_for(sit_duration)
	GameManager.play_sound("whistle")


func activate_freeze() -> void:
	if not enabled or not "freeze" in unlocked or cooldowns["freeze"] > 0.0:
		return
	cooldowns["freeze"] = freeze_cooldown
	freeze_left = freeze_duration
	_set_time_frozen(true)
	GameManager.play_sound("freeze")


func _click(pos: Vector2) -> void:
	if pos.distance_to(dog.global_position + Vector2(0, -20)) < 28.0:
		sit()
		return
	var best: Threat = null
	var best_distance := INF
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.can_be_pushed():
			continue
		var distance: float = threat.visual_position().distance_to(pos)
		if distance < threat.click_radius() and distance < best_distance:
			best = threat
			best_distance = distance
	if best:
		use_hand(best.side, best)


func _closest_threat(side: String) -> Threat:
	var best: Threat = null
	var best_distance := INF
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side != side or not threat.can_be_pushed():
			continue
		var distance: float = absf(threat.global_position.x - dog.global_position.x)
		if distance < best_distance:
			best = threat
			best_distance = distance
	return best


func _set_time_frozen(frozen: bool) -> void:
	get_tree().call_group("hazards", "set_frozen", frozen)
	freeze_changed.emit(frozen)


func _draw() -> void:
	if dog == null:
		return
	# Aura: hasta dónde llega la Mano divina. Se ilumina si hay una amenaza al alcance.
	var any_in_reach := false
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.can_be_pushed() and threat.in_reach(dog.global_position, reach):
			any_in_reach = true
	if enabled and dog.is_alive():
		var center := to_local(dog.global_position + Vector2(0, -15))
		var alpha := 0.45 if any_in_reach else 0.12
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2(center.x, center.y / 0.45), reach, 0.0, TAU, 48, Color(1, 1, 0.8, alpha), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Tecla en pantalla sobre cada amenaza que se puede empujar ahora ("quick time event").
	if enabled and dog.is_alive():
		var keys := {"left": "A", "right": "D", "back": "W"}
		var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 70.0)
		for threat in get_tree().get_nodes_in_group("threats"):
			if threat.can_be_pushed() and threat.side in unlocked and threat.in_reach(dog.global_position, reach):
				var ready: bool = cooldowns[threat.side] <= 0.0
				var pos := to_local(threat.visual_position() + Vector2(0, -34))
				KeyCap.draw_key(self, pos, keys[threat.side], 16.0 * pulse, 1.0 if ready else 0.4)
	# Efectos de la mano: destello si acertó, cruz gris si no había nada.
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
