extends Node
## Bot de prueba de los niveles (tests/bot_niveles.gd). Sirve para validar cada cambio de balance:
## corré tests/correr_tests.sh y fijate que "perfect" termine cada nivel sin muertes.
## mode: "perfect" juega bien (teclado y mouse), "close" empuja al último momento,
## "realmouse" usa eventos de mouse de verdad, "nocover" no tapa reflectores, "passive" no hace nada,
## "sloppy" deja pasar cada amenaza de teclado la primera vez (para probar que el rebobinado deja seguir jugando).
@export var mode := "perfect"
@export var log_every := 10.0

var _t := 0.0
var _next_log := 0.0
var _enter_cd := 0.0
var _held_t := 0.0
var _held: Node = null
var _bridged := {}
var _last_scene := ""
var _dead_logged := false
var _last_win := Vector2.ZERO
var _scared_logged := false
var _bones_logged := {}
var _died_near := {}
var _last_tut := ""
var _cp_logged := {}
var _van_dizzy := 0.0
var _van_min := INF
var _van_log := 0.0
var _last_alive_x := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _press_enter() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	Input.parse_input_event(e)
	var e2 := InputEventKey.new()
	e2.keycode = KEY_ENTER
	e2.pressed = false
	Input.parse_input_event(e2)

func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.01)
	var scene := get_tree().current_scene
	if scene == null:
		return
	var sname := str(scene.name)
	if sname != _last_scene:
		print("[%.1f] escena: %s (muertes %d, huesos %s)" % [_t, sname, GameManager.deaths, GameManager.bones])
		_last_scene = sname
		_bridged.clear()
	# pantalla final del nivel: mostrarla y apretar "Siguiente"
	for child in scene.get_children():
		if child is LevelEnd:
			if not child.has_meta("bot_seen"):
				child.set_meta("bot_seen", _t)
				print("[%.1f] pantalla final: vueltas %d, salvadas %d" % [_t, GameManager.run_returns, GameManager.run_saves])
			elif _t - float(child.get_meta("bot_seen")) > 1.0:
				child.press_next()
			return
	_enter_cd -= delta
	var god = get_tree().get_first_node_in_group("god")
	if god == null or get_tree().paused:
		if _enter_cd <= 0.0 and (get_tree().paused or sname.begins_with("Slides")):
			_press_enter()
			_enter_cd = 0.6
		return
	if _t >= _next_log:
		_next_log = _t + log_every
		var dog = get_tree().get_first_node_in_group("dog")
		print("[%.1f] %s dog x=%.0f estado=%s asustado=%s huesos=%s" % [_t, sname, dog.position.x, dog.state, dog.is_scared(), str(scene.bones) if "bones" in scene else "-"])
	if mode in ["perfect", "close", "realmouse", "nocover", "sloppy"]:
		_play(god, scene)

## Usa el poder que le sirve a la amenaza, apretando las teclas como el jugador: poder y después dirección.
func _push(god, t) -> void:
	var power: String = t.needed_power()
	var side: String = god.power_side(t)
	if power == "wall" and god.walls.has(side):
		return  # ya hay muro de ese lado
	if god.cooldowns[power] > 0.0:
		# el muro se está recargando: ganar tiempo con Lento de ese lado
		if power == "wall" and god.cooldowns["slow"] <= 0.0 and not god.slows.has(side):
			_use(god, "slow", side)
		return
	_use(god, power, side)


func _use(god, power: String, side: String) -> void:
	if not power in god.unlocked:
		return
	god._arm(power)
	god._direction(side)
	if power != "push":
		print("[%.1f] %s %s" % [_t, power, side])


## Lento cuando vienen 3 o más del mismo lado.
func _slow_crowds(god, dog) -> void:
	if god.cooldowns["slow"] > 0.0 or not "slow" in god.unlocked:
		return
	var count := {}
	for t in get_tree().get_nodes_in_group("threats"):
		if t.active and not t.pushed and not t.retired and t.side in ["left", "right"] and t.in_reach(dog.global_position, god.reach * 2.2):
			count[t.side] = count.get(t.side, 0) + 1
	for side in count:
		if count[side] >= 3 and not god.slows.has(side):
			_use(god, "slow", side)
			return


## La camioneta: muro de la izquierda cuando se acerca.
func _wall_van(god, dog) -> void:
	for v in get_tree().get_nodes_in_group("hail_targets"):
		if v.active and not v.retired and dog.global_position.x - v.global_position.x < 120.0 and god.cooldowns["wall"] <= 0.0 and not god.walls.has("left"):
			_use(god, "wall", "left")


func _win(world: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * (get_viewport().get_canvas_transform() * world)

func _set_pointer(god, world: Vector2) -> void:
	if mode == "realmouse":
		var e := InputEventMouseMotion.new()
		e.position = _win(world)
		e.global_position = e.position
		e.relative = e.position - _last_win
		_last_win = e.position
		Input.parse_input_event(e)
		return
	god.pointer_screen = get_viewport().get_canvas_transform() * world

func _press(god, world: Vector2) -> void:
	if mode == "realmouse":
		_set_pointer(god, world)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = _win(world)
		e.global_position = e.position
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		return
	god._mouse_press(world)

func _release(god, world: Vector2) -> void:
	if mode == "realmouse":
		_set_pointer(god, world)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = false
		e.position = _win(world)
		e.global_position = e.position
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		return
	god._mouse_release(world)

func _push_threats(god, dog) -> void:
	for t in get_tree().get_nodes_in_group("threats"):
		if not t.active or t.pushed or not t.side in ["left", "right", "back"]:
			continue
		var ok: bool = t.can_be_pushed() and t.in_reach(dog.global_position, god.reach - 30)
		if t.side == "back":
			ok = ok and t.depth >= 0.6
		if mode == "sloppy" and not _remembers(t):
			ok = false
		if mode == "close":
			ok = t.can_be_pushed() and t.in_close_zone(dog.global_position)
		if ok:
			_push(god, t)


func _play(god, scene) -> void:
	var dog = god.dog
	if dog == null:
		return
	if not dog.is_alive():
		if not _dead_logged:
			_dead_logged = true
			_bridged.clear()  # el rebobinado deshace los puentes
			var near := []
			for t in get_tree().get_nodes_in_group("threats"):
				if t.active and absf(t.global_position.x - dog.global_position.x) < 120:
					near.append("%s(%s dx=%.0f danger=%s)" % [t.name, t.side, t.global_position.x - dog.global_position.x, t.is_dangerous()])
			var hail := []
			for h in get_tree().get_nodes_in_group("hail_zones"):
				if h.is_active(): hail.append(h.name)
			print("[%.1f] MUERTE x=%.0f cerca: %s granizo: %s" % [_t, dog.global_position.x, near, hail])
			for t in get_tree().get_nodes_in_group("threats"):
				if t.active and absf(t.global_position.x - dog.global_position.x) < 300:
					_died_near[t.name] = true
					if t.get("trigger_x") == -INF:
						_died_near[_spawned_key(t)] = true
			_bridged.clear()  # después de rebobinar, los puentes pueden no estar
		return
	_dead_logged = false
	var aim: Vector2 = dog.global_position + Vector2(0, -40)  # por defecto: nube/linterna sobre el perrito
	if _held == null or _held.has_method("is_held"):
		_push_threats(god, dog)
	_slow_crowds(god, dog)
	_wall_van(god, dog)
	# lo que tenemos agarrado
	if _held != null and is_instance_valid(_held) and god._held != _held:
		_held = null  # lo soltó el rebobinado
	if _held != null:
		if not is_instance_valid(_held):
			_held = null
		else:
			_held_t += get_process_delta_time()
			if _held.has_method("is_held"):
				_set_pointer(god, _held.global_position + Vector2(0, -60))
				if dog.global_position.x - _held.global_position.x > 60.0:
					_release(god, god.pointer_world())
					print("[%.1f] suelto %s" % [_t, _held.name])
					_held = null
			elif _held is Threat:
				_set_pointer(god, dog.global_position + Vector2(-120 + 40 * _held_t, -120))
				if _held_t > 0.25:
					_release(god, god.pointer_world())
					_held = null
			else:
				var target: Vector2 = dog.global_position + Vector2(0, -25)
				var cur: Vector2 = god.pointer_world()
				_set_pointer(god, cur.move_toward(target, 600 * get_process_delta_time()))
				if cur.distance_to(target) < 5:
					_release(god, target)
					_held = null
			return
	for c in get_tree().get_nodes_in_group("checkpoints"):
		if c.taken and not _cp_logged.has(c.name):
			_cp_logged[c.name] = true
			print("[%.1f] punto de control %s en x=%.0f" % [_t, c.name, dog.global_position.x])
	for v in get_tree().get_nodes_in_group("hail_targets"):
		if v._dizzy > _van_dizzy + 0.05:
			print("[%.1f] camioneta golpeada (distancia al perro %.0f)" % [_t, dog.global_position.x - v.global_position.x])
		_van_dizzy = v._dizzy
		if v.active and not v.retired:
			_van_min = minf(_van_min, dog.global_position.x - v.global_position.x)
			if _t >= _van_log:
				_van_log = _t + 10.0
				print("[%.1f] camioneta: distancia mínima hasta ahora %.0f" % [_t, _van_min])
	if god.tutorial_power != _last_tut:
		print("[%.1f] enseñanza: '%s' x=%.0f" % [_t, god.tutorial_power, dog.global_position.x])
		_last_tut = god.tutorial_power
	if god.tutorial_power == "light":
		_set_pointer(god, dog.global_position + Vector2(60 * sin(_t * 3.0), -60))
		return
	if god.tutorial_power in ["push", "wall"] and is_instance_valid(god._tutorial_target) and god._tutorial_target.can_be_pushed():
		_push(god, god._tutorial_target)
	if god.tutorial_power == "slow" and is_instance_valid(god._tutorial_target):
		_use(god, "slow", god.power_side(god._tutorial_target))
	for t in get_tree().get_nodes_in_group("threats"):
		if not t.active or t.pushed:
			continue
		if t.side == "rhythm":
			# juego de la plaza: agarrarlo antes de llegar y soltarlo después de pasar
			var ahead: float = t.global_position.x - dog.global_position.x
			if ahead > 0 and ahead < 80 and not (mode == "sloppy" and not _remembers(t)):
				var grip: Vector2 = t.global_position + Vector2(0, -60)
				_press(god, grip)
				if god._held == t:
					print("[%.1f] agarro %s (ahead %.0f)" % [_t, t.name, ahead])
					_held = t
					_held_t = 0.0
					return
		elif t.has_method("can_grab"):
			if t.state == 0 and t._t > 0.3:
				var p: Vector2 = t.visual_position()
				_set_pointer(god, p)
				_press(god, p)
				if god._held == t:
					_held = t
					_held_t = 0.0
					return
		elif t.has_method("try_bridge"):
			if not t.bridged and t.global_position.x - dog.global_position.x < 150 and not _bridged.has(t):
				_bridged[t] = true
				_press(god, t.left_edge() + Vector2(-4, 0))
				var ok2: bool = god._bridge_from != null
				_set_pointer(god, t.global_position)
				_release(god, t.right_edge() + Vector2(4, 0))
				print("[%.1f] puente: %s %s" % [_t, ok2, t.bridged])
	for b in get_tree().get_nodes_in_group("bones"):
		if b.state == 1:
			_set_pointer(god, b.global_position)
			_press(god, b.global_position)
			if god._held == b:
				_held = b
				_held_t = 0.0
				return
	# granizo: deshacer la piedra que le va a pegar
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		var stone = zone.dangerous_stone(dog)
		if stone != null and stone["t"] > 0.25 and god._zap_cooldown <= 0.0:
			var sp: Vector2 = zone.stone_position(stone)
			_press(god, sp)
			_release(god, sp)
			print("[%.1f] zap t=%.2f x=%.0f dog=%.0f quedan=%d" % [_t, stone["t"], sp.x, dog.global_position.x, zone.falling_stones().size()])
	# reflectores: tapar el que va a tocar al perrito más pronto
	var best_light = null
	var best_t := 2.0
	for light in get_tree().get_nodes_in_group("searchlights"):
		if mode == "nocover" or not light.threatening():
			continue
		var th: float = light.time_to_hit(dog.global_position.x, dog.current_speed())
		if th < best_t:
			best_t = th
			best_light = light
	if best_light != null:
		_set_pointer(god, best_light.lamp_position())
		return
	if dog.is_scared():
		if not _scared_logged:
			_scared_logged = true
			print("[%.1f] se asustó, acariciando" % _t)
		aim = dog.global_position + Vector2(10 * sin(_t * 20.0), -25)
		_set_pointer(god, aim)
		if mode != "realmouse":
			god._mouse_motion(Vector2(12, 0))
		return
	if _scared_logged:
		print("[%.1f] calmado" % _t)
		_scared_logged = false
	_set_pointer(god, aim)


## "sloppy": ¿ya se murió una vez por esta amenaza? Las que aparecen solas (perreros de la alarma)
## se crean de nuevo después de rebobinar con otro nombre, así que esas se reconocen por su tipo.
func _remembers(t) -> bool:
	if _died_near.has(t.name):
		return true
	return t.get("trigger_x") == -INF and _died_near.has(_spawned_key(t))


func _spawned_key(t) -> String:
	return "aparecida:%s:%s" % [t.get("kind"), t.side]
