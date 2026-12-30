class_name Electrica
extends Traspaleta
## La traspaleta eléctrica: Alex va andando, a la velocidad de la normal, pero acelera, frena y gira
## mejor y sube la carga para dejarla encima de otra, hasta Ajustes.ALTURA_ELECTRICA. Lleva su propia
## batería, que solo se carga dejándola en su plaza de la sala de máquinas.

## Punto de cada imagen de la horquilla que va sobre el centro de la máquina, en px de juego
const ANCLAS := {"lado": Vector2(-11, 28), "arriba": Vector2(21.5, 66), "abajo": Vector2(21, 14),
	"diagonal_abajo": Vector2(1, 41), "diagonal_arriba": Vector2(-9, 40)}

var _horquilla := Sprite2D.new()


# --- La batería ---------------------------------------------------------------

static func queda() -> float:
	return Guardado.leer("electrica")


static func avisa() -> bool:
	return queda() <= Ajustes.BATERIA_AVISO


static func gastar(delta: float) -> void:
	Guardado.escribir("electrica", maxf(0.0, queda() - delta / Ajustes.ELECTRICA_DURA), false)


static func cargar(delta: float) -> void:
	Guardado.escribir("electrica", minf(1.0, queda() + delta / Ajustes.ELECTRICA_CARGA), false)


## Al llegar a otro pedido: si se dejó en su plaza, está cargada.
static func empezar() -> void:
	if Guardado.leer("electrica_enchufada"):
		Guardado.escribir("electrica", 1.0, false)


# --- La máquina ---------------------------------------------------------------

func _ready() -> void:
	_horquilla.centered = false
	_horquilla.scale = Palet.MEDIA_ESCALA
	add_child(_horquilla)
	super()


func _giro_propio() -> float:
	return Ajustes.GIRO_ELECTRICA


## El palet va en alto: no le estorban los demás palets, pero sí las paredes.
func _cabe_en(pos: Vector2, d: Vector2i) -> bool:
	if not _huellas(pos, d).all(func(r: Rect2) -> bool: return nivel.cabe(r, _ignorados)):
		return false
	if palet == null:
		return true
	var centro := pos + tipo.punto_palet(d)
	var h := Palet.HUELLA * float(nivel.escala_en(centro))
	return nivel.cabe_en_alto(Rect2(centro - h / 2, h))


## Los baches los pisan las ruedas, no la carga.
func _punto_apoyo() -> Vector2:
	return position


func _altura_horquilla() -> float:
	return nivel.altura_en(punto_horquilla()) + ALZADO if palet else nivel.altura_para_coger(punto_horquilla())


func _velocidad_horquilla() -> float:
	return 120.0


func _piezas() -> Array[Sprite2D]:
	return [_maquina, _horquilla]


func _dibujar_mas(vista: String, refleja: bool) -> void:
	_horquilla.texture = load("res://assets/sprites/electrica_%s_horquilla.png" % vista)
	_horquilla.flip_h = refleja
	var ancla: Vector2 = ANCLAS[vista]
	if refleja:
		ancla.x = _horquilla.texture.get_width() * 0.5 - ancla.x
	_horquilla.offset = -(ancla + Vector2(0, _alzado)) * 2.0
	_horquilla.position = _desvio
	_horquilla.rotation = _giro
	# De espaldas, la máquina la tapa
	move_child(_horquilla, 0 if vista.ends_with("arriba") else get_child_count() - 1)
