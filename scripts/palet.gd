class_name Palet
extends Node2D
## Un palet con su carga, montado con piezas según su TipoPalet.
## La posición es el centro de su base en el suelo.

const MEDIA_ESCALA := Vector2(0.5, 0.5)  # los sprites están al doble de tamaño
const HUELLA := Vector2(78, 32)

var tipo: TipoPalet
var origen := Vector2.ZERO
var casilla := Vector2i(-1, -1)  ## Columna y fila en el camión, o (-1, -1)
var zona := -1  ## Al descargar, sitio del suelo donde está, o -1

var piso := 0  ## 0: en el suelo. 1 o más: encima de otro palet
var apoyo := 0.0  ## Altura en px a la que está apoyado

var _base: Sprite2D
var _carga: Node2D
var _cajas: Array[Sprite2D] = []


static func crear(p_tipo: TipoPalet, pos: Vector2) -> Palet:
	var p := Palet.new()
	p.tipo = p_tipo
	p.origen = pos
	p.position = pos
	return p


func _ready() -> void:
	_base = Sprite2D.new()
	_base.texture = tipo.textura
	_base.scale = MEDIA_ESCALA
	_base.position.y = -3
	add_child(_base)
	_carga = Node2D.new()
	_carga.position.y = 7
	add_child(_carga)
	var tam := tipo.caja.textura.get_size()
	var escala := tipo.ancho_caja / tam.x
	var alto := tam.y * escala
	for altura in mini(tipo.alturas, Ajustes.MAX_ALTURAS_CAJAS):
		for col in tipo.cajas_por_capa:
			var c := Sprite2D.new()
			c.texture = tipo.caja.textura
			c.scale = Vector2(escala, escala)
			var x := (col - (tipo.cajas_por_capa - 1) / 2.0) * tipo.ancho_caja
			if tipo.cajas_por_capa == 1 and tipo.alturas > 1:
				x += 2.0 if altura % 2 else -2.0
			c.position = Vector2(x, -alto / 2 - altura * alto * tipo.caja.altura_frontal)
			c.set_meta("sitio", c.position)
			c.set_meta("altura", altura)
			_carga.add_child(c)
			_cajas.append(c)


func huella(centro := position) -> Rect2:
	var t := HUELLA * scale
	return Rect2(centro - t / 2, t)


func alto_carga() -> float:
	return 30.0 if _cajas.is_empty() else absf(_cajas.back().position.y) + 30.0


## Altura a la que queda otro palet puesto encima.
func alto_para_apilar() -> float:
	if _cajas.is_empty():
		return 14.0
	var alto := tipo.caja.textura.get_height() * tipo.ancho_caja / tipo.caja.textura.get_width()
	return _cajas.size() / float(tipo.cajas_por_capa) * alto * tipo.caja.altura_frontal + 12.0


## Lo deja quieto en un sitio, en el suelo o encima de otro.
func apoyar(sitio: Vector2, p_piso: int, altura: float) -> void:
	position = sitio + Vector2(0, 0.2 * p_piso)  # el de arriba se dibuja después
	piso = p_piso
	apoyo = altura
	levantar(altura)


## Altura de la horquilla: levanta el dibujo sin mover el sitio en el suelo.
func levantar(px: float) -> void:
	_base.position.y = -3 - px
	_carga.position.y = 7 - px


## La carga se inclina según el equilibrio, y más cuanto más arriba.
func tambalear(equilibrio: float) -> void:
	var f := equilibrio / 100.0
	_carga.rotation = f * 0.2
	for c in _cajas:
		c.position.x = c.get_meta("sitio").x + f * 6.0 * c.get_meta("altura")


## La carga cae hacia `lado`. Devuelve cuántas cajas se rompen.
func volcar(lado: float) -> int:
	_base.texture = tipo.textura_rota
	for i in _cajas.size():
		var c := _cajas[i]
		var altura: int = c.get_meta("altura")
		var destino := Vector2(lado * (46 + altura * 30 + (i % 2) * 16), 6 + (i % 3) * 9 - 14)
		var dur := 0.3 + altura * 0.08
		var t := create_tween().set_parallel()
		t.tween_property(c, "position:x", destino.x, dur)
		t.tween_property(c, "position:y", destino.y, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(c, "rotation", lado * 1.2, dur)
		t.chain().tween_callback(_romper_caja.bind(c))
	var fin := create_tween()
	fin.tween_property(_carga, "rotation", 0.0, 0.2)
	fin.tween_interval(2.2)
	fin.tween_property(self, "modulate:a", 0.0, 0.5)
	fin.tween_callback(queue_free)
	return _cajas.size()


func _romper_caja(c: Sprite2D) -> void:
	c.rotation = 0.0
	if tipo.caja.textura_rota:
		c.texture = tipo.caja.textura_rota
