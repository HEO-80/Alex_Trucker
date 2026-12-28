class_name Cortos
## El minijuego corto que hay entre descargar un pedido y cargar el siguiente, para no estar
## siempre en el muelle. Sale el que lleva más sin salir, y nunca dos iguales seguidos. Se evitan
## también el penúltimo y los que ya traen los dos pedidos siguientes. Policía, llamadas y piquetes son del camión y no
## cuentan. Se juega en corto.gd; "camion" es vaciar uno que llega, ya en el muelle.

const TODOS: Array[String] = ["tuberia", "camion", "bateria", "aparcar", "torre", "moto"]
## Los de cada pedido que ya son uno de estos
const DEL_PEDIDO := {"averia": "tuberia", "muelle": "camion", "aparcar": "aparcar", "torre": "torre", "moto": "moto"}
const RECUERDA := 12

static var activo := false  ## Se está jugando uno: al acabar sigue el pedido y no va a RETOS
static var ganado := false


static func _del_pedido(n: int) -> String:
	return DEL_PEDIDO.get(Vueltas.juego(n), "")


## Los que se pueden jugar antes de este pedido. Cada uno se estrena en su pedido.
static func _puede(cual: String, n: int) -> bool:
	match cual:
		"tuberia":
			return Guardado.leer("averia_jugada")
		"camion":
			return n >= Ajustes.PEDIDO_VACIAR and not Pedido.sin_flejes(n)
		"bateria":
			return Partida.tiene("toro")
	return Guardado.leer(cual + "_jugada")


## Decide el de este pedido, una sola vez. "": el propio pedido ya empieza con uno.
static func preparar(n: int) -> void:
	if int(Guardado.leer("corto").get("pedido", 0)) == n:
		return
	var suyo := _del_pedido(n)
	var cual := ""
	if n > 1 and not (suyo in ["torre", "moto"] or Averia.toca(n, 0) == "tuberia"):
		cual = _elegir(n, suyo)
	Guardado.escribir("corto", {"pedido": float(n), "cual": cual, "hecho": cual in ["", "camion"]}, false)
	for c: String in [cual, suyo]:
		if c != "":
			anotar(c)
	Guardado.guardar()


static func _elegir(n: int, suyo: String) -> String:
	var antes: Array = Guardado.leer("cortos")
	var pueden := TODOS.filter(func(c: String) -> bool: return _puede(c, n) and c != suyo and c not in antes.slice(-1))
	# Si hay pocos para elegir, se perdona primero lo del pedido que viene
	for vetados: Array in [antes.slice(-2) + [_del_pedido(n + 1), _del_pedido(n + 2)], antes.slice(-2) + [_del_pedido(n + 1)], antes.slice(-2), []]:
		var quedan := pueden.filter(func(c: String) -> bool: return c not in vetados)
		if quedan.is_empty():
			continue
		if "bateria" in quedan and Bateria.avisa():
			return "bateria"
		var mejor: String = quedan[0]
		for c: String in quedan:
			if antes.rfind(c) < antes.rfind(mejor):
				mejor = c
		return mejor
	return ""


static func anotar(cual: String) -> void:
	Guardado.escribir("cortos", (Guardado.leer("cortos") + [cual]).slice(-RECUERDA), false)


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
	if ganado:
		ganado = false
		Partida.apuntar("Trabajos entre pedidos", Ajustes.CORTO_EUROS)
	Guardado.guardar()
	Partida.continuar(arbol)


## Los botones del final, en los que también se juegan desde RETOS.
static func botones(otra: Callable, retos: Callable, arbol: SceneTree) -> Array:
	return [["OTRA VEZ", otra], ["SEGUIR", acabar.bind(arbol)] if activo else ["RETOS", retos]]
