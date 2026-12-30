class_name Calco
extends Node2D
## Una capa de un dibujo del modelo 3D: los trozos de una hoja que tocan ahora. Ver HojaModelo.

var hoja: HojaModelo

var _trozos: Array = []
var _offset := Vector2.ZERO


func _init(p_hoja: HojaModelo) -> void:
	hoja = p_hoja
	material = hoja.material
	scale = Palet.MEDIA_ESCALA


## `offset`: lo que se aparta el dibujo, en puntos de la hoja.
func poner(capa: String, direccion: int, offset: Vector2) -> void:
	var trozos: Array = hoja.dibujos[capa][direccion]
	if is_same(trozos, _trozos) and offset == _offset:
		return
	_trozos = trozos
	_offset = offset
	queue_redraw()


func _draw() -> void:
	pintar_en(self)


## Con el mismo dibujo, en otro nodo: para el borde.
func pintar_en(donde: CanvasItem) -> void:
	for i in range(0, _trozos.size(), 6):
		var talla := Vector2(_trozos[i + 2], _trozos[i + 3])
		donde.draw_texture_rect_region(hoja.textura, Rect2(Vector2(_trozos[i + 4], _trozos[i + 5]) + _offset, talla),
			Rect2(Vector2(_trozos[i], _trozos[i + 1]), talla))
