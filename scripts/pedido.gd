class_name Pedido
## Inventa cada pedido: palets, obstáculos, tiempo y camino hasta el destino.
## Sale siempre igual con el mismo número y la misma semilla, así se puede repetir
## o seguir otro día. Cuánto se endurece está en ajustes.gd.

const ESTANDAR: TipoPalet = preload("res://datos/palets/estandar.tres")
const ALTO: TipoPalet = preload("res://datos/palets/alto.tres")
const PESADO: TipoPalet = preload("res://datos/palets/pesado.tres")
const NEVERA: TipoPalet = preload("res://datos/palets/nevera.tres")
const TIPOS := {"estandar": ESTANDAR, "alto": ALTO, "pesado": PESADO, "nevera": NEVERA}
const CAJAS := {
	"carton": preload("res://datos/cajas/carton_simple.tres"),
	"carton_reforzado": preload("res://datos/cajas/carton_reforzado.tres"),
	"plastico": preload("res://datos/cajas/plastico.tres"),
	"metalica": preload("res://datos/cajas/metalica.tres"),
}
const COCHES := ["azul", "rojo", "furgoneta", "tractor"]
## Sitios para baches y huecos, entre las columnas de palets y dejando un pasillo a la
## altura 480 y libres los flejes y el estante. En el primero, delante de la rampa, nunca
## hay hueco.
const SITIOS_SUELO: Array[Vector2] = [Vector2(640, 455), Vector2(430, 445), Vector2(494, 520),
	Vector2(786, 520), Vector2(900, 450), Vector2(196, 480)]


static var _montados := {}  # los palets ya hechos con cada caja


static func _dado(semilla: int, para: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = semilla * 10 + para
	return d


## El minijuego de este pedido, o nada si es una carga normal.
static func especial(n: int) -> String:
	if de_vuelta():
		return ""
	if Probar.activa:
		return Probar.especial()
	var j := Vueltas.juego(n)
	return "" if j == "almacen" else j


## Si vuelve al taller con palets de un cliente: un viaje corto y normal.
static func de_vuelta() -> bool:
	return Guardado.leer("fase") == "vuelta"


## Las cajas que lleva el camión. Los palets de otros, siempre de cartón.
static func caja() -> String:
	return "carton" if de_vuelta() else Guardado.leer("caja")


## Si la carga son neveras.
static func de_neveras(n: int) -> bool:
	return especial(n) in ["neveras", "curling"]


## Si no hay palets que precintar: neveras o la moto.
static func sin_flejes(n: int) -> bool:
	return de_neveras(n) or especial(n) == "moto"


## Si el viaje es por la carretera helada.
static func helado(n: int) -> bool:
	return especial(n) in ["helada", "curling"]


## El palet con las cajas elegidas para este pedido. Los que no son de Alex, siempre de cartón.
static func tipo(id: String, ajeno := false) -> TipoPalet:
	var cual: String = "carton" if ajeno else caja()
	var clave := id + cual
	if not _montados.has(clave):
		_montados[clave] = TIPOS[id].con_caja(CAJAS[cual])
	return _montados[clave]


## Las cajas que tiene Alex, de peor a mejor.
static func cajas_compradas() -> Array:
	return CAJAS.keys().filter(func(id: String) -> bool: return id == "carton" or Partida.tiene(id))


## Los palets que hay que cargar. Con el toro son más, porque se apilan. Los seis
## primeros van en el suelo y los demás, encima de ellos.
static func palets(n: int, semilla: int, toro: bool) -> Array[TipoPalet]:
	if n == 1 and not toro:
		return Ajustes.PALETS_PRUEBA_1.duplicate()
	var d := _dado(semilla, 1)
	var cuantos := Ajustes.PALETS_TRASPALETA
	if toro:
		@warning_ignore("integer_division")
		cuantos = clampi(5 + (n + 1) / 2, Ajustes.PALETS_TORO_MIN, Ajustes.PALETS_TORO_MAX)
	@warning_ignore("integer_division")
	var pesados := d.randi_range(1, maxi(1, cuantos / 4))
	@warning_ignore("integer_division")
	var altos := clampi(1 + int(n * 0.5) + d.randi_range(-1, 1), 1, (cuantos + 1) / 3)
	if de_neveras(n):
		var neveras: Array[TipoPalet] = []
		neveras.resize(cuantos)
		neveras.fill(NEVERA)
		return neveras
	# Los que salen encima de otros están sobre los primeros, que no pueden ser torres
	var encima := maxi(0, cuantos - Ajustes.SITIOS_ALMACEN)
	var torres: Array[TipoPalet] = []
	var bajos: Array[TipoPalet] = []
	for i in altos:
		torres.append(ALTO)
	for i in cuantos - altos:
		bajos.append(PESADO if i < pesados else ESTANDAR)
	_barajar(bajos, d)
	# Arriba, torres o estándar: un pesado aplastaría las cajas
	var arriba: Array[TipoPalet] = []
	for i in encima:
		var normal := bajos.find(ESTANDAR)
		# Tienen que quedar bajos de sobra para poner debajo
		if torres.is_empty() or (normal >= 0 and bajos.size() > encima and d.randf() < 0.4):
			arriba.append(bajos.pop_at(normal))
		else:
			arriba.append(torres.pop_back())
	var lista: Array[TipoPalet] = []
	for i in encima:
		lista.append(bajos.pop_back())
	var resto: Array[TipoPalet] = bajos + torres
	_barajar(resto, d)
	lista.append_array(resto)
	lista.append_array(arriba)
	return lista


## Si al cargar hay más camiones que el nuestro. Ver camiones.gd
static func con_camiones(n: int) -> bool:
	return especial(n) == "muelle" or (Probar.actual.id == "vaciar" if Probar.activa else Cortos.con_camion(n) or dos_camiones(n))


## Uno que vaciar y el nuestro, a la vez.
static func dos_camiones(n: int) -> bool:
	return not de_vuelta() and n in Ajustes.DOS_CAMIONES and n <= Vueltas.ultimo() and not Guardado.leer("primera_hecha") and especial(n) in ["torre", "contrarreloj"]


static func _barajar(lista: Array, d: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := d.randi_range(0, i)
		var x: Variant = lista[i]
		lista[i] = lista[j]
		lista[j] = x


## Al cargar hay más tiempo, para las placas y los flejes. Es el mismo con enflejadora:
## lo que se gana con ella se cobra.
static func segundos_almacen(n: int, cuantos: int, descarga: bool) -> float:
	var por_palet := maxf(Ajustes.SEGUNDOS_PALET_MIN, Ajustes.SEGUNDOS_PALET * pow(Ajustes.MAS_RAPIDO, n - 1))
	if Partida.tiene("toro"):
		por_palet = Ajustes.SEGUNDOS_PALET_TORO
	var extra := 0.0 if descarga else Ajustes.SEGUNDOS_PLACAS + cuantos * Ajustes.SEGUNDOS_FLEJES
	return roundf(Ajustes.SEGUNDOS_BASE + cuantos * por_palet + extra)


## {baches, huecos} del almacén de destino del pedido `n`: cada vez más.
const DELANTE_DEL_FILM := Vector2(196, 480)  ## Aquí puede haber un bache, pero no un hueco: el toro no llegaría

static func suelo(n: int, semilla: int) -> Dictionary:
	var d := _dado(semilla, 3)
	var sitios := SITIOS_SUELO.slice(1)
	_barajar(sitios, d)
	@warning_ignore("integer_division")
	var cuantos_huecos := mini(1 + n / 3, 3)
	@warning_ignore("integer_division")
	var cuantos_baches := mini(1 + n / 2, 3)
	var baches: Array[Vector2] = []
	var huecos: Array[Vector2] = []
	for s: Vector2 in sitios:
		if s != DELANTE_DEL_FILM and huecos.size() < cuantos_huecos and huecos.all(func(h: Vector2) -> bool: return h.distance_to(s) > Ajustes.SEPARA_HUECOS):
			huecos.append(s)
	baches.assign(sitios.filter(func(s: Vector2) -> bool: return s not in huecos).slice(0, cuantos_baches))
	if d.randf() < 0.5:
		baches.append(SITIOS_SUELO[0])
	return {"baches": baches, "huecos": huecos}


# --- Camino ------------------------------------------------------------------

## Camino al azar: {recorrido, salida, llegada, cortes}. Avanza siempre hacia un lado del
## mapa y va haciendo eses, así nunca se cruza consigo mismo.
static func camino(n: int, semilla: int) -> Dictionary:
	var d := _dado(semilla, 4)
	var adelante: Vector2i = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][d.randi() % 4]
	var lado := Vector2i(-adelante.y, adelante.x)
	var celdas: Array[Vector2i] = [Vector2i.ZERO]
	var rotondas: Array[Vector2i] = []
	var cruces := {}  # casilla -> lados por los que sale otra carretera
	var nieve := helado(n)
	var largo := Ajustes.CAMINO_CURLING if especial(n) == "curling" else mini(Ajustes.CAMINO_BASE + n * Ajustes.CAMINO_PASO, Ajustes.CAMINO_MAX)
	largo = Ajustes.CAMINO_VUELTA if de_vuelta() else Probar.largo_camino(largo)
	var deriva := 0
	var ramales := {}  # casilla -> lados por los que sale o entra un desvío
	var desvios := []
	var cortadas := 0 if nieve else Probar.piquetes(Ajustes.PIQUETES[Vueltas.grado(n)] if especial(n) == "cambio" else 0)
	var atajos := 0 if nieve or cortadas > 0 or n < Ajustes.PEDIDO_ATAJOS else (2 if largo >= Ajustes.ATAJOS_LARGO else 1)
	var vuelta := 0
	_tramo(celdas, adelante, 5)
	while celdas.size() < largo or desvios.size() < cortadas + atajos:
		vuelta += 1
		if vuelta % 2 == 0 and desvios.size() < cortadas:
			desvios.append(_cortar(celdas, adelante, lado, ramales, d))
			continue
		if vuelta % 2 == 0 and desvios.size() < cortadas + atajos:
			desvios.append(_atajar(celdas, adelante, lado, ramales, 1 if d.randf() < 0.5 else -1))
			continue
		var s := 1 if d.randf() < 0.5 else -1
		if absi(deriva) > 3:
			s = -signi(deriva)
		var k := d.randi_range(2, 3)
		_tramo(celdas, lado * s, k)
		deriva += s * k
		match d.randi() % (3 if nieve else 4):  # con nieve no hay rotondas
			0:
				_tramo(celdas, adelante, d.randi_range(2, 4))
			1, 2:
				_tramo(celdas, adelante, 2)
				var salidas: Array = [[lado, -lado], [lado], [-lado]][d.randi() % 3]
				cruces[celdas[-1]] = salidas
				_tramo(celdas, adelante, 2)
			3:
				_tramo(celdas, adelante, 3)
				rotondas.append(celdas[-1])
				cruces[celdas[-1]] = [lado, -lado]
				_tramo(celdas, adelante, 3)
	# La dirección nueva sale por un cruce, ya cerca del final
	var otra: Array[Vector2i] = []
	if cambio(n, semilla) == "direccion":
		_tramo(celdas, adelante, 2)
		var cruce := celdas[-1]
		var hacia := lado * (1 if d.randf() < 0.5 else -1)
		otra.append(cruce)
		_tramo(otra, hacia, 5)
		otra.pop_front()
		ramales[cruce] = [hacia]
		_tramo(celdas, adelante, 2)
	_tramo(celdas, adelante, 3)

	# Letras del mapa
	var letras := {}
	for i in celdas.size():
		var c := celdas[i]
		if i < 3:
			letras[c] = "═" if adelante.x != 0 else "║"
		elif i == 3:
			letras[c] = {Vector2i.RIGHT: ">", Vector2i.LEFT: "<", Vector2i.DOWN: "v", Vector2i.UP: "^"}[adelante]
		else:
			var lados: Array = [celdas[i - 1] - c, celdas[i + 1] - c if i < celdas.size() - 1 else adelante]
			lados.append_array(cruces.get(c, []))
			lados.append_array(ramales.get(c, []))
			letras[c] = _letra(lados)
	for v: Dictionary in desvios:
		for camino_otro: Array in v.caminos:
			var todo: Array = [v.desde] + camino_otro + [v.hasta]
			for i in range(1, todo.size() - 1):
				letras[todo[i]] = _letra([todo[i - 1] - todo[i], todo[i + 1] - todo[i]])
	for i in otra.size():
		var hacia := otra[1] - otra[0]
		letras[otra[i]] = _letra([-hacia, hacia])
	for r in rotondas:
		for y in range(-1, 2):
			for x in range(-1, 2):
				letras[r + Vector2i(x, y)] = "o"
		letras[r] = "O"
	var zona := Rect2i(celdas[0], Vector2i.ONE)
	for c: Vector2i in letras:
		zona = zona.merge(Rect2i(c, Vector2i.ONE))
	# Aire a los lados, para que no se vea dónde se acaban las otras carreteras
	zona = zona.grow_individual(absi(lado.x) * 2, absi(lado.y) * 2, absi(lado.x) * 2, absi(lado.y) * 2)
	for c: Vector2i in cruces:
		for s: Vector2i in cruces[c]:
			var q := c + s * (2 if c in rotondas else 1)
			while zona.has_point(q):
				letras[q] = _letra([s, -s])
				q += s

	if otra:
		# Sigue hasta el borde del mapa, como las demás
		var hacia := otra[1] - otra[0]
		var q := otra[-1] + hacia
		while zona.has_point(q):
			letras[q] = _letra([hacia, -hacia])
			q += hacia

	var r := Recorrido.new()
	for y in zona.size.y:
		var linea := ""
		for x in zona.size.x:
			linea += letras.get(zona.position + Vector2i(x, y), ".")
		r.mapa.append(linea)
	for c in celdas:
		r.ruta.append(c - zona.position)
	var cortes := []
	for c: Vector2i in cruces:
		for s: Vector2i in cruces[c]:
			cortes.append([c - zona.position, s, 400.0 if c in rotondas else 300.0])
	for v: Dictionary in desvios:
		for clave in ["desde", "hasta", "piquete"]:
			if v.has(clave):
				v[clave] -= zona.position
		for camino_otro: Array in v.caminos:
			for i in camino_otro.size():
				camino_otro[i] -= zona.position
	# La ruta entera hasta la dirección nueva. El cruce es la sexta casilla por el final
	var ruta_otra: Array[Vector2i] = []
	if otra:
		var entera := r.ruta_completa()
		ruta_otra.assign(entera.slice(0, entera.size() - 5))
		for c in otra:
			ruta_otra.append(c - zona.position)
	return {"recorrido": r, "otra": ruta_otra, "salida": r.ruta[1], "llegada": r.ruta[-3], "cortes": cortes, "desvios": desvios}


## Si el jefe o el cliente cambian la entrega de este pedido y cómo. Vacío: no cambia nada.
static func cruzados(n: int, semilla: int, cuantos: int) -> Array[bool]:
	var lista: Array[bool] = []
	lista.resize(cuantos)
	if n < Ajustes.PEDIDO_CRUZADOS or de_neveras(n) or cuantos == 0:
		return lista
	var d := _dado(semilla, 13)
	var cuantos_cruzados: float = Ajustes.CRUZADOS_VUELTA[Vueltas.grado(n) if especial(n) == "" else 0]
	for i in cuantos:
		lista[i] = d.randf() < cuantos_cruzados
	lista[d.randi() % cuantos] = true
	return lista


static func cambio(n: int, semilla: int) -> String:
	if Probar.activa:
		return Probar.cambio()
	if especial(n) != "cambio":
		return ""
	return ["obras", "espera", "direccion"][_dado(semilla, 9).randi() % 3]


## Una recta cortada por un piquete y uno o dos caminos para rodearla, uno más corto.
static func _cortar(celdas: Array[Vector2i], adelante: Vector2i, lado: Vector2i, ramales: Dictionary, d: RandomNumberGenerator) -> Dictionary:
	_tramo(celdas, adelante, 2)
	var desde := celdas[-1]
	_tramo(celdas, adelante, 4)
	var hasta := celdas[-1]
	_tramo(celdas, adelante, 2)
	var s := 1 if d.randf() < 0.5 else -1
	var lados: Array = [[lado * s, 2]]
	if d.randf() < 0.65:
		lados.append([-lado * s, 3])
	var caminos := []
	for l: Array in lados:
		var otro := []
		for i in range(1, l[1] + 1):
			otro.append(desde + l[0] * i)
		for i in range(1, 5):
			otro.append(desde + l[0] * l[1] + adelante * i)
		for i in range(l[1] - 1, 0, -1):
			otro.append(hasta + l[0] * i)
		caminos.append(otro)
	ramales[desde] = lados.map(func(l: Array) -> Vector2i: return l[0])
	ramales[hasta] = ramales[desde]
	return {"desde": desde, "hasta": hasta, "piquete": desde + adelante * 2, "caminos": caminos}


## La carretera da un rodeo y, de frente, un camino lo ataja: más corto y lleno de hoyos.
static func _atajar(celdas: Array[Vector2i], adelante: Vector2i, lado: Vector2i, ramales: Dictionary, s: int) -> Dictionary:
	_tramo(celdas, adelante, 2)
	var desde := celdas[-1]
	_tramo(celdas, lado * s, 2)
	_tramo(celdas, adelante, 4)
	_tramo(celdas, -lado * s, 2)
	var hasta := celdas[-1]
	_tramo(celdas, adelante, 2)
	ramales[desde] = [adelante]
	ramales[hasta] = [-adelante]
	return {"desde": desde, "hasta": hasta, "atajo": true, "caminos": [[desde + adelante, desde + adelante * 2, desde + adelante * 3]]}


static func _tramo(celdas: Array[Vector2i], hacia: Vector2i, cuantas: int) -> void:
	for i in cuantas:
		celdas.append(celdas[-1] + hacia)


## La pieza de 2 carriles que sale por esos lados.
static func _letra(lados: Array) -> String:
	var n := Vector2i.UP in lados
	var s := Vector2i.DOWN in lados
	var e := Vector2i.RIGHT in lados
	var o := Vector2i.LEFT in lados
	var clave := ("n" if n else "") + ("s" if s else "") + ("e" if e else "") + ("o" if o else "")
	return {"eo": "─", "ns": "│", "se": "┌", "so": "┐", "ne": "└", "no": "┘", "nse": "├", "nso": "┤",
		"seo": "┬", "neo": "┴", "nseo": "┼"}[clave]


static func segundos_viaje(n: int, distancia: float) -> float:
	var holgura := maxf(Ajustes.HOLGURA_VIAJE_MIN, Ajustes.HOLGURA_VIAJE * pow(Ajustes.MAS_RAPIDO, n - 1))
	if especial(n) == "contrarreloj":
		holgura = Ajustes.HOLGURA_CONTRARRELOJ[Vueltas.grado(n)]
	elif helado(n):
		holgura *= Ajustes.HIELO_HOLGURA
	# Con cajas que pesan corre menos: el tiempo cuenta con ello
	return roundf(distancia / (Ajustes.CAMION_VELOCIDAD * Partida.lastre("corre")) * holgura + 6.0 + (Ajustes.SEGUNDOS_RIVALES if especial(n) == "rivales" else 0.0))


## Baches de la carretera: px desde el principio. Cada vez más juntos.
static func baches_camino(n: int, semilla: int, desde: float, hasta: float) -> Array[float]:
	var d := _dado(semilla, 7)
	var hueco := maxf(Ajustes.HUECO_BACHES_MIN, Ajustes.HUECO_BACHES - 80.0 * (n - 1))
	var lista: Array[float] = []
	var s := desde + 900.0
	while s < hasta - 500.0:
		lista.append(s)
		s += hueco * d.randf_range(0.75, 1.3)
	return lista


## Quién cruza la carretera: [tipo, px desde el principio, lado]. Cerca de la salida y del
## destino, gente y animales de casa; por el medio, los del campo.
static func cruces_camino(n: int, semilla: int, desde: float, hasta: float) -> Array:
	var d := _dado(semilla, 8)
	var hueco := maxf(Ajustes.HUECO_CRUCES_MIN, Ajustes.HUECO_CRUCES - 100.0 * (n - 1))
	var lista := []
	var s := desde + 1500.0
	while s < hasta - 500.0:
		var pueblo := s < desde + 2600.0 or s > hasta - 2200.0
		var tipos := (["nino", "anciana", "perro", "gato", "gallina"] if pueblo else (["alce"] if helado(n) else ["vaca", "oveja", "jabali", "alce"])).filter(Cruce.hay_dibujo)
		lista.append([tipos[d.randi() % tipos.size()], s, 1 if d.randf() < 0.5 else -1])
		s += hueco * d.randf_range(0.75, 1.3)
	return lista


## Coches de un sentido: [tipo, px desde el principio]. Cada vez más juntos.
static func trafico(n: int, semilla: int, largo: float, vuelta: bool) -> Array:
	var d := _dado(semilla, 6 if vuelta else 5)
	var hueco := maxf(1000.0, 2300.0 - 120.0 * n) if vuelta else maxf(1700.0, 3600.0 - 180.0 * n)
	if especial(n) == "cambio":
		hueco *= 1.8  # carretera tranquila, para que el jefe pueda llamar
	if vuelta and especial(n) == "rivales":
		hueco *= 2.0  # para adelantar hay que meterse en el carril contrario
	var policia := _dado(semilla, 11 if vuelta else 10)
	var lista := []
	var s := d.randf_range(300, 900) if vuelta else 2600.0
	while s < largo - 1200.0:
		var tipo_coche: String = COCHES[d.randi() % COCHES.size()]
		if n >= Ajustes.PEDIDO_LLAMADAS and policia.randf() < Ajustes.PATRULLAS:
			tipo_coche = "policia"
		lista.append([tipo_coche, s])
		s += hueco * d.randf_range(0.8, 1.25)
	if especial(n) == "rivales" and not vuelta:
		var sitios: Array = Ajustes.RIVALES[Vueltas.grado(n)].map(func(f: float) -> float: return f * largo)
		lista = lista.filter(func(c: Array) -> bool: return sitios.all(func(r: float) -> bool: return absf(c[1] - r) > 1100))
		for r: float in sitios:
			lista.append(["rival", r])
	return lista


## Lo que hay en la carretera helada: [qué, px desde el principio].
static func hielo_camino(n: int, semilla: int, desde: float, hasta: float) -> Array:
	var d := _dado(semilla, 12)
	var lista := []
	var cada := {"placa_hielo": Ajustes.HIELO_PLACAS, "monticulo_nieve": Ajustes.HIELO_NIEVE, "camion_nevado": Ajustes.HIELO_APARCADOS}
	for que: String in cada:
		if que != "camion_nevado":
			cada[que] *= Ajustes.HIELO_JUNTAS[Vueltas.grado(n)]
		var s: float = desde + 700.0 + cada[que] * d.randf_range(0.2, 0.6)
		while s < hasta - 500.0:
			lista.append([que, s])
			s += cada[que] * d.randf_range(0.75, 1.3)
	return lista
