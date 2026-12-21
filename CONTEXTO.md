# Perrito Ciego: contexto del proyecto

Todo lo que hay que saber para retomar el proyecto o sumarse al equipo. Actualizado a la **versión 7** (20/12/2026).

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

## 4. Cómo se juega (versión 8)

- **Vista:** de costado. La cámara sigue al perrito, que queda un poco a la izquierda del centro.
- **Inicio y final de nivel:** el perrito arranca durmiendo, se despierta y camina solo. Al llegar a la meta se vuelve a dormir.
- **De dónde vienen las amenazas:** izquierda, derecha y del fondo (hacia la pantalla), más cosas que caen de arriba.
- **Si algo lo lastima:**
  1. Cámara lenta.
  2. **Rebobinado:** el perrito, las amenazas, lo que cayó y el granizo vuelven 5 segundos para atrás.
  3. Se sigue jugando desde ahí (no se repite el nivel).
- **Recargas:** no hay barra de fe. Cada poder tiene su recarga, y el empujón solo la gasta si pega (al vacío, el círculo titila en rojo).
- **Teclas en pantalla:** cuando hay que reaccionar, aparece la tecla (o el mouse) sobre la amenaza. La tecla se pone **dorada** en el último instante. Al lado va una flechita con la dirección del empujón (y la flecha del teclado, que también sirve). La primera vez de cada poder, el tutorial (celeste) muestra la tecla apretándose sola. El nivel 1 presenta los poderes de a uno: izquierda, derecha, fondo, frenar juego, atrapar.
- **Se juega a dos manos.** Con la mano del teclado:
  - Empujar (A / D / W).
  - Congelar: Espacio.
- **Con la mano del mouse:**
  - Frenar los juegos de la plaza: clic sostenido sobre la hamaca, el subibaja o la calesita.
  - Atrapar lo que cae y tirarlo lejos.
  - Tender puentes sobre pozos.
  - Linterna.
  - Acariciar al perrito para calmarlo.
  - Tapar reflectores.
  - Deshacer granizo con clic.
- **Olfateo al azar:** cada tanto el perrito se frena a oler ("snif?" avisa antes). No pasa cerca de los juegos de la plaza ni bajo el granizo.
- **Perrito asustado:** se asusta si truena o si usás muchos poderes seguidos (con 3 en 2,5 s se pone nervioso y avisa con "?!"; con 5 se asusta). Empujar "al límite" ya no lo asusta. Mientras está asustado corre más rápido, hasta que lo acariciás.
- **Barra de avance:** abajo se ve cuánto falta del nivel (y cuánto se perdió al rebobinar).
- **Al perrito no se lo frena:** no hay tecla para eso. Lo que se frena son los juegos de la plaza, con clic sostenido.
- **Cámara lenta salvadora:** como mucho cada 20 segundos, si algo está por lastimarlo y todavía se puede evitar.

### Tres esquemas de controles (se eligen en el menú)

Están para probar cuál se siente mejor y después quedarnos con uno.

1. **Teclado + mouse:** el de arriba.
2. **Solo mouse (gestos):**
   - Empujar: agarrar la amenaza y arrastrarla hacia donde tiene que salir.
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
| 1. El parque | **La plaza:** hamacas, sube y baja y calesita a ritmo fijo, que no se pueden empujar. Una franja roja en el piso marca dónde golpean. Hay que agarrarlos con el mouse para frenarlos mientras pasa. | Mano (A/D/W), frenar juegos, atrapar | Bajo un banco |
| 2. La ciudad | **Noche de tormenta:** todo oscuro con una linterna chiquita. Los rayos iluminan todo un instante y los truenos asustan al perrito. | Congelar, puentes, linterna, acariciar | Caja de cartón |
| 3. La perrera | **Reflectores:** grupos de 3 y 4 seguidos que barren el piso. Las luces van lento; si tocan al perrito, "¡TE VIERON!" y salta de todo: perreros de los dos lados, un perro de las jaulas y un perro bravo. Se tapa uno por vez con el mouse, y aunque esté tapado se ve adónde apunta; donde hay dos juntos hay que congelar. Guardias de ronda y perros que se escapan de las jaulas del fondo. | Tapar reflectores | Agujero en el alambrado |
| 4. El barrio | **Persecución + granizo:** la camioneta de la perrera lo sigue y se acerca de a poco. Además cae granizo lento en toda la pantalla, y hay que deshacer con clic solo las piedras que le van a pegar. | Granizo | Casa con la familia |

**Amenazas:**
- Bici con ciclista mirando el celular, skater, carrito de súper, perrero con red.
- Perro bravo (hay que empujarlo dos veces).
- Auto, pelota y carro de limpieza que salen del fondo.
- Piñas, ramas, macetas y baldes que caen.
- Pozos de obra.

### Huesitos (3 por nivel, 12 en total)

En cada nivel aparecen 3 huesitos flotando. Hay que agarrarlos con el mouse y arrastrarlos hasta el perrito antes de que desaparezcan. Cada uno es más difícil que el anterior: dura menos y se mueve. Lo que ganás queda ganado. Con los 12 se desbloquea la slide secreta.

## 5. Lo pendiente
- **Música a tempo (decidido, para más adelante):** que cosas del juego pasen al ritmo de la música, por ejemplo los juegos de la plaza al compás y los rayos en el golpe del bombo. Hace falta el BPM de cada tema, y que los músicos exporten cada tema en loop limpio, en .ogg, sin silencio al principio. Todavía no está implementado.
- **Resolución:** el juego se arma sobre una grilla de 640 x 360 pero se dibuja a la resolución real de la pantalla (1080p, 1440p, 4K), y se adapta a cualquier forma de pantalla y al navegador (se ve un poco más de escenario en pantallas más anchas o más altas, sin bandas). Las ilustraciones de las slides van en 1920 x 1080.

- **Plan v11 (feedback de amigos y auditoría):** hecho en 4 partes (`v11_parte1` a `v11_parte4`). Quedó para más adelante la medalla por terminar un nivel sin volver a ninguna banderita.
- **Plan v12 (que sea divertido, las dos manos a la vez):** el teclado y el mouse no se pisan. Parte 1 hecha (`v12_parte1`: Empuje, Muro y Lento). Falta la parte 2: ayudas del ambiente que se activan dibujando con el mouse (señuelo: arrastrar desde un puesto de choripán o un hueso y los perros bravos y perreros van a buscarlo; trueno: zigzag en una nube negra, espanta todo de un lado pero asusta al perrito; charco: trazo por el piso desde una canilla, lo que corre se resbala). 1 o 2 por nivel, opcionales.
- **Elegir un esquema de controles** después de probar los 3 con gente.
- **Testeo con personas:** hasta ahora todo se probó con un bot (`tests/bot_niveles.gd`, ver `tests/LEEME.md`). Hay que hacer que lo jueguen 2 o 3 personas sin explicarles nada y mirar dónde se traban. Así sabemos si la dificultad está bien.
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
- **Pantalla:** renderer Compatibility. Ventana de 1920×1080 (por dentro, una grilla de 640×360 agrandada 3 veces, dibujada a resolución completa).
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
  - `v6_controles`: los 3 esquemas de control, la enseñanza en cámara lenta, el granizo y los reflectores nuevos.
  - `v7_feedback_equipo`: feedback del equipo: frenar fluido, oscuridad legible, reflectores separados, 1920×1080, nube más grande y los 3 huesitos en el aire.
  - `v8_auditoria`: pase de la auditoría de gameplay: rebobinar 5 s en vez de reiniciar, empujar al límite no asusta, alarma con un solo perrero, aviso antes del susto, granizo que crece y el bot guardado como test.
  - `v9_checkpoints`: sobre la versión combinada: niveles divididos en secciones con puntos de control (banderitas), 2 perreros en la alarma, cartelitos que explican el susto, huesitos con riesgo (el perrito apura el paso mientras llevás uno), lo que cae se suelta solo al alejarlo, y la camioneta que no se empuja: se frena con bicis empujadas encima, macetas tiradas o granizo.
  - `v10_resolucion_slides`: se adapta a cualquier pantalla y al navegador, y las 11 ilustraciones de las slides a pantalla completa.
  - `v11_parte1`: feedback de amigos, parte 1: texto del inicio más largo (y al reiniciar), sube y baja que se ve frenado de verdad, enseñanza de puentes con la mano, perrera sin autos (perros de las jaulas y guardias de ronda), dos tramos con reflectores dobles que se congelan, y "¡TE VIERON!" para que se entienda la alarma.
  - `v11_parte2`: juegos de la plaza distintos entre sí en el nivel 1 (dos sube y baja seguidos, calesita con envión, hamaca con bici de atrás, sube y baja rápido), pausa cortita al empujar, el clic agarra lo más cercano, cursor que cambia según la acción y limpieza de código viejo (tarjeta de controles y botón de celular).
  - `v11_parte3`: pantalla para elegir nivel (huesitos, candados, mejores marcas), pantalla final de cada nivel (huesitos, tiempo, vueltas a banderitas, salvadas al límite; siguiente / repetir / menú) y progreso guardado, también en la web.
  - `v11_parte4`: pausa con Esc (seguir, reiniciar, elegir nivel, menú, controles, volumen; se cierra con un clic afuera), volumen separado de música y efectos, y en la perrera luces más lentas que ven todo lo que tocan: si ven al perrito salta de todo (perreros de los dos lados, perro de las jaulas y perro bravo).
  - `v12_parte1`: el teclado pasa a ser poder + dirección: Q Empuje (lo liviano), E Muro (lo pesado rebota, frena la camioneta), R Lento (lo de ese lado va al 30%), con A / W / D. Se saca congelar y los esquemas de control viejos (teclado + mouse es el único). Los niveles suman cosas pesadas y filas de 3 para usar los tres poderes; en la perrera ya no hay reflectores dobles.

  Cada carpeta tiene `perrito_prototipo.zip` (el proyecto de Godot), `perrito_web.zip` (la versión web ya exportada), `LEEME.md` y `ASSETS.md`.
- **La actual es la del repo (rama `main`), con v9, v10 y v11 (las 4 partes) encima de la combinación.** La combinación junta `v8_auditoria` con la v8 de choripan22: los juegos de la plaza se frenan con clic sostenido (ya no se frena al perrito con S), siguen los 3 esquemas de control, empujar al vacío no gasta recarga, flechitas de dirección y el nivel 1 presenta los poderes de a uno.
- **Versión web:** se sube `perrito_web.zip` a itch.io como juego HTML. La guía paso a paso está en `/mnt/project-files/guias/SUBIR_A_ITCH.md`. Para pasársela a alguien antes de la jam, la página puede quedar privada (Restricted, con contraseña o link secreto).
- **Ojo:** si se manda solo el zip, el juego no anda con doble clic en `index.html`, porque el navegador bloquea los juegos web abiertos desde un archivo. Por eso conviene itch.io.
