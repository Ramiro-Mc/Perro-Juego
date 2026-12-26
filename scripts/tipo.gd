class_name Tipo
## Tipografía y colores de la interfaz, en un solo lugar. La fuente es Shantell Sans SemiBold (fonts/),
## puesta para todo el juego en Proyecto > GUI > Tema; botones y barras salen de theme/interfaz.tres.
## Los tamaños son para la pantalla lógica de 640x360 (a 1080p se ven al triple). Nada por debajo de MICRO.

const H1 := 28      # título de pantalla
const H2 := 22      # título de cuadro, mensajes grandes
const H3 := 16      # título de tarjeta, indicación importante
const BODY := 14    # texto corrido y botones
const LABEL := 12   # datos, etiquetas, nombre del nivel
const MICRO := 11   # lo más chico permitido

const INK := Color("5a3522")        # texto sobre papel (10,1:1)
const ACCENT := Color("a34a14")     # récords y novedades sobre papel (5,6:1)
const PAPER := Color("fff8ec")      # cuadros y tarjetas
const PAPER_OFF := Color("e6d8c0")  # tarjetas y botones bloqueados
const INK_OFF := Color("76563f")    # texto bloqueado (4,7:1)
const OUTLINE := Color("2b170d")    # contorno del texto claro que va sobre el dibujo


## Texto claro sobre un fondo cualquiera: siempre con contorno, para que se lea en el cielo y de noche.
static func draw_outlined(ci: CanvasItem, pos: Vector2, text: String, size: int, color := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := ThemeDB.fallback_font
	ci.draw_string_outline(font, pos, text, align, width, size, 4, Color(OUTLINE, color.a))
	ci.draw_string(font, pos, text, align, width, size, color)


## Texto de tinta para lo que va sobre papel.
static func ink(label: Label, color := INK) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
