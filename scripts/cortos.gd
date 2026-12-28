class_name Cortos
## El minijuego corto que hay entre descargar un pedido y cargar el siguiente, para no estar
## siempre en el muelle. Van en el orden de Ajustes.CORTOS y ninguno se repite hasta que han salido
## todos. La primera ronda sale sola; en las demás se elige entre los que faltan. Si el pedido ya
## trae uno propio, cuenta como jugado. Policía, llamadas y piquetes son del camión y no cuentan.
## Se juega en corto.gd; "camion" es vaciar uno que llega, ya en el muelle.

## Los de cada pedido que ya son uno de estos
const DEL_PEDIDO := {"averia": "tuberia", "muelle": "camion", "aparcar": "aparcar", "torre": "torre", "moto": "moto"}
const ELEGIR := "elegir"

static var activo := false  ## Se está jugando uno: al acabar sigue el pedido y no va a RETOS
static var ganado := false


static func _del_pedido(n: int) -> String:
	return DEL_PEDIDO.get(Vueltas.juego(n), "")


static func _puede(cual: String, n: int) -> bool:
	match cual:
		"camion":
			return n >= Ajustes.PEDIDO_VACIAR and not Pedido.sin_flejes(n)
		"bateria":
			return Partida.tiene("toro")
		"estanterias":
			return Ajustes.corto_estanterias
	return true


static func hechos() -> Array:
	return Guardado.leer("cortos_hechos")


## El último que se ha jugado antes de este pedido, corto o del pedido anterior.
static func _previo(n: int) -> String:
	var antes: Dictionary = Guardado.leer("corto")
	if _del_pedido(n - 1) != "":
		return _del_pedido(n - 1)
	return antes.get("previo", "") if int(antes.get("pedido", 0)) == n else antes.get("cual", "")


## Los que faltan de esta ronda y se pueden jugar antes de este pedido. Los que traen él y los dos
## siguientes no están: ya van a salir solos. Tampoco el que se acaba de jugar.
static func faltan(n: int, siguientes := 2) -> Array:
	var no := hechos() + [_previo(n)]
	for i in siguientes + 1:
		no.append(_del_pedido(n + i))
	return Ajustes.CORTOS.filter(func(c: String) -> bool: return _puede(c, n) and c not in no)


## Los que se enseñan para elegir.
static func para_elegir(n: int) -> Array:
	for siguientes: int in [2, 1, 0]:
		if faltan(n, siguientes):
			return faltan(n, siguientes)
	return []


## Decide el de este pedido, una sola vez. "": el propio pedido ya empieza con uno.
static func preparar(n: int) -> void:
	if int(Guardado.leer("corto").get("pedido", 0)) == n:
		return
	var suyo := _del_pedido(n)
	var previo := _previo(n)
	if suyo != "":
		anotar(suyo)
	var cual := ""
	if n > 1 and not (suyo in ["torre", "moto"] or Averia.toca(n, 0) == "tuberia"):
		if faltan(n, 1).is_empty():  # no queda ninguno, o solo el que ya trae el pedido que viene
			_otra_ronda(suyo)
		var quedan := para_elegir(n)
		if quedan:
			cual = quedan[0] if int(Guardado.leer("cortos_ronda")) == 1 else ELEGIR
	Guardado.escribir("corto", {"pedido": float(n), "cual": cual, "hecho": cual == "", "previo": previo}, false)
	Guardado.guardar()


## Vuelven a estar todos, menos el que se acaba de jugar.
static func _otra_ronda(suyo: String) -> void:
	Guardado.sumar("cortos_ronda", 1)
	Guardado.escribir("cortos_hechos", [suyo] if suyo != "" else [], false)


## Ha salido, se juegue bien, mal o se salte. En una ronda acabada, empieza otra.
static func anotar(cual: String) -> void:
	if cual in hechos():
		# Lo trae un pedido y ya había salido en esta ronda: no cuenta dos veces
		return
	Guardado.escribir("cortos_hechos", hechos() + [cual], false)


## En las rondas en las que se elige, el elegido.
static func elegir(cual_: String) -> void:
	Guardado.leer("corto").cual = cual_
	Guardado.guardar()


## Se pasa al pedido sin jugarlo. No quita nada. Si aún no se había elegido, siguen faltando los mismos.
static func saltar(arbol: SceneTree) -> void:
	var c: Dictionary = Guardado.leer("corto")
	if c.cual != ELEGIR:
		anotar(c.cual)
	c.cual = ""
	ganado = false
	acabar(arbol)


static func cual() -> String:
	return Guardado.leer("corto").get("cual", "")


## Falta jugar el de este pedido.
static func toca() -> bool:
	return not Guardado.leer("corto").get("hecho", true)


## Hay que vaciar un camión antes de cargar.
static func con_camion(n: int) -> bool:
	return cual() == "camion" and int(Guardado.leer("corto").pedido) == n


## Al terminar, bien o mal, sigue el pedido.
static func acabar(arbol: SceneTree) -> void:
	activo = false
	Guardado.leer("corto").hecho = true
	if cual() != "":
		anotar(cual())
	if ganado:
		ganado = false
		Partida.apuntar("Trabajos entre pedidos", Ajustes.CORTO_EUROS)
	Guardado.guardar()
	Partida.continuar(arbol)


## Los botones del final, en los que también se juegan desde RETOS.
static func botones(otra: Callable, retos: Callable, arbol: SceneTree) -> Array:
	return [["OTRA VEZ", otra], ["SEGUIR", acabar.bind(arbol)] if activo else ["RETOS", retos]]
