# Perrito Ciego: prototipo (BOB Game Jam 2026)

Prototipo jugable en **Godot 4.8** (GDScript, renderer Compatibility, listo para web).
Juego de costado: slides de historia, 2 niveles (El barrio y El parque), menú y pantalla final. El perrito ya usa el dibujo del equipo; el resto son formas provisorias.

## Cómo abrirlo

1. Bajá Godot 4.8 (versión estándar, **no** la .NET) de https://godotengine.org/download
2. Descomprimí este zip en una carpeta.
3. Abrí Godot, tocá **Importar**, elegí el archivo `project.godot` de esa carpeta y dale a **Importar y editar**.
4. Apretá **F5** (o el botón ▶ arriba a la derecha) para jugar.

La primera vez tarda unos segundos porque importa las imágenes.

## Cómo se juega

- Vista de costado. El perrito es ciego: arranca durmiendo, se despierta y camina solo hacia la derecha. La cámara lo sigue.
- Las amenazas vienen de la **izquierda**, de la **derecha** y del **fondo** (por ejemplo, un auto que sale de un garaje hacia la pantalla).
- Alrededor del perrito hay un **círculo**: la Mano divina solo alcanza lo que está adentro. Cuando hay algo al alcance, el círculo se ilumina.
- **← / A**: empujar lo que viene de la izquierda. **→ / D**: lo de la derecha. **↑ / W**: mandar al fondo lo que sale de atrás. También se puede hacer **clic sobre la amenaza**.
- **↓ / S o clic sobre el perrito**: el perrito se sienta un momento (sirve para dejar pasar un auto por adelante).
- **Espacio o botón Congelar**: se congelan las amenazas 2,5 segundos (el perrito no).
- No hay barra de Fe: cada poder tiene un **tiempo de recarga** (arriba a la izquierda se ve en gris mientras se recarga). Si lo usás cuando no hay nada al alcance, se gasta igual, así que no sirve apretar todo el tiempo: hay que acertar el momento.
- Cuando hay que reaccionar, aparece la **tecla en pantalla** sobre la amenaza.
- Cada nivel empieza con una **tarjeta de controles** con los poderes nuevos (nivel 1: Mano; nivel 2: Sentarse y Congelar). Solo se pueden usar los poderes ya presentados.
- Si una amenaza lo alcanza, el tiempo se pone en **cámara lenta** y después **rebobina** hasta el principio del nivel. Al llegar con su familia, el perrito se vuelve a dormir.
- Antes del nivel 1, entre niveles y al final hay **slides de historia**.
- **R** reinicia, **Esc** vuelve al menú.

## Cómo está organizado

```
project.godot          configuración (resolución 640x360, web, etc.)
export_presets.cfg     preset "Web" ya configurado (sin hilos, para itch.io)
art/                   dibujos (PNG). Ver ASSETS.md
audio/                 sonidos y música. Ver audio/LEEME.txt
scenes/
  menu.tscn            menú principal
  ending.tscn          pantalla final
  slides.tscn          slides de historia
  hud.tscn             poderes, mensajes, botón Congelar
  dog.tscn             el perrito
  objects/             side_runner (bici/carrito que vienen por los costados),
                       back_car (auto que sale del fondo), goal (el familiar)
  levels/              level_1.tscn (El barrio), level_2.tscn (El parque)
scripts/
  game_manager.gd      (autoload) orden de la partida (SEQUENCE), reintentos, sonidos, teclas
  story.gd             TEXTOS DE LA HISTORIA (editalos acá)
  slides.gd            muestra las slides
  key_cap.gd           dibujo de teclas (tarjeta de controles y avisos)
  level.gd             conecta perrito + dios + HUD + cámara en cada nivel
  dog.gd               el perrito: dormir, despertarse, caminar, sentarse, lastimarse, dormirse
  god.gd               el jugador: teclado, mouse, poderes y recargas
  threat.gd            base de todas las amenazas (las demás hacen "extends Threat")
  side_runner.gd       amenaza de los costados
  back_car.gd          amenaza del fondo
  background.gd        fondo provisorio de casas dibujado por código
  goal.gd hud.gd menu.gd ending.gd
```

### La idea general (para el que codea)

- **El perrito** (`dog.gd`) tiene estados: `SLEEPING`, `WAKING`, `WALKING`, `STOPPED` (sentado), `DEAD`, `GOING_TO_SLEEP`, `ASLEEP_AT_GOAL`. Mientras camina suma `walk_speed` a su x. Cuando llega a la meta se duerme y el nivel termina.
- **Las amenazas** heredan de `Threat`. Cada una está "dormida" hasta que el perrito pasa por su `trigger_x`; ahí aparece. Tienen un `side` ("left", "right" o "back") que dice con qué tecla se empujan, y responden:
  - `_dangerous_now()`: si en este momento lastima al perrito si lo toca.
  - `in_reach()`: si la Mano divina la alcanza.
  - `_on_pushed()`: qué pasa cuando el dios la empuja.
  Para inventar una amenaza nueva, copiá `side_runner.gd` o `back_car.gd` y cambiá esas funciones.
- **Congelar** llama a `set_frozen(true)` en todo lo que está en el grupo `hazards`. Mientras está congelada, una amenaza no se mueve ni lastima.
- **Los números para balancear** son variables `@export`: seleccioná el nodo y cambialos en el Inspector, sin tocar código. Los de los poderes (alcance, recargas, cuánto dura sentarse o congelar) están en el nodo `God` de cada nivel. Los de cada amenaza (velocidad, en qué x aparece, cuánto tarda el auto del fondo) en cada amenaza.

- **Orden de la partida:** `SEQUENCE` en `game_manager.gd` lista slides y niveles en orden. Para agregar slides entre el nivel 2 y el 3, sumá una entrada `{"slides": "after_level_2"}` y sus textos en `story.gd`.
- **Rebobinado:** `level.gd` guarda la posición del perrito en cada frame. Al lastimarse pone `Engine.time_scale` en cámara lenta y después lo lleva para atrás por esas posiciones. Duraciones en el nodo raíz del nivel (`slowmo_time`, `rewind_time`).
- **Poderes por nivel:** en el nodo raíz de cada nivel, `powers` dice cuáles se pueden usar y `new_powers` cuáles se presentan en la tarjeta.

### Cómo armar o editar un nivel

1. Duplicá `scenes/levels/level_1.tscn` (clic derecho > Duplicar) y agregalo a la lista `LEVELS` en `scripts/game_manager.gd`.
2. Dentro de `World`: `Start` es donde duerme el perrito al empezar y `Goal` es la meta (el familiar). El largo del fondo se cambia en `Background > length`.
3. Arrastrá amenazas de `scenes/objects/` adentro de `World`:
   - `side_runner.tscn`: elegí `from_right`, `speed` y `trigger_x` (dónde tiene que estar el perrito para que aparezca). Aparece fuera de la pantalla.
   - `back_car.tscn`: ponelo en la x donde cruza la vereda; `trigger_x` unos 90 px antes y `approach_time` para la velocidad.
4. No hay carteles en el aire: lo que hay que explicar va en la tarjeta de controles (`new_powers`).

### Cómo poner los dibujos

- **Perrito:** solo hay que copiar los PNG en `art/` con los nombres de `ASSETS.md` (por ejemplo `perro_caminar_01.png` a `perro_caminar_06.png`). El código los encuentra solo y arma la animación. Mientras falten, dormir y despertarse se simulan achatando el dibujo, con "zzz".
- **Amenazas y familia:** abrí su escena en `scenes/objects/`, agregale un hijo `Sprite2D` con el PNG, y la forma provisoria deja de dibujarse sola. En el auto del fondo, el Sprite2D se agranda solo a medida que se acerca.
- **Fondo:** hoy lo dibuja `background.gd`. Se reemplaza borrando ese script del nodo `Background` y poniendo adentro `Sprite2D` con los dibujos (idealmente dentro de nodos `Parallax2D`, así las casas de atrás se mueven más lento).

- **Slides:** poné `art/slides/intro_1.png` … `intro_4.png`, `after_level_1_1.png`, `after_level_1_2.png`, `ending_1.png` … `ending_3.png`. Mientras falten, se ve un recuadro con la descripción de qué dibujar.
- **Tarjeta de controles:** si existe `art/ui/controles_nivel_1.png` (o `_2`), se muestra esa imagen en lugar de la tarjeta armada por código.

### Cómo poner los sonidos

Copiá los archivos a `audio/` con los nombres de `audio/LEEME.txt` (por ejemplo `whistle.ogg`). Suenan solos; si falta alguno, el juego sigue sin ese sonido.

## Exportar para web (itch.io)

1. En Godot: **Editor > Administrar plantillas de exportación > Descargar e instalar** (una sola vez).
2. **Proyecto > Exportar**, elegí el preset **Web** y **Exportar proyecto**, guardalo como `build/web/index.html`.
3. Comprimí el contenido de `build/web/` en un zip y subilo a itch.io como juego HTML (marcá "This file will be played in the browser"). Tamaño de la ventana: 1280 x 720.

El preset ya tiene **Thread Support desactivado**, que es lo que hace falta para que ande en itch.io, Safari y celulares sin configurar nada raro.

Junto con este zip va también `perrito_web.zip`, una exportación ya hecha que se puede subir a itch.io (como página privada) para probar.
