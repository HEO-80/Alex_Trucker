class_name DibujoToro
extends RefCounted
## El toro sacado de un modelo 3D, en 32 direcciones: herramientas/modelos/toro.py. Solo es el
## dibujo: el toro se mueve, choca y coge igual. Va en cuatro capas para que el palet quede entre
## ellas: las púas, el carro con su reja, lo de dentro del mástil y la máquina con Alex.

const HOJA := "res://assets/sprites/toro_nuevo.png"
const DATOS := "res://datos/toro_nuevo.json"
const DIRECCIONES := 32
const INCLINA := deg_to_rad(9)  ## De una dirección a la siguiente se tuerce menos que esto
const LARGO := 100.0  ## Del centro de la máquina al del palet, en el modelo
const FONDO := 0.5  ## Lo que se aplasta el suelo con la cámara del modelo
## Lo que baja el dibujo de frente y de espaldas, para que pise donde pisa el toro de siempre
const BAJA_FRENTE := 14.0
const BAJA_ESPALDAS := 30.0
const SUBE_LIBRE := 38.0  ## Lo que sube el carro antes de sacar el mástil

static var _sitios := {}  # por capa, un trozo de la hoja por dirección: x, y, ancho, alto y su sitio

var _toro: Toro
var _cual := 0
var _giro := 0.0
var _capas := {}


func _init(toro: Toro) -> void:
	_toro = toro
	if _sitios.is_empty():
		_sitios = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
	# El mástil va tres veces, un tramo por dentro de otro: al sacarlo del todo no queda en el aire
	for capa: String in ["puas", "carro", "mastil", "mastil2", "mastil3", "maquina"]:
		var s := Sprite2D.new()
		s.texture = load(HOJA)
		s.region_enabled = true
		s.centered = false
		s.scale = Palet.MEDIA_ESCALA
		toro.add_child(s)
		_capas[capa] = s


func quitar() -> void:
	for capa: String in _capas:
		_capas[capa].queue_free()


## Elige la dirección y devuelve lo poco que falta por torcer.
func mirar(vista: float) -> float:
	_cual = posmod(roundi(vista / TAU * DIRECCIONES), DIRECCIONES)
	var tipo := _toro.tipo
	_giro = clampf(angle_difference(tipo.punto_en(_rumbo()).angle(), tipo.punto_en(vista).angle()), -INCLINA, INCLINA)
	return _giro


func _rumbo() -> float:
	return _cual * TAU / DIRECCIONES


## Pone cada capa en su sitio y en su orden. El carro sube o baja lo que haga falta para que las
## púas queden justo donde el toro lleva el palet.
func colocar(alzado: float, desvio: Vector2) -> void:
	var fondo := sin(_rumbo())
	var baja := fondo * BAJA_FRENTE if fondo > 0 else -fondo * BAJA_ESPALDAS
	var punto := _toro.tipo.punto_en(_rumbo())
	var sube := baja + LARGO * FONDO * fondo - punto.y + alzado
	var saca := maxf(0.0, sube - SUBE_LIBRE)
	# De los palets que lleva, el de más atrás y el de más adelante
	var atras := punto.rotated(_giro).y + desvio.y
	var delante := atras
	for p in _toro.todos():
		atras = minf(atras, p.position.y - _toro.position.y)
		delante = maxf(delante, p.position.y - _toro.position.y)
	_capa("puas", baja - sube, atras - 0.1, desvio)
	if punto.y < -2.0:  # de espaldas, todo lo demás tapa el palet
		_capa("carro", baja - sube, delante + 0.1, desvio)
		_capa("mastil", baja - saca, delante + 0.2, desvio)
		_capa("mastil2", baja - saca * 2 / 3, delante + 0.3, desvio)
		_capa("mastil3", baja - saca / 3, delante + 0.4, desvio)
		_capa("maquina", baja, maxf(0.0, delante + 0.5), desvio)
	else:
		_capa("carro", baja - sube, atras - 0.2, desvio)
		_capa("mastil", baja - saca, atras - 0.3, desvio)
		_capa("mastil2", baja - saca * 2 / 3, atras - 0.4, desvio)
		_capa("mastil3", baja - saca / 3, atras - 0.5, desvio)
		_capa("maquina", baja, minf(0.0, atras - 0.6), desvio)


## `y`: lo que se baja el dibujo. `orden`: a qué altura se ordena con lo demás, que no se nota.
func _capa(capa: String, y: float, orden: float, desvio: Vector2) -> void:
	var s: Sprite2D = _capas[capa]
	var t: Array = _sitios[capa.rstrip("23")][_cual]
	s.region_rect = Rect2(t[0], t[1], t[2], t[3])
	s.rotation = _giro
	s.position = Vector2(desvio.x, orden)
	s.offset = Vector2(t[4], t[5]) + Vector2(0, y) * 2.0 + Vector2(0, desvio.y - orden).rotated(-_giro) * 2.0
