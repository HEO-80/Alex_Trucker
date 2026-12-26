class_name Recorrido
extends Resource
## Un mapa de carretera dibujado con caracteres. Los datos están en datos/recorridos/.
##
## 2 carriles:  ─ │ ┌ ┐ └ ┘ ├ ┤ ┬ ┴ ┼
## 4 carriles:  ═ ║ ╔ ╗ ╚ ╝   ╪ (cruza una de 2 en vertical)  ╫ (en horizontal)
## De 4 a 2:    > < v ^  (la punta señala el lado de 2 carriles)
## Rotonda:     O en el centro y o en las 8 casillas de alrededor
## Hierba:      . o espacio

@export var mapa: PackedStringArray
## Casillas por las que va la ruta, en orden (columna, fila). La rotonda es solo su centro.
## Basta con poner los extremos de cada tramo recto.
@export var ruta: Array[Vector2i] = []


## La ruta con todas las casillas intermedias.
func ruta_completa() -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for i in ruta.size():
		if i == 0:
			r.append(ruta[0])
			continue
		var paso := (ruta[i] - ruta[i - 1]).sign()
		var c := ruta[i - 1]
		while c != ruta[i]:
			c += paso
			if letra(c) != "o":
				r.append(c)
	return r


func letra(c: Vector2i) -> String:
	if c.y < 0 or c.y >= mapa.size() or c.x < 0 or c.x >= mapa[c.y].length():
		return "."
	return mapa[c.y][c.x]
