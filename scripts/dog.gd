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

enum State { SLEEPING, WAKING, WALKING, STOPPED, SNIFFING, DEAD, GOING_TO_SLEEP, ASLEEP_AT_GOAL, REWIND }

@export var walk_speed := 45.0
## Segundos que duerme al empezar el nivel antes de despertarse.
@export var sleep_time_at_start := 2.0
## Duración de la animación de despertarse / dormirse (si no hay frames dibujados).
@export var wake_duration := 1.6
@export var art_scale := 0.13
## Olfato al azar: cada cuántos segundos (entre min y max) se frena a oler algo.
@export var sniff_every_min := 7.0
@export var sniff_every_max := 14.0
@export var sniff_duration := 1.4
## Aviso antes de frenarse a oler ("snif").
@export var sniff_warning := 0.5
## Asustado: cuánto más rápido camina.
@export var scared_speed_multiplier := 1.6
## Si nadie lo calma, se le pasa solo después de estos segundos.
@export var scared_max_time := 12.0
@export var animation_fps := 10.0

var state := State.SLEEPING
## Hasta dónde camina (x de la meta). Lo pone el nivel.
var goal_x := INF
var _timer := 0.0
var _anim_time := 0.0
var _sprite_base_y := 0.0
var _frames_info := {}  # animación -> cantidad de frames dibujados (0 = usa quieto)
var sniff_enabled := true
## Freno suave (S): 1 = camina normal, 0 = quieto.
var speed_factor := 1.0
var braking := false
## Cuánto cambia speed_factor por segundo (2.5 = tarda 0.4 s en frenar o arrancar).
@export var brake_rate := 2.5
var _sniff_timer := 0.0
var _sniff_warn := 0.0
var _scared := 0.0  # segundos que le quedan asustado (0 = tranquilo)
var _hearts := 0.0
## Nervioso: aviso de que si seguís usando poderes encima de él, se asusta.
var _nervous := 0.0
## Lo que se guarda para rebobinar unos segundos.
var rewind_props: Array[String] = ["state", "_timer", "speed_factor", "braking", "_scared", "_sniff_timer", "_sniff_warn", "_hearts", "_nervous"]

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group("dog")
	_build_animations()


## start_x: dónde arranca (inicio o punto de control). sleeping: si arranca durmiendo.
func setup(start_x: float, sleeping: bool) -> void:
	position.x = start_x
	_sniff_timer = randf_range(sniff_every_min, sniff_every_max)
	if sleeping:
		state = State.SLEEPING
		_timer = sleep_time_at_start
	else:
		state = State.WALKING


func is_alive() -> bool:
	return state != State.DEAD


func is_walking() -> bool:
	return state == State.WALKING


func is_scared() -> bool:
	return _scared > 0.0 and is_alive()


## Se asusta: tiembla y camina más rápido hasta que lo acaricien.
func scare() -> void:
	if not is_alive() or state == State.GOING_TO_SLEEP or state == State.ASLEEP_AT_GOAL:
		return
	if _scared <= 0.0:
		GameManager.play_sound("dog_whimper")
	_scared = scared_max_time


## Aviso antes del susto: tiembla un poquito y aparece "?!".
func make_nervous() -> void:
	if is_alive() and not is_scared():
		_nervous = 1.5


func calm() -> void:
	_scared = 0.0
	_hearts = 1.2
	GameManager.play_sound("dog_calm")


## Velocidad a la que camina ahora (incluye el freno de S).
func current_speed() -> float:
	return full_speed() * speed_factor


## Velocidad sin frenar.
func full_speed() -> float:
	return walk_speed * (scared_speed_multiplier if is_scared() else 1.0)


## S mantenida: el perrito frena de a poco hasta quedarse quieto; al soltar, vuelve a caminar de a poco.
func set_braking(value: bool) -> void:
	braking = value


## Frena al perrito un rato (por ejemplo, si el dios silba). Después sigue solo.
func _near_rhythm_hazard() -> bool:
	# tampoco en medio del granizo: sería injusto
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		if zone.is_raining():
			return true
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "rhythm" and absf(threat.global_position.x - position.x) < 140.0:
			return true
	return false


func stop_for(seconds: float) -> void:
	if state == State.WALKING or state == State.STOPPED or state == State.SNIFFING:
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


## Después de rebobinar: vuelve a la animación que corresponde.
func after_rewind() -> void:
	braking = false
	if state == State.REWIND or state == State.DEAD:
		state = State.WALKING
	sprite.speed_scale = maxf(speed_factor, 0.05)
	_update_animation()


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
			speed_factor = move_toward(speed_factor, 0.0 if braking else 1.0, brake_rate * delta)
			sprite.speed_scale = maxf(speed_factor, 0.05)
			position.x += current_speed() * delta
			if sniff_enabled:
				_sniff_timer -= delta
				if _sniff_timer <= 0.0 and _sniff_warn <= 0.0:
					if _near_rhythm_hazard():
						_sniff_timer = 1.0  # no se frena a oler en medio de las hamacas: lo deja para después
					else:
						_sniff_warn = sniff_warning
				if _sniff_warn > 0.0:
					_sniff_warn -= delta
					if _sniff_warn <= 0.0:
						state = State.SNIFFING
						_timer = sniff_duration
						_sniff_timer = randf_range(sniff_every_min, sniff_every_max)
						GameManager.play_sound("dog_sniff")
			if position.x >= goal_x:
				position.x = goal_x
				_start_timed(State.GOING_TO_SLEEP, "dormirse")
				GameManager.play_sound("dog_happy")
		State.STOPPED, State.SNIFFING:
			_timer -= delta
			if _timer <= 0.0:
				state = State.WALKING
		State.GOING_TO_SLEEP:
			_timer -= delta
			if _timer <= 0.0:
				state = State.ASLEEP_AT_GOAL
				fell_asleep.emit()

	if _scared > 0.0:
		_scared = maxf(0.0, _scared - delta)
	_hearts = maxf(0.0, _hearts - delta)
	_nervous = maxf(0.0, _nervous - delta)
	if state == State.WALKING or state == State.STOPPED or state == State.SNIFFING:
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
		State.WALKING: anim = "asustado" if is_scared() and _frames_info.get("asustado", 0) > 0 else "walk"
		State.STOPPED: anim = "sentado"
		State.SNIFFING: anim = "olfatear"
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
	if state == State.SNIFFING and _frames_info.get("olfatear", 0) == 0:
		offset_y = absf(sin(_anim_time * 14.0)) * 2.0  # cabeceo provisorio
	sprite.scale = Vector2(art_scale, art_scale * squash)
	sprite.position.y = _sprite_base_y * squash + offset_y
	if is_scared() or _nervous > 0.0:
		sprite.position.x = sin(_anim_time * 60.0) * (1.5 if is_scared() else 0.6)  # tiembla
		sprite.modulate = Color(0.85, 0.9, 1.15)
	else:
		sprite.position.x = 0.0
		sprite.modulate = Color.WHITE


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
		"olfatear": ["perro_olfatear", true],
		"asustado": ["perro_asustado", true],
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
	if is_scared():
		# gotitas de susto
		draw_circle(head + Vector2(-30, 6 + fmod(_anim_time * 20.0, 8.0)), 2.0, Color(0.6, 0.85, 1.0))
		draw_circle(head + Vector2(-38, 2 + fmod(_anim_time * 20.0 + 4.0, 8.0)), 2.0, Color(0.6, 0.85, 1.0))
	if _nervous > 0.0 and not is_scared():
		draw_string(font, head + Vector2(-34, -2), "?!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.8, 0.3))
	if _hearts > 0.0:
		_draw_heart(head + Vector2(-10, -10 - (1.2 - _hearts) * 20.0))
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
		State.SNIFFING:
			draw_string(font, head + Vector2(2, -4), "snif snif", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
		State.WALKING:
			if _sniff_warn > 0.0:
				draw_string(font, head + Vector2(2, -4), "snif?", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 0.6))
		State.DEAD:
			var cloud := Color(0.9, 0.9, 0.95, 0.9)
			for p in [Vector2(-10, -12), Vector2(0, -18), Vector2(10, -12), Vector2(0, -8)]:
				draw_circle(p, 10.0, cloud)
			draw_string(font, Vector2(-14, -10), "¡uy!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.3, 0.2, 0.2))


func _draw_heart(center: Vector2) -> void:
	var c := Color(1.0, 0.35, 0.5)
	draw_circle(center + Vector2(-3, 0), 3.5, c)
	draw_circle(center + Vector2(3, 0), 3.5, c)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-6.5, 1), center + Vector2(6.5, 1), center + Vector2(0, 8)]), c)
