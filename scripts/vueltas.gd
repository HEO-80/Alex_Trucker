class_name Vueltas
## Qué minijuego toca en cada pedido. Ninguno se repite hasta que han salido todos: la
## primera vuelta va en el orden de Ajustes.PRIMERA_VUELTA y las siguientes, barajadas.
## Se calcula con una semilla de la partida, así cada pedido da siempre lo mismo.

## Neveras, carretera helada y curling van siempre juntos y en este orden
const SEGUIDOS: Array[String] = ["neveras", "helada", "curling"]

static var _hechas := {}  # las vueltas ya barajadas


## Los de la primera vuelta. En una partida de antes, los que le faltaban por jugar.
static func _primera() -> Array:
	if Guardado.leer("primera_hecha"):
		return []
	var suyos: Array = Guardado.leer("juegos")
	return suyos if suyos else Ajustes.PRIMERA_VUELTA


static func _desde() -> int:
	return int(Guardado.leer("juegos_desde"))


## El último pedido de la primera vuelta: al acabarlo se puede comprar el almacén.
static func ultimo() -> int:
	return _desde() + _primera().size() - 1


## 0 en la primera.
static func vuelta(n: int) -> int:
	if n <= ultimo():
		return 0
	@warning_ignore("integer_division")
	return 1 + (n - ultimo() - 1) / Ajustes.PRIMERA_VUELTA.size()


## Lo difícil que es, de 0 a 3: sube en cada vuelta y ahí se queda.
static func grado(n: int) -> int:
	return mini(vuelta(n), Ajustes.VUELTA_TOPE)


static func juego(n: int) -> String:
	if n < _desde():
		return ""
	var v := vuelta(n)
	if v == 0:
		return _primera()[n - _desde()]
	return _barajada(v)[(n - ultimo() - 1) % Ajustes.PRIMERA_VUELTA.size()]


## La vuelta `v`, desde la 1. Nunca empieza por el último de la anterior.
static func _barajada(v: int) -> Array:
	var antes := _primera()
	for i in range(1, v + 1):
		var ultimo_juego: String = antes[-1] if antes else ""
		var clave := "%d %d %s" % [Guardado.leer("juegos_semilla"), i, ultimo_juego]
		if not _hechas.has(clave):
			_hechas[clave] = _barajar(int(Guardado.leer("juegos_semilla")) * 100 + i, ultimo_juego)
		antes = _hechas[clave]
	return antes


static func _barajar(semilla: int, ultimo_juego: String) -> Array:
	var d := RandomNumberGenerator.new()
	d.seed = semilla
	var grupos: Array = [SEGUIDOS]
	for j in Ajustes.PRIMERA_VUELTA_10:  # siempre desde la misma lista: si no, las partidas empezadas cambiarían de orden
		if j not in SEGUIDOS:
			grupos.append([j])
	Pedido._barajar(grupos, d)
	if grupos[0][0] == ultimo_juego:
		grupos.insert(d.randi_range(2, grupos.size()), grupos[0])
		grupos.pop_front()
	var lista := []
	for g: Array in grupos:
		lista.append_array(g)
	return lista


# --- Lo que se enseña --------------------------------------------------------

## El pedido para el que se compra: después de cobrar, el que viene; a medias de uno, el siguiente.
static func proximo() -> int:
	return int(Guardado.leer("pedido")) + int(not Partida.a_la_tienda)


## Los productos que se notan en él.
static func ayudan(n: int) -> Array:
	return Ajustes.JUEGOS.get(juego(n), {}).get("ayudan", [])


static func consejo() -> String:
	var n := proximo()
	var j: Dictionary = Ajustes.JUEGOS.get(juego(n), {})
	if j.is_empty():
		return ""
	var nombres: Array = ayudan(n).map(func(id: String) -> String: return Producto.uno(id).nombre.to_lower())
	var que: String = j.nombre.replace("del jefe", "del cliente") if Partida.propio() else j.nombre
	if nombres.is_empty():
		return "Próximo pedido: %s." % que
	var todos: String = nombres[0] if nombres.size() == 1 else ", ".join(nombres.slice(0, -1)) + " y " + nombres[-1]
	return "Próximo pedido: %s. Te %s: %s" % [que, "ayuda" if nombres.size() == 1 else "ayudan", todos]


# --- Partidas de antes -------------------------------------------------------

## Una partida con los 14 pedidos de antes sigue con los juegos que le faltan. Si estaba a
## medias de uno, lo acaba primero.
static func convertir(p: Dictionary) -> void:
	var n := int(p.get("pedido", 1))
	p["juegos_semilla"] = float(randi() % 1000000)
	p["torre_ofrecida"] = 0.0  # antes contaba veces y ahora guarda el pedido
	if n <= 1:
		return
	const ANTES := {4: "muelle", 6: "cambio", 8: "contrarreloj", 9: "rivales", 12: "neveras", 13: "helada", 14: "curling"}
	var jugados := ["almacen"]
	for i: int in ANTES:
		if i < n:
			jugados.append(ANTES[i])
	for j: Array in [["aparcar", "aparcar_jugada"], ["averia", "averia_jugada"], ["moto", "moto_jugada"], ["torre", "torre_jugada"]]:
		if p.get(j[1]) == true:
			jugados.append(j[0])
	var faltan: Array = Ajustes.PRIMERA_VUELTA.filter(func(j: String) -> bool: return j not in jugados)
	if p.get("fase") in ["viaje", "descarga"]:
		var ahora: String = ANTES.get(n, "almacen")
		var van: Array = SEGUIDOS.slice(SEGUIDOS.find(ahora)) if ahora in SEGUIDOS else [ahora]
		faltan = van + faltan.filter(func(j: String) -> bool: return j not in van)
		p["viaje"] = {}  # el camino es otro: el viaje empieza otra vez, con la misma carga
	p["juegos"] = faltan
	p["juegos_desde"] = float(n)
	p["primera_hecha"] = faltan.is_empty()
