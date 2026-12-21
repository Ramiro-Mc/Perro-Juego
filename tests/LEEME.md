# Tests

`bot_niveles.gd` es un bot que juega los niveles solo. Sirve para validar cada cambio de balance.

```
GODOT=/ruta/al/godot tests/correr_tests.sh          # perfect: tiene que terminar todo con 0 muertes
GODOT=/ruta/al/godot tests/correr_tests.sh sloppy   # deja pasar cada amenaza una vez: prueba el rebobinado
```

Cada línea `MUERTE` dice dónde murió y qué amenazas tenía cerca.
La carpeta `tests/` no se exporta con el juego (está en el filtro de exportación).
