extends Node2D
## Script de cada nivel (vista de costado).
## Nodos: Background, World (Start, perrito, amenazas, huesitos, granizo, meta), Camera2D, God, HUD.
## El perrito camina hacia la derecha; la cámara lo sigue dejándolo un poco a la izquierda del centro.
## Si el perrito se lastima: cámara lenta y rebobinado hasta el principio del nivel.

@export var level_name := "El parque"
@export_multiline var intro_text := ""
## Cuánto más a la derecha que el perrito mira la cámara (perrito "un toquecito" a la izquierda).
@export var camera_lead := 35.0
## Altura a la que mira la cámara.
@export var camera_y := 235.0
## Poderes de este nivel. Teclado: "left", "right", "back", "sit", "freeze".
## Mouse: "catch" (atrapar), "bridge" (puentes), "light" (linterna), "pet" (acariciar), "cloud" (nube).
@export var powers: Array[String] = ["left", "right", "back"]
## Poderes que se presentan en este nivel (se muestran en la tarjeta de controles al empezar).
@export var new_powers: Array[String] = []
## Nivel oscuro: el cursor es una linterna.
@export var dark := false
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
## Cuánto tarda como máximo el rebobinado hasta el principio.
@export var rewind_time := 2.5
## Huesito "Sin milagros grandes": si sentar al perrito lo hace perder (en la plaza no, porque es la herramienta principal).
@export var sit_counts_as_miracle := true
## Huesito "Al límite": cuántas amenazas hay que empujar en el último instante.
@export var close_pushes_needed := 3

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
## Huesitos de este intento: [en el aire, al límite, sin milagros grandes]
var bones := [false, false, false]
var _clean := true
var _close_pushes := 0
var _lightning_timer := 3.0
var _lightning := 0.0  # 1 = recién cayó el rayo, baja hasta 0
var _thunder_in := -1.0


func _ready() -> void:
	dog.goal_x = goal.position.x + goal.sleep_offset
	dog.sniff_enabled = random_sniff
	# Al reintentar, el perrito se despierta enseguida.
	if GameManager.retry:
		dog.sleep_time_at_start = 0.3
	dog.setup($World/Start.position.x, true)
	dog.add_to_group("rewindable")
	dog.died.connect(_on_dog_died)
	dog.fell_asleep.connect(_on_dog_asleep)
	god.dog = dog
	god.unlocked = powers
	god.dark_level = dark
	god.freeze_changed.connect(hud.set_frozen)
	god.close_push.connect(_on_close_push)
	god.big_miracle_used.connect(_on_big_miracle)
	hud.setup_powers(powers)
	for bone in get_tree().get_nodes_in_group("bones"):
		bone.collected.connect(func(): bones[0] = true; _update_bones(); hud.show_message("¡Huesito! En el aire", 1.5))
	_update_bones()
	_update_camera()
	camera.reset_smoothing()
	hud.set_level_name("Nivel %d: %s" % [GameManager.current_level + 1, level_name])
	if GameManager.retry:
		return
	# Los controles ya no se explican con una tarjeta: el dios los enseña la primera vez que hacen falta.
	hud.show_message(level_name + "\n" + intro_text, 3.0)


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
		hud.set_darkness(not _finished or _rewinding, god.pointer_screen, canvas * (dog.global_position + Vector2(0, -25)), 0.93 * (1.0 - lit), light_radius)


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		GameManager.restart_level()
	elif event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()


func _on_close_push() -> void:
	_close_pushes += 1
	if _close_pushes >= close_pushes_needed and not bones[1]:
		bones[1] = true
		GameManager.play_sound("bone_get")
		hud.show_message("¡Huesito! Al límite", 1.5)
	_update_bones()


func _on_big_miracle(kind: String) -> void:
	if kind == "sit" and not sit_counts_as_miracle:
		return
	if _clean:
		hud.show_message("Huesito 3 perdido en este intento\n(usaste un milagro grande)", 2.0)
	_clean = false
	_update_bones()


func _update_bones() -> void:
	# Se muestran también los que ya ganó en intentos anteriores.
	var shown := GameManager.bones_of(GameManager.current_level)
	for i in shown.size():
		shown[i] = shown[i] or bones[i]
	hud.set_bones(shown, _clean)
	hud.set_bone_goals(shown, _clean, _close_pushes, close_pushes_needed, sit_counts_as_miracle)


## Cuando el perrito se lastima: cámara lenta, y después el tiempo vuelve para atrás hasta el principio.
func _on_dog_died() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	Engine.time_scale = slowmo_scale
	GameManager.play_sound("slowmo")
	await get_tree().create_timer(slowmo_time, true, false, true).timeout  # tiempo real
	Engine.time_scale = 1.0
	await _rewind()
	GameManager.restart_level()


## El tiempo vuelve para atrás: todo el nivel (perrito, amenazas, objetos, granizo) recorre al revés lo que pasó.
func _rewind() -> void:
	_rewinding = true
	hud.set_rewinding(true)
	GameManager.play_sound("rewind")
	dog.start_rewind()
	# Nadie actúa por su cuenta mientras se rebobina: solo se muestran las fotos guardadas.
	for node in get_tree().get_nodes_in_group("rewindable"):
		if node != dog:
			node.set_physics_process(false)
			node.set_process(false)
	var frames := maxi(1, int(rewind_time * 60.0))
	var step := maxf(1.0, _history.size() / float(frames))
	var index := float(_history.size() - 1)
	while index > 0.0:
		_restore(_history[int(index)])
		index -= step
		await get_tree().physics_frame
	if not _history.is_empty():
		_restore(_history[0])
	dog.position.x = $World/Start.position.x
	await get_tree().create_timer(0.2).timeout


func _on_dog_asleep() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	if _clean:
		bones[2] = true
	_update_bones()
	GameManager.save_bones(GameManager.current_level, bones)
	var count: int = GameManager.bones_of(GameManager.current_level).count(true)
	var names := ["En el aire", "Al límite", "Sin milagros"]
	var got := []
	for i in 3:
		if bones[i]:
			got.append(names[i])
	var detail := ("\nEsta vez: " + ", ".join(got)) if not got.is_empty() else ""
	hud.show_message("%s\nHuesitos del nivel: %d de 3%s" % [goal.end_text, count, detail], 3.5)
	await get_tree().create_timer(3.5).timeout
	GameManager.level_completed()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
