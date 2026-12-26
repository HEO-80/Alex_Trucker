class_name Toro
extends Traspaleta
## El toro, con Alex sentado. Lleva la carga en alto: el palet pasa por encima
## de los demás y se puede dejar sobre otro. El nivel es pantalla_1.gd.

## Trozos de las imágenes, para que la horquilla suba y baje aparte
const HORQUILLA_LADO := Rect2(243, 98, 137, 150)
const HORQUILLA_ABAJO := Rect2(0, 307, 166, 90)
const HORQUILLA_ARRIBA := 40.0  # con palet, las puntas quedan debajo de él
const APARTARSE := 48  ## Px que se puede mover para poder girar

var _horquilla := Sprite2D.new()


func _ready() -> void:
	_horquilla.centered = false
	_horquilla.scale = Palet.MEDIA_ESCALA
	_horquilla.region_enabled = true
	_maquina.region_enabled = true
	super()
	add_child(_horquilla)
	_alex.visible = false


func _huellas(pos: Vector2, d: Vector2i) -> Array[Rect2]:
	var r := tipo.cuerpo(d)
	r.position += pos
	return [r]


## El palet va en alto: no le estorban los palets, pero sí las paredes y el resto.
func _cabe_en(pos: Vector2, d: Vector2i) -> bool:
	if not nivel.cabe(_huellas(pos, d)[0], _ignorados):
		return false
	var centro := pos + tipo.punto_palet(d)
	var h := Palet.HUELLA * float(nivel.escala_en(centro))
	return palet == null or nivel.cabe_en_alto(Rect2(centro - h / 2, h))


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


func _dibujar() -> void:
	var refleja := dir.x < 0
	var tex := tipo.textura_lado
	var ancla := tipo.ancla_lado
	var cuerpo := Rect2(0, 0, HORQUILLA_LADO.position.x, tex.get_height())
	var trozo := HORQUILLA_LADO
	if dir.y < 0:
		tex = tipo.textura_arriba
		ancla = tipo.ancla_arriba
		cuerpo = Rect2(Vector2.ZERO, tex.get_size())
		if palet:
			cuerpo = cuerpo.grow_side(SIDE_TOP, -HORQUILLA_ARRIBA)
	elif dir.y > 0:
		tex = tipo.textura_abajo
		ancla = tipo.ancla_abajo
		cuerpo = Rect2(0, 0, tex.get_width(), HORQUILLA_ABAJO.position.y)
		trozo = HORQUILLA_ABAJO
	_horquilla.visible = dir.y >= 0
	_colocar(_maquina, tex, cuerpo, ancla, refleja, 0.0)
	_colocar(_horquilla, tex, trozo, ancla, refleja, _alzado)


func _colocar(s: Sprite2D, tex: Texture2D, trozo: Rect2, ancla: Vector2, refleja: bool, sube: float) -> void:
	s.texture = tex
	s.region_rect = trozo
	s.flip_h = refleja
	var x := trozo.position.x
	if refleja:
		x = tex.get_width() - trozo.end.x
		ancla.x = tex.get_width() * 0.5 - ancla.x
	s.offset = Vector2(x, trozo.position.y) - ancla * 2.0 + Vector2(_desvio.x, _desvio.y - sube) * 2.0
