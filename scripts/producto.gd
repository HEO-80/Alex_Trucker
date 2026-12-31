class_name Producto
extends Resource
## Un producto de la tienda. Los datos están en datos/productos/, en su orden.

@export var id: StringName
@export var nombre := ""
@export var precio := 0  ## Euros del juego
@export var precios: Array[int] = []  ## Las piezas del camión: lo que cuesta cada nivel
@export var descripcion := ""  ## Para qué sirve
@export var foto: Texture2D
## Solo si ya hace algo en el juego. Si no, sale con candado y "Próximamente".
@export var disponible := false
@export var consumible := false  ## Material: un paquete por camión
@export_range(0, 2) var pagina := 0  ## 0: almacén. 1: crecer o más cosas. 2: camión
## En qué parte del juego se vende. RETIRADO: no sale en la tienda
@export_enum("Retirado:-1", "Siempre:0", "Empleado:1", "Por tu cuenta:2") var parte := 0
@export var pide_sin_deuda := false  ## El almacén: con él se deja al jefe
@export var de_alex := false  ## Es suyo: no lo pierde al dejar al jefe
@export var de_serie := false  ## Alex lo tiene desde el principio


const CARPETA := "res://datos/productos/"

static var _todos: Array[Producto] = []


## Los que se enseñan ahora, según trabaje para el jefe o por su cuenta.
static func en_venta() -> Array[Producto]:
	if _todos.is_empty():
		for archivo in ResourceLoader.list_directory(CARPETA):
			_todos.append(load(CARPETA + archivo))
	var ahora := 2 if Partida.propio() else 1
	return _todos.filter(func(p: Producto) -> bool: return p.parte == 0 or p.parte == ahora)


static func uno(p_id: String) -> Producto:
	en_venta()
	for p in _todos:
		if p.id == p_id:
			return p
	return null


static func es_de_alex(p_id: String) -> bool:
	en_venta()
	return _todos.any(func(p: Producto) -> bool: return p.id == p_id and p.de_alex)


## La frase de la ficha, con lo que se cobra de más por tenerlo.
func explica() -> String:
	var mas: float = Ajustes.MEJORAS.get(String(id), 0.0)
	return descripcion + (" Cobras un %d%% más%s." % [roundi(mas * 100), " por nivel" if precios else ""] if mas > 0 else "")


## Los pedidos que le quedan a una caja comprada.
func usos() -> int:
	return int(Guardado.leer("cajas_usos").get(String(id), 0))


## Los niveles pagados de una pieza, montados o no.
func nivel() -> int:
	return Guardado.leer("compras").count(String(id)) + Guardado.leer("por_montar").count(String(id))


func precio_normal() -> int:
	if id == &"herramientas" and String(id) in Guardado.leer("compras"):
		return Ajustes.EUROS_CEMENTO  # ya las tiene: solo falta material
	return precio if precios.is_empty() else precios[mini(nivel(), precios.size() - 1)]


## El precio con la oferta que haya.
func cuesta() -> float:
	var oferta := Llamadas.oferta()
	var normal := precio_normal()
	if oferta == "fleje" and id == &"fleje":
		return roundf(normal * (1.0 - Ajustes.DESCUENTO_FLEJE))
	return roundf(normal * (1.0 - Ajustes.DESCUENTO_TIENDA)) if oferta == "tienda" else float(normal)


func comprado() -> bool:
	if id == &"herramientas" and String(id) in Guardado.leer("compras"):
		return Guardado.leer("arreglos") > 0
	if precios:
		return nivel() >= precios.size()
	if consumible:
		return String(id) in Guardado.leer("material_comprado")
	return de_serie or por_montar() or String(id) in Guardado.leer("compras")


## Pagado, pero todavía sin montar: el camión y el toro están en el almacén.
func por_montar() -> bool:
	return String(id) in Guardado.leer("por_montar")


## Cuándo empieza a funcionar, si no es al momento.
func cuando() -> String:
	if String(id) in Ajustes.SE_MONTA:
		return "\nSe monta al volver al almacén."
	if consumible:
		return "\nSolo para este camión: lo que sobre no se guarda."
	return "\nVale desde el siguiente pedido." if Pedido.CAJAS.has(String(id)) else ""


## Por qué no se puede comprar ahora. Vacío si se puede.
func motivo() -> String:
	if not disponible:
		return "Próximamente"
	if id == &"toro" and Producto.uno("toro_agil").comprado():
		return "Ya tienes el ágil"
	if consumible and (Guardado.leer("fase") != "carga" or Pedido.sin_flejes(int(Guardado.leer("pedido")))):
		return "Solo al cargar palets"
	if id in [&"retractiladora", &"film"] and not Partida.film_abierto():
		return "Se abre en el pedido %d" % Ajustes.PEDIDO_FILM
	if pide_sin_deuda and Guardado.leer("pedido") <= Vueltas.ultimo():
		return "Acaba el pedido %d" % Vueltas.ultimo()
	if pide_sin_deuda and Guardado.leer("deuda") > 0:
		return "Paga antes la deuda"
	if pide_sin_deuda and not Partida.a_la_tienda:
		return "Termina antes el pedido"
	var falta: float = cuesta() - Guardado.leer("dinero")
	return "Te faltan " + Ui.euros(falta) if falta > 0 else ""


## Devuelve false si no se puede o no llega el dinero.
func comprar() -> bool:
	if comprado() or motivo() != "":
		return false
	Guardado.sumar("dinero", -cuesta())
	if Llamadas.oferta() == "tienda":
		Guardado.escribir("oferta", "", false)  # era para una sola compra
	if pide_sin_deuda:
		Partida.montar_almacen("pequeno")
	elif consumible:
		Guardado.leer("material_comprado").append(String(id))
	else:
		if id == &"herramientas":
			Guardado.escribir("arreglos", float(Ajustes.ARREGLOS), false)
			if String(id) in Guardado.leer("compras"):
				Guardado.guardar()
				return true
		if Ajustes.CAJAS_USOS.has(String(id)):
			Guardado.leer("cajas_usos")[String(id)] = float(Ajustes.CAJAS_USOS[String(id)])
		Guardado.leer("por_montar" if String(id) in Ajustes.SE_MONTA else "compras").append(String(id))
	Guardado.guardar()
	return true
