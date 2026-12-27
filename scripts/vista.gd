class_name Vista
extends Node2D
## Un vehículo dibujado desde varios lados. Coge el dibujo que más se parece a su ángulo
## real y lo inclina lo que falta. Solo es el dibujo: los choques usan el ángulo de verdad.

const INCLINA := deg_to_rad(22.0)  ## Como mucho
const MARGEN := deg_to_rad(3.0)  ## Para que no parpadee entre dos
const SEGUNDOS := 0.12  ## Lo que tarda un dibujo en tapar al anterior

## Cada uno: textura, si va reflejada, a qué altura está el suelo y qué ángulo se ve en ella
var vistas: Array[Array] = []

var _cual := -1
var _ahora := Sprite2D.new()
var _antes := Sprite2D.new()


func _init(p_vistas: Array[Array]) -> void:
	vistas = p_vistas
	for s: Sprite2D in [_antes, _ahora]:
		s.centered = false
		s.scale = Palet.MEDIA_ESCALA
		add_child(s)
	_antes.visible = false


## Los coches solo están dibujados de lado, de frente y de espaldas.
static func de_trafico(tipo: String) -> Vista:
	var t := func(lado: String) -> Texture2D: return load("res://assets/sprites/trafico_%s_%s.png" % [tipo, lado])
	return Vista.new([[t.call("lado"), false, 0.78, 0.0], [t.call("abajo"), false, 0.6, 90.0],
		[t.call("lado"), true, 0.78, 180.0], [t.call("arriba"), false, 0.6, -90.0]])


func _falta(i: int, rumbo: float) -> float:
	return angle_difference(deg_to_rad(vistas[i][3]), rumbo)


func mirar(rumbo: float) -> void:
	var mejor := maxi(_cual, 0)
	for i in vistas.size():
		if absf(_falta(i, rumbo)) < absf(_falta(mejor, rumbo)) - (MARGEN if mejor == _cual else 0.0):
			mejor = i
	if mejor != _cual:
		if _cual >= 0 and is_inside_tree():
			_antes.texture = _ahora.texture
			_antes.flip_h = _ahora.flip_h
			_antes.offset = _ahora.offset
			_antes.rotation = _ahora.rotation
			_antes.visible = true
			_ahora.modulate.a = 0.0
			var t := create_tween()
			t.tween_property(_ahora, "modulate:a", 1.0, SEGUNDOS)
			t.tween_callback(_antes.hide)
		_cual = mejor
		_poner(vistas[mejor][0], vistas[mejor][1], vistas[mejor][2])
	_ahora.rotation = clampf(_falta(_cual, rumbo), -INCLINA, INCLINA)


func _poner(textura: Texture2D, reflejada: bool, suelo: float) -> void:
	_ahora.texture = textura
	_ahora.flip_h = reflejada
	var t := textura.get_size()
	_ahora.offset = Vector2(-t.x / 2, -t.y * suelo)


func inclinacion() -> float:
	return _ahora.rotation


## Cambia el dibujo por otro más ancho por detrás: casa por el morro.
func cambiar(textura: Texture2D) -> void:
	var ancho := _ahora.texture.get_width()
	_ahora.texture = textura
	_ahora.offset.x = ancho / 2.0 - textura.get_width()
