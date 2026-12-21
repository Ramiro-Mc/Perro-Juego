#!/bin/bash
# Prueba de balance: el bot juega cada nivel y cuenta las muertes.
# Uso: GODOT=/ruta/al/godot tests/correr_tests.sh [modo]
#   modo: perfect (por defecto) | sloppy | passive | close | nocover
# Lo esperado con "perfect": cada nivel termina con 0 muertes y 3 huesitos.
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
MODE=${1:-perfect}
# "sloppy" se muere y vuelve a banderitas: tarda hasta ~6 minutos por nivel, así que le damos más cuadros.
FRAMES=9000
[ "$MODE" = "sloppy" ] && FRAMES=24000
for LEVEL in 0 1 2 3; do
  SCENE=tests/run_${MODE}_${LEVEL}.tscn
  if [ ! -f "$SCENE" ]; then
    sed "s/mode = \"perfect\"/mode = \"$MODE\"/; s/level = .*/level = $LEVEL/" tests/run_perfect_0.tscn > "$SCENE"
  fi
  echo "== Nivel $((LEVEL + 1)) ($MODE)"
  "$GODOT" --headless --fixed-fps 60 --quit-after $FRAMES "res://$SCENE" 2>&1 \
    | grep -E "MUERTE|escena:|SCRIPT ERROR" | awk '!seen[$0]++' | sed -n '1,40p'
done
