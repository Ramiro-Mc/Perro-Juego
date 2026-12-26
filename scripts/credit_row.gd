class_name CreditRow
extends NinePatchRect
## Una fila de los créditos: "Nombre: lo que hizo" a la izquierda y sus redes a la derecha.
## PARA PONER LAS REDES: abrí scenes/menu.tscn, elegí la fila de la persona (dentro de
## Diorama/CreditosPanel) y en el Inspector agregá sus links en "Links", uno por renglón.
## El nombre del botón sale solo de la dirección (instagram.com = "Instagram").
## Discord no tiene link: se pone "discord:usuario", y el botón muestra y copia el usuario.

const FONT_SIZE := 28
const PADDING := 56.0  # aire a los costados del papel
const PAPER := Color("f3e3c7")  # el crema del cartel (madera_*.png)
const DISCORD := "discord:"
const GAP := 40.0      # entre el nombre y las redes

## Lo que dice el botón de cada sitio. Si el sitio no está acá, dice la dirección.
const SITES := {
	"instagram.com": "Instagram", "x.com": "X", "twitter.com": "X", "bsky.app": "Bluesky",
	"tiktok.com": "TikTok", "youtube.com": "YouTube", "youtu.be": "YouTube", "twitch.tv": "Twitch",
	"linkedin.com": "LinkedIn", "github.com": "GitHub", "github.io": "Website", "itch.io": "itch.io",
	"spotify.com": "Spotify", "soundcloud.com": "SoundCloud", "bandcamp.com": "Bandcamp",
	"artstation.com": "ArtStation", "behance.net": "Behance", "linktr.ee": "Linktree",
	"discord.gg": "Discord", "discord.com": "Discord",
}

## Links de la persona, por ejemplo https://www.instagram.com/usuario
# Sin "= []": con ese valor inicial, los links se perdían en el juego exportado.
@export var links: PackedStringArray

var buttons: Array[Button] = []

var _box := HBoxContainer.new()

@onready var _text: Label = $Texto


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP  # un clic en el papel no cierra los créditos
	_box.add_theme_constant_override("separation", 14)
	add_child(_box)
	for link in links:
		var url := link.strip_edges()
		if url.is_empty():
			continue
		if url.to_lower().begins_with(DISCORD):
			_add_discord(url.substr(DISCORD.length()).strip_edges())
			continue
		if not url.contains("://") and not url.begins_with("mailto:"):
			url = "https://" + url
		_add_button(site_name(url), OS.shell_open.bind(url))


func _add_button(text: String, action: Callable) -> Button:
	var button := SignButton.paper_button(_box, text, action, FONT_SIZE)
	var style: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
	style.bg_color = PAPER  # del color del cartel: el botón se nota por el borde
	button.add_theme_stylebox_override("normal", style)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	buttons.append(button)
	return button


## El usuario queda a la vista; con un clic se copia y el botón avisa "Copied!" un momento.
func _add_discord(user: String) -> void:
	var button := _add_button("Discord: " + user, _copy_discord.bind(user, buttons.size()))
	button.tooltip_text = "Click to copy"


func _copy_discord(user: String, index: int) -> void:
	if not copy_text(user):
		return
	var button := buttons[index]
	button.custom_minimum_size.x = button.size.x  # que no se achique con el aviso
	button.text = "Copied!"
	await get_tree().create_timer(1.2).timeout
	button.text = "Discord: " + user


## En la web se copia con JavaScript: adentro del marco de itch.io el navegador puede
## bloquear el portapapeles que usa Godot.
static func copy_text(text: String) -> bool:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		return true
	return str(JavaScriptBridge.eval("""(function () {
		var area = document.createElement('textarea');
		var before = document.activeElement;
		area.value = %s;
		area.style.position = 'fixed';
		area.style.opacity = '0';
		document.body.appendChild(area);
		area.select();
		var ok = document.execCommand('copy');
		area.remove();
		if (before) before.focus();
		return ok ? 'ok' : '';
	})()""" % JSON.stringify(text), true)) == "ok"


static func site_name(url: String) -> String:
	if url.begins_with("mailto:"):
		return "Email"
	var host := url.get_slice("://", 1).get_slice("/", 0).get_slice("?", 0).to_lower().trim_prefix("www.")
	for site: String in SITES:
		if host == site or host.ends_with("." + site):
			return SITES[site]
	return host


func text_width() -> float:
	return _text.get_minimum_size().x


func links_width() -> float:
	return 0.0 if buttons.is_empty() else GAP + _box.get_combined_minimum_size().x


## Todas las filas usan el mismo ancho, y las redes van centradas en el espacio a la derecha de los nombres.
func arrange(row_width: float, column: float) -> void:
	position.x += (size.x - row_width) / 2.0  # crece desde el centro
	size.x = row_width
	pivot_offset = size / 2.0
	_text.position.x = PADDING
	_box.size = _box.get_combined_minimum_size()
	var left := PADDING + column + GAP
	var room := row_width - PADDING - left
	_box.position = Vector2(left + (room - _box.size.x) / 2.0, (size.y - _box.size.y) / 2.0)
