extends "res://scripts/trayecto.gd"
## Solo en PRUEBAS: campo abierto con una carretera, conos y una patrulla, para tocar el
## camión. Sin tiempo, sin daños y sin multas. La patrulla persigue al que se le acerca.

const MAPA: Array[String] = [
	"..............",
	"..............",
	"..┌───┬───┐...",
	"..│...│...│...",
	"..│...│...│...",
	"..└───┴───┘...",
	"..............",
	"..............",
]
const PATRULLA := Vector2i(8, 2)
const PATRULLA_VE := 330.0  ## Px a los que empieza a perseguir
const ESLALON := Vector2i(4, 4)  ## Casilla de hierba donde están los conos

var persecucion: Persecucion

var _aparcada: Patrulla
var _espera := 0.0  # segundos hasta que vuelva la patrulla
var _mensaje := ""
var _queda := 0.0


func _preparar() -> void:
	mapa = Recorrido.new()
	mapa.mapa = PackedStringArray(MAPA)
	mapa.ruta = [Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 2), Vector2i(10, 2), Vector2i(10, 5), Vector2i(6, 5)]
	salida = Vector2i(3, 5)
	llegada = Vector2i(6, 5)
	cortes = []


func _con_plantas() -> bool:
	return false


func _ready() -> void:
	super()
	for k in _aviso_dado:
		_aviso_dado[k] = true
	_flecha.visible = false
	for i in 7:
		_poner_cono(Carretera.centro(ESLALON) + Vector2(0, (i - 3) * 190))
	persecucion = Persecucion.new(self)
	_interfaz.add_child(persecucion)
	persecucion.multa.connect(func(_doble: bool) -> void: _patrulla_acaba("TE HA PARADO. AQUÍ NO HAY MULTA"))
	persecucion.fuga.connect(_patrulla_acaba.bind("¡TE HAS ESCAPADO!"))
	_aparcar_patrulla()


func _trafico(_largo: float, _vuelta: bool) -> Array:
	return []


func _clave_ayuda() -> String:
	return "pista"


func _objetivo() -> Array[String]:
	return ["PISTA DE PRUEBA", "Conduce por donde quieras: no hay tiempo ni daños.\nHay conos en la hierba y una patrulla arriba a la derecha:\nsi te acercas, te persigue."]


func _ha_llegado() -> bool:
	return false


func _cuadro_pausa() -> Control:
	return Pausa.cuadro(self, _interfaz, _pausar)


func _aparcar_patrulla() -> void:
	_aparcada = Patrulla.new()
	_aparcada.position = Carretera.centro(PATRULLA) + Vector2(0, 130)
	_mundo.add_child(_aparcada)
	_aparcada._dibujo.mirar(PI)


func _patrulla_acaba(texto: String) -> void:
	_mensaje = texto
	_queda = 3.0
	_espera = 8.0


func _physics_process(delta: float) -> void:
	super(delta)
	if estado != Estado.CONDUCIENDO:
		return
	persecucion.tic(false, delta)
	if _aparcada:
		if _aparcada.position.distance_to(camion.position) < PATRULLA_VE:
			persecucion.dar_el_alto(_aparcada.position, PI)
			_aparcada.queue_free()
			_aparcada = null
	elif not persecucion.activa():
		_espera -= delta
		if _espera <= 0 and Carretera.centro(PATRULLA).distance_to(camion.position) > 1100:
			_aparcar_patrulla()


func _avisar(_gas: bool, delta: float) -> void:
	_queda -= delta
	_txt_aviso.text = _mensaje if _queda > 0 else persecucion.aviso
	_aviso.visible = _txt_aviso.text != ""


func _poner_flecha() -> void:
	pass
