class_name Palet
extends Node2D
## Un palet con su carga, montado con piezas según su TipoPalet.
## La posición es el centro de su base en el suelo. Las placas para tapar huecos se
## llevan igual, así que también son palets, pero sin cajas.

const SIN_NUMERO := -2  ## Los de un pedido con un solo camión
const AL_MUELLE := -1  ## Se saca de un camión y se queda en el almacén

const MEDIA_ESCALA := Vector2(0.5, 0.5)  # los sprites están al doble de tamaño
const HUELLA := Vector2(78, 32)
## Desorden de las cajas sueltas en una torre: px a un lado y giro
const DESORDEN := [[-3.0, 0.0], [5.0, 0.05], [-5.0, -0.06], [4.0, 0.09]]
## Dónde se ven las cajas rotas sobre el dibujo de toda la carga, en fracciones de él
const SITIOS_ROTAS: Array[Vector2] = [Vector2(-0.24, 0.24), Vector2(0.25, 0.22), Vector2(0.02, 0.62), Vector2(-0.02, 0.2)]
const SITIOS_ROTAS_TORRE: Array[Vector2] = [Vector2(0, 0.8), Vector2(0, 0.56), Vector2(0, 0.35), Vector2(0, 0.15)]

var tipo: TipoPalet
var origen := Vector2.ZERO
var casilla := Vector2i(-1, -1)  ## Columna y fila en el camión, o (-1, -1)
var puerta := 1  ## En qué camión está, si está en uno
var destino := SIN_NUMERO  ## La puerta de su camión, desde 0. Lo lleva escrito: ver numerar()
var zona := -1  ## Al descargar, sitio del suelo donde está, o -1

var precintado := false
var film := false  ## Precintado con film, no con flejes
var rotas := 0  ## Cajas rotas que lleva
var girado := false  ## Mal puesto: cruzado. Hay que girarlo para que ocupe lo normal
var fleje := 0.0  ## De 0 a 1: lo que lleva precintado
var doble := false  ## Lleva flejes y film

var piso := 0  ## 0: en el suelo. 1 o más: encima de otro palet
var apoyo := 0.0  ## Altura en px a la que está apoyado

var _base: Sprite2D
var _carga: Node2D
var _bloque := Sprite2D.new()  # el dibujo de toda la carga junta
var _cajas: Array[Sprite2D] = []
var _numero: PanelContainer


static func crear(p_tipo: TipoPalet, pos: Vector2, p_precintado := false, p_rotas := 0) -> Palet:
	var p := Palet.new()
	p.tipo = p_tipo
	p.origen = pos
	p.position = pos
	p.precintado = p_precintado or p_tipo.viene_precintado
	p.rotas = p_rotas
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
	_carga.add_child(_bloque)
	_estrechar()
	_poner_numero.call_deferred()
	if tipo.vacio():
		return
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
				x += DESORDEN[altura][0]
				c.rotation = DESORDEN[altura][1]
			c.position = Vector2(x, -alto / 2 - altura * alto * tipo.caja.altura_frontal)
			c.set_meta("sitio", c.position)
			c.set_meta("altura", altura)
			_carga.add_child(c)
			_cajas.append(c)
	_vestir()


## Cajas sueltas o con los flejes puestos, y las rotas a la vista.
func _vestir() -> void:
	for n in _bloque.get_children():
		n.queue_free()
	_bloque.texture = (tipo.textura_film() if film else tipo.textura_precintada) if precintado else tipo.textura_suelta
	var junta := _bloque.texture != null
	for i in _cajas.size():
		_cajas[i].visible = not junta
		if tipo.se_rompe() and _cajas.size() - i <= rotas:
			_cajas[i].texture = tipo.caja.textura_rota
	if not junta:
		return
	var tam := _bloque.texture.get_size()
	var ancho := tipo.ancho_precintada if precintado else tipo.ancho_suelta
	_bloque.scale = Vector2.ONE * ancho / tam.x
	_bloque.position.y = -tam.y * _bloque.scale.y / 2
	if not tipo.se_rompe():
		return
	var torre := tipo.cajas_por_capa == 1
	var sitios := SITIOS_ROTAS_TORRE if torre else SITIOS_ROTAS
	for i in mini(rotas, sitios.size()):
		var r := Sprite2D.new()
		r.texture = tipo.caja.textura_rota
		r.scale = Vector2.ONE * (60.0 if torre else 42.0) / r.texture.get_width() / _bloque.scale.x
		r.position = Vector2(sitios[i].x, 0.5 - sitios[i].y) * tam
		_bloque.add_child(r)


## A qué camión va: 1, 2 o 3, o M si se queda en el muelle.
func numerar(p_destino: int) -> void:
	destino = p_destino
	if is_node_ready():
		_poner_numero()


## La etiqueta, delante de la carga. En amarillo, los del camión de Alex.
func _poner_numero() -> void:
	if _numero:
		_numero.queue_free()
		_numero = null
	if destino == SIN_NUMERO:
		return
	_numero = PanelContainer.new()
	_numero.add_theme_stylebox_override("panel", Ui.estilo_imagen("placa_nombre", Vector4(24, 24, 24, 24), Vector4(14, 0, 14, 2)))
	_numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Ui.texto("M" if destino == AL_MUELLE else str(destino + 1), 30, Ui.AMARILLO if destino == Camiones.NUESTRA else Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_numero.add_child(t)
	_carga.add_child(_numero)
	_numero.size = Vector2(52, 48)
	_numero.scale = Vector2.ONE * 0.75
	_numero.position = Vector2(-_numero.size.x * 0.375, -minf(alto_carga() / 2, 40.0) - _numero.size.y * 0.375)


func precintar(con_film := false) -> void:
	doble = precintado and film != con_film
	precintado = true
	film = film or con_film
	fleje = 1.0
	_vestir()


func romper(cuantas: int) -> void:
	rotas = mini(rotas + cuantas, tipo.cajas())
	_vestir()


## Lo gira 90 grados.
func girar() -> void:
	girado = not girado
	_estrechar()


## Cruzado se ve de canto: más estrecho y con más fondo.
func _estrechar() -> void:
	_base.scale = MEDIA_ESCALA * (Vector2(0.62, 1.3) if girado else Vector2.ONE)
	_carga.scale = Vector2(0.62, 1.0) if girado else Vector2.ONE


## Lo que ocupa en el suelo del camión.
func casillas() -> Vector2i:
	return Ajustes.CASILLAS_CRUZADO if girado else tipo.casillas_camion


func huella(centro := position) -> Rect2:
	var t := HUELLA * scale
	return Rect2(centro - t / 2, t)


func alto_carga() -> float:
	if _cajas.is_empty():
		return 30.0
	return _alto_bloque() if _bloque.texture else absf(_cajas.back().position.y) + 30.0


func _alto_bloque() -> float:
	return _bloque.texture.get_height() * _bloque.scale.y


## Altura a la que queda otro palet puesto encima.
func alto_para_apilar() -> float:
	if _cajas.is_empty():
		return 14.0
	if _bloque.texture:
		return _alto_bloque() * 0.72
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
	_carga.position.x = 0.0
	_base.position.x = 0.0
	var f := equilibrio / 100.0
	_carga.rotation = f * 0.2
	for c in _cajas:
		c.position.x = c.get_meta("sitio").x + f * 6.0 * c.get_meta("altura")


## La carga cae hacia `lado`. Devuelve cuántas cajas se rompen: sueltas, según lo que
## aguante la caja; precintadas, caen en bloque y casi no se rompen.
func volcar(lado: float) -> int:
	var sanas := tipo.cajas() - rotas
	if precintado:
		var nuevas := mini(Ajustes.ROTAS_CAIDA_PRECINTADO, sanas) if tipo.caja.rotas_al_caer > 0 else 0
		if tipo.se_rompe():
			romper(nuevas)
		var cae := create_tween().set_parallel()
		cae.tween_property(_carga, "rotation", lado * 1.45, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		cae.tween_property(_carga, "position:x", lado * 34.0, 0.45)
		_desaparecer()
		return nuevas
	var nuevas := ceili(sanas * tipo.caja.rotas_al_caer)
	_base.texture = tipo.textura_rota
	_bloque.visible = false
	for i in _cajas.size():
		var c := _cajas[i]
		c.visible = true
		var altura: int = c.get_meta("altura")
		var destino := Vector2(lado * (46 + altura * 30 + (i % 2) * 16), 6 + (i % 3) * 9 - 14)
		var dur := 0.3 + altura * 0.08
		var t := create_tween().set_parallel()
		t.tween_property(c, "position:x", destino.x, dur)
		t.tween_property(c, "position:y", destino.y, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(c, "rotation", lado * 1.2, dur)
		if i < nuevas + rotas:
			t.chain().tween_callback(_romper_caja.bind(c))
	create_tween().tween_property(_carga, "rotation", 0.0, 0.2)
	_desaparecer()
	return nuevas


func _desaparecer() -> void:
	var fin := create_tween()
	fin.tween_interval(2.4)
	fin.tween_property(self, "modulate:a", 0.0, 0.5)
	fin.tween_callback(queue_free)


func _romper_caja(c: Sprite2D) -> void:
	c.rotation = 0.0
	if tipo.caja.textura_rota:
		c.texture = tipo.caja.textura_rota


# --- Solo las placas ---------------------------------------------------------

## La madera cede bajo el toro: deja de tapar.
func partir() -> void:
	rotas = 1
	_base.texture = tipo.textura_rota
