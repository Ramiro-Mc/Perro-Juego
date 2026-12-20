# Perrito Ciego: contexto del proyecto

Todo lo que hay que saber para retomar el proyecto o sumarse al equipo. Actualizado a la **versión 6** (20/12/2026).

---

## 1. La jam

- **Evento:** BOB Game Jam 2026.
- **Tema:** "Playing God" (jugar a ser dios).
- **Reglas que nos importan:**
  - El personaje tiene que ser propio.
  - **Nada de IA para arte ni audio:** todo el arte y la música los hace el equipo.
  - Se recomienda no bajar assets de afuera.
- **Plataforma:** web (se juega en el navegador), **solo PC**, con teclado y mouse. Nada de celular.

## 2. El equipo

- 2 músicos.
- 1 dibujante.
- 1 persona que dibuja y codea un poco.

El código lo vamos armando con Claude. El arte y el sonido los hace el equipo.

## 3. La idea

Sos un dios y protegés a un **perrito ciego** (un corgi, dibujo del equipo) que camina solo hacia la derecha. El perrito no sabe que lo cuidás. Vos le sacás de encima todo lo que le puede pasar hasta que llega a un lugar seguro y se duerme.

**Lema del menú:** "Sos un dios. Él no lo sabe. Ayudalo a llegar con su familia."

### Historia (slides)

- **Intro (4 slides):** un dios mira la ciudad desde las nubes. Ve a un perrito ciego paseando con su familia. Un señor distraído con el celular le pega una patada sin querer, y el perrito sale corriendo y se pierde. El dios se enoja con todos los humanos: desde ahora, el perrito es asunto suyo.
- **Entre niveles (1 slide cada vez):**
  - Del parque a la ciudad: se viene una tormenta de noche.
  - De la ciudad a la perrera: el perrero se lo lleva mientras duerme en una caja.
  - De la perrera al barrio: se escapa por el alambrado, pero sale la camioneta de la perrera a buscarlo.
- **Final (3 slides):** la familia lo recibe en la puerta. Duerme en su almohadón. Nunca supo quién lo cuidó, pero mueve la cola mirando al cielo.
- **Slide secreta:** solo se ve con los 12 huesitos. El dios baja y le rasca la panza.
- **Pendiente:** cómo se escapó al principio. Por ahora es la patada.

Los textos están en `scripts/story.gd` y se pueden editar libremente. Mientras no estén los dibujos, cada slide muestra la descripción de qué dibujar.

## 4. Cómo se juega (versión 6)

- **Vista:** de costado. La cámara sigue al perrito, que queda un poco a la izquierda del centro.
- **Inicio y final de nivel:** el perrito arranca durmiendo, se despierta y camina solo. Al llegar a la meta se vuelve a dormir.
- **De dónde vienen las amenazas:** izquierda, derecha y del fondo (hacia la pantalla), más cosas que caen de arriba.
- **Si algo lo lastima:**
  1. Cámara lenta.
  2. **Rebobinado de todo el nivel:** el perrito, las amenazas, lo que cayó y el granizo vuelven para atrás hasta el principio.
  3. Vuelve a arrancar el nivel.
- **Recargas:** no hay barra de fe. Cada poder tiene su recarga, y si lo usás sin nada al alcance se gasta igual.
- **Teclas en pantalla:** cuando hay que reaccionar, aparece la tecla (o el mouse) sobre la amenaza. La tecla se pone **dorada** en el último instante.
- **Se juega a dos manos.** Con la mano del teclado:
  - Empujar (A / D / W).
  - Sentar al perrito: S mantenida.
  - Congelar: Espacio.
- **Con la mano del mouse:**
  - Atrapar lo que cae y tirarlo lejos.
  - Tender puentes sobre pozos.
  - Linterna.
  - Acariciar al perrito para calmarlo.
  - Tapar reflectores.
  - Deshacer granizo con clic.
- **Olfateo al azar:** cada tanto el perrito se frena a oler ("snif?" avisa antes). No pasa cerca de los juegos de la plaza ni bajo el granizo.
- **Perrito asustado:** se asusta si algo le pasa muy cerca, si truena o si usás muchos poderes seguidos. Mientras está asustado corre más rápido, hasta que lo acariciás.
- **Cámara lenta salvadora:** una vez por nivel, si algo está por lastimarlo y todavía se puede evitar.

### Tres esquemas de controles (se eligen en el menú)

Están para probar cuál se siente mejor y después quedarnos con uno.

1. **Teclado + mouse:** el de arriba.
2. **Solo mouse (gestos):**
   - Empujar: agarrar la amenaza y arrastrarla hacia donde tiene que salir.
   - Sentar al perrito: clic derecho mantenido.
   - Congelar: rueda del mouse.
3. **Teclado con combinaciones:**
   - Cada amenaza pide una secuencia de 2 teclas: la de su lado y otra de Q, E, Z, X, C.
   - Los perreros, el perro bravo y la camioneta piden 3.
   - Una tecla equivocada borra lo que venías tocando. No hay recarga para empujar.

### Aprender jugando

No hay pantalla de controles. La primera vez que aparece algo que se resuelve con un control que todavía no usaste, el tiempo se pone muy lento y aparece la tecla con un textito al lado. Sigue lento hasta que lo usás, y lo aprendido no se repite en la partida.

### Los 4 niveles y su regla especial

| Nivel | Regla especial | Poder nuevo | Meta |
|---|---|---|---|
| 1. El parque | **La plaza:** hamacas, sube y baja y calesita a ritmo fijo, que no se pueden empujar. Una franja roja en el piso marca dónde golpean. Hay que esperar el hueco con S mantenida. | Mano (A/D/W), sentarse, atrapar | Bajo un banco |
| 2. La ciudad | **Noche de tormenta:** todo oscuro con una linterna chiquita. Los rayos iluminan todo un instante y los truenos asustan al perrito. | Congelar, puentes, linterna, acariciar | Caja de cartón |
| 3. La perrera | **Reflectores:** grupos de 3 y 4 seguidos que barren el piso. Si la luz toca al perrito, salen perreros de los dos lados. Se tapa uno por vez con el mouse, y aunque esté tapado se ve adónde apunta. | Tapar reflectores | Agujero en el alambrado |
| 4. El barrio | **Persecución + granizo:** la camioneta de la perrera lo sigue y se acerca de a poco. Además cae granizo lento en toda la pantalla, y hay que deshacer con clic solo las piedras que le van a pegar. | Granizo | Casa con la familia |

**Amenazas:**
- Bici con ciclista mirando el celular, skater, carrito de súper, perrero con red.
- Perro bravo (hay que empujarlo dos veces).
- Auto, pelota y carro de limpieza que salen del fondo.
- Piñas, ramas, macetas y baldes que caen.
- Pozos de obra.

### Huesitos (3 por nivel, 12 en total)

1. **En el aire:** en cada nivel aparece un huesito flotando unos segundos. Hay que arrastrarlo con el mouse hasta el perrito.
2. **Al límite:** empujar 3 amenazas con la tecla dorada (el último instante).
3. **Sin milagros grandes:** terminar el nivel sin sentarlo, sin congelar y sin la cámara lenta salvadora. En el parque, sentarlo no cuenta, porque es la herramienta principal del nivel.

Lo que ganás queda ganado: no hace falta sacar los 3 en la misma pasada. Arriba a la derecha está la lista de cómo se gana cada uno, con el progreso. Con los 12 se desbloquea la slide secreta.

## 5. Lo pendiente

- **Camioneta del último nivel (sin confirmar):** la propuesta es que no se pueda empujar directamente. Para frenarla, hay que usar las otras amenazas en su contra: empujar bicis o carritos hacia atrás para que la choquen, soltarle macetas encima o dejar pasar granizo que le pegue. Hoy se empuja con A como cualquier amenaza.
- **Elegir un esquema de controles** después de probar los 3 con gente.
- **Testeo con personas:** hasta ahora todo se probó con un bot que juega perfecto. Hay que hacer que lo jueguen 2 o 3 personas sin explicarles nada y mirar dónde se traban. Así sabemos si la dificultad está bien.
- **Cantidad de poderes:** son muchos para una jam. Se podrían fusionar algunos, por ejemplo linterna y acariciar.
- **Arte:** la lista completa con tamaños y nombres de archivo está en `ASSETS.md`. Lo prioritario:
  - Animaciones del perrito (caminar 6 frames, dormir, despertarse, dormirse).
  - Amenazas, metas y fondos de los 4 niveles.
  - 12 ilustraciones de slides.
  - Logo y portada para itch.io.
- **Sonido:** los nombres de archivo están en `audio/LEEME.txt` (unos 30 efectos, más la música). Basta con copiar los archivos con esos nombres y suenan solos.

### Datos para el dibujante

- **Perrito:** lienzo de unos **512 px de ancho**, PNG transparente, mirando a la derecha, todos los frames del mismo tamaño.
- **Tamaño en pantalla del perrito:** unos 213 × 171 px a 1280×720 y unos 320 × 257 px a 1080p.
- **Caminar:** 6 frames, `perro_caminar_01.png` a `perro_caminar_06.png`.

## 6. El código

- **Motor y lenguaje:** Godot 4.8 (versión estándar, no .NET), GDScript.
- **Pantalla:** renderer Compatibility. Pantalla de 640×360 que se ve a 1280×720.
- **Exportación web:** preset "Web" ya configurado, sin hilos, listo para itch.io.
- **Cómo abrirlo:** Godot, después Importar, elegir `project.godot` y apretar F5.

```
scenes/   menú, slides, final, HUD, perrito, objetos (amenazas y metas) y los 4 niveles
scripts/
  game_manager.gd   orden de la partida, huesitos, controles aprendidos, modo de control, sonidos
  story.gd          textos de la historia
  level.gd          cada nivel: cámara, rebobinado, huesitos, oscuridad y tormenta
  dog.gd            el perrito
  god.gd            el jugador: los 3 esquemas de control, poderes, enseñanza, cámara lenta salvadora
  threat.gd         base de todas las amenazas (las demás hacen "extends Threat")
  side_runner.gd back_car.gd faller.gd pit.gd hail_zone.gd bone.gd
  playground.gd searchlight.gd van.gd
  background.gd     fondos provisorios dibujados por código
  hud.gd key_cap.gd slides.gd goal.gd menu.gd ending.gd
art/      dibujos (los encuentra solos por nombre)
audio/    sonidos (los encuentra solos por nombre)
```

**Arte y sonido se enchufan solos:**
- El perrito: alcanza con poner sus PNG en `art/` con el nombre correcto.
- Amenazas y metas: se les agrega un hijo `Sprite2D` y la forma provisoria deja de dibujarse.

**Para balancear no hace falta tocar código:** los números (velocidades, recargas, tiempos) son variables `@export` que se cambian en el Inspector.

El detalle completo está en `LEEME.md`, dentro del zip.

## 7. Dónde está todo

- **Repo:** https://github.com/Ramiro-Mc/Perro-Juego
- **Carpeta local:** `C:\Users\ramir\Desktop\Game Jam\Perro-Juego`
- **Versiones del prototipo:** `/mnt/project-files/prototipo/` (en los archivos del proyecto de Claude):
  - `v1_vista_arriba`: primera prueba, vista desde arriba (descartada).
  - `v2_costado`: pasa a vista de costado.
  - `v3_costado_historia`: suma slides, rebobinado y teclas en pantalla.
  - `v4_dos_manos`: suma el mouse, los 4 niveles y los huesitos.
  - `v5_niveles_especiales`: una regla especial por nivel y rebobinado de todo.
  - `v6_controles`: los 3 esquemas de control, la enseñanza en cámara lenta, el granizo y los reflectores nuevos, y la lista de huesitos. **Es la actual.**

  Cada carpeta tiene `perrito_prototipo.zip` (el proyecto de Godot), `perrito_web.zip` (la versión web ya exportada), `LEEME.md` y `ASSETS.md`.
- **Versión web:** se sube `perrito_web.zip` a itch.io como juego HTML. La guía paso a paso está en `/mnt/project-files/guias/SUBIR_A_ITCH.md`. Para pasársela a alguien antes de la jam, la página puede quedar privada (Restricted, con contraseña o link secreto).
- **Ojo:** si se manda solo el zip, el juego no anda con doble clic en `index.html`, porque el navegador bloquea los juegos web abiertos desde un archivo. Por eso conviene itch.io.
