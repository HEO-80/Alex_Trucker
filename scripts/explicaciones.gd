class_name Explicaciones
extends RefCounted
## Los flejes se enseñan en el segundo pedido.
## Los cuatro carteles que enseñan a trabajar en el almacén, uno detrás de otro. Por cuál
## va se guarda en la partida. El nivel es pantalla_1.gd.

enum { MUELLE, COGER, RAMPA, FLEJES, ACABADAS }

const TEXTOS := [
	"Prepara el muelle: tapa los huecos con las placas.",
	"Coge un palet con %s.",
	"Sube por la rampa y mételo en el camión.",
	"Llévalo a los flejes y precíntalo. Si va suelto, se romperán cajas por el camino.",
]
const ENTRE_CARTELES := 0.5
const MINIMO := 1.2  ## Segundos a la vista, aunque se haga enseguida
const YA_HECHO := 4.0  ## Si al salir ya estaba hecho

var nivel: Node2D
var cartel: Cartel

var _boton: Button
var _espera := ENTRE_CARTELES
var _visto := 0.0
var _minimo := MINIMO
var _antes := 0  # palets precintados o cargados al abrir el cartel


func _init(p_nivel: Node2D) -> void:
	nivel = p_nivel


## Por cuál va, o -1 si ya no hay más.
func paso() -> int:
	var n := int(Guardado.leer("explicacion"))
	return -1 if nivel.descarga or nivel.cinta or n >= ACABADAS or (n == FLEJES and nivel.pedido < Ajustes.PEDIDO_FLEJES and not Probar.activa) else n


func tic(delta: float, interfaz: Control) -> void:
	if paso() < 0:
		return
	if cartel == null:
		_espera -= delta
		if _espera <= 0:
			_abrir(interfaz)
		return
	_visto += delta
	if _visto >= _minimo and _hecho():
		_pasar_a(paso() + 1)


func saltar() -> void:
	_pasar_a(ACABADAS)


func reiniciar() -> void:
	_pasar_a(MUELLE)


func _pasar_a(n: int) -> void:
	Guardado.escribir("explicacion", float(n))
	_espera = ENTRE_CARTELES
	if cartel:
		cartel.cerrar()
		cartel = null
	if paso() < 0 and _boton:
		_boton.queue_free()
		_boton = null


func _abrir(interfaz: Control) -> void:
	var texto: String = TEXTOS[paso()]
	if paso() == COGER:
		texto = texto % ("el toro" if nivel.con_toro else "la traspaleta")
	cartel = Cartel.new(texto)
	interfaz.add_child(cartel)
	interfaz.move_child(cartel, 0)
	# Sobre el camión aparcado a la izquierda, que no se usa
	cartel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cartel.offset_left = -478.0
	cartel.offset_right = cartel.offset_left + Cartel.TAM.x
	cartel.offset_top = 2
	cartel.offset_bottom = 2 + Cartel.TAM.y
	if _boton == null:
		_boton = Ui.boton("SALTAR", 118)
		_boton.add_theme_font_size_override("font_size", 28)
		_boton.focus_mode = Control.FOCUS_NONE
		_boton.pressed.connect(saltar)
		interfaz.add_child(_boton)
		interfaz.move_child(_boton, 0)
		_boton.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_boton.offset_left = -230
		_boton.offset_right = -112
		_boton.offset_top = 6
		_boton.offset_bottom = 102
	_visto = 0.0
	_antes = _cuenta()
	_minimo = YA_HECHO if _hecho() else MINIMO


## Para no pisar el botón al arrastrar el dedo.
func en_boton(pos: Vector2) -> bool:
	return _boton != null and _boton.get_global_rect().has_point(pos)


func ver_boton(si: bool) -> void:
	if _boton:
		_boton.visible = si


func _cuenta() -> int:
	return nivel.palets_cargados() if paso() == RAMPA else nivel.precintados()


func _hecho() -> bool:
	match paso():
		MUELLE:
			return nivel.huecos_sin_tapar().is_empty() or not nivel.quedan_placas()
		COGER:
			return nivel.traspaleta.palet != null and not nivel.traspaleta.palet.tipo.placa
		FLEJES:
			return _cuenta() > _antes or nivel.flejes == 0 or nivel.palets.all(func(p: Palet) -> bool: return p.precintado)
	return _cuenta() > _antes
