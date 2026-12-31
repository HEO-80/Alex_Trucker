class_name Tiempos
## Lo que tarda Alex en cada cosa, para ajustar el tiempo que se da. Se apunta en un archivo aparte, el
## mismo para todas las partidas y para PRUEBAS, y se ve en Estadísticas. No cambia nada del juego.

const ARCHIVO := "user://tiempos.csv"
const MAXIMO := 600  ## Líneas que se guardan: las últimas
const CABECERA := "fecha;partida;pedido;que;maquina;palets;segundos;limite;acaba"
const DE_VERDAD := ["user://partida.json", Probar.RUTA]

static var ruta := ARCHIVO
static var activo := true  ## Las pruebas automáticas y los bots no cuentan


## `limite`: los segundos que había, o 0 si no hay reloj. `acaba`: a tiempo y bien.
static func anotar(que: String, segundos: float, limite := 0.0, acaba := true, palets := 0, maquina := "") -> void:
	if not activo or (ruta == ARCHIVO and Guardado.ruta not in DE_VERDAD):
		return
	var lineas := _lineas()
	lineas.append(";".join([Time.get_datetime_string_from_system(false, true), String(Guardado.leer("nombre")).replace(";", " "), str(int(Guardado.leer("pedido"))),
		que, maquina, str(palets), "%.1f" % segundos, str(roundi(limite)), "bien" if acaba else "mal"]))
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(CABECERA + "\n" + "\n".join(lineas.slice(-MAXIMO)) + "\n")
	f.close()


static func _lineas() -> Array:
	if not FileAccess.file_exists(ruta):
		return []
	return Array(FileAccess.get_file_as_string(ruta).split("\n", false)).slice(1)


## Por cada cosa: [qué, veces, la mejor, la media, la última, el tiempo que había]. Las que acabaron mal no
## cuentan, salvo para las veces. Primero, lo último que se ha jugado.
static func resumen() -> Array:
	var r := {}
	for l: String in _lineas():
		var c := l.split(";")
		if c.size() < 9:
			continue
		var que := c[3]
		var d: Dictionary = r.get(que, {"veces": 0, "segundos": [], "limite": 0})
		r.erase(que)
		r[que] = d
		d.veces += 1
		if c[8] == "bien":
			d.segundos.append(float(c[6]))
			d.limite = int(c[7])
	var lista := []
	for que: String in r:
		var s: Array = r[que].segundos
		var hay := not s.is_empty()
		lista.push_front([que, r[que].veces, s.min() if hay else 0.0, s.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(1, s.size()), s[-1] if hay else 0.0, r[que].limite])
	return lista
