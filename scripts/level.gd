extends Node2D
## Script de cada nivel (vista de costado).
## Nodos: Background, World (Start, perrito, amenazas, huesitos, granizo, meta), Camera2D, God, HUD.
## El perrito camina hacia la derecha; la cámara lo sigue dejándolo un poco a la izquierda del centro.
## El nivel está dividido en secciones por puntos de control (banderitas, scenes/objects/checkpoint.tscn).
## Si el perrito se lastima: cámara lenta y el tiempo vuelve para atrás hasta el último punto de control.

@export var level_name := "The Park"
@export_multiline var intro_text := ""
## Cuánto más a la derecha que el perrito mira la cámara (perrito "un toquecito" a la izquierda).
@export var camera_lead := 35.0
## Altura a la que mira la cámara.
@export var camera_y := 196.0
## Qué tan cerca está la cámara (menos = más lejos, se ve más). Con 1.0 el perrito mide unos 200 x 161 px a 1080p.
## Si se cambia, revisar que las amenazas aparezcan fuera de la pantalla (spawn_distance).
@export var camera_zoom := 1.0
## Poderes de este nivel. Teclado: "push" (doble toque de A / W / D, Empuje), "wall" (mantener A / W / D, Muro), "slow" (E, Lento).
## Mouse: "hold" (frenar juegos de la plaza), "catch" (atrapar), "bridge" (puentes), "light" (linterna), "pet" (acariciar), "cloud" (nube).
@export var powers: Array[String] = ["left", "right", "back"]
## Poderes de teclado que se desbloquean durante el nivel: poder -> x del perrito donde aparece el cartel.
@export var unlocks: Dictionary = {}
## Nivel oscuro: el cursor es una linterna.
@export var dark := false
## Linterna más chica o más grande (en píxeles de pantalla).
@export var light_radius := 75.0
## Aro de luz tenue alrededor de la linterna: hasta dónde llega (en píxeles de pantalla) y cuánto alumbra (0 = nada, 1 = como el centro).
@export var halo_radius := 110.0
@export_range(0.0, 1.0, 0.05) var halo_light := 0.35
## Luz propia alrededor del perrito (0 = sin luz, 0.6 = como era antes).
@export_range(0.0, 1.0, 0.05) var dog_light := 0.0
## Solo en niveles oscuros: qué tan rápido se acercan las amenazas (1 = como en los demás niveles, 0.8 = tardan un 25% más en llegar).
## Se cruzan con el perrito en el mismo lugar: aparecen antes, y no hay que tocar nada más.
@export_range(0.5, 1.0, 0.05) var dark_threat_speed := 0.8
## Qué tan oscuro es fuera de la luz (1 = negro total).
@export var darkness_amount := 0.985
## Tormenta: llueve. Los truenos y relámpagos se ponen a mano en World (scenes/objects/thunder.tscn y lightning.tscn).
@export var storm := false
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
## Final del nivel: la cámara se acerca al perrito y lo deja en el centro de la mitad izquierda; el menú va a la derecha.
## Cuánto dura el acercamiento (segundos). Empieza cuando se acuesta, así se ve la animación de cerca.
const END_ZOOM_TIME := 1.6
## Pausa entre que se durmió y aparece el menú.
const END_MENU_DELAY := 0.5
## Pedazo del nivel que entra en la mitad izquierda (ancho x alto): el perrito y la meta. Más chico = más cerca.
const END_VIEW := Vector2(115, 130)
## En la casa el acercamiento es menor, para que se vean la puerta y las ventanas.
const HOUSE_VIEW := Vector2(225, 130)
## A qué altura de la pantalla queda el piso (0 = arriba, 1 = abajo).
const END_GROUND := 0.72
var _victory_music := false
## Cuánto va del acercamiento: -1 = todavía no llegó, 1 = terminado.
var _end_zoom := -1.0
var _end_from_zoom := 1.0
var _end_from_screen := Vector2.ZERO  # dónde estaba el perrito en la pantalla al empezar
## Para rebobinar: cada pocos frames se guarda una "foto" de todo lo que se mueve en el nivel.
var _history: Array = []  # [{nodo: {propiedad: valor}}]
var _record_tick := 0
const RECORD_EVERY := 2  # frames de física entre fotos
const STREET_LAMP := preload("res://scripts/street_lamp.gd")
var _rewinding := false
## Huesitos de este intento (los 3 se agarran en el aire).
var bones := [false, false, false]
var _shake := 0.0
## Foto (en _history) del último punto de control. 0 = el principio del nivel.
var _checkpoint_index := 0
var _lightning := 0.0  # 1 = recién cayó el rayo, baja hasta 0
var _rain: Rain = null
## Para el tiempo de la pantalla final: cuándo se despertó el perrito (ms).
var _start_msec := 0
## true mientras se muestra el texto del inicio (la primera vez): el perrito duerme hasta que aprietan algo.
var _waiting_intro := false
var _intro_shown_msec := 0
## Tiempo mínimo del texto (ms): así no lo saltea el mismo clic que abrió el nivel.
const INTRO_MIN_MSEC := 400
var _pause: PauseMenu = null
var _pause_after_rewind := false  # salió de la pantalla completa mientras el tiempo volvía atrás
## Enseñanza de la linterna en los niveles oscuros: un texto chico arriba en el medio apenas se cierra el cuadro del inicio, sin frenar el tiempo.
const LIGHT_TEXT := "Move the mouse around, it's your flashlight"
## Se va cuando aparece la primera amenaza, pero dura al menos MIN y como mucho MAX (segundos).
const LIGHT_TEXT_MIN := 3.5
const LIGHT_TEXT_MAX := 7.0
var _light_text_time := 0.0
## SOLO PARA PROBAR: botones y teclas 0 a 9 para saltar a las banderitas.
const DEBUG_CHECKPOINTS := preload("res://scripts/debug_checkpoints.gd")
## true si se llegó hasta acá saltando: al terminar no se guarda nada.
var jumped := false


func _ready() -> void:
	GameManager.enter_level(scene_file_path)
	# Lo que está puesto en el editor calcula, según su posición, cuándo y dónde aparece.
	for node in $World.get_children():
		if dark and node is Threat:
			node.slow_down(dark_threat_speed, dog.walk_speed)
		if node.has_method("place_from_editor"):
			node.place_from_editor(dog.position.y)
	GameManager.play_music($Background.scenery)
	GameManager.play_ambience($Background.scenery)
	if storm:
		_add_rain()
	goal.guide(dog)
	dog.sniff_enabled = random_sniff
	# La primera vez, el texto del inicio queda hasta que aprietan algo, y el perrito duerme mientras tanto.
	_waiting_intro = not GameManager.intro_seen.has(GameManager.current_level)
	_start_msec = Time.get_ticks_msec()
	dog.sleep_time_at_start = INF if _waiting_intro else WAKE_DELAY
	dog.setup($World/Start.position.x, true)
	dog.add_to_group("rewindable")
	dog.died.connect(_on_dog_died)
	dog.fell_asleep.connect(_on_dog_asleep)
	god.dog = dog
	god.unlocked = _starting_powers()
	camera.zoom = Vector2.ONE * camera_zoom
	god.dark_level = dark
	god.hand_hit.connect(func(): _shake = 0.15)
	GameManager.fullscreen_exited.connect(_on_fullscreen_exited)
	hud.setup_powers(god.unlocked)
	for bone in get_tree().get_nodes_in_group("bones"):
		var i: int = bone.index
		bone.collected.connect(func(): bones[i] = true; _update_bones(); hud.show_message("Bone %d of 3!" % (i + 1), 1.2))
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		checkpoint.reached.connect(_on_checkpoint)
	for thunder in get_tree().get_nodes_in_group("thunders"):
		thunder.struck.connect(func(): _lightning = 1.0)
	if OS.has_feature("editor"):  # al correr desde Godot; en el juego exportado, no
		var debug := DEBUG_CHECKPOINTS.new()
		add_child(debug)
		debug.setup(self)
	_update_bones()
	_update_camera()
	camera.reset_smoothing()
	hud.set_level_name("Level %d: %s%s" % [GameManager.current_level + 1, level_name,
			"" if GameManager.difficulty == GameManager.Difficulty.NORMAL else " · " + GameManager.DIFFICULTIES[GameManager.difficulty]["name"]])
	if _waiting_intro:
		god.enabled = false
		_intro_shown_msec = Time.get_ticks_msec()
		hud.show_intro("Level %d" % (GameManager.current_level + 1), level_name, intro_text)


## Cuánto duerme el perrito cuando ya no hay texto que leer.
const WAKE_DELAY := 0.3


## Apretaron algo: se va el texto y el perrito se despierta.
func _close_intro() -> void:
	_waiting_intro = false
	GameManager.intro_seen[GameManager.current_level] = true
	hud.hide_intro()
	god.enabled = true
	_start_msec = Time.get_ticks_msec()
	dog.wake_in(WAKE_DELAY)


func _physics_process(_delta: float) -> void:
	if _rewinding:
		return
	if not dog.is_alive():
		return
	# Se graba desde que empieza a caminar: al volver al principio no se repite el texto ni la siesta.
	if _history.is_empty() and not dog.is_walking():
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
	if _end_zoom < 0.0 and dog.state in [dog.State.GOING_TO_SLEEP, dog.State.ASLEEP_AT_GOAL]:
		_start_end_zoom()
	if _end_zoom >= 0.0:
		_update_end_zoom(_delta)
		if not _victory_music and not dog.is_going_to_bed():
			_play_victory()
	else:
		_update_camera()
	hud.set_power_state(god.cooldowns, god.cooldown_max())
	_check_unlocks()
	_fade_lightning(_delta)
	if dark:
		_update_light_text(_delta)
		var canvas := get_viewport().get_canvas_transform()
		# Después del rayo se ve todo un instante y la oscuridad vuelve de a poco.
		var lit := clampf(_lightning * 1.6, 0.0, 1.0)
		hud.set_darkness(_end_zoom < 1.0, god.pointer_screen, canvas * (dog.global_position + Vector2(0, -25)), darkness_amount * (1.0 - lit) * (1.0 - _end_ease()), light_radius, _lamp_spots(canvas), STREET_LAMP.HEIGHT * canvas.get_scale().y, halo_radius, halo_light, dog_light)


func _update_light_text(delta: float) -> void:
	if _waiting_intro or _finished or jumped or get_tree().paused or GameManager.knows("light"):
		return
	if _light_text_time == 0.0:
		hud.show_tip(LIGHT_TEXT)
	_light_text_time += delta
	# los pozos no cuentan: aparecen de lejos y no se mueven
	var coming := get_tree().get_nodes_in_group("threats").any(func(t): return t.active and not t.has_method("try_bridge"))
	# si justo empieza otra enseñanza (el farol), le deja el lugar
	if god.tutorial_power != "" or _light_text_time >= LIGHT_TEXT_MAX or (coming and _light_text_time >= LIGHT_TEXT_MIN):
		GameManager.learned["light"] = true
		hud.show_tip("")


## Los poderes con los que arranca: los del nivel, más los que se desbloquean acá si el cartel ya se vio
## en esta partida (al reiniciar o repetir el nivel no se vuelven a bloquear).
func _starting_powers() -> Array:
	var result: Array = powers.duplicate()
	for power in unlocks:
		if GameManager.powers_shown.has(power):
			result.append(power)
	return result


## Cuando el perrito llega al lugar de un poder nuevo, se frena todo y se muestra el cartel.
func _check_unlocks() -> void:
	if _finished or _rewinding or not dog.is_walking() or get_tree().paused or god.tutorial_power != "":
		return
	for power in unlocks:
		if not power in god.unlocked and dog.position.x >= unlocks[power]:
			_unlock(power)
			return


func _unlock(power: String) -> void:
	get_tree().paused = true
	god.release_all()
	var card := PowerUnlock.new()
	add_child(card)
	card.setup(power)
	await card.done
	GameManager.powers_shown[power] = true
	god.unlocked.append(power)
	hud.setup_powers(god.unlocked, power)
	get_tree().paused = false
	god.refresh_cursor()


## Faroles prendidos en pantalla, para el filtro de oscuridad: (x e y del foco, medio ancho de la luz en el piso, brillo).
func _lamp_spots(canvas: Transform2D) -> Array:
	var spots := []
	var width := get_viewport().get_visible_rect().size.x
	for lamp in get_tree().get_nodes_in_group("street_lamps"):
		if not lamp.is_on():
			continue
		var p: Vector2 = canvas * (lamp.bulb_position())
		var radius: float = lamp.light_radius * canvas.get_scale().x
		if p.x > -radius and p.x < width + radius:
			spots.append(Vector4(p.x, p.y, radius, lamp.brightness()))
	return spots


## La lluvia va entre el fondo y el mundo: así no tapa al perrito ni a las amenazas.
func _add_rain() -> void:
	_rain = Rain.new()
	_rain.ground_y = $Background.ground_y
	add_child(_rain)
	move_child(_rain, $Background.get_index() + 1)


## El destello del último rayo se va apagando.
func _fade_lightning(delta: float) -> void:
	_lightning = maxf(0.0, _lightning - delta / 1.3)
	hud.set_flash(maxf(0.0, _lightning - 0.75) * 4.0)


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


## El perrito llegó y se está acostando: ya no hay nada que hacer, la cámara se acerca y se va la interfaz.
func _start_end_zoom() -> void:
	GameManager.stop_long_sounds()
	_end_zoom = 0.0
	if god.tutorial_power != "":
		god._end_tutorial()  # si no, sin poderes quedaría en cámara lenta
	god.enabled = false
	Engine.time_scale = 1.0
	hud.fade_out(END_ZOOM_TIME * 0.4)
	create_tween().tween_property(god, "modulate:a", 0.0, END_ZOOM_TIME * 0.2)  # carteles y efectos que hayan quedado
	camera.offset = Vector2.ZERO
	_end_from_zoom = camera.zoom.x
	_end_from_screen = get_viewport().get_canvas_transform() * dog.global_position
	camera.position_smoothing_enabled = false


## Empieza cuando se acuesta (no al llegar): la melodía entra a los 1,8 s, con los resultados.
func _play_victory() -> void:
	_victory_music = true
	if GameManager.level_of_scene(scene_file_path) >= 0:  # en el tutorial no
		GameManager.play_music("victoria")


## 0 a 1, arrancando y frenando suave.
func _end_ease() -> float:
	return smoothstep(0.0, 1.0, _end_zoom)


## Se calcula con el tamaño real de la vista: sirve para cualquier forma de pantalla, aunque cambie en el momento.
func _update_end_zoom(delta: float) -> void:
	_end_zoom = minf(1.0, _end_zoom + delta / END_ZOOM_TIME)
	var t := _end_ease()
	var view := get_viewport().get_visible_rect().size
	var area := HOUSE_VIEW if goal.style == "familia" else END_VIEW
	var close := minf(view.x * 0.5 / area.x, view.y / area.y)
	var zoom := lerpf(_end_from_zoom, close, t)
	var on_screen := _end_from_screen.lerp(Vector2(view.x * 0.25, view.y * END_GROUND), t)
	camera.zoom = Vector2.ONE * zoom
	camera.global_position = dog.global_position - (on_screen - view * 0.5) / zoom


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		_open_pause()
	elif _waiting_intro and _is_press(event) and Time.get_ticks_msec() - _intro_shown_msec >= INTRO_MIN_MSEC:
		get_viewport().set_input_as_handled()
		_close_intro()
	elif event.is_action_pressed("retry_checkpoint"):
		_retry_from_checkpoint()


## R: vuelve al último punto de control sin esperar a que el perrito se lastime. Cuenta como una vuelta a banderita.
func _retry_from_checkpoint() -> void:
	if _finished or _rewinding or _waiting_intro or _history.is_empty() or not dog.is_alive():
		return
	if dog.state in [dog.State.GOING_TO_SLEEP, dog.State.ASLEEP_AT_GOAL]:
		return  # ya llegó
	_finished = true
	god.enabled = false
	GameManager.run_returns += 1
	Engine.time_scale = 1.0
	await _rewind()
	_resume()


## Cualquier tecla o clic (sin contar la repetición de una tecla que quedó apretada, ni la ruedita).
func _is_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventMouseButton:
		return event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return false


## Esc o P: pausa (no durante la pantalla final, que ya tiene sus botones).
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


## En la web, Esc a pantalla completa solo sale de ahí: el juego se pausa solo, para que no siga corriendo.
func _on_fullscreen_exited() -> void:
	if _waiting_intro or get_tree().paused:
		return  # ya está esperando
	if _finished or _rewinding:
		_pause_after_rewind = true
		return
	_open_pause()


func _update_bones() -> void:
	# Solo los de esta partida: los ganados antes se ven al elegir nivel y en la pantalla final.
	hud.set_bones(bones.duplicate())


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
	if _rain:
		_rain.backwards = true
	hud.set_rewinding(true)
	GameManager.stop_long_sounds()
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
		dog.animate_rewind()
		index -= step
		await get_tree().physics_frame
	if not _history.is_empty():
		_restore(_history[target])
		_history.resize(target + 1)
	dog.sprite.pause()  # ya llegó: patas quietas hasta que sigue el juego
	_rewind_target_frame = _history.back() if not _history.is_empty() else {}
	await get_tree().create_timer(0.15).timeout


var _rewind_target_frame := {}


## El perrito pasó una banderita: desde acá se reintenta si se lastima.
func _on_checkpoint() -> void:
	_history.append(_snapshot())
	_checkpoint_index = _history.size() - 1
	hud.show_message("Checkpoint!", 1.2)


## La banderita se guarda aunque haya algo encima del perrito: al volver se despeja, para no lastimarse enseguida otra vez.
func _clear_around_dog() -> void:
	for node in get_tree().get_nodes_in_group("rewindable"):
		if node.has_method("clear_for_retry") and not node.is_queued_for_deletion():
			node.clear_for_retry(dog)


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
	if _checkpoint_index > 0:
		_clear_around_dog()
	if _history.is_empty():
		dog.setup($World/Start.position.x, true)
	# Los huesitos de este intento quedan como estaban en ese momento.
	for bone in get_tree().get_nodes_in_group("bones"):
		bones[bone.index] = bone.state == bone.State.COLLECTED
	_update_bones()
	hud.set_rewinding(false)
	hud.show_message("Again from the checkpoint!" if _checkpoint_index > 0 else "Try again!", 1.2)
	_rewinding = false
	if _rain:
		_rain.backwards = false
	_finished = false
	god.enabled = true
	if _pause_after_rewind:
		_pause_after_rewind = false
		_open_pause()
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
	if not jumped:
		GameManager.played[GameManager.level_of_scene(scene_file_path)] = true
	var level := GameManager.current_level
	var before := GameManager.bones_of(level)
	var seconds := maxf(0.0, (Time.get_ticks_msec() - _start_msec) / 1000.0)
	var improved := {} if jumped else GameManager.finish_level(level, bones, seconds)
	await get_tree().create_timer(END_MENU_DELAY).timeout
	# Pantalla final (mitad derecha): huesitos, vueltas a banderitas, tiempo y salvadas al límite.
	var end := LevelEnd.new()
	add_child(end)
	end.setup(level_name, goal.end_text, bones, before, seconds, GameManager.run_returns, GameManager.run_saves, improved,
			level == GameManager.LEVELS.size() - 1)


func _exit_tree() -> void:
	GameManager.stop_long_sounds()
	Engine.time_scale = 1.0
