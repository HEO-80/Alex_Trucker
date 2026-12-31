class_name Guardado
## Único sitio donde se leen y se escriben las partidas (user://partida.json).
##
## Hay varias partidas, cada una con el nombre del jugador, y unos ajustes comunes.
## Para añadir un dato: ponlo en POR_DEFECTO (o en AJUSTES) con su valor inicial; los
## números, con decimales. Las partidas antiguas lo reciben solas. Si un dato cambia de
## nombre o de significado, sube VERSION y conviértelo en _migrar().

const VERSION := 11
const MAX_PARTIDAS := 4
## Comunes a todas las partidas. Sonido: de 0 a 1
const AJUSTES := {
	"volumen_musica": 0.8,
	"volumen_efectos": 0.8,
	"silencio_musica": false,
	"silencio_efectos": false,
	"conducir": "apuntar",  # "apuntar": hacia donde se pulsa. "volante": izquierda y derecha del camión
}
## Lo de cada partida
const POR_DEFECTO := {
	"nombre": "ALEX",
	## Dónde se sigue: "intro", "carga", "viaje" o "descarga". "vuelta": trae palets al taller
	## "oficina" es la escena de despedida del jefe y "final", el "Continuará"
	"fase": "intro",
	"pedido": 1.0,
	## Los minijuegos: ver vueltas.gd
	"juegos": [],  # los de la primera vuelta. Vacío: los de Ajustes.PRIMERA_VUELTA
	"juegos_desde": 1.0,  # el pedido en el que empieza esa vuelta
	"primera_hecha": false,  # ya los había jugado todos con los pedidos de antes
	"juegos_semilla": 1.0,  # decide el orden de las siguientes
	"estrena": [],  # mejoras del camión compradas que aún no se han anunciado
	"semilla": 1.0,  # decide los palets, los obstáculos y el camino del pedido
	"carga": [],  # lo que va en el camión: [tipo, columna, fila, piso, precintado, rotas]
	## El almacén en el que está Alex: el del pedido en el que llegó a él. 0: el primero
	"suelo_pedido": 0.0,
	"suelo_semilla": 0.0,
	"caja": "carton",  # con la que se carga este pedido: id de Pedido.CAJAS
	"cajas_usos": {},  # id de la caja comprada -> pedidos que le quedan
	"arreglos": float(Ajustes.ARREGLOS),  # los que quedan con las herramientas compradas
	"arreglados": [],  # sitios del suelo con cemento, para siempre: [x, y]
	## Lo que se lleva hecho en este pedido
	"pedido_rotas": 0.0,
	"pedido_sobra": 0.0,
	"pedido_limite": 0.0,
	"pedido_usado": 0.0,
	"viaje": {},  # el que está a medias. Lo lee y lo escribe viaje_guardado.gd
	"viaje_sobra": 0.0,  # los segundos que sobraron en la carretera: se cobran
	"pedido_perdidos": 0.0,  # palets sueltos caídos: ni salen otra vez ni se cobran
	"material_comprado": [],  # paquetes para el camión que se carga: "fleje" y "film"
	"pedido_caidas": 0.0,  # a la tercera, despedido
	"pedidos_toro": 0.0,  # los hechos con el toro: al principio avisa de lo que se cae
	"pedido_tarde": false,  # se ha agotado el tiempo alguna vez
	"pedido_precintado": false,  # todo lo que se cargó iba precintado
	"meritos": 0.0,
	"almacen": "",  # el de Alex. Vacío: trabaja para el jefe
	"antesala_explicada": false,
	"existencias": [],  # los palets guardados en nuestra nave: ver existencias.gd
	"preparados": {},  # los que ya se han sacado para este pedido
	"nave": {},  # el almacén a medias. Lo lee y lo escribe nave_guardada.gd
	"sala_vista": false,  # ya ha salido de su almacén al muelle
	## Lo que ya se ha explicado
	"explicacion": 0.0,  # por cuál va en el almacén. 4: vistas todas
	"cobro_explicado": false,
	"conducir_explicado": false,
	"film_explicado": false,
	"explicado": [],  # lo que ya ha contado el jefe en el almacén: ver PRIMERA_VEZ en pantalla_1.gd
	"tienda_presentada": false,  # el jefe ya la ha enseñado, al empezar el pedido 3
	## Multiplica la inestabilidad de la carga. Menos de 1: se mueve menos.
	"habilidad": 1.0,
	"equilibrio": 0.0,  # palets dejados en su sitio, menos las caídas
	"equilibrio_visto": 0.0,  # el último nivel que se le ha anunciado
	## Segundos por palet en el almacén. 0: todavía no hay.
	"mejor_ritmo": 0.0,
	## Euros del juego. Nace en el accidente del primer trayecto.
	"deuda": 0.0,
	"deuda_puesta": false,  # la deuda solo nace una vez, aunque se repita el trayecto
	"dinero": 0.0,
	"compras": [],  # id de cada producto comprado
	"por_montar": [],  # lo pagado que se monta al volver al almacén
	## El móvil
	"ultima_llamada": "",  # quién fue
	"llamadas_oidas": {},  # id de la llamada -> veces que ha sonado
	"respuestas": {},  # id de la llamada -> lo último que se contestó, desde 1
	"corazones": float(Ajustes.CORAZONES),  # los de la novia. 0: ha cortado
	"novia_conocida": false,  # ya ha llamado alguna vez
	"pedido_ruptura": 0.0,  # en cuál cortó
	"pedido_fiesta": 0.0,  # en cuál se fue de fiesta
	"amigo_ignorado": 0.0,  # veces seguidas sin cogerle
	"oferta": "",  # "tienda" o "fleje"
	"oferta_pedido": 0.0,
	"animo": 0.0,  # en este pedido. 1: contento. -1: triste
	"excusas": {},  # quién -> la última que se le dio: "situación|texto"
	"novia_prisa": false,  # la próxima llamada es suya y llega antes
	"maquina_novia": 0.0,  # veces seguidas que le ha saltado el contestador
	"contestador_activo": true,  # se apaga en Opciones
	"invitacion": "",  # id de la llamada del amigo que se contesta al llegar
	"viaje_multas": [0.0, 0.0, 0.0],  # las de este viaje: del bolsillo, a la deuda y al cobro
	"apuntes": [],  # lo que se suma o se resta en el próximo cobro: [motivo, euros]
	"jefe_explicado": false,
	"policia_explicada": false,
	## El reto de la torre
	"corto": {},  # el minijuego de antes de este pedido: ver cortos.gd
	"cortos_ronda": 1.0,  # la primera sale en orden; en las demás se elige
	"cortos_hechos": [],  # los que ya han salido en esta ronda
	"encargo_visto": 0.0,  # el último pedido en el que ha hablado el jefe
	"torre_ofrecida": 0.0,  # el último pedido en el que ha salido
	"torre_jugada": false,  # ya se puede repetir desde el menú
	"torre_explicada": false,
	"record_torre": {"traspaleta": 0.0, "toro": 0.0},  # cajas
	## Averías
	"averia": {},  # la de este pedido: {pedido, semilla, hecha}. Como mucho una
	"averia_explicada": false,
	"averia_jugada": false,  # ya se puede repetir desde el menú
	"record_averia": {"facil": 0.0, "media": 0.0, "dificil": 0.0},  # segundos. 0: ninguno
	## La batería del toro
	"maquina": "",  # la última que ha llevado en el almacén. Vacío: ninguna todavía
	"electrica": 1.0,  # la batería de la traspaleta eléctrica, de 0 a 1
	"electrica_enchufada": true,  # se ha quedado en su plaza
	"bateria": 1.0,  # lo que queda, de 0 a 1
	"bateria_dura": 1.0,
	"bateria_cargando": true,  # la gastada del último cambio se quedó enchufada  # por cuánto dura la que lleva puesta
	"bateria_explicada": false,
	"bateria_jugada": false,
	"record_bateria": 0.0,  # segundos. 0: ninguno
	## El almacén de las estanterías
	"record_estanterias": {},  # por nivel y trabajo: [estrellas, segundos]
	"estanterias_jugada": false,
	"racha_estanterias": 0.0,  # pedidos seguidos sin un fallo
	## El paquete urgente
	"moto_presentada": false,  # ya se ha visto el diálogo
	"moto_jugada": false,
	"aparcado": false,  # el camión de este pedido ya está en el muelle
	"aparcar_medias": [0.0, 0.0, 0.0, 0.0],  # si se sale a medias: golpes, maniobras, segundos y cajas rotas
	"aparcar_jugada": false,
	"record_aparcar": {},  # por nivel: [estrellas, maniobras]
	"record_moto": 0.0,  # segundos. 0: ninguno
	"moto_fantasma": [],  # la mejor carrera: x, y y ángulo por cien, 10 veces por segundo
	## Estadísticas acumuladas
	"llamadas_cogidas": 0.0,
	"multas": 0.0,
	"dinero_multas": 0.0,
	"fugas": 0.0,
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
static var _apartada := []  # la partida del jugador, mientras se usa el menú de pruebas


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
	d.juegos_semilla = float(randi() % 1000000)
	partidas.append(d)
	elegir(partidas.size() - 1)


static func elegir(i: int) -> void:
	lista()
	actual = i
	_datos = partidas[i] if i >= 0 else POR_DEFECTO.duplicate(true)
	guardar()


## Borra esa partida. La que se estaba jugando sigue siendo la misma, si no es esa.
static func borrar(i: int) -> void:
	if i == actual:
		borrar_partida()
		return
	lista().remove_at(i)
	elegir(actual - int(i < actual))


## Borra la partida en juego y pasa a la última que quede. No toca los ajustes.
static func borrar_partida() -> void:
	if lista().is_empty() or actual < 0:
		return
	partidas.remove_at(actual)
	elegir(partidas.size() - 1)


# --- Pruebas -----------------------------------------------------------------

## Deja la partida del jugador como está, sin escribir en ella, y empieza en blanco en
## otro archivo. Con recuperar() se vuelve.
static func apartar(otra: String) -> void:
	lista()
	if _apartada.is_empty():
		_apartada = [ruta, partidas, actual, _ajustes, _datos, _bloqueado]
	ruta = otra
	partidas = []
	actual = -1
	_ajustes = _apartada[3].duplicate(true)
	_datos = POR_DEFECTO.duplicate(true)
	_bloqueado = false


static func recuperar() -> void:
	if _apartada.is_empty():
		return
	ruta = _apartada[0]
	partidas = _apartada[1]
	actual = _apartada[2]
	_ajustes = _apartada[3]
	_datos = _apartada[4]
	_bloqueado = _apartada[5]
	_apartada = []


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
	if version < 5 and leido.get("partidas") is Array:
		for p in leido.partidas:
			if p is Dictionary:
				Vueltas.convertir(p)
	if version < 6 and leido.get("partidas") is Array:
		for p in leido.partidas:
			if p is Dictionary:
				_devolver_material(p)
	if version < 7 and leido.get("partidas") is Array:
		for p in leido.partidas:
			if p is Dictionary:
				_compensar(p)
	if version < 8 and leido.get("partidas") is Array:
		for p in leido.partidas:
			if p is Dictionary:
				_gastar_cajas(p)
	if version < 9 and leido.get("partidas") is Array:
		for p in leido.partidas:
			# La primera vuelta ha cambiado de orden: quien la tenga a medias sigue con el suyo
			if p is Dictionary and version >= 5 and float(p.get("pedido", 1.0)) > 1.0 and not p.get("juegos"):
				p["juegos"] = Ajustes.PRIMERA_VUELTA_ANTES.duplicate()
	if version < 10 and leido.get("partidas") is Array:
		for p in leido.partidas:
			if p is Dictionary and p.get("cortos") is Array:
				# Los que ya habían salido cuentan. Si eran todos, empieza la ronda en la que se elige
				var hechos := Ajustes.CORTOS.filter(func(c: String) -> bool: return c in p.cortos)
				var todos: bool = hechos.size() >= Ajustes.CORTOS.size() - (1 if p.get("compras") is Array and ("toro" in p.compras or "toro_agil" in p.compras) else 2)
				p["cortos_hechos"] = [] if todos else hechos
				p["cortos_ronda"] = 2.0 if todos else 1.0
	if version < 11 and leido.get("partidas") is Array:
		for p in leido.partidas:
			# El muelle lleno va más tarde. Quien ya ha llegado al 5 sigue con el orden que tenía
			if p is Dictionary and version >= 9 and float(p.get("pedido", 1.0)) >= 5.0 and not p.get("juegos"):
				p["juegos"] = Ajustes.PRIMERA_VUELTA_10.duplicate()
	return leido


## Las cajas eran para siempre y ahora se gastan: quien las tenía las conserva como recién
## compradas y se le devuelve la diferencia de precio.
static func _gastar_cajas(p: Dictionary) -> void:
	if not p.get("compras") is Array:
		return
	var usos := {}
	for id: String in Ajustes.CAJAS_USOS:
		if id in p.compras:
			usos[id] = float(Ajustes.CAJAS_USOS[id])
			p["dinero"] = float(p.get("dinero", 0.0)) + Ajustes.CAJAS_ANTES[id] - Producto.uno(id).precio
	p["cajas_usos"] = usos


## Las partidas que sufrieron el camión que no obedecía: dinero de una vez. Y quien tenía las
## mejoras de antes, que eran de un solo nivel, se queda con el segundo.
static func _compensar(p: Dictionary) -> void:
	if p.get("fase", "intro") != "intro":
		p["dinero"] = float(p.get("dinero", 0.0)) + Ajustes.EUROS_COMPENSA
	for lista: String in ["compras", "por_montar"]:
		if p.get(lista) is Array:
			for id: String in ["direccion", "frenos", "suspension"]:
				if id in p[lista]:
					p[lista].append(id)


## El material ya no se compra: se devuelve lo que quedaba de los rollos, empezados
## incluidos, y las placas de más. El primer rollo de flejes era de regalo.
static func _devolver_material(p: Dictionary) -> void:
	var d := Ajustes.DEVOLVER
	var euros := 0.0
	var flejes := float(p.get("flejes", 0.0))
	if flejes > d.flejes[0] or float(p.get("pedido", 1.0)) > 3:
		euros += ceilf(flejes / d.flejes[0]) * d.flejes[1]
	euros += ceilf(float(p.get("film", 0.0)) / d.film[0]) * d.film[1]
	var placas: Variant = p.get("quedan_placas")
	if placas is Dictionary:
		for id: String in ["placa_madera", "placa_metal"]:
			euros += maxf(0.0, float(placas.get(id, 0.0)) - Ajustes.MATERIAL[id]) * d[id]
	p["dinero"] = float(p.get("dinero", 0.0)) + euros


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
