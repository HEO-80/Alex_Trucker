extends Node
## Pruebas automáticas de lo que más se rompe: guardado, dinero, apilar y cobro.
## godot --headless --path . res://pruebas/pruebas.tscn
## Sale con código 1 si algo falla. Usa su propio archivo: no toca la partida del jugador.

const RUTA := "user://pruebas_auto.json"

var _grupo := ""
var _bien := 0
var _mal := 0


func _ready() -> void:
	await get_tree().process_frame
	var de_verdad := Guardado.ruta
	Guardado.ruta = RUTA
	for g: Array in [["GUARDADO", _guardado], ["DINERO", _dinero], ["COBRO", _cobro], ["PEDIDOS", _pedidos], ["VIAJE", _carga_viaje]]:
		_grupo = g[0]
		_nueva()
		g[1].call()
	_grupo = "APILAR"
	await _apilar()
	_limpiar()
	Guardado.ruta = de_verdad
	print("\n%d bien, %d mal" % [_bien, _mal])
	get_tree().quit(1 if _mal else 0)


func _es(que: String, hay: Variant, tiene_que_ser: Variant) -> void:
	var igual: bool = is_equal_approx(hay, tiene_que_ser) if (hay is float or hay is int) and (tiene_que_ser is float or tiene_que_ser is int) else hay == tiene_que_ser
	if igual:
		_bien += 1
	else:
		_mal += 1
		print("MAL  %s: %s. Hay %s y tiene que ser %s" % [_grupo, que, hay, tiene_que_ser])


func _limpiar() -> void:
	for f in [RUTA, RUTA + ".tmp", RUTA + ".rota"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _nueva() -> void:
	_limpiar()
	Guardado.cargar()
	Guardado.nueva_partida("PRUEBA")
	Ayuda.automatica = false


func _en_disco(contenido: String) -> void:
	_limpiar()
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string(contenido)
	f.close()
	Guardado.cargar()


# --- Guardado ----------------------------------------------------------------

func _guardado() -> void:
	Guardado.escribir("dinero", 321.0)
	Guardado.escribir("compras", ["toro"])
	Guardado.escribir("volumen_musica", 0.3)
	Guardado.escribir("viaje", {"tiempo": 12.5, "coches": [[1, 200.0, 90.0]]})
	Guardado.cargar()
	_es("el dinero sigue al volver", Guardado.leer("dinero"), 321.0)
	_es("las compras siguen", Guardado.leer("compras"), ["toro"])
	_es("el volumen sigue", Guardado.leer("volumen_musica"), 0.3)
	_es("el viaje a medias sigue", Guardado.leer("viaje").tiempo, 12.5)
	Guardado.nueva_partida("OTRA")
	_es("otra partida empieza de cero", Guardado.leer("dinero"), 0.0)
	Guardado.elegir(0)
	_es("la primera no se ha tocado", Guardado.leer("dinero"), 321.0)
	_es("ni los datos por defecto", Guardado.POR_DEFECTO.compras, [])

	_en_disco('{"version": 2, "datos": {"deuda": 4000.0, "puntos": 10.0, "volumen_musica": 0.5}}')
	_es("versión 2: conserva la deuda", Guardado.leer("deuda"), 4000.0)
	_es("versión 2: empieza cargando", Guardado.leer("fase"), "carga")
	_es("versión 2: conserva los ajustes", Guardado.leer("volumen_musica"), 0.5)
	_en_disco('{"version": 3, "actual": 0, "partidas": [{"fase": "viaje", "carga": [["estandar", 0, 0, 0]]}]}')
	_es("versión 3: la carga cuenta como precintada", Guardado.leer("carga")[0].slice(4), [true, 0])
	_es("versión 3: lo nuevo, por defecto", Guardado.leer("corazones"), float(Ajustes.CORAZONES))
	_en_disco('{"version": 4, "actual": 0, "partidas": [{"dinero": "mucho", "deuda": 70.0}]}')
	_es("un dato de otro tipo se descarta", Guardado.leer("dinero"), 0.0)
	_es("y los demás se quedan", Guardado.leer("deuda"), 70.0)
	_en_disco('{"version": 4, "act')
	_es("un archivo roto no impide jugar", Guardado.leer("dinero"), 0.0)
	_es("y se aparta sin borrarlo", FileAccess.file_exists(RUTA + ".rota"), true)
	_en_disco('{"version": 99, "actual": 0, "partidas": [{"dinero": 5.0}]}')
	Guardado.escribir("dinero", 9.0)
	Guardado.cargar()
	_es("una partida de un juego más nuevo no se pisa", Guardado.leer("dinero"), 5.0)


# --- Dinero ------------------------------------------------------------------

func _dinero() -> void:
	Guardado.escribir("dinero", 100.0)
	Guardado.escribir("deuda", 500.0)
	Partida.multar(30.0)
	_es("una multa sale del bolsillo", [Guardado.leer("dinero"), Guardado.leer("deuda")], [70.0, 500.0])
	Partida.multar(100.0)
	_es("lo que falta sube la deuda", [Guardado.leer("dinero"), Guardado.leer("deuda")], [0.0, 530.0])
	Guardado.escribir("dinero", 10.0)
	Partida.gastar(25.0, "Fiesta")
	_es("un gasto deja el dinero a cero, no en negativo", Guardado.leer("dinero"), 0.0)
	_es("y el resto sale en el cobro", Guardado.leer("apuntes"), [["Fiesta", -15.0]])
	Partida.apuntar("Fiesta", -5.0)
	_es("dos veces el mismo motivo, una línea", Guardado.leer("apuntes"), [["Fiesta", -20.0]])

	_nueva()
	Guardado.escribir("dinero", 60.0)
	Guardado.escribir("deuda", 500.0)
	Partida.multar(100.0)
	Partida.multa_policia(200.0)
	_es("golpe y multa en el viaje", [Guardado.leer("dinero"), Guardado.leer("deuda")], [0.0, 740.0])
	Partida.devolver_multas()
	Partida.devolver_multas()
	_es("al repetir el viaje se devuelven una sola vez", [Guardado.leer("dinero"), Guardado.leer("deuda")], [60.0, 500.0])
	Guardado.escribir("deuda", 0.0)
	Partida.multa_policia(100.0)
	Partida.devolver_multas()
	_es("sin deuda, la multa sale del cobro", Guardado.leer("apuntes"), [])
	Partida.multar(10.0)
	Partida.acabar_viaje([], 0, 10.0, 100.0)
	Partida.devolver_multas()
	_es("las de un viaje acabado se quedan", Guardado.leer("dinero"), 50.0)

	Guardado.escribir("compras", ["toro", "plastico", "movil_bueno"])
	Guardado.escribir("dinero", 611.0)
	Guardado.escribir("meritos", 12.0)
	Partida.montar_almacen("pequeno")
	_es("al dejar al jefe solo se conserva lo suyo", Guardado.leer("compras"), ["movil_bueno"])
	_es("y el dinero y los méritos", [Guardado.leer("dinero"), Guardado.leer("meritos")], [611.0, 12.0])

	_nueva()
	Guardado.escribir("dinero", 9000.0)
	Guardado.escribir("pedido", float(Ajustes.ULTIMO_PEDIDO))
	_es("el almacén no se compra antes del último pedido", Partida.puede_irse(), false)
	Guardado.escribir("pedido", Ajustes.ULTIMO_PEDIDO + 1.0)
	_es("después, sí", Partida.puede_irse(), true)
	Guardado.escribir("deuda", 1.0)
	_es("con deuda, no", Partida.puede_irse(), false)


# --- Cobro -------------------------------------------------------------------

## Las líneas que suman, menos el pago de la deuda, tienen que dar lo que se cobra.
func _cuadra(c: Dictionary) -> void:
	var suma := 0.0
	for l: Array in c.lineas:
		if l[0] == "Total del viaje":
			_es("las líneas suman el total", maxf(0.0, suma), c.total)
			break
		suma += l[1]
	_es("el dinero del recibo es el guardado", Guardado.leer("dinero"), c.dinero)


func _cobro() -> void:
	Guardado.escribir("deuda", 5000.0)
	var paga := roundf(5 * Partida.euros_palet(1))
	var c := Partida.cobrar(5, 40.9, 3)
	_es("palets, rapidez y cajas rotas", c.total, paga + 40 * Ajustes.EUROS_SEGUNDO - 3 * Ajustes.EUROS_CAJA_ROTA)
	_es("la mitad va a la deuda", Guardado.leer("deuda"), 5000.0 - roundf(c.total / 2))
	_cuadra(c)

	_nueva()
	Guardado.escribir("deuda", 30.0)
	c = Partida.cobrar(6, 0.0, 0)
	_es("no se paga más de lo que se debe", [Guardado.leer("deuda"), c.a_deuda], [0.0, 30.0])
	_cuadra(c)

	_nueva()
	c = Partida.cobrar(1, 0.0, 200)
	_es("nunca se cobra en negativo", [c.total, Guardado.leer("dinero")], [0.0, 0.0])

	_nueva()
	Partida.apuntar("No cogiste el teléfono", -60.0)
	Guardado.escribir("compras", ["maquina_flejes", "plastico"])
	c = Partida.cobrar(6, 10.0, 2, 0.5)
	_cuadra(c)
	_es("los apuntes se gastan", Guardado.leer("apuntes"), [])
	_es("unas cajas que no se usan no suman", Partida.paga_mejoras(), Ajustes.MEJORAS.maquina_flejes)

	_nueva()
	Guardado.escribir("fase", "descarga")
	Guardado.escribir("pedido_rotas", 2.0)
	Guardado.escribir("viaje_sobra", 12.0)
	Partida.acabar_descarga(6, 0, 1, 20.0, 100.0)
	_es("al entregar pasa al pedido siguiente", [Guardado.leer("pedido"), Guardado.leer("fase")], [2.0, "carga"])
	_es("sin arrastrar nada del anterior", [Guardado.leer("pedido_rotas"), Guardado.leer("viaje_sobra"), Guardado.leer("carga")], [0.0, 0.0, []])


# --- Pedidos -----------------------------------------------------------------

func _pedidos() -> void:
	for n in range(1, 20):
		var cuantos := Pedido.palets(n, 77, false).size()
		_es("pedido %d: con la misma semilla sale igual" % n, Pedido.cruzados(n, 77, cuantos), Pedido.cruzados(n, 77, cuantos))
		_es("pedido %d: caben sin apilar" % n, cuantos * 2 <= Ajustes.CAMION_COLUMNAS * Ajustes.CAMION_FILAS, true)
		_es("pedido %d: palets cruzados" % n, Pedido.cruzados(n, 77, cuantos).has(true), n >= Ajustes.PEDIDO_CRUZADOS and not Pedido.de_neveras(n))
	_es("en el 6 el jefe cambia la entrega", Pedido.cambio(6, 5) != "", true)


# --- La carga en la carretera ------------------------------------------------

func _rotas(palet: Array) -> int:
	var c := CargaViaje.new([palet])
	for i in 12:
		c.sacudir(0.2)
	var r := c.rotas
	c.free()
	return r


func _carga_viaje() -> void:
	var suelto := _rotas(["estandar", 0, 0, 0, false, 0, false, false])
	_es("precintado se rompe menos", _rotas(["estandar", 0, 0, 0, true, 0, false, false]) < suelto, true)
	_es("cruzado se rompe más", _rotas(["estandar", 0, 0, 0, false, 0, false, true]) > suelto, true)
	_es("una carga guardada de antes vale", _rotas(["estandar", 0, 0, 0, false, 0]), suelto)


# --- Apilar ------------------------------------------------------------------

func _almacen(compras: Array) -> Node:
	_nueva()
	Guardado.escribir("fase", "carga")
	Guardado.escribir("pedido", 9.0)
	Guardado.escribir("explicacion", 4.0)
	Guardado.escribir("compras", compras)
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	await get_tree().process_frame
	return n


func _apilar() -> void:
	var n := await _almacen(["toro"])
	var estandar := Palet.crear(Pedido.tipo("estandar"), Vector2.ZERO)
	var torre := Palet.crear(Pedido.tipo("alto"), Vector2.ZERO)
	var pesado := Palet.crear(Pedido.tipo("pesado"), Vector2.ZERO)
	var otro := Palet.crear(Pedido.tipo("estandar"), Vector2.ZERO)
	_es("uno encima de otro, bien", n._se_cae([estandar], otro), false)
	_es("encima de una torre, se cae", n._se_cae([torre], otro), true)
	_es("tres de alto, se cae", n._se_cae([estandar, otro], torre), true)
	_es("un pesado aplasta cajas", n._aplasta([estandar], pesado), true)
	_es("un pesado sobre otro, no", n._aplasta([pesado], pesado), false)

	otro.puerta = 1
	otro.casilla = Vector2i(0, 0)
	n.palets.append(otro)
	_es("con el toro se apila en la misma casilla", n._casilla_libre(Vector2i(0, 0), estandar), true)
	_es("a medias sobre otro, no", n._casilla_libre(Vector2i(1, 0), estandar), false)
	_es("al lado, sí", n._casilla_libre(Vector2i(2, 0), estandar), true)
	estandar.girado = true
	_es("cruzado no se apila", n._casilla_libre(Vector2i(0, 0), estandar), false)
	_es("cruzado ocupa dos filas: en la última no cabe", n._casilla_libre(Vector2i(2, 2), estandar), false)
	_es("y en la de antes, sí", n._casilla_libre(Vector2i(2, 1), estandar), true)
	otro.girado = true
	_es("lo que ocupa un cruzado no está libre", n._casilla_libre(Vector2i(0, 1), torre), false)
	n.palets.erase(otro)
	n.free()

	n = await _almacen([])
	otro.girado = false
	estandar.girado = false
	n.palets.append(otro)
	_es("con la traspaleta no se apila", n._casilla_libre(Vector2i(0, 0), estandar), false)
	n.palets.erase(otro)
	n.free()
	for p in [estandar, torre, pesado, otro]:
		p.free()
