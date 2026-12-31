class_name Explicaciones
extends RefCounted
## Los flejes se enseñan en el segundo pedido.
## Las cuatro frases que enseñan a trabajar en el almacén, una detrás de otra. Salen una sola vez,
## en la barra de abajo para no tapar los camiones, y después se leen con el botón "!".
## Por cuál va se guarda en la partida. El nivel es pantalla_1.gd.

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
var texto := ""  ## La que toca ahora. Vacío: ninguna

var _espera := ENTRE_CARTELES
var _visto := 0.0
var _minimo := MINIMO
var _antes := 0  # palets precintados o cargados al abrir el cartel


func _init(p_nivel: Node2D) -> void:
	nivel = p_nivel
	if nivel.pedido > Ajustes.PEDIDO_FLEJES and not Probar.activa and Guardado.leer("explicacion") < ACABADAS:
		Guardado.escribir("explicacion", float(ACABADAS), false)  # ya sabe trabajar: a medias, pararía el reloj


## Por cuál va, o -1 si ya no hay más.
func paso() -> int:
	var n := int(Guardado.leer("explicacion"))
	return -1 if nivel.descarga or nivel.cinta or n >= ACABADAS or (n == FLEJES and nivel.pedido < Ajustes.PEDIDO_FLEJES and not Probar.activa) else n


func tic(delta: float) -> void:
	if paso() < 0 or nivel.por_estrenar():
		return
	if texto == "":
		_espera -= delta
		if _espera <= 0:
			_abrir()
		return
	_visto += delta
	if _visto >= _minimo and _hecho():
		_pasar_a(paso() + 1)


func saltar() -> void:
	_pasar_a(ACABADAS)


func _pasar_a(n: int) -> void:
	Guardado.escribir("explicacion", float(n))
	_espera = ENTRE_CARTELES
	if texto != "":
		Sonido.sonar("puntos", -6)
	texto = ""


func _abrir() -> void:
	texto = _frase(paso())
	_visto = 0.0
	_antes = _cuenta()
	_minimo = YA_HECHO if _hecho() else MINIMO


func _frase(n: int) -> String:
	return TEXTOS[n] % ("el toro" if nivel.con_toro else ("la traspaleta eléctrica" if nivel.maquina == "electrica" else "la traspaleta")) if n == COGER else TEXTOS[n]


## Las que ya han salido y la de ahora, para leerlas con el botón "!".
func vistas() -> Array[String]:
	var r: Array[String] = []
	for n in mini(int(Guardado.leer("explicacion")) + int(texto != ""), ACABADAS):
		if n != FLEJES or nivel.pedido >= Ajustes.PEDIDO_FLEJES or Probar.activa:
			r.append(_frase(n))
	return r


func _cuenta() -> int:
	return nivel.palets_cargados() if paso() == RAMPA else nivel.precintados()


## Ya ha cogido o cargado algún palet.
func _ya_coge() -> bool:
	return (nivel.traspaleta.palet != null and not nivel.traspaleta.palet.tipo.placa) or nivel.palets_cargados() > 0


func _hecho() -> bool:
	match paso():
		MUELLE:
			return nivel.huecos_sin_tapar().is_empty() or not nivel.quedan_placas() or _ya_coge()  # tapar es opcional
		COGER:
			return _ya_coge()
		FLEJES:
			return _cuenta() > _antes or nivel.flejes == 0 or nivel.palets.all(func(p: Palet) -> bool: return p.precintado)
	return _cuenta() > _antes
