extends Node2D
## Script de cada nivel (vista de costado).
## Nodos: Background, World (Start, perrito, amenazas, carteles, meta), Camera2D, God, HUD.
## Si el perrito se lastima, el nivel vuelve a empezar desde el principio.
## El perrito camina hacia la derecha; la cámara lo sigue dejándolo un poco a la izquierda del centro.

@export var level_name := "El barrio"
@export_multiline var intro_text := ""
## Cuánto más a la derecha que el perrito mira la cámara (perrito "un toquecito" a la izquierda).
@export var camera_lead := 50.0

@onready var dog = $World/Dog
@onready var goal = $World/Goal
@onready var camera: Camera2D = $Camera2D
@onready var god = $God
@onready var hud = $HUD

var _finished := false


func _ready() -> void:
	dog.goal_x = goal.position.x - 30.0
	# Al reintentar, el perrito se despierta enseguida.
	if GameManager.retry:
		dog.sleep_time_at_start = 0.3
	dog.setup($World/Start.position.x, true)
	dog.died.connect(_on_dog_died)
	dog.fell_asleep.connect(_on_dog_asleep)
	god.dog = dog
	god.freeze_changed.connect(hud.set_frozen)
	hud.freeze_pressed.connect(god.activate_freeze)
	_update_camera()
	camera.reset_smoothing()
	hud.set_level_name("Nivel %d: %s" % [GameManager.current_level + 1, level_name])
	if GameManager.retry:
		hud.show_message("¡Otra vez!", 1.0)
	else:
		hud.show_message(level_name + "\n" + intro_text, 3.0)


func _process(_delta: float) -> void:
	_update_camera()
	hud.set_cooldowns(god.cooldowns, god.cooldown_max())


func _update_camera() -> void:
	camera.position = Vector2(dog.position.x + camera_lead, 180)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		GameManager.restart_level()
	elif event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()


func _on_dog_died() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	hud.show_message("¡Uy! Probá de nuevo", 1.6)
	await get_tree().create_timer(1.6).timeout
	GameManager.restart_level()


func _on_dog_asleep() -> void:
	if _finished:
		return
	_finished = true
	god.enabled = false
	hud.show_message("¡Llegó con %s y se durmió tranquilo!" % goal.member_name, 3.0)
	await get_tree().create_timer(3.0).timeout
	GameManager.level_completed()
