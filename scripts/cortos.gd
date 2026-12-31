class_name Cortos
## El minijuego corto que hay entre descargar un pedido y cargar el siguiente, para no estar
## siempre en el muelle. Van en el orden de Ajustes.CORTOS y ninguno se repite hasta que han salido
## todos. La primera ronda sale sola; en las demás se elige entre los que faltan. Si el pedido ya
## trae uno propio, cuenta como jugado. Policía, llamadas y piquetes son del camión y no cuentan.
## Se juega en corto.gd. "neveras" son dos partes: descargarlas y lanzarlas al almacén. Los trabajos
## del almacén (existencias.gd) ya no salen aquí: solo están en PRUEBAS.

## Los de cada pedido que ya son uno de estos
const DEL_PEDIDO := {"averia": "tuberia", "torre": "torre", "moto": "moto", "neveras": "neveras", "curling": "neveras"}
const ELEGIR := "elegir"

static var activo := false  ## Se está jugando uno: al acabar sigue el pedido y no va a RETOS
static var ganado := false


static func _del_pedido(n: int) -> String:
	return DEL_PEDIDO.get(Vueltas.juego(n), "")


static func _puede(cual: String, n: int) -> bool:
	return n > 1 and (cual != "estanterias" or Ajustes.corto_estanterias)


static func hechos() -> Array:
	return Guardado.leer("cortos_hechos")


## El último que se ha jugado antes de este pedido, corto o del pedido anterior.
static func _previo(n: int) -> String:
	var antes: Dictionary = Guardado.leer("corto")
	if _del_pedido(n - 1) != "":
		return _del_pedido(n - 1)
	var cual_antes: String = antes.get("cual", "")
	return antes.get("previo", "") if int(antes.get("pedido", 0)) == n or cual_antes == "" else cual_antes


## Los que faltan de esta ronda y se pueden jugar antes de este pedido. Los que traen él y los dos
## siguientes no están: ya van a salir solos. Tampoco el que se acaba de jugar.
static func faltan(n: int, siguientes := 2) -> Array:
	var no := hechos() + [_previo(n)]
	for i in siguientes + 1:
		no.append(_del_pedido(n + i))
	return Ajustes.CORTOS.filter(func(c: String) -> bool: return c not in no and _puede(c, n))


## Los que se enseñan para elegir.
static func para_elegir(n: int) -> Array:
	var lejos := faltan(n)
	return lejos if lejos else faltan(n, 1)


## Guardado cuando entre pedidos había trabajos del almacén, y sin empezar: se cambia por un minijuego.
static func _de_antes(c: Dictionary) -> bool:
	return not c.get("hecho", true) and c.get("paso", "") == "" and c.get("cual", "") not in Ajustes.CORTOS + [ELEGIR, ""]


## Decide el de este pedido, una sola vez. "": el propio pedido ya empieza con uno, o se acaba de
## jugar la moto, que va en lugar de una carga.
static func preparar(n: int) -> void:
	var antes: Dictionary = Guardado.leer("corto")
	if int(antes.get("pedido", 0)) == n and not _de_antes(antes):
		return
	var suyo := _del_pedido(n)
	var previo := _previo(n)
	if suyo != "":
		anotar(suyo)
	var cual := ""
	if n > 1 and Averia.toca(n, 0) != "tuberia" and suyo not in ["torre", "moto"] and _del_pedido(n - 1) != "moto":
		if para_elegir(n).is_empty():
			_otra_ronda(suyo)
		var quedan := para_elegir(n)
		cual = quedan[0] if int(Guardado.leer("cortos_ronda")) == 1 or quedan.size() == 1 else ELEGIR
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


## Se pasa al pedido sin jugarlo. No quita nada, y los trabajos del almacén los hace otro. Si aún no se había elegido, siguen faltando los mismos.
static func saltar(arbol: SceneTree) -> void:
	var c: Dictionary = Guardado.leer("corto")
	if c.cual != ELEGIR:
		anotar(c.cual)
	if c.cual in Existencias.TRABAJOS:
		Existencias.aplicar(c.cual, int(c.pedido))
	c.cual = ""
	ganado = false
	acabar(arbol)


static func cual() -> String:
	return Guardado.leer("corto").get("cual", "")


## Nunca ha salido: la primera vez se juega. Después se puede saltar.
static func primera_vez() -> bool:
	return int(Guardado.leer("cortos_ronda")) == 1 and cual() != ELEGIR and cual() not in hechos()


## Falta jugar el de este pedido.
static func toca() -> bool:
	return not Guardado.leer("corto").get("hecho", true)


## Hay que vaciar un camión antes de cargar.
static func con_camion(n: int) -> bool:
	return cual() == "camion" and int(Guardado.leer("corto").pedido) == n


## Las neveras ya están fuera del camión: ahora hay que lanzarlas. `rotas`: cómo ha quedado cada una.
static func a_lanzar(rotas: Array) -> void:
	Guardado.leer("corto").merge({"paso": "curling", "neveras": rotas}, true)
	ganado = false
	Guardado.guardar()


## Se están lanzando las neveras de este minijuego, no las del pedido.
static func lanzando() -> bool:
	return activo and cual() == "neveras" and Guardado.leer("corto").get("paso", "") == "curling"


## Los palets de la vuelta se han perdido por el camino: sigue el pedido.
static func perder(arbol: SceneTree) -> void:
	Guardado.leer("corto").cual = ""
	anotar("traer")
	ganado = false
	acabar(arbol)


## Al terminar, bien o mal, sigue el pedido. Al traer palets, después de aparcar hay que descargarlos.
static func acabar(arbol: SceneTree) -> void:
	var c: Dictionary = Guardado.leer("corto")
	if cual() == "traer" and c.get("paso", "") == "aparcar":
		c.paso = "descargar"
		ganado = false
		Guardado.guardar()
		arbol.change_scene_to_file("res://escenas/corto.tscn")
		return
	cerrar()
	Partida.continuar(arbol)


## Queda hecho y apuntado, con su premio, una sola vez.
static func cerrar() -> void:
	activo = false
	if Guardado.leer("corto").get("hecho", false):
		return
	Guardado.leer("corto").hecho = true
	if cual() != "":
		anotar(cual())
	if ganado:
		ganado = false
		Partida.apuntar("Trabajos entre pedidos", Ajustes.CORTO_EUROS)
	Guardado.guardar()


## Los botones del final, en los que también se juegan desde RETOS.
static func botones(otra: Callable, retos: Callable, arbol: SceneTree) -> Array:
	return [["SEGUIR", acabar.bind(arbol)] if activo else ["RETOS", retos], ["OTRA VEZ", otra]]
