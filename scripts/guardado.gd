class_name Guardado
## Único sitio donde se leen y se escriben las partidas (user://partida.json).
##
## Hay varias partidas, cada una con el nombre del jugador, y unos ajustes comunes.
## Para añadir un dato: ponlo en POR_DEFECTO (o en AJUSTES) con su valor inicial; los
## números, con decimales. Las partidas antiguas lo reciben solas. Si un dato cambia de
## nombre o de significado, sube VERSION y conviértelo en _migrar().

const VERSION := 4
const MAX_PARTIDAS := 4
## Comunes a todas las partidas. Sonido: de 0 a 1
const AJUSTES := {
	"volumen_musica": 0.8,
	"volumen_efectos": 0.8,
	"silencio_musica": false,
	"silencio_efectos": false,
}
## Lo de cada partida
const POR_DEFECTO := {
	"nombre": "ALEX",
	## Dónde se sigue: "intro", "carga", "viaje" o "descarga"
	## "oficina" es la escena de despedida del jefe
	"fase": "intro",
	"pedido": 1.0,
	"semilla": 1.0,  # decide los palets, los obstáculos y el camino del pedido
	"carga": [],  # lo que va en el camión: [tipo, columna, fila, piso, precintado, rotas]
	## El almacén en el que está Alex: el del pedido en el que llegó a él. 0: el primero
	"suelo_pedido": 0.0,
	"suelo_semilla": 0.0,
	"caja": "carton",  # con la que se carga este pedido: id de Pedido.CAJAS
	"flejes": float(Ajustes.PALETS_ROLLO),  # palets que quedan por precintar. El primer rollo, de regalo
	"arreglados": [],  # sitios del suelo con cemento, para siempre: [x, y]
	"placas": [],  # las de ese almacén: [tipo, estado, x, y]. Vacío: todas en el estante
	## Lo que se lleva hecho en este pedido
	"pedido_rotas": 0.0,
	"pedido_sobra": 0.0,
	"pedido_limite": 0.0,
	"pedido_usado": 0.0,
	"viaje_sobra": 0.0,  # los segundos que sobraron en la carretera: se cobran
	"pedido_caidas": 0.0,  # a la tercera, despedido
	"pedidos_toro": 0.0,  # los hechos con el toro: al principio avisa de lo que se cae
	"pedido_tarde": false,  # se ha agotado el tiempo alguna vez
	"pedido_precintado": false,  # todo lo que se cargó iba precintado
	"meritos": 0.0,
	"almacen": "",  # el de Alex. Vacío: trabaja para el jefe
	"sala_vista": false,  # ya ha salido de su almacén al muelle
	## Lo que ya se ha explicado
	"explicacion": 0.0,  # por cuál va en el almacén. 4: vistas todas
	"cobro_explicado": false,
	"tienda_avisada": false,
	## Multiplica la inestabilidad de la carga. Menos de 1: se mueve menos.
	"habilidad": 1.0,
	## Segundos por palet en el almacén. 0: todavía no hay.
	"mejor_ritmo": 0.0,
	## Euros del juego. Nace en el accidente del primer trayecto.
	"deuda": 0.0,
	"deuda_puesta": false,  # la deuda solo nace una vez, aunque se repita el trayecto
	"dinero": 0.0,
	"compras": [],  # id de cada producto comprado
	## Estadísticas acumuladas
	"dinero_ganado": 0.0,
	"puntos": 0.0,
	"palets_cargados": 0.0,
	"cajas_rotas": 0.0,
}

static var ruta := "user://partida.json"
static var partidas: Array = []
static var actual := -1  ## La partida en juego, o -1 si no hay ninguna
static var _ajustes := {}
static var _datos := {}
static var _bloqueado := false


static func leer(clave: String) -> Variant:
	if _datos.is_empty():
		cargar()
	return _ajustes[clave] if AJUSTES.has(clave) else _datos[clave]


static func escribir(clave: String, valor: Variant, en_disco := true) -> void:
	assert(POR_DEFECTO.has(clave) or AJUSTES.has(clave), "Dato sin declarar: " + clave)
	if _datos.is_empty():
		cargar()
	if AJUSTES.has(clave):
		_ajustes[clave] = valor
	else:
		if actual < 0:
			nueva_partida("")
		_datos[clave] = valor
	if en_disco:
		guardar()


## Suma a un dato numérico. No escribe en disco: después hay que llamar a guardar().
static func sumar(clave: String, cantidad: float) -> void:
	escribir(clave, float(leer(clave)) + cantidad, false)


# --- Partidas ----------------------------------------------------------------

static func lista() -> Array:
	if _datos.is_empty():
		cargar()
	return partidas


static func nueva_partida(nombre: String) -> void:
	lista()
	var d := POR_DEFECTO.duplicate(true)
	if nombre.strip_edges() != "":
		d.nombre = nombre.strip_edges().to_upper()
	d.semilla = float(randi() % 1000000)
	partidas.append(d)
	elegir(partidas.size() - 1)


static func elegir(i: int) -> void:
	lista()
	actual = i
	_datos = partidas[i] if i >= 0 else POR_DEFECTO.duplicate(true)
	guardar()


## Borra la partida en juego y pasa a la última que quede. No toca los ajustes.
static func borrar_partida() -> void:
	if lista().is_empty() or actual < 0:
		return
	partidas.remove_at(actual)
	elegir(partidas.size() - 1)


# --- Disco -------------------------------------------------------------------

static func cargar() -> void:
	partidas = []
	actual = -1
	_ajustes = AJUSTES.duplicate(true)
	_datos = POR_DEFECTO.duplicate(true)
	_bloqueado = false
	if not FileAccess.file_exists(ruta):
		return
	var json := JSON.new()
	var valido := json.parse(FileAccess.get_file_as_string(ruta)) == OK
	if not valido or not json.data is Dictionary or not (json.data.get("datos") is Dictionary or json.data.get("partidas") is Array):
		push_warning("Partida ilegible: se aparta como .rota y se empieza de cero")
		DirAccess.rename_absolute(ruta, ruta + ".rota")
		return
	var version := int(json.data.get("version", 0))
	if version > VERSION:
		# De un juego más nuevo: no se toca para no perder nada
		push_warning("Partida de una versión más nueva: no se guardará")
		_bloqueado = true
	var leido := _migrar(json.data, version)
	var ajustes: Variant = leido.get("ajustes")
	if ajustes is Dictionary:
		_ajustes = _completar(ajustes, AJUSTES)
	for p in leido.get("partidas", []):
		if p is Dictionary:
			partidas.append(_completar(p, POR_DEFECTO))
	if not partidas.is_empty():
		actual = clampi(int(leido.get("actual", 0)), 0, partidas.size() - 1)
		_datos = partidas[actual]


## Los datos leídos que valen; lo que falte o sea de otro tipo, por defecto.
static func _completar(leidos: Dictionary, base: Dictionary) -> Dictionary:
	var d := base.duplicate(true)
	for clave in base:
		if typeof(leidos.get(clave)) == typeof(base[clave]):
			d[clave] = leidos[clave]
	return d


## Convierte lo leído de una versión antigua a la actual, paso a paso.
static func _migrar(leido: Dictionary, version: int) -> Dictionary:
	if version < 3 and leido.get("datos") is Dictionary:
		# Antes había una sola partida, sin nombre, con los ajustes mezclados
		var d: Dictionary = leido.datos
		var empezada := float(d.get("deuda", 0.0)) > 0.0 or bool(d.get("deuda_puesta", false))
		if empezada:
			d["deuda_puesta"] = true
			d["fase"] = "carga"
		var jugada := empezada or float(d.get("puntos", 0.0)) > 0.0
		leido = {"ajustes": d, "partidas": [d] if jugada else [], "actual": 0}
	if version < 4 and leido.get("partidas") is Array:
		# La carga de los camiones que ya iban de viaje cuenta como precintada
		for p in leido.partidas:
			if p is Dictionary and p.get("carga") is Array:
				for c in p.carga:
					if c is Array and c.size() == 4:
						c.append_array([true, 0])
	return leido


static func guardar() -> void:
	if _bloqueado:
		return
	# Se escribe aparte y se cambia al final: un corte no estropea la partida
	var f := FileAccess.open(ruta + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("No se pudo guardar la partida")
		return
	f.store_string(JSON.stringify({"version": VERSION, "ajustes": _ajustes, "actual": actual, "partidas": partidas}, "\t"))
	f.close()
	DirAccess.rename_absolute(ruta + ".tmp", ruta)
