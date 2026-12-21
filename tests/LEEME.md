# Tests

`bot_niveles.gd` es un bot que juega los niveles solo. Sirve para validar cada cambio de balance.

```
GODOT=/ruta/al/godot tests/correr_tests.sh          # perfect: tiene que terminar todo con 0 muertes
GODOT=/ruta/al/godot tests/correr_tests.sh sloppy   # deja pasar cada amenaza una vez: prueba el rebobinado
CONTROL=combo GODOT=/ruta/al/godot tests/correr_tests.sh   # el mismo bot con otro esquema de controles (normal, mouse, combo)
```

Cada línea `MUERTE` dice dónde murió y qué amenazas tenía cerca.
La carpeta `tests/` no se exporta con el juego (está en el filtro de exportación).
