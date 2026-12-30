class_name Toro
extends Traspaleta
## El toro, con Alex sentado. Lleva la carga en alto: el palet pasa por encima
## de los demás y se puede dejar sobre otro. El nivel es pantalla_1.gd.
## Este es el ágil, el caro: va hacia donde se pulsa, también de lado, y derrapa al girar
## lanzado. El barato, que cuesta más de manejar, es toro_barato.gd.

## Trozos de las imágenes, para que la horquilla suba y baje aparte
const HORQUILLA_LADO := Rect2(243, 98, 137, 150)
const HORQUILLA_ABAJO := Rect2(0, 307, 166, 90)
const HORQUILLA_ARRIBA := 40.0  # con palet, las puntas quedan debajo de él
## Sin Alex, cuando se baja. En diagonal no hay: se usa el más parecido de estos
const VACIO := {"lado": preload("res://assets/sprites/toro_lado_vacio.png"), "arriba": preload("res://assets/sprites/toro_arriba_vacio.png"),
	"abajo": preload("res://assets/sprites/toro_abajo_vacio.png")}
const PUNTAS := Vector2(40, 24)  ## Lo que ocupan las puntas de la horquilla vacía
const PUNTAS_DIAGONAL := 290.0  # de espaldas en diagonal, con palet, hasta aquí se ve la horquilla
const APARTARSE := 48  ## Px que se puede mover para poder girar

var _horquilla := Sprite2D.new()
var _nuevo: DibujoToro  # el de 32 direcciones, si se ha elegido en PRUEBAS
var _polvo := 0.0  # px recorridos derrapando desde la última nube


func _ready() -> void:
	_horquilla.centered = false
	_horquilla.scale = Palet.MEDIA_ESCALA
	_horquilla.region_enabled = true
	_maquina.region_enabled = true
	add_child(_horquilla)
	super()
	_alex.visible = false


func _ver_alex() -> void:
	pass  # va en el dibujo


## Al girar lanzado, derrapa: sale antes hacia el lado nuevo y sigue un poco hacia el viejo.
func _acercar(objetivo: Vector2, delta: float) -> Vector2:
	var eje := Vector2(dir)
	var recta := eje * vel.dot(eje)
	var lateral := vel - recta
	if lateral.length() < Ajustes.TORO_DERRAPE:
		return super(objetivo, delta)
	recta = recta.move_toward(eje * objetivo.dot(eje), tipo.aceleracion * Ajustes.TORO_GIRO * delta)
	lateral = lateral.move_toward(Vector2.ZERO, Ajustes.TORO_AGARRE * delta)
	if _polvo == 0.0:
		Sonido.sonar("frenada", -12)
	_polvo += lateral.length() * delta
	if _polvo > 14.0:
		_polvo = 0.01
		_echar_polvo()
	return recta + lateral


func _echar_polvo() -> void:
	var h := Sprite2D.new()
	h.texture = load("res://assets/sprites/humo.png")
	h.scale = Vector2.ONE * 0.25
	h.modulate.a = 0.6
	h.position = position - _mira() * 30 + Vector2(0, 6)
	get_parent().add_child(h)
	var t := h.create_tween().set_parallel()
	t.tween_property(h, "scale", Vector2.ONE * 0.6, 0.5)
	t.tween_property(h, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(h.queue_free)


func _huellas(pos: Vector2, d: Vector2i) -> Array[Rect2]:
	var r := tipo.cuerpo(d)
	r.position += pos
	return [r]


## El palet va en alto: no le estorban los palets, pero sí las paredes y el resto.
func _cabe_en(pos: Vector2, d: Vector2i) -> bool:
	if not nivel.cabe(_huellas(pos, d)[0], _ignorados):
		return false
	return _cabe_horquilla(pos + tipo.punto_palet(d))


func _cabe_horquilla(centro: Vector2) -> bool:
	if palet == null:
		# Dentro del camión, las puntas tampoco atraviesan la pared
		return centro.y > Almacen.SUELO.position.y or nivel.cabe_en_alto(Rect2(centro - PUNTAS / 2, PUNTAS))
	var h := Palet.HUELLA * float(nivel.escala_en(centro))
	return nivel.cabe_en_alto(Rect2(centro - h / 2, h))


## Es largo: si girando en el sitio choca, se aparta lo justo.
func _sitio_para_girar(nueva: Vector2i) -> Vector2:
	if _cabe_en(position, nueva):
		return position
	for paso in range(8, APARTARSE + 1, 8):
		for d: Vector2 in [Vector2(-nueva), Vector2(nueva), Vector2(nueva).orthogonal(), -Vector2(nueva).orthogonal()]:
			if _cabe_en(position + d * paso, nueva):
				return position + d * paso
	return Vector2.INF


## Los baches y los huecos los pisan las ruedas, no la carga.
func _punto_apoyo() -> Vector2:
	return position


func _altura_horquilla() -> float:
	return nivel.altura_en(punto_horquilla()) + ALZADO if palet else nivel.altura_para_coger(punto_horquilla())


func _velocidad_horquilla() -> float:
	return 170.0


## Pasa del dibujo de siempre al de 32 direcciones, o al revés.
func _cambiar_dibujo() -> void:
	if _nuevo:
		_nuevo.quitar()
		_nuevo = null
	else:
		_nuevo = DibujoToro.new(self)
	_maquina.visible = _nuevo == null
	_horquilla.visible = _nuevo == null
	for s in _antes:
		s.modulate.a = 0.0


func _ordenar() -> void:
	if _nuevo:
		_nuevo.colocar(_alzado, _desvio)
	else:
		super()


func _vuelta_carga() -> float:
	return INF if _nuevo else super()


func _piezas() -> Array[Sprite2D]:
	return [_maquina, _horquilla]


func _dibujar() -> void:
	if (Probar.con_toro_nuevo() and not vacia) != (_nuevo != null):
		_cambiar_dibujo()
	if _nuevo:
		_giro = _nuevo.mirar(_vista)
	elif vacia:
		_octavo = posmod(roundi(Vector2(dir).angle() / (PI / 4)), 8)
		_giro = clampf(_falta_dibujo(_octavo), -Vista.INCLINA, Vista.INCLINA)
	else:
		_elegir_octavo()
	if absf(vel.dot(Vector2(dir.y, dir.x))) < 5.0:
		_polvo = 0.0
	if _nuevo:
		return
	var mira := Vector2.from_angle(_octavo * PI / 4)
	var refleja := mira.x < -0.1
	var tex: Texture2D
	var de_horquilla: Texture2D
	var ancla: Vector2
	var cuerpo: Rect2
	var trozo := Rect2()
	if _octavo % 2 == 1:
		var baja := mira.y > 0
		tex = tipo.textura_diagonal_abajo if baja else tipo.textura_diagonal_arriba
		de_horquilla = tipo.horquilla_diagonal_abajo if baja else tipo.horquilla_diagonal_arriba
		ancla = tipo.ancla_diagonal_abajo if baja else tipo.ancla_diagonal_arriba
		cuerpo = Rect2(Vector2.ZERO, tex.get_size())
		trozo = cuerpo
		if palet and not baja:
			trozo.size.x = PUNTAS_DIAGONAL
	elif mira.y < -0.5:
		tex = VACIO.arriba if vacia else tipo.textura_arriba
		ancla = tipo.ancla_arriba
		cuerpo = Rect2(Vector2.ZERO, tex.get_size())
		if palet:
			cuerpo = cuerpo.grow_side(SIDE_TOP, -HORQUILLA_ARRIBA)
	elif mira.y > 0.5:
		tex = VACIO.abajo if vacia else tipo.textura_abajo
		ancla = tipo.ancla_abajo
		cuerpo = Rect2(0, 0, tex.get_width(), HORQUILLA_ABAJO.position.y)
		trozo = HORQUILLA_ABAJO
	else:
		tex = VACIO.lado if vacia else tipo.textura_lado
		ancla = tipo.ancla_lado
		cuerpo = Rect2(0, 0, HORQUILLA_LADO.position.x, tex.get_height())
		trozo = HORQUILLA_LADO
	_horquilla.visible = trozo.has_area()
	# De espaldas, la máquina tapa el principio de la horquilla
	move_child(_horquilla, 0 if mira.y < -0.1 else get_child_count() - 1)
	_colocar(_maquina, tex, cuerpo, ancla, refleja, 0.0)
	if _horquilla.visible:
		_colocar(_horquilla, de_horquilla if de_horquilla else tex, trozo, ancla, refleja, _alzado)


func _colocar(s: Sprite2D, tex: Texture2D, trozo: Rect2, ancla: Vector2, refleja: bool, sube: float) -> void:
	s.texture = tex
	s.region_rect = trozo
	s.position = _desvio
	s.rotation = _giro
	s.flip_h = refleja
	var x := trozo.position.x
	if refleja:
		x = tex.get_width() - trozo.end.x
		ancla.x = tex.get_width() * 0.5 - ancla.x
	s.offset = Vector2(x, trozo.position.y) - ancla * 2.0 - Vector2(0, sube) * 2.0
