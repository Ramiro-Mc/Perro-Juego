extends "res://scripts/level.gd"
## Tutorial jugable (botón "Controls" del menú): un parquecito corto con un cartel por control.
## Usa la cámara, el dios y el zoom final de los niveles, pero acá no se puede perder ni se guarda progreso:
## el perrito espera en cada cartel (dog.wait_x) y, si algo lo toca, esa parte se repite (dog.safe).
## Las teclas y la cámara lenta son las enseñanzas de siempre (god.gd), casi frenadas (tutorial_scale en la escena).

const SIGN := preload("res://scripts/tutorial_sign.gd")
const RUNNER := preload("res://scenes/objects/side_runner.tscn")
const FALLER := preload("res://scenes/objects/faller.tscn")
const BONE := preload("res://scenes/objects/bone.tscn")

## Estaciones en orden. id: el control que se practica; wait: dónde espera el perrito; sign_x: dónde va el cartel.
const STATIONS := [
	{"id": "push", "wait": 330.0, "sign_x": 330.0, "title": "Push", "text": "Double tap: clears light things"},
	{"id": "wall", "wait": 560.0, "sign_x": 560.0, "title": "Wall", "text": "Hold: stops heavy things"},
	{"id": "slow", "wait": 790.0, "sign_x": 790.0, "title": "Slow", "text": "Aim with the mouse, press E"},
	{"id": "hold", "wait": 1016.0, "sign_x": 1005.0, "title": "Stop", "text": "Hold click on the swing"},
	{"id": "catch", "wait": 1330.0, "sign_x": 1220.0, "title": "Catch", "text": "Grab falling things, throw them"},
	{"id": "bone", "wait": 1560.0, "sign_x": 1460.0, "title": "Bones", "text": "Take them to the puppy"},
	{"id": "pet", "wait": 1760.0, "sign_x": 1740.0, "title": "Pet", "text": "If he gets scared, pet him"},
]
## Pausa para leer el cartel antes de que venga algo, y después de que algo lo toca.
const READ_TIME := 0.5
const RETRY_TIME := 1.0
## Avisos sueltos de los niveles que acá molestan: se dan por vistos solo durante el tutorial.
const MUTED_HINTS := ["hint_throw"]

var _station := 0
var _acting := false  # la estación está en marcha (si no, el perrito viene caminando o está por empezar)
var _delay := READ_TIME
var _signs: Array = []
var _spawned: Array = []  # lo que apareció en esta estación
var _first: Node2D = null
var _second: Node2D = null
var _learned_before := {}
var _leaving := false
var _exit_label: Label
var _prompt: Node2D

@onready var _swing = $World/Swing


func _ready() -> void:
	GameManager.play_music("menu")
	GameManager.play_ambience("parque")
	# Se enseña todo de nuevo, aunque ya lo haya usado en un nivel. Al salir vuelve lo de antes.
	_learned_before = GameManager.learned
	GameManager.learned = {}
	GameManager.assumed.clear()
	for hint in MUTED_HINTS:
		GameManager.learned[hint] = true
	dog.goal_x = goal.position.x + goal.sleep_offset
	dog.sniff_enabled = false
	dog.safe = true
	dog.wait_x = STATIONS[0]["wait"]
	dog.setup($World/Start.position.x, false)
	dog.bumped.connect(_on_bumped)
	dog.fell_asleep.connect(_on_dog_asleep)
	god.dog = dog
	god.unlocked = []
	god.hand_hit.connect(func(): _shake = 0.15)
	for station in STATIONS:
		var board := SIGN.new()
		board.setup(station)
		$Signs.add_child(board)
		_signs.append(board)
	hud.setup_powers([])
	hud.bones_box.visible = false
	hud.set_level_name("Controls")
	_exit_label = Label.new()
	_exit_label.text = "Esc: skip" if GameManager.tutorial_then_play else "Esc: exit"
	_exit_label.add_theme_font_size_override("font_size", Tipo.LABEL)
	_exit_label.add_theme_color_override("font_outline_color", Tipo.OUTLINE)
	_exit_label.add_theme_constant_override("outline_size", 4)
	_exit_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 8)
	hud.add_child(_exit_label)
	_prompt = Node2D.new()
	_prompt.z_index = 100
	_prompt.draw.connect(_draw_prompt)
	add_child(_prompt)
	camera.zoom = Vector2.ONE * camera_zoom
	_update_camera()
	camera.reset_smoothing()


## No hay fotos para rebobinar: acá no se vuelve atrás.
func _physics_process(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	super(delta)
	_prompt.queue_redraw()
	if _station >= STATIONS.size() or _leaving:
		return
	var id: String = STATIONS[_station]["id"]
	if not _acting:
		# la hamaca ya está ahí: se puede frenar mientras el perrito se acerca
		if id == "hold" or dog.is_waiting():
			_delay -= delta
			if _delay <= 0.0 or id == "hold":
				_begin(id)
		return
	# Una recarga a medias no puede dejar trabada la enseñanza: con el tiempo casi frenado tardaría minutos.
	if god.cooldowns.has(god.tutorial_power):
		god.cooldowns[god.tutorial_power] = 0.0
	if _is_done(id):
		_complete(id)


func _begin(id: String) -> void:
	_acting = true
	_first = null
	_second = null
	GameManager.learned.erase(id)
	match id:
		"push":
			_unlock_power("push")
			_first = _spawn_runner("bici", false, 120.0, 420.0)
		"wall":
			_unlock_power("wall")
			_first = _spawn_runner("carrito", true, 90.0, 420.0)
		"slow":
			GameManager.learned.erase("wall")
			god.unlocked.erase("slow")
			_first = _spawn_runner("carrito", true, 90.0, 420.0)
		"catch":
			_unlock_power("catch")
			_first = FALLER.instantiate()
			_first.kind = "maceta"
			_add(_first)
		"bone":
			_first = BONE.instantiate()
			_first.trigger_x = 0.0
			_first.life = 30.0
			_add(_first)
		"pet":
			_unlock_power("pet")
			_shake = 0.3
			GameManager.play_sound("thunder")
			dog.scare()
		_:
			_unlock_power(id)


func _is_done(id: String) -> bool:
	match id:
		"push", "wall":
			return _first.pushed
		"slow":
			return _update_slow_station()
		"hold":
			# el perrito cruza cuando la hamaca va a quedar quieta hasta que pase
			var left: float = (_swing.position.x + 36.0 - dog.position.x) / dog.walk_speed
			if dog.wait_x == STATIONS[_station]["wait"] and _swing._brake >= left + 0.3:
				dog.wait_x = STATIONS[_station + 1]["wait"]
			return dog.position.x > _swing.position.x + 40.0
		"catch":
			return _first.state in [_first.State.THROWN, _first.State.LANDED]
		"bone":
			if _first.state == _first.State.GONE:
				_begin(id)  # se fue: aparece otro
			return _first.state == _first.State.COLLECTED
		"pet":
			return not dog.is_scared()
	return true


## Dos pesados: al primero, el Muro. Mientras se recarga llega el segundo del otro lado: se aguanta con
## Lento y, cuando el Muro vuelve, se frena también.
func _update_slow_station() -> bool:
	if _second == null:
		if god.walls.has("right"):
			_unlock_power("slow")
			_second = _spawn_runner("carrito", false, 60.0, 320.0)
		return false
	if GameManager.learned.has("slow") and god.cooldowns["wall"] <= 0.0 and not god.walls.has("left"):
		GameManager.learned.erase("wall")  # el Muro ya volvió: se vuelve a mostrar la tecla
	return _second.pushed


func _complete(id: String) -> void:
	GameManager.practiced[id] = true
	_signs[_station].done = true
	hud.show_message("That's it!", 1.0)
	GameManager.play_sound("checkpoint")
	_station += 1
	_acting = false
	_delay = READ_TIME
	_spawned.clear()
	dog.wait_x = STATIONS[_station]["wait"] if _station < STATIONS.size() else INF


## Algo tocó al perrito: no pasa nada, se va y la estación vuelve a empezar.
func _on_bumped() -> void:
	if not _acting or _spawned.is_empty():
		return
	_acting = false
	_delay = RETRY_TIME
	for node in _spawned:
		if is_instance_valid(node):
			node.set_physics_process(false)
			node.set("active", false)
			var tween: Tween = node.create_tween()
			tween.tween_property(node, "modulate:a", 0.0, 0.3)
			tween.tween_callback(node.queue_free)
	_spawned.clear()
	god.reset_after_rewind()
	Engine.time_scale = 1.0
	_shake = 0.15
	GameManager.play_sound("miss")
	hud.show_message("Almost! Try again", RETRY_TIME)


func _spawn_runner(kind: String, from_right: bool, speed: float, distance: float) -> Node2D:
	var runner := RUNNER.instantiate()
	runner.kind = kind
	runner.from_right = from_right
	runner.speed = speed
	runner.spawn_distance = distance
	if kind == "carrito":
		runner.color = Color(0.6, 0.6, 0.65)
	_add(runner)
	return runner


func _add(node: Node2D) -> void:
	node.position = Vector2(-500, 300)  # escondido hasta que se activa solo (trigger_x = 0)
	$World.add_child(node)
	_spawned.append(node)


func _unlock_power(power: String) -> void:
	if power in god.unlocked:
		return
	god.unlocked.append(power)
	hud.setup_powers(god.unlocked, power)


## La enseñanza de la hamaca se va al agarrarla: si la soltó muy pronto, el mouse vuelve a aparecer encima.
## Si el dios ya está mostrando el suyo, este no se dibuja.
func _draw_prompt() -> void:
	if _station >= STATIONS.size() or STATIONS[_station]["id"] != "hold" or not dog.is_waiting() or _swing.is_held():
		return
	if god.is_teaching(_swing) or god._playground_blocks(_swing):
		return
	KeyCap.draw_key(_prompt, _swing.position + Vector2(0, -60), "CLIC", 24.0 + 2.0 * sin(Time.get_ticks_msec() / 70.0))


# ------------------------------------------------------------------ salir

func _start_end_zoom() -> void:
	super()
	_exit_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		get_viewport().set_input_as_handled()
		_leave(GameManager.start_game if GameManager.tutorial_then_play else GameManager.go_to_menu)


## Lo aprendido antes vuelve, más lo que practicó acá.
func _leave(action: Callable) -> void:
	if _leaving:
		return
	_leaving = true
	GameManager.learned = _learned_before
	GameManager.learned.merge(GameManager.practiced)
	action.call()


func _on_dog_asleep() -> void:
	god.enabled = false
	await get_tree().create_timer(END_MENU_DELAY).timeout
	if _leaving:
		return
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = 0.5
	layer.add_child(center)
	center.modulate.a = 0.0
	create_tween().tween_property(center, "modulate:a", 1.0, 0.3)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", SignButton.paper_style(Color("fff8ec"), 18, 2))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_ink_label(box, "You're all set!", 22)
	_ink_label(box, "In the levels, R takes you back to the\nlast flag and Esc pauses the game.", 12)
	var play := SignButton.paper_button(box, "Play", _leave.bind(GameManager.start_game), 20)
	SignButton.paper_button(box, "Replay", _leave.bind(GameManager.go_to_tutorial.bind(GameManager.tutorial_then_play)), 14)
	SignButton.paper_button(box, "Menu", _leave.bind(GameManager.go_to_menu), 14)
	play.grab_focus.call_deferred()


func _ink_label(parent: Control, text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", SignButton.INK)
	parent.add_child(label)
