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
const PUNTAS := Vector2(40, 24)  ## Lo que ocupan las puntas de la horquilla vacía
const PUNTAS_DIAGONAL := 290.0  # de espaldas en diagonal, con palet, hasta aquí se ve la horquilla
const INCLINA := deg_to_rad(8)  ## Lo más que se tuerce cada dibujo entre dirección y dirección
const VUELTA_VISTA := 8.0  ## Radianes por segundo que gira el dibujo
const APARTARSE := 48  ## Px que se puede mover para poder girar

var _vista := 0.0  # hacia dónde mira el dibujo
var _octavo := 0  # el dibujo que toca, en octavos de vuelta
var _horquilla := Sprite2D.new()
var _polvo := 0.0  # px recorridos derrapando desde la última nube


func _ready() -> void:
	_vista = Vector2(dir).angle()
	_horquilla.centered = false
	_horquilla.scale = Palet.MEDIA_ESCALA
	_horquilla.region_enabled = true
	_maquina.region_enabled = true
	add_child(_horquilla)
	super()
	_alex.visible = false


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


func _mira() -> Vector2:
	return Vector2(dir)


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


func _animar(delta: float) -> void:
	_girar_vista(delta)
	super(delta)


## El dibujo pasa por la diagonal en vez de saltar de un lado a otro.
func _girar_vista(delta: float) -> void:
	_vista = rotate_toward(_vista, Vector2(dir).angle(), VUELTA_VISTA * delta)


## El dibujo que más se parece, de los 8. Cambia un poco después de la mitad, para que no baile.
func _dibujar() -> void:
	if absf(angle_difference(_vista, _octavo * PI / 4)) > deg_to_rad(27):
		_octavo = posmod(roundi(_vista / (PI / 4)), 8)
	if absf(vel.dot(Vector2(dir.y, dir.x))) < 5.0:
		_polvo = 0.0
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
		tex = tipo.textura_arriba
		ancla = tipo.ancla_arriba
		cuerpo = Rect2(Vector2.ZERO, tex.get_size())
		if palet:
			cuerpo = cuerpo.grow_side(SIDE_TOP, -HORQUILLA_ARRIBA)
	elif mira.y > 0.5:
		tex = tipo.textura_abajo
		ancla = tipo.ancla_abajo
		cuerpo = Rect2(0, 0, tex.get_width(), HORQUILLA_ABAJO.position.y)
		trozo = HORQUILLA_ABAJO
	else:
		tex = tipo.textura_lado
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
	s.rotation = clampf(angle_difference(_octavo * PI / 4, _vista), -INCLINA, INCLINA)
	s.flip_h = refleja
	var x := trozo.position.x
	if refleja:
		x = tex.get_width() - trozo.end.x
		ancla.x = tex.get_width() * 0.5 - ancla.x
	s.offset = Vector2(x, trozo.position.y) - ancla * 2.0 + Vector2(_desvio.x, _desvio.y - sube) * 2.0
