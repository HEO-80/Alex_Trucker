class_name Pedido
## Inventa cada pedido: palets, obstáculos, tiempo y camino hasta el destino.
## Sale siempre igual con el mismo número y la misma semilla, así se puede repetir
## o seguir otro día. Cuánto se endurece está en ajustes.gd.

const ESTANDAR: TipoPalet = preload("res://datos/palets/estandar.tres")
const ALTO: TipoPalet = preload("res://datos/palets/alto.tres")
const PESADO: TipoPalet = preload("res://datos/palets/pesado.tres")
const TIPOS := {"estandar": ESTANDAR, "alto": ALTO, "pesado": PESADO}
const COCHES := ["azul", "rojo", "furgoneta", "tractor"]
## Sitios para baches y huecos, entre las columnas de palets y dejando un pasillo a la
## altura 480. En el primero, delante del camión, nunca hay hueco.
const SITIOS_SUELO: Array[Vector2] = [Vector2(640, 450), Vector2(348, 450), Vector2(494, 512),
	Vector2(786, 512), Vector2(932, 450), Vector2(1090, 450), Vector2(196, 465)]


static func _dado(semilla: int, para: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = semilla * 10 + para
	return d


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


static func _barajar(lista: Array, d: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := d.randi_range(0, i)
		var x: Variant = lista[i]
		lista[i] = lista[j]
		lista[j] = x


static func segundos_almacen(n: int, cuantos: int) -> float:
	var por_palet := maxf(Ajustes.SEGUNDOS_PALET_MIN, Ajustes.SEGUNDOS_PALET * pow(Ajustes.MAS_RAPIDO, n - 1))
	return roundf(Ajustes.SEGUNDOS_BASE + cuantos * por_palet)


## {baches, huecos}: cada vez más.
static func suelo(n: int, semilla: int, descarga: bool) -> Dictionary:
	var d := _dado(semilla, 3 if descarga else 2)
	var sitios := SITIOS_SUELO.slice(1)
	_barajar(sitios, d)
	@warning_ignore("integer_division")
	var cuantos_huecos := mini(1 + n / 3, 3)
	@warning_ignore("integer_division")
	var cuantos_baches := mini(1 + n / 2, 3)
	var baches: Array[Vector2] = []
	var huecos: Array[Vector2] = []
	huecos.assign(sitios.slice(0, cuantos_huecos))
	baches.assign(sitios.slice(cuantos_huecos, cuantos_huecos + cuantos_baches))
	if not descarga and d.randf() < 0.5:  # al descargar no se podría esquivar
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
	var largo := mini(Ajustes.CAMINO_BASE + n * Ajustes.CAMINO_PASO, Ajustes.CAMINO_MAX)
	var deriva := 0
	_tramo(celdas, adelante, 5)
	while celdas.size() < largo:
		var s := 1 if d.randf() < 0.5 else -1
		if absi(deriva) > 3:
			s = -signi(deriva)
		var k := d.randi_range(2, 3)
		_tramo(celdas, lado * s, k)
		deriva += s * k
		match d.randi() % 4:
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
			letras[c] = _letra(lados)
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
	return {"recorrido": r, "salida": r.ruta[1], "llegada": r.ruta[-3], "cortes": cortes}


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
	return roundf(distancia / Ajustes.CAMION_VELOCIDAD * holgura + 6.0)


## Coches de un sentido: [tipo, px desde el principio]. Cada vez más juntos.
static func trafico(n: int, semilla: int, largo: float, vuelta: bool) -> Array:
	var d := _dado(semilla, 6 if vuelta else 5)
	var hueco := maxf(1000.0, 2300.0 - 120.0 * n) if vuelta else maxf(1700.0, 3600.0 - 180.0 * n)
	var lista := []
	var s := d.randf_range(300, 900) if vuelta else 2600.0
	while s < largo - 1200.0:
		lista.append([COCHES[d.randi() % COCHES.size()], s])
		s += hueco * d.randf_range(0.8, 1.25)
	return lista
