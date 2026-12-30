class_name Toro
extends Traspaleta
## El toro, con Alex sentado. Lleva la carga en alto: el palet pasa por encima
## de los demás y se puede dejar sobre otro. El nivel es pantalla_1.gd.
## Este es el ágil, el caro: va hacia donde se pulsa, también de lado, y derrapa al girar
## lanzado. El barato, que cuesta más de manejar, es toro_barato.gd.

const PUNTAS := Vector2(40, 24)  ## Lo que ocupan las puntas de la horquilla vacía
const APARTARSE := 48  ## Px que se puede mover para poder girar

var puerta_abierta := false  ## La de la batería, mientras se cambia

var _dibujo: DibujoToro
var _polvo := 0.0  # px recorridos derrapando desde la última nube


func _ready() -> void:
	super()
	_maquina.visible = false
	_alex.visible = false
	_dibujo = DibujoToro.new(self)
	_animar(0.0)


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


func _ordenar() -> void:
	if _dibujo:
		_dibujo.colocar(_alzado, _desvio)


func _vuelta_carga() -> float:
	return INF


## La carga, donde se ven las púas.
func _punto_visto() -> Vector2:
	return position + tipo.punto_en(_dibujo.rumbo() if _dibujo else _vista)


func _dibujar() -> void:
	if _dibujo:
		_dibujo.mirar(_vista)
	if absf(vel.dot(Vector2(dir.y, dir.x))) < 5.0:
		_polvo = 0.0
