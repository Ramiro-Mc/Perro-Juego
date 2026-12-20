extends Area2D
## El perrito ciego (vista de costado). Camina solo hacia la derecha.
## Ciclo del nivel: duerme -> se despierta -> camina -> llega a la meta -> se vuelve a dormir.
##
## ARTE: usa los PNG de res://art/ automáticamente (mirando a la derecha):
##   perro_quieto.png                      quieto
##   perro_caminar_01.png ... _06.png      caminando
##   perro_dormido_01.png ...              durmiendo (loop)
##   perro_despertar_01.png ...            despertándose (una vez)
##   perro_dormirse_01.png ...             acostándose a dormir (una vez)
##   perro_sentado_01.png ...              sentado esperando (cuando el dios lo hace sentar)
##   perro_uy_01.png ...                   cuando se lastima
## Si falta alguna, se usa la de quieto con un efecto provisorio.

signal died
signal woke_up
signal fell_asleep

enum State { SLEEPING, WAKING, WALKING, STOPPED, DEAD, GOING_TO_SLEEP, ASLEEP_AT_GOAL, REWIND }

@export var walk_speed := 45.0
## Segundos que duerme al empezar el nivel antes de despertarse.
@export var sleep_time_at_start := 2.0
## Duración de la animación de despertarse / dormirse (si no hay frames dibujados).
@export var wake_duration := 1.6
@export var art_scale := 0.13
@export var animation_fps := 10.0

var state := State.SLEEPING
## Hasta dónde camina (x de la meta). Lo pone el nivel.
var goal_x := INF
var _timer := 0.0
var _anim_time := 0.0
var _sprite_base_y := 0.0
var _frames_info := {}  # animación -> cantidad de frames dibujados (0 = usa quieto)

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group("dog")
	_build_animations()


## start_x: dónde arranca (inicio o punto de control). sleeping: si arranca durmiendo.
func setup(start_x: float, sleeping: bool) -> void:
	position.x = start_x
	if sleeping:
		state = State.SLEEPING
		_timer = sleep_time_at_start
	else:
		state = State.WALKING


func is_alive() -> bool:
	return state != State.DEAD


func is_walking() -> bool:
	return state == State.WALKING


## Frena al perrito un rato (por ejemplo, si el dios silba). Después sigue solo.
func stop_for(seconds: float) -> void:
	if state == State.WALKING or state == State.STOPPED:
		state = State.STOPPED
		_timer = seconds


func die() -> void:
	if state == State.DEAD or state == State.GOING_TO_SLEEP or state == State.ASLEEP_AT_GOAL:
		return
	state = State.DEAD
	GameManager.play_sound("dog_yelp")
	died.emit()


## Rebobinado: el nivel mueve al perrito para atrás. Se ve caminando al revés.
func start_rewind() -> void:
	state = State.REWIND
	sprite.visible = true
	sprite.play_backwards("walk")


func _physics_process(delta: float) -> void:
	_anim_time += delta
	if state == State.REWIND:
		queue_redraw()
		return
	match state:
		State.SLEEPING:
			_timer -= delta
			if _timer <= 0.0:
				_start_timed(State.WAKING, "despertar")
				GameManager.play_sound("dog_wake")
		State.WAKING:
			_timer -= delta
			if _timer <= 0.0:
				state = State.WALKING
				woke_up.emit()
		State.WALKING:
			position.x += walk_speed * delta
			if position.x >= goal_x:
				position.x = goal_x
				_start_timed(State.GOING_TO_SLEEP, "dormirse")
				GameManager.play_sound("dog_happy")
		State.STOPPED:
			_timer -= delta
			if _timer <= 0.0:
				state = State.WALKING
		State.GOING_TO_SLEEP:
			_timer -= delta
			if _timer <= 0.0:
				state = State.ASLEEP_AT_GOAL
				fell_asleep.emit()

	if state == State.WALKING or state == State.STOPPED:
		_check_danger()
	_update_animation()
	queue_redraw()


## Empieza un estado que dura lo que dure su animación (o wake_duration si no hay dibujo).
func _start_timed(new_state: State, anim: String) -> void:
	state = new_state
	var count: int = _frames_info.get(anim, 0)
	_timer = count / animation_fps if count > 1 else wake_duration


func _check_danger() -> void:
	for area in get_overlapping_areas():
		if area.has_method("is_dangerous") and area.is_dangerous():
			die()
			return


# ---------------------------------------------------------------- dibujo y animación

func _update_animation() -> void:
	var anim := "idle"
	match state:
		State.SLEEPING, State.ASLEEP_AT_GOAL: anim = "dormido"
		State.WAKING: anim = "despertar"
		State.GOING_TO_SLEEP: anim = "dormirse"
		State.WALKING: anim = "walk"
		State.STOPPED: anim = "sentado"
		State.DEAD: anim = "uy"
		State.REWIND: return
	if sprite.animation != anim:
		sprite.play(anim)
	sprite.visible = state != State.DEAD

	# Efectos provisorios mientras no estén los dibujos.
	var offset_y := 0.0
	var squash := 1.0
	var progress := 0.0
	if state == State.WAKING or state == State.GOING_TO_SLEEP:
		progress = 1.0 - clampf(_timer / wake_duration, 0.0, 1.0)
	match state:
		State.WALKING:
			if _frames_info.get("walk", 0) <= 1:
				offset_y = -absf(sin(_anim_time * 10.0)) * 3.0
		State.SLEEPING, State.ASLEEP_AT_GOAL:
			if _frames_info.get("dormido", 0) == 0:
				squash = 0.75 + 0.03 * sin(_anim_time * 2.0)  # respira
		State.WAKING:
			if _frames_info.get("despertar", 0) == 0:
				squash = lerpf(0.75, 1.0, progress)
				if progress > 0.6:  # saltito al final
					offset_y = -sin((progress - 0.6) / 0.4 * PI) * 10.0
		State.GOING_TO_SLEEP:
			if _frames_info.get("dormirse", 0) == 0:
				squash = lerpf(1.0, 0.75, progress)
	sprite.scale = Vector2(art_scale, art_scale * squash)
	sprite.position.y = _sprite_base_y * squash + offset_y


func _build_animations() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var idle_textures := _load_frames("perro_quieto")
	var sources := {
		"idle": ["perro_quieto", true],
		"walk": ["perro_caminar", true],
		"dormido": ["perro_dormido", true],
		"despertar": ["perro_despertar", false],
		"dormirse": ["perro_dormirse", false],
		"sentado": ["perro_sentado", true],
		"uy": ["perro_uy", true],
	}
	for anim in sources:
		var textures := _load_frames(sources[anim][0])
		_frames_info[anim] = textures.size()
		if textures.is_empty():
			textures = idle_textures
		frames.add_animation(anim)
		frames.set_animation_speed(anim, animation_fps)
		frames.set_animation_loop(anim, sources[anim][1])
		for texture in textures:
			frames.add_frame(anim, texture)
	sprite.sprite_frames = frames
	if not idle_textures.is_empty():
		# El origen del perrito está en sus patas: subimos el dibujo para que apoye en el piso.
		_sprite_base_y = -idle_textures[0].get_height() * art_scale * 0.5 + 3.0
	sprite.scale = Vector2.ONE * art_scale
	sprite.position.y = _sprite_base_y
	sprite.play("idle")


## Busca nombre.png o nombre_01.png, nombre_02.png, ...
func _load_frames(prefix: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var single := "res://art/%s.png" % prefix
	if ResourceLoader.exists(single):
		result.append(load(single))
		return result
	var i := 1
	while true:
		var path := "res://art/%s_%02d.png" % [prefix, i]
		if not ResourceLoader.exists(path):
			break
		result.append(load(path))
		i += 1
	return result


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var head := Vector2(18, _sprite_base_y * 2.0)
	match state:
		State.SLEEPING, State.ASLEEP_AT_GOAL, State.GOING_TO_SLEEP:
			# "zzz" que suben
			for i in 3:
				var t := fmod(_anim_time * 0.6 + i / 3.0, 1.0)
				var pos := head + Vector2(6 + t * 14, -t * 22)
				draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 + t * 6), Color(1, 1, 1, 1.0 - t))
		State.WAKING:
			draw_string(font, head + Vector2(4, -4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		State.STOPPED:
			draw_string(font, head + Vector2(4, -4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		State.DEAD:
			var cloud := Color(0.9, 0.9, 0.95, 0.9)
			for p in [Vector2(-10, -12), Vector2(0, -18), Vector2(10, -12), Vector2(0, -8)]:
				draw_circle(p, 10.0, cloud)
			draw_string(font, Vector2(-14, -10), "¡uy!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.3, 0.2, 0.2))
