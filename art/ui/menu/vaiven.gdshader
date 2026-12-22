shader_type canvas_item;
// Vaivén suave: la parte de arriba y la de abajo se corren hacia los costados.
// Árbol: abajo = 0 (la base queda clavada). Nubes: arriba = abajo (se mueve todo junto).
uniform float arriba = 5.0;
uniform float abajo = 0.0;
uniform float velocidad = 0.8;
uniform float desfase = 0.0;

void vertex() {
	VERTEX.x += sin(TIME * velocidad + desfase) * mix(arriba, abajo, UV.y);
}
