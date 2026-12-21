extends Node2D
## Script de cada nivel (vista de costado).
## Nodos: Background, World (Start, perrito, amenazas, huesitos, granizo, meta), Camera2D, God, HUD.
## El perrito camina hacia la derecha; la cámara lo sigue dejándolo un poco a la izquierda del centro.
## El nivel está dividido en secciones por puntos de control (banderitas, scenes/objects/checkpoint.tscn).
## Si el perrito se lastima: cámara lenta y el tiempo vuelve para atrás hasta el último punto de control.

@export var level_name := "El parque"
@export_multiline var intro_text := ""
## Cuánto más a la derecha que el perrito mira la cámara (perrito "un toquecito" a la izquierda).
@export var camera_lead := 35.0
## Altura a la que mira la cámara.
@export var camera_y := 235.0
## Poderes de este nivel. Teclado: "left", "right", "back", "freeze".
## Mouse: "hold" (frenar juegos de la plaza), "catch" (atrapar), "bridge" (puentes), "light" (linterna), "pet" (acariciar), "cloud" (nube).
@export var powers: Array[String] = ["left", "right", "back"]
## Nivel oscuro: el cursor es una linterna.
@export var dark := false
## Cuánto dura congelar en este nivel (0 = lo normal de god.gd). En la perrera dura más:
## hay tramos con dos reflectores juntos que se cruzan congelando uno y tapando el otro.
@export var freeze_seconds := 0.0
## Linterna más chica o más grande (en píxeles de pantalla).
@export var light_radius := 75.0
## Tormenta: cada tanto un rayo ilumina todo, y el trueno asusta al perrito.
@export var storm := false
@export var lightning_every_min := 5.0
@export var lightning_every_max := 9.0
## Olfato al azar activado en este nivel.
@export var random_sniff := true
## Cámara lenta al lastimarse: cuánto dura (en segundos reales) y qué tan lento.
@export var slowmo_time := 0.9
@export var slowmo_scale := 0.2
## Cuánto tarda (en segundos reales) la animación de rebobinar hasta el punto de control.
@export var rewind_time := 1.8

@onready var dog = $World/Dog
@onready var goal = $World/Goal
@onready var camera: Camera2D = $Camera2D
@onready var god = $God
@onready var hud = $HUD

var _finished := false
## Para rebobinar: cada pocos frames se guarda una "foto" de todo lo que se mueve en el nivel.
var _history: Array = []  # [{nodo: {propiedad: valor}}]
var _record_tick := 0
const RECORD_EVERY := 2  # frames de física entre fotos
var _rewinding := false
## Huesitos de este intento (los 3 se agarran en el aire).
var bones := [false, false, false]
var _shake := 0.0
## Foto (en _history) del último punto de control. 0 = el principio del nivel.
var _checkpoint_index := 0
var _lightning_timer := 10.0  # el primer rayo tarda un poco: al empezar ya hay mucho para aprender
var _lightning := 0.0  # 1 = recién cayó el rayo, baja hasta 0
var _thunder_in := -1.0
## Para el tiempo de la pantalla final: cuándo se despertó el perrito (ms).
var _start_msec := 0
var _pause: PauseMenu = null


func _ready() -> void:
	dog.goal_x = goal.position.x + goal.sleep_offset
	dog.sniff_enabled = random_sniff
	# El texto del inicio queda según lo largo que sea, y el perrito duerme hasta que se va.
	var intro_time := intro_seconds()
	_start_msec = Time.get_ticks_msec() + int(intro_time * 1000.0)
	dog.sleep_time_at_start = intro_time + 0.2
	dog.setup($World/Start.position.x, true)
	dog.add_to_group("rewindable")
	dog.died.connect(_on_dog_died)
	dog.fell_asleep.connect(_on_dog_asleep)
	god.dog = dog
	god.unlocked = powers
	if freeze_seconds > 0.0:
		god.freeze_duration = freeze_seconds
	god.dark_level = dark
	god.freeze_changed.connect(hud.set_frozen)
	god.hand_hit.connect(func(): _shake = 0.15)
	hud.setup_powers(powers)
	for bone in get_tree().get_nodes_in_group("bones"):
		var i: int = bone.index
		bone.collected.connect(func(): bones[i] = true; _update_bones(); hud.show_message("¡Huesito %d de 3!" % (i + 1), 1.2))
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		checkpoint.reached.connect(_on_checkpoint)
	_update_bones()
	_update_camera()
	camera.reset_smoothing()
	hud.set_level_name("Nivel %d: %s" % [GameManager.current_level + 1, level_name])
	# Se muestra siempre al empezar o reiniciar el nivel (al volver a una banderita, no).
	hud.show_message(level_name + "\n" + intro_text, intro_time)


## Cuánto queda el texto del inicio: unas 14 letras por segundo, como mínimo 4 segundos.
func intro_seconds() -> float:
	return clampf((level_name.length() + intro_text.length()) / 16.0 + 1.5, 4.0, 10.0)


func _physics_process(_delta: float) -> void:
	if _rewinding:
		return
	if not dog.is_alive():
		return
	_record_tick += 1
	if _record_tick % RECORD_EVERY == 0:
		_history.append(_snapshot())


func _snapshot() -> Dictionary:
	var frame := {}
	for node in get_tree().get_nodes_in_group("rewindable"):
		var data := {
			"position": node.position, "rotation": node.rotation, "scale": node.scale,
			"visible": node.visible, "modulate": node.modulate,
		}
		var props = node.get("rewind_props")
		if props:
			for prop in props:
				var value = node.get(prop)
				data[prop] = value.duplicate(true) if (value is Array or value is Dictionary) else value
		frame[node] = data
	return frame


func _restore(frame: Dictionary) -> void:
	for node in get_tree().get_nodes_in_group("rewindable"):
		if not frame.has(node):
			node.visible = false  # todavía no existía en ese momento
			continue
		var data: Dictionary = frame[node]
		for prop in data:
			var value = data[prop]
			node.set(prop, value.duplicate(true) if (value is Array or value is Dictionary) else value)
		node.queue_redraw()


func _process(_delta: float) -> void:
	_update_camera()
	hud.set_cooldowns(god.cooldowns, god.cooldown_max())
	if storm:
		_update_storm(_delta)
	if dark:
		var canvas := get_viewport().get_canvas_transform()
		# Después del rayo se ve todo un instante y la oscuridad vuelve de a poco.
		var lit := clampf(_lightning * 1.6, 0.0, 1.0)
		hud.set_darkness(not _finished or _rewinding, god.pointer_screen, canvas * (dog.global_position + Vector2(0, -25)), 0.86 * (1.0 - lit), light_radius)


func _update_storm(delta: float) -> void:
	_lightning = maxf(0.0, _lightning - delta / 1.3)
	hud.set_flash(maxf(0.0, _lightning - 0.75) * 4.0)
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			GameManager.play_sound("thunder")
			if "pet" in powers and dog.is_walking():
				dog.scare()
	if _finished:
		return
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = randf_range(lightning_every_min, lightning_every_max)
		_lightning = 1.0
		_thunder_in = 0.7
		GameManager.play_sound("lightning")


func _update_camera() -> void:
	camera.position = Vector2(dog.position.x + camera_lead, camera_y)
	# temblorcito cuando la Mano divina golpea algo
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - get_process_delta_time())
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.5 * (_shake / 0.15)
	else:
		camera.offset = Vector2.ZERO
	var start_x: float = $World/Start.position.x
	var marks := []
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		marks.append([inverse_lerp(start_x, dog.goal_x, checkpoint.position.x), checkpoint.taken])
	hud.set_progress(inverse_lerp(start_x, dog.goal_x, dog.position.x), marks)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		GameManager.restart_level()
	elif event.is_action_pressed("back_to_menu"):
		_open_pause()


## Esc: pausa (no durante la pantalla final, que ya tiene sus botones).
func _open_pause() -> void:
	if _finished or _rewinding:
		return  # mientras rebobina o terminó, no
	for child in get_children():
		if child is LevelEnd:
			return
	if _pause == null:
		_pause = PauseMenu.new()
		add_child(_pause)
	_pause.open()


func _update_bones() -> void:
	# Se muestran también los que ya ganó en intentos anteriores.
	var shown := GameManager.bones_of(GameManager.current_level)
	for i in shown.size():
		shown[i] = shown[i] or bones[i]
	hud.set_bones(shown, false)
	hud.set_bone_goals(shown)


## Cuando el perrito se lastima: cámara lenta, y después el tiempo vuelve unos segundos para atrás
## y se sigue jugando desde ahí (no se repite todo el nivel).
func _on_dog_died() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	GameManager.deaths += 1
	GameManager.run_returns += 1
	Engine.time_scale = slowmo_scale
	GameManager.play_sound("slowmo")
	await get_tree().create_timer(slowmo_time, true, false, true).timeout  # tiempo real
	Engine.time_scale = 1.0
	await _rewind()
	_resume()


## El tiempo vuelve para atrás: todo (perrito, amenazas, objetos, granizo) recorre al revés los últimos segundos.
func _rewind() -> void:
	_rewinding = true
	hud.set_rewinding(true)
	GameManager.play_sound("rewind")
	dog.start_rewind()
	# Nadie actúa por su cuenta mientras se rebobina: solo se muestran las fotos guardadas.
	for node in get_tree().get_nodes_in_group("rewindable"):
		node.set_physics_process(false)
		node.set_process(false)
	var target := clampi(_checkpoint_index, 0, maxi(0, _history.size() - 1))
	var frames := maxi(1, int(rewind_time * 60.0))
	var step := maxf(1.0, (_history.size() - 1 - target) / float(frames))
	var index := float(_history.size() - 1)
	while index > target:
		_restore(_history[int(index)])
		index -= step
		await get_tree().physics_frame
	if not _history.is_empty():
		_restore(_history[target])
		_history.resize(target + 1)
	_rewind_target_frame = _history.back() if not _history.is_empty() else {}
	await get_tree().create_timer(0.15).timeout


var _rewind_target_frame := {}


## El perrito pasó una banderita: desde acá se reintenta si se lastima.
func _on_checkpoint() -> void:
	_history.append(_snapshot())
	_checkpoint_index = _history.size() - 1
	hud.show_message("¡Punto de control!", 1.2)


## Sigue el juego desde el punto al que se rebobinó.
func _resume() -> void:
	# Lo que apareció después (por ejemplo, perreros de una alarma) se borra.
	for node in get_tree().get_nodes_in_group("rewindable"):
		if not _rewind_target_frame.is_empty() and not _rewind_target_frame.has(node):
			node.queue_free()
			continue
		node.set_physics_process(true)
		node.set_process(true)
		if node.has_method("after_rewind"):
			node.after_rewind()
	god.reset_after_rewind()
	if _history.is_empty():
		dog.setup($World/Start.position.x, true)
	# Los huesitos de este intento quedan como estaban en ese momento.
	for bone in get_tree().get_nodes_in_group("bones"):
		bones[bone.index] = bone.state == bone.State.COLLECTED
	_update_bones()
	hud.set_rewinding(false)
	hud.show_message("¡Otra vez desde el punto de control!" if _checkpoint_index > 0 else "¡Otra vez!", 1.2)
	_rewinding = false
	_finished = false
	god.enabled = true
	# arranca un toque lento para que dé tiempo a ubicarse
	Engine.time_scale = 0.4
	await get_tree().create_timer(0.5, true, false, true).timeout
	if not _finished and god.tutorial_power == "":
		Engine.time_scale = 1.0


func _on_dog_asleep() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	_update_bones()
	var level := GameManager.current_level
	var before := GameManager.bones_of(level)
	var seconds := maxf(0.0, (Time.get_ticks_msec() - _start_msec) / 1000.0)
	var improved := GameManager.finish_level(level, bones, seconds)
	hud.show_message(goal.end_text, 1.5)
	await get_tree().create_timer(1.5).timeout
	# Pantalla final: huesitos, vueltas a banderitas, tiempo y salvadas al límite.
	var end := LevelEnd.new()
	add_child(end)
	end.setup(level_name, goal.end_text, bones, before, seconds, GameManager.run_returns, GameManager.run_saves, improved,
			level == GameManager.LEVELS.size() - 1)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
