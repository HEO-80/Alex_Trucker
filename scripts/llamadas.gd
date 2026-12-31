class_name Llamadas
## Quién llama a Alex en la carretera, qué dice y qué pasa después. Las frases están en
## datos/llamadas.json y las cantidades, en ajustes.gd.

const ARCHIVO := "res://datos/llamadas.json"

static var _datos := {}


static func datos() -> Dictionary:
	if _datos.is_empty():
		var json: JSON = load(ARCHIVO)
		_datos = json.data if json and json.data is Dictionary else {"personas": {}, "llamadas": []}
		# Una llamada mal escrita no estropea las demás
		_datos.llamadas = _datos.llamadas.filter(func(l: Variant) -> bool:
			var vale: bool = l is Dictionary and l.has("id") and l.has("texto") and _datos.personas.has(l.get("quien"))
			if not vale:
				push_warning("Llamada mal escrita en %s: %s" % [ARCHIVO, l])
			return vale)
	return _datos


static func persona(quien: String) -> Dictionary:
	return datos().personas[quien]


static func una(id: String) -> Dictionary:
	for l: Dictionary in datos().llamadas:
		if l.id == id:
			return l
	return {}


## Si la llamada es del que encarga el trabajo: llama dos veces y no cogerla cuesta.
static func manda(l: Dictionary) -> bool:
	return l.quien in ["jefe", "cliente"]


## La que cambia la entrega de esa manera: del jefe o, por su cuenta, del cliente.
static func del_cambio(tipo: String) -> Dictionary:
	for l: Dictionary in datos().llamadas:
		if l.get("cambio", "") == tipo and (l.quien == "cliente") == Partida.propio():
			return l
	return {}


## Alguien distinto del último que llamó, salvo que la novia tenga prisa.
## `hay_piquete`: el jefe puede avisar de uno.
static func elegir(hay_piquete: bool) -> Dictionary:
	var pueden := {}
	for l: Dictionary in datos().llamadas:
		if l.has("cambio") or (l.get("efecto", "") == "desvio" and not hay_piquete) or not _toca(l):
			continue
		pueden.get_or_add(l.quien, []).append(l)
	if Probar.quien_llama() != "":
		pueden = {Probar.quien_llama(): pueden[Probar.quien_llama()]} if pueden.has(Probar.quien_llama()) else {}
	elif Guardado.leer("novia_prisa") and pueden.has("novia"):
		pueden = {"novia": pueden.novia}
	elif pueden.size() > 1:
		pueden.erase(Guardado.leer("ultima_llamada"))
	if pueden.is_empty():
		return {}
	# De las suyas, la que menos se ha oído
	var suyas: Array = pueden[pueden.keys().pick_random()]
	suyas.shuffle()
	var vistas: Dictionary = Guardado.leer("llamadas_oidas")
	suyas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return vistas.get(a.id, 0) < vistas.get(b.id, 0))
	return suyas[0]


static func _toca(l: Dictionary) -> bool:
	if l.get("efecto", "") == "propina" and not Ajustes.CON_PROPINAS:
		return false
	if l.quien == "jefe" and Partida.propio():
		return false  # ya no tiene jefe
	if l.quien == "novia" and Guardado.leer("corazones") <= 0:
		return false
	if l.quien == "amigo" and Guardado.leer("amigo_ignorado") >= Ajustes.AMIGO_AGUANTA:
		return false
	if l.get("efecto", "") == "oferta_fleje" and Producto.uno("fleje").parte < 0:
		return false  # no se venden flejes
	var si: Variant = l.get("solo_si")
	return not si is Dictionary or int(Guardado.leer("respuestas").get(si.get("id"), 0)) == int(si.get("respuesta", 0))


## Una cantidad del archivo: un número o el nombre de un valor de Ajustes.
static func euros(d: Dictionary) -> float:
	var v: Variant = d.get("euros", 0)
	if v is String:
		v = (Ajustes as Script).get_script_constant_map().get(v, 0)
	return float(v)


# --- Lo que pasa después -----------------------------------------------------

static func ha_sonado(l: Dictionary) -> void:
	Guardado.escribir("ultima_llamada", l.quien, false)
	if l.quien == "novia":
		Guardado.escribir("novia_prisa", false, false)
	var vistas: Dictionary = Guardado.leer("llamadas_oidas")
	vistas[l.id] = vistas.get(l.id, 0) + 1
	Guardado.guardar()


static func cogida(l: Dictionary) -> void:
	Guardado.sumar("llamadas_cogidas", 1)
	if l.quien == "amigo":
		Guardado.escribir("amigo_ignorado", 0.0, false)
	elif l.quien == "novia":
		Guardado.escribir("maquina_novia", 0.0, false)
	Guardado.guardar()


## No se ha cogido. Lo de la novia y el jefe depende de la excusa.
static func ignorada(l: Dictionary) -> void:
	if l.quien == "amigo":
		Guardado.sumar("amigo_ignorado", 1)
		Guardado.guardar()


## Lo que pasa con la novia según la excusa. Devuelve lo que dice al cortar, si corta.
static func excusa_novia(como: String) -> String:
	if como == "buena":
		Guardado.escribir("novia_conocida", true)
		return ""
	Guardado.escribir("novia_prisa", como == "mala", false)
	return mover_corazones(-1)


## Ha saltado el contestador. Devuelve el mensaje que se lee, o nada si no deja ninguno.
## Lo del jefe lo hace viaje.gd.
static func al_contestador(l: Dictionary) -> String:
	match l.quien:
		"novia":
			Guardado.escribir("novia_conocida", true, false)
			Guardado.sumar("maquina_novia", 1)
			Guardado.guardar()
			if Guardado.leer("maquina_novia") >= 2:
				var corta := mover_corazones(-1)
				return corta if corta != "" else String(persona("novia").otra_vez)
		"amigo":
			Guardado.escribir("invitacion", l.id)
		"comercial":
			if not l.has("efecto"):
				return ""  # solo pasan las ofertas buenas
			aplicar(l)
	return l.texto


# --- Excusas -----------------------------------------------------------------

## Las tres respuestas de una situación, barajadas.
static func excusas(id: String) -> Array:
	var lista: Array = datos().excusas[id].respuestas.duplicate()
	lista.shuffle()
	return lista


## Cómo se la toma. {"como", "texto", "cara", "gesto"}. Repetida seguida, ya no cuela.
## `r` vacía: no ha elegido a tiempo.
static func juzgar(id: String, r: Dictionary) -> Dictionary:
	var quien: String = datos().excusas[id].quien
	var como: String = r.get("como", "normal")
	var dadas: Dictionary = Guardado.leer("excusas")
	var esta := "%s|%s" % [id, r.get("texto", "")]
	var repetida: bool = not r.is_empty() and dadas.get(quien, "") == esta
	if repetida:
		como = "mala"
	dadas[quien] = esta
	Guardado.guardar()
	var reaccion: Dictionary = persona(quien).reacciones[como]
	return {"como": como, "parte": Ajustes.EXCUSA[como], "cara": reaccion.get("cara", persona(quien).cara),
		"gesto": "" if reaccion.has("cara") else {"buena": "cara_contento", "normal": "", "mala": "cara_triste"}[como],  # solo si no tiene cara para eso
		"texto": datos().excusa_repetida if repetida else r.get("dice", reaccion.texto)}


## Se ha contestado `i`, desde 0. Devuelve lo que dice al cortar, si corta.
static func contestada(l: Dictionary, i: int) -> String:
	Guardado.leer("respuestas")[l.id] = i + 1
	var r: Dictionary = l.respuestas[i]
	aplicar(r)
	return mover_corazones(1 if r.get("bien", false) else -1) if l.quien == "novia" else ""


## Suma o quita un corazón. Si se acaban, la novia corta: devuelve lo que dice.
static func mover_corazones(n: int) -> String:
	var antes: float = Guardado.leer("corazones")
	if antes <= 0:
		return ""
	Guardado.escribir("novia_conocida", true, false)
	Guardado.escribir("corazones", clampf(antes + n, 0, Ajustes.CORAZONES))
	if Guardado.leer("corazones") > 0:
		return ""
	Guardado.escribir("pedido_ruptura", Guardado.leer("pedido"))
	return persona("novia").corta


## Los efectos que no dependen del viaje. "propina" y "desvio" los lleva viaje.gd.
static func aplicar(d: Dictionary) -> void:
	match d.get("efecto", ""):
		"gasto_ya":
			Partida.gastar(euros(d), d.get("motivo", ""))
		"gasto_al_cobrar":
			Partida.apuntar(d.get("motivo", ""), -euros(d))
		"fiesta":
			Partida.gastar(euros(d), d.get("motivo", ""))
			Guardado.escribir("pedido_fiesta", Guardado.leer("pedido"), false)
		"oferta_tienda", "oferta_fleje":
			Guardado.escribir("oferta", String(d.efecto).trim_prefix("oferta_"), false)
			Guardado.escribir("oferta_pedido", Guardado.leer("pedido"), false)
	Guardado.guardar()


## La oferta que vale ahora: "tienda", "fleje" o nada. Dura hasta que se carga el
## siguiente pedido.
static func oferta() -> String:
	var suyo: float = Guardado.leer("oferta_pedido")
	var pedido: float = Guardado.leer("pedido")
	var vale: bool = pedido == suyo or (pedido == suyo + 1 and Guardado.leer("fase") == "carga")
	return Guardado.leer("oferta") if vale else ""
