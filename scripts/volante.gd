class_name Volante
extends Control
## El volante para el dedo: se gira alrededor de su centro y al soltarlo vuelve solo.

const TOPE := deg_to_rad(130)  ## Lo que hay que girarlo para llegar al tope

var agarrado := false
var valor := 0.0  ## -1 izquierda, 1 derecha

var _dedo := -1
var _antes := 0.0
var _rueda: TextureRect


func _init(lado := 210.0) -> void:
	size = Vector2(lado, lado)
	custom_minimum_size = size
	mouse_filter = MOUSE_FILTER_IGNORE
	_rueda = Ui.imagen("volante", size)
	_rueda.pivot_offset = size / 2
	add_child(_rueda)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _dedo < 0 and is_visible_in_tree() and get_global_rect().grow(20).has_point(e.position):
			_dedo = e.index
			agarrado = true
			_antes = _angulo(e.position)
		elif not e.pressed and e.index == _dedo:
			soltar()
	elif e is InputEventScreenDrag and e.index == _dedo:
		var a := _angulo(e.position)
		valor = clampf(valor + angle_difference(_antes, a) / TOPE, -1, 1)
		_antes = a


func _angulo(p: Vector2) -> float:
	return (p - get_global_rect().get_center()).angle()


func soltar() -> void:
	_dedo = -1
	agarrado = false
	valor = 0.0


## Enseña dónde está el del camión.
func pintar(giro: float) -> void:
	_rueda.rotation = giro * TOPE
	modulate = BotonTactil.tono(agarrado)
