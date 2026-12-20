extends Node2D
## Script de cada nivel (vista de costado).
## Nodos: Background, World (Start, perrito, amenazas, carteles, meta), Camera2D, God, HUD.
## Si el perrito se lastima, el nivel vuelve a empezar desde el principio.
## El perrito camina hacia la derecha; la cámara lo sigue dejándolo un poco a la izquierda del centro.

@export var level_name := "El barrio"
@export_multiline var intro_text := ""
## Cuánto más a la derecha que el perrito mira la cámara (perrito "un toquecito" a la izquierda).
@export var camera_lead := 35.0
## Altura a la que mira la cámara.
@export var camera_y := 235.0
## Poderes que se pueden usar en este nivel: "left", "right", "back", "sit", "freeze".
@export var powers: Array[String] = ["left", "right", "back"]
## Poderes que se presentan en este nivel (se muestran en la tarjeta de controles al empezar).
@export var new_powers: Array[String] = []
## Cámara lenta al lastimarse: cuánto dura (en segundos reales) y qué tan lento.
@export var slowmo_time := 0.9
@export var slowmo_scale := 0.2
## Cuánto tarda como máximo el rebobinado hasta el principio.
@export var rewind_time := 1.8

@onready var dog = $World/Dog
@onready var goal = $World/Goal
@onready var camera: Camera2D = $Camera2D
@onready var god = $God
@onready var hud = $HUD

var _finished := false
var _history: Array[float] = []  # posiciones del perrito, para rebobinar
var _rewinding := false


func _ready() -> void:
	dog.goal_x = goal.position.x - 30.0
	# Al reintentar, el perrito se despierta enseguida.
	if GameManager.retry:
		dog.sleep_time_at_start = 0.3
	dog.setup($World/Start.position.x, true)
	dog.died.connect(_on_dog_died)
	dog.fell_asleep.connect(_on_dog_asleep)
	god.dog = dog
	god.unlocked = powers
	hud.setup_powers(powers)
	god.freeze_changed.connect(hud.set_frozen)
	hud.freeze_pressed.connect(god.activate_freeze)
	_update_camera()
	camera.reset_smoothing()
	hud.set_level_name("Nivel %d: %s" % [GameManager.current_level + 1, level_name])
	if GameManager.retry:
		return
	if not new_powers.is_empty():
		hud.show_controls_card(new_powers, "res://art/ui/controles_nivel_%d.png" % (GameManager.current_level + 1))
		await hud.card_closed
	hud.show_message(level_name + "\n" + intro_text, 3.0)


func _physics_process(_delta: float) -> void:
	if _rewinding:
		return
	if dog.is_alive():
		_history.append(dog.position.x)


func _process(_delta: float) -> void:
	_update_camera()
	hud.set_cooldowns(god.cooldowns, god.cooldown_max())


func _update_camera() -> void:
	camera.position = Vector2(dog.position.x + camera_lead, camera_y)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		GameManager.restart_level()
	elif event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()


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


func _rewind() -> void:
	_rewinding = true
	hud.set_rewinding(true)
	GameManager.play_sound("rewind")
	# Las amenazas desaparecen y el perrito camina para atrás por donde vino.
	for threat in get_tree().get_nodes_in_group("threats"):
		var tween := threat.create_tween()
		tween.tween_property(threat, "modulate:a", 0.0, 0.3)
	dog.start_rewind()
	var frames := maxi(1, int(rewind_time * 60.0))
	var step := maxf(1.0, _history.size() / float(frames))
	var index := float(_history.size() - 1)
	while index > 0.0:
		dog.position.x = _history[int(index)]
		index -= step
		await get_tree().physics_frame
	dog.position.x = $World/Start.position.x
	await get_tree().create_timer(0.2).timeout


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _on_dog_asleep() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	hud.show_message("¡Llegó con %s y se durmió tranquilo!" % goal.member_name, 3.0)
	await get_tree().create_timer(3.0).timeout
	GameManager.level_completed()
