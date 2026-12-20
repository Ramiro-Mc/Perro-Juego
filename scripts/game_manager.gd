extends Node
## GameManager (autoload: existe siempre, en todas las escenas).
## Guarda qué nivel se está jugando, el punto de control y la cantidad de sustos.
## También registra las teclas y reproduce sonidos y música.

## Lista de niveles en orden. Para sumar un nivel, agregalo acá.
const LEVELS := [
	"res://scenes/levels/level_1.tscn",
	"res://scenes/levels/level_2.tscn",
]
const MENU_SCENE := "res://scenes/menu.tscn"
const ENDING_SCENE := "res://scenes/ending.tscn"
const AUDIO_FOLDER := "res://audio/"

var current_level := 0
## true si el nivel se está reintentando (el perrito se despierta más rápido).
var retry := false
## Cuántas veces murió el perrito en la partida (para la pantalla final).
var deaths := 0

var _music: AudioStreamPlayer


func _ready() -> void:
	_setup_input()
	_start_music()


func start_game() -> void:
	deaths = 0
	load_level(0)


func load_level(index: int) -> void:
	current_level = index
	retry = false
	get_tree().change_scene_to_file(LEVELS[index])


## Se llama cuando el perrito muere: el nivel vuelve a empezar desde el principio.
func restart_level() -> void:
	deaths += 1
	retry = true
	get_tree().reload_current_scene()


func level_completed() -> void:
	if current_level + 1 < LEVELS.size():
		load_level(current_level + 1)
	else:
		get_tree().change_scene_to_file(ENDING_SCENE)


func go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


## Reproduce res://audio/<nombre>.ogg (o .wav). Si el archivo no existe todavía, no hace nada.
func play_sound(sound_name: String, volume_db := 0.0) -> void:
	var stream := _load_audio(sound_name)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _load_audio(sound_name: String) -> AudioStream:
	for extension in [".ogg", ".wav", ".mp3"]:
		var path: String = AUDIO_FOLDER + sound_name + extension
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _start_music() -> void:
	var stream := _load_audio("music")
	if stream == null:
		return
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.volume_db = -8.0
	add_child(_music)
	_music.finished.connect(_music.play)  # loop
	_music.play()


## Teclas del juego. Se crean por código para no tener que tocar la configuración del proyecto.
func _setup_input() -> void:
	_add_key_action("hand_left", [KEY_LEFT, KEY_A])
	_add_key_action("hand_right", [KEY_RIGHT, KEY_D])
	_add_key_action("hand_back", [KEY_UP, KEY_W])
	_add_key_action("sit", [KEY_DOWN, KEY_S])
	_add_key_action("freeze_time", [KEY_SPACE])
	_add_key_action("restart", [KEY_R])
	_add_key_action("back_to_menu", [KEY_ESCAPE])


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
