class_name Probar
## El menú de pruebas: entra directo en cualquier minijuego, con todo preparado. Solo en
## Godot y en el APK de pruebas. Usa una partida aparte (Guardado.apartar): la del jugador
## no se toca. Los minijuegos son los de siempre: aquí solo se dice cuál toca.

const RUTA := "user://pruebas.json"
const HECHO := "HECHO"
const A_MEDIAS := "A MEDIAS"
const SIN_HACER := "SIN HACER"
## `especial`: el de Ajustes.PRIMERA_VUELTA. `elige`: lo que se pregunta antes de entrar.
## `camino`: casillas que necesita como poco para que dé tiempo a que pase lo suyo.
const LISTA: Array[Dictionary] = [
	{"id": "intro", "nombre": "INTRODUCCIÓN CON EL JEFE", "estado": HECHO, "escena": "intro", "fase": "intro"},
	{"id": "trayecto", "nombre": "PRIMER TRAYECTO", "estado": HECHO, "escena": "trayecto", "fase": "intro"},
	{"id": "traspaleta", "nombre": "ALMACÉN CON LA TRASPALETA", "estado": HECHO, "escena": "pantalla_1", "fase": "carga"},
	{"id": "electrica", "nombre": "ALMACÉN CON LA ELÉCTRICA", "estado": HECHO, "escena": "pantalla_1", "fase": "carga"},
	{"id": "toro", "nombre": "ALMACÉN CON EL TORO", "estado": HECHO, "escena": "pantalla_1", "fase": "carga"},
	{"id": "toro_agil", "nombre": "ALMACÉN CON EL TORO ÁGIL", "estado": HECHO, "escena": "pantalla_1", "fase": "carga"},
	{"id": "viaje", "nombre": "VIAJE DE ENTREGA NORMAL", "estado": HECHO, "escena": "viaje", "fase": "viaje"},
	{"id": "piquete", "nombre": "VIAJE CON PIQUETE", "estado": HECHO, "escena": "viaje", "fase": "viaje"},
	{"id": "llamadas", "nombre": "VIAJE CON LLAMADAS", "estado": HECHO, "escena": "viaje", "fase": "viaje", "camino": 24,
		"elige": ["¿QUIÉN LLAMA?", [["JEFE", "jefe"], ["NOVIA", "novia"], ["AMIGO", "amigo"], ["VECINA", "vecina"], ["VENDEDOR", "comercial"]]]},
	{"id": "cambio", "nombre": "EL JEFE CAMBIA LA ENTREGA", "estado": HECHO, "escena": "viaje", "fase": "viaje", "especial": "cambio", "camino": Ajustes.CAMINO_MAX,
		"elige": ["¿QUÉ CAMBIA?", [["OBRAS", "obras"], ["MÁS TARDE", "espera"], ["OTRA DIRECCIÓN", "direccion"]]],
		"elige2": ["¿QUIÉN LLAMA?", [["EL JEFE", 0], ["EL CLIENTE", 1]]]},
	{"id": "policia", "nombre": "PERSECUCIÓN DE LA POLICÍA", "estado": HECHO, "escena": "viaje", "fase": "viaje", "especial": "contrarreloj", "camino": 28},
	{"id": "rivales", "nombre": "CAMIONES DE LA COMPETENCIA", "estado": HECHO, "escena": "viaje", "fase": "viaje", "especial": "rivales", "camino": 24},
	{"id": "muelle", "nombre": "MUELLE LLENO", "estado": HECHO, "escena": "pantalla_1", "fase": "carga", "especial": "muelle"},
	{"id": "vaciar", "nombre": "DESCARGAR UN CAMIÓN QUE LLEGA", "estado": HECHO, "escena": "pantalla_1", "fase": "carga"},
	{"id": "trabajo", "nombre": "TRABAJOS DEL ALMACÉN", "estado": HECHO, "escena": "trabajo", "fase": "carga",
		"elige": ["¿QUÉ TRABAJO?", [["DESCARGAR", "descargar"], ["GUARDAR", "guardar"], ["PREPARAR", "preparar"], ["TRAER PALETS", "traer"]]]},
	{"id": "torre_traspaleta", "nombre": "TORRE CON LA TRASPALETA", "estado": HECHO, "escena": "torre", "fase": "carga"},
	{"id": "torre_toro", "nombre": "TORRE CON EL TORO", "estado": HECHO, "escena": "torre", "fase": "carga"},
	{"id": "neveras", "nombre": "CARGA DE NEVERAS", "estado": HECHO, "escena": "pantalla_1", "fase": "carga", "especial": "neveras"},
	{"id": "helada", "nombre": "CARRETERA HELADA", "estado": HECHO, "escena": "viaje", "fase": "viaje", "especial": "helada"},
	{"id": "curling", "nombre": "CURLING DE NEVERAS", "estado": HECHO, "escena": "curling", "fase": "descarga", "especial": "curling"},
	{"id": "cobro", "nombre": "COBRO Y TIENDA", "estado": HECHO, "escena": "pantalla_1", "fase": "descarga"},
	{"id": "moto", "nombre": "EL PAQUETE URGENTE", "estado": HECHO, "escena": "moto", "fase": "carga", "especial": "moto"},
	{"id": "aparcar", "nombre": "MARCHA ATRÁS", "estado": HECHO, "escena": "aparcar", "fase": "descarga",
		"elige": ["¿QUÉ PATIO?", [["FÁCIL", "2"], ["MEDIO", "5"], ["DIFÍCIL", "8"], ["MUY DIFÍCIL", "11"]]]},
	{"id": "averia", "nombre": "LA AVERÍA", "estado": HECHO, "escena": "viaje", "fase": "viaje",
		"elige": ["¿QUÉ FALLA?", [["HIDRÁULICO DEL TORO", "hidraulico"], ["MOTOR DEL CAMIÓN", "motor"], ["FRÍO DEL CAMIÓN", "frio"]]],
		"elige2": ["¿CÓMO DE DIFÍCIL?", [["FÁCIL", 0], ["MEDIA", 1], ["DIFÍCIL", 2]]]},
	{"id": "bateria", "nombre": "CAMBIO DE BATERÍA", "estado": HECHO, "escena": "trabajo", "fase": "carga",
		"elige": ["¿CÓMO?", [["SOLO EL CAMBIO", "reto"], ["QUEDA POCA", "poca"], ["SIN BATERÍA", "cero"]]]},
	{"id": "estanterias", "nombre": "EL ALMACÉN: ESTANTERÍAS", "estado": HECHO, "escena": "estanterias", "fase": "carga",
		"elige": ["¿QUÉ TRABAJO?", [["PREPARAR", "preparar"], ["GUARDAR", "guardar"]]],
		"elige2": ["¿QUÉ NIVEL?", [["NIVEL 1", 1], ["NIVEL 2", 2]]]},
	{"id": "pista", "nombre": "PISTA: TOCAR EL CAMIÓN", "estado": HECHO, "escena": "pista", "fase": "viaje"},
	{"id": "despedida", "nombre": "DESPEDIDA Y CONTINUARÁ", "estado": HECHO, "escena": "oficina", "fase": "carga"},
]
const DIFICULTADES := [1, 6, 12, 24, 36, 48]  ## Como en ese pedido. Desde el 13 son las otras vueltas
const DINEROS := [0, 1000, 50000]
const NEVERAS_HELADA := 8  ## Las que lleva el camión, apiladas

# Las opciones, mientras el juego está abierto
static var dificultad := 1
static var dinero := 0
static var todo_comprado := false
static var sin_limite := false

static var modelo := true  ## Las traspaletas y Alex sacados del modelo 3D, para compararlos con los de siempre

static var activa := false  ## Se está jugando una prueba
static var actual := {}  ## Cuál: una de LISTA
static var elegido := ""  ## Quién llama, qué cambia o qué se avería
static var elegido2 := 0  ## Lo segundo que se pregunta: la dificultad o quién llama

static var _semilla := 0.0
const EXPLICADO := ["explicacion", "film_explicado", "antesala_explicada", "explicado"]
static var _explicado := {}  # lo que ya ha salido: no se repite en cada prueba
static var _vistas: Variant = null  # las ayudas que ya había visto en su partida


## En la versión web y en la que se publica, no.
static func se_puede() -> bool:
	return OS.is_debug_build() and not OS.has_feature("web")


# --- Entrar y salir ----------------------------------------------------------

## Al abrir el menú de pruebas: desde aquí se guarda todo aparte.
static func entrar() -> void:
	if activa or _explicado.is_empty():  # de la prueba que se deja o, la primera vez, de su partida
		for clave: String in EXPLICADO:
			_explicado[clave] = Guardado.leer(clave)
	activa = false
	Cortos.activo = false
	Partida.a_la_tienda = false
	Partida.producto_senalado = ""
	if _vistas == null:
		_vistas = Ayuda.vistas.duplicate()
	Guardado.apartar(RUTA)


## Al volver al menú principal: otra vez con la partida del jugador.
static func salir() -> void:
	activa = false
	if _vistas != null:
		Ayuda.vistas = _vistas
		_vistas = null
		Partida.a_la_tienda = false
		Partida.producto_senalado = ""
	Guardado.recuperar()


static func volver() -> void:
	_arbol().change_scene_to_file("res://escenas/menu_pruebas.tscn")


static func lanzar(prueba: Dictionary, p_elegido := "", p_elegido2 := 0) -> void:
	actual = prueba.duplicate()
	elegido = p_elegido
	elegido2 = p_elegido2
	activa = true
	if averia() == "hidraulico":
		actual.merge({"escena": "pantalla_1", "fase": "carga"}, true)
	elif averia() == "frio":
		actual.especial = "helada"
	elif actual.id == "trabajo" and elegido == "traer":
		actual.merge({"escena": "viaje", "fase": "vuelta"}, true)
	elif actual.id == "bateria" and elegido != "reto":
		actual.escena = "pantalla_1"
	_semilla = float(randi() % 1000000)
	repetir()


## Desde el principio y con lo mismo: los mismos palets y el mismo camino.
static func repetir() -> void:
	entrar()
	activa = true
	Ayuda.vistas = {}
	_preparar()
	Torre.desde_menu = true
	Torre.maquina = {"torre_traspaleta": "traspaleta", "torre_toro": "toro"}.get(actual.id, "")
	if actual.id == "estanterias":
		var e: GDScript = load("res://scripts/estanterias.gd")
		e.nivel = elegido2
		e.guardar = elegido == "guardar"
		e.con_premio = true
	var arbol := _arbol()
	if actual.id == "cobro":
		Ayuda.vistas["descarga%d" % dificultad] = true
	arbol.change_scene_to_file("res://escenas/%s.tscn" % actual.escena)
	if actual.id == "cobro":
		await arbol.scene_changed
		arbol.current_scene._ganar()  # ya está todo descargado


static func _arbol() -> SceneTree:
	return Engine.get_main_loop()


# --- La partida --------------------------------------------------------------

static func _preparar() -> void:
	Guardado.nueva_partida("PRUEBAS")
	var pon := func(clave: String, valor: Variant) -> void: Guardado.escribir(clave, valor, false)
	for clave: String in _explicado:
		pon.call(clave, _explicado[clave])
	pon.call("fase", actual.fase)
	pon.call("pedido", float(dificultad))
	pon.call("semilla", _semilla)
	pon.call("dinero", float(dinero))
	if actual.id not in ["intro", "trayecto"]:  # ahí nace la deuda
		pon.call("deuda", float(Ajustes.DEUDA_INICIAL))
		pon.call("deuda_puesta", true)
	var compras := []
	if todo_comprado:
		for p in Producto.en_venta():
			if Ajustes.CAJAS_USOS.has(String(p.id)):
				Guardado.leer("cajas_usos")[String(p.id)] = float(Ajustes.CAJAS_USOS[String(p.id)])
			if p.disponible and not p.consumible and not p.de_serie and not p.pide_sin_deuda:
				for i in maxi(1, p.precios.size()):
					compras.append(String(p.id))
		pon.call("caja", "plastico")
	if actual.id in ["traspaleta", "electrica", "toro"]:
		compras.erase("toro_agil")
	if actual.id in ["traspaleta", "electrica"]:
		compras.erase("toro")
		compras.erase("electrica")
	if actual.id == "electrica":
		compras.append("electrica")
	elif actual.id == "toro_agil" and "toro_agil" not in compras:
		compras.append("toro_agil")
	elif (actual.id in ["toro", "torre_toro", "bateria"] or averia() == "hidraulico") and "toro" not in compras:
		compras.append("toro")
	if actual.id == "bateria":
		pon.call("bateria", 0.0 if elegido == "cero" else Ajustes.BATERIA_AVISO)
	pon.call("compras", compras)
	if actual.id in ["toro", "toro_agil"]:
		pon.call("equilibrio", Ajustes.EQUILIBRIO_NIVELES[-1])  # lleva hasta tres palets
	# El almacén en el que está: donde descargó el pedido de antes o donde va a descargar
	var aqui: int = dificultad if actual.fase == "descarga" else dificultad - 1
	pon.call("suelo_pedido", float(aqui))
	pon.call("suelo_semilla", _semilla)
	if actual.id == "trabajo":
		_guardados()
	elif actual.fase in ["viaje", "descarga"]:
		pon.call("carga", _carga())
		pon.call("pedido_limite", 300.0)
		pon.call("pedido_usado", 200.0)
		pon.call("pedido_sobra", 100.0)
	if actual.fase == "descarga":
		pon.call("viaje_sobra", 40.0)
		pon.call("pedido_rotas", float(_carga().reduce(func(a: int, c: Array) -> int: return a + c[5], 0)))
	if actual.id == "cambio" and elegido2 == 1:  # por su cuenta ya no hay jefe
		pon.call("deuda", 0.0)
		pon.call("almacen", "pequeno")
	if actual.id == "despedida":
		pon.call("deuda", 0.0)
		pon.call("pedido", float(Vueltas.ultimo() + 1))
		Partida.montar_almacen("pequeno")
	Guardado.guardar()


## Para los trabajos: lo que hace falta ya está en la nave.
static func _guardados() -> void:
	var lista := []
	for i in 4:
		lista.append(Existencias.nueva("estandar", Nave.MEDIANO if elegido == "preparar" else Nave.ANTESALA, i))
	Guardado.escribir("existencias", [] if elegido == "traer" else lista, false)
	if elegido == "traer":
		Partida.empezar_vuelta()


## Lo que lleva el camión: seis palets, alguno sin precintar, o neveras apiladas.
static func _carga() -> Array:
	var ids: Array[String] = []
	if actual.id in ["helada", "curling"] or averia() == "frio":
		ids.resize(NEVERAS_HELADA)
		ids.fill("nevera")
	else:
		for t in Pedido.palets(dificultad, int(_semilla), false):
			ids.append(String(t.id))
	var carga := []
	var suelo := Ajustes.PALETS_TRASPALETA
	for i in ids.size():
		var suelto := ids[i] == "nevera" or i % 2 == 1 and ids[i] != "pesado"
		@warning_ignore("integer_division")
		var fila := i % suelo / 2
		@warning_ignore("integer_division")
		var piso := i / suelo
		var rotas := 1 if actual.id == "cobro" and i % 2 else 0
		carga.append([ids[i], 2 * (i % 2), fila, piso, not suelto, rotas, false, false])
	return carga


# --- Lo que preguntan los minijuegos -----------------------------------------

static func especial() -> String:
	return actual.get("especial", "")


static func cambio() -> String:
	return elegido if actual.id == "cambio" else ""


## Quién tiene que llamar, o nada si da igual.
static func quien_llama() -> String:
	return elegido if activa and actual.id == "llamadas" else ""


## Lo que se tiene que averiar, o nada.
static func averia() -> String:
	return elegido if actual.get("id", "") == "averia" and activa else ""


static func averia_nivel() -> int:
	return elegido2


## El patio de marcha atrás, por su pedido.
static func patio() -> int:
	return int(elegido) if activa and actual.id == "aparcar" else 0


## Aquí el móvil suena aunque el pedido sea de los primeros.
static func suena() -> bool:
	return activa and actual.id in ["llamadas", "cambio"]


static func largo_camino(casillas: int) -> int:
	return maxi(casillas, actual.get("camino", 0)) if activa else casillas


static func piquetes(cuantos: int) -> int:
	return maxi(1, cuantos) if activa and actual.id == "piquete" else cuantos


## Mientras Héctor no lo elija, el modelo 3D de las traspaletas y de Alex solo sale aquí.
static func con_modelo() -> bool:
	return activa and modelo


## Lo que corre el reloj.
static func pasa(delta: float) -> float:
	return 0.0 if activa and sin_limite else delta


# --- Los botones de más ------------------------------------------------------

static func _botones() -> Array:
	return [["REPETIR", repetir], ["VOLVER A PRUEBAS", volver]]


static func al_pausar(botones: Array) -> Array:
	if not activa:
		return botones
	var dibujo := []
	var t: Variant = _arbol().current_scene.get("traspaleta")
	if t is Traspaleta and not t is Toro:
		dibujo = [["DIBUJO ACTUAL" if modelo else "DIBUJO NUEVO", _cambiar_modelo.bind(botones[0][1])]]
	return botones + dibujo + _botones()


## Cambia el dibujo de las traspaletas y de Alex sin salir, y sigue jugando.
static func _cambiar_modelo(seguir: Callable) -> void:
	modelo = not modelo
	seguir.call()


## Se gane o se pierda, en vez de seguir con el pedido.
static func al_acabar(botones: Array) -> Array:
	return _botones() if activa else botones


## Donde el juego pasaría a la parte siguiente.
static func acabar() -> void:
	var escena := _arbol().current_scene
	if escena.has_node("FinPrueba"):
		return
	escena.process_mode = Node.PROCESS_MODE_DISABLED
	var capa := CanvasLayer.new()
	capa.name = "FinPrueba"
	capa.layer = 20
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	escena.add_child(capa)
	var raiz := Control.new()
	capa.add_child(raiz)
	Ui.ajustar_a_zona_segura(raiz)
	Ui.cuadro(raiz, "FIN DE LA PRUEBA", [], _botones(), -1, false)
