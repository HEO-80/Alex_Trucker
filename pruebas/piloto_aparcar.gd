class_name PilotoAparcar
extends RefCounted
## Aparca en las pruebas. `PLANES`: por pedido, [marcha, volante, px]. Solo usa el volante
## recto o a tope, que es lo que se puede hacer con las teclas.

const PLANES := {
	2: [[1, 0, 159.7], [1, -1, 239.6], [-1, 1, 239.6]],
	5: [[1, 1, 143.8], [-1, -1, 191.7], [-1, 0, 31.9], [-1, -1, 16.0], [-1, 0, 47.9], [-1, -1, 16.0], [-1, 0, 16.0], [-1, -1, 127.8], [-1, 0, 63.9], [-1, 1, 16.0], [-1, 0, 63.9]],
	8: [[1, 1, 79.9], [1, 0, 143.8], [1, 1, 47.9], [1, 0, 16.0], [1, 1, 191.7], [-1, -1, 159.7], [-1, 0, 63.9]],
	11: [[1, 0, 31.9], [1, -1, 31.9], [-1, 1, 47.9], [1, -1, 111.8], [-1, 1, 16.0], [-1, 0, 63.9], [-1, 1, 127.8], [-1, 0, 191.7], [-1, 1, 16.0], [-1, 0, 127.8], [-1, 1, 16.0], [-1, 0, 31.9], [-1, 1, 31.9], [-1, 0, 31.9], [-1, 1, 79.9]],
}

var patio: Patio
var _plan: Array
var _hecho := 0.0
var _antes: Vector2


func _init(p_patio: Patio, cual: int) -> void:
	patio = p_patio
	_plan = PLANES[cual].duplicate()
	_antes = patio.pos


## [pedal, volante]
func mandos() -> Array:
	_hecho += _antes.distance_to(patio.pos)
	_antes = patio.pos
	if _plan.is_empty():
		return [-1, 0.0]  # lo que falte, recto hasta los topes
	var t: Array = _plan[0]
	var frena := patio.v * patio.v / (2 * Ajustes.APARCAR_FRENADA * 0.6)
	if _hecho + frena >= t[2]:
		if patio.v != 0.0:
			return [0, t[1]]
		_plan.pop_front()
		_hecho = 0.0
		return mandos()
	if patio.volante != t[1]:
		return [0, t[1]]  # parado, se pone el volante
	return [t[0], t[1]]
