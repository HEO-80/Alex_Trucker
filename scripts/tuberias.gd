class_name Tuberias
extends RefCounted
## El puzle de las averías, sin nada que se vea: el tablero, los cambios y el líquido.
## Los tableros se hacen partiendo de un camino bueno y desordenándolo, así todos tienen
## solución. Girar no la quita: devolver un tubo a como estaba recupera ese giro.
## Se juega en averia.gd.

enum { ESPERA, CORRE, GANA, PIERDE }
enum { NORMAL, RAPIDO, LENTO }

const LADOS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const DERECHA := 0
const IZQUIERDA := 2

var n := 4
## Una por casilla: {forma, giro, ritmo, tapada, fija}. Forma: "recto", "curvo", "cruce",
## "vacia" o "bloque". Sin girar, el recto va en horizontal y el curvo, de la izquierda a abajo.
var piezas: Array[Dictionary] = []
var entrada := 0  ## La fila de la válvula, a la izquierda
var salida := 0  ## La del manómetro, a la derecha
var camino: Array[Vector2i] = []  ## Por dónde iría el líquido con todo en su sitio
var solucion: Array[Dictionary] = []  ## Las piezas como estaban antes de desordenarlas

var estado := ESPERA
var casilla := Vector2i(-1, 0)  ## Donde está el líquido. x -1: la válvula. x n: el manómetro
var viene := IZQUIERDA  ## El lado por el que ha entrado
var avance := 0.0  ## De 0 a 1, lo que lleva de esa casilla
var llenas := {}  ## casilla -> lados por los que ha entrado el líquido


static func crear(nivel: Dictionary, semilla: int) -> Tuberias:
	var t := Tuberias.new()
	var d := RandomNumberGenerator.new()
	d.seed = semilla
	t.n = nivel.lado
	t._trazar(d, nivel.camino[0], nivel.camino[1])
	t.casilla = Vector2i(-1, t.entrada)
	t._llenar(d, nivel)
	t._desordenar(d, nivel.cambios)
	for p in t.piezas:
		p.era = p.giro
		p.tapada = not p.fija and d.randf() < nivel.tapadas
	return t


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < n and c.y < n


func en(c: Vector2i) -> Dictionary:
	return piezas[c.y * n + c.x]


# --- Hacer el tablero --------------------------------------------------------

## Un camino al azar de la válvula al manómetro, sin pasar dos veces por el mismo sitio.
func _trazar(d: RandomNumberGenerator, minimo: int, maximo: int) -> void:
	while true:
		entrada = d.randi_range(0, n - 1)
		camino = [Vector2i(0, entrada)]
		while camino.size() <= maximo:
			var ultima := camino[-1]
			if ultima.x == n - 1 and camino.size() >= minimo and d.randf() < 0.5:
				salida = ultima.y
				return
			var libres := LADOS.filter(func(l: Vector2i) -> bool: return dentro(ultima + l) and ultima + l not in camino)
			if libres.is_empty():
				break
			camino.append(ultima + libres[d.randi() % libres.size()])


static func _pieza(forma: String, giro := 0, ritmo := NORMAL) -> Dictionary:
	return {"forma": forma, "giro": giro, "ritmo": ritmo, "tapada": false, "fija": forma == "bloque"}


func _llenar(d: RandomNumberGenerator, nivel: Dictionary) -> void:
	piezas.resize(n * n)
	for i in camino.size():
		var c := camino[i]
		var antes := camino[i - 1] if i > 0 else c + LADOS[IZQUIERDA]
		var luego := camino[i + 1] if i < camino.size() - 1 else c + LADOS[DERECHA]
		piezas[c.y * n + c.x] = _tubo(LADOS.find(antes - c), LADOS.find(luego - c), _ritmo(d, nivel), d)
	var libres: Array[int] = []
	for i in n * n:
		if piezas[i].is_empty():
			libres.append(i)
	for i in nivel.bloques:
		if not libres.is_empty():
			piezas[libres.pop_at(d.randi() % libres.size())] = _pieza("bloque")
	for i in libres:
		var suerte := d.randf()
		if suerte < 0.3:
			piezas[i] = _pieza("vacia")
		elif suerte < 0.6:
			piezas[i] = _pieza("recto", d.randi() % 2, _ritmo(d, nivel))
		else:
			piezas[i] = _pieza("curvo", d.randi() % 4, NORMAL)
	solucion = piezas.duplicate(true)  # copia: girar un tubo no la cambia


static func _ritmo(d: RandomNumberGenerator, nivel: Dictionary) -> int:
	var suerte := d.randf()
	return RAPIDO if suerte < nivel.rapidos else (LENTO if suerte > 1.0 - nivel.lentos else NORMAL)


## El tubo que une esos dos lados. El curvo no lo hay lento.
static func _tubo(a: int, b: int, ritmo: int, d: RandomNumberGenerator) -> Dictionary:
	if (a + 2) % 4 == b:
		if d.randf() < 0.15:
			return _pieza("cruce")
		return _pieza("recto", a % 2, ritmo)
	for giro in 4:
		if a in [(1 + giro) % 4, (2 + giro) % 4] and b in [(1 + giro) % 4, (2 + giro) % 4]:
			return _pieza("curvo", giro, NORMAL if ritmo == LENTO else ritmo)
	return {}


## Saca de su sitio piezas del camino, de una en una, hasta que haya que hacer cambios.
func _desordenar(d: RandomNumberGenerator, cambios: int) -> void:
	var mal := camino.duplicate()
	var hechos := 0
	while hechos < cambios or not fallo_al_probar():
		var a: Vector2i = mal[d.randi() % mal.size()]
		var b := Vector2i(d.randi() % n, d.randi() % n)
		if a != b and not en(b).fija and not iguales(en(a), en(b)):
			_cambiar(a, b)
			hechos += 1


static func iguales(a: Dictionary, b: Dictionary) -> bool:
	return a.forma == b.forma and a.giro == b.giro and a.ritmo == b.ritmo


# --- Jugar -------------------------------------------------------------------

func destapar(c: Vector2i) -> bool:
	if not en(c).tapada or tiene_liquido(c):
		return false
	en(c).tapada = false
	return true


func tiene_liquido(c: Vector2i) -> bool:
	return llenas.has(c)


func se_mueve(c: Vector2i) -> bool:
	return not en(c).fija and not en(c).tapada and not tiene_liquido(c)


func cambiar(a: Vector2i, b: Vector2i) -> bool:
	if a == b or not se_mueve(a) or not se_mueve(b) or estado in [GANA, PIERDE]:
		return false
	_cambiar(a, b)
	return true


## Los que quedan por girar.
func giros() -> int:
	return Ajustes.TUBOS_GIRADOS - piezas.filter(girada).size()


static func girada(p: Dictionary) -> bool:
	return p.giro != p.era


## Uno ya girado se puede seguir girando sin gastar otro.
func se_gira(c: Vector2i) -> bool:
	return se_mueve(c) and en(c).forma in ["recto", "curvo"] and (girada(en(c)) or giros() > 0) and estado not in [GANA, PIERDE]


## Un cuarto de vuelta a la derecha.
func girar(c: Vector2i) -> bool:
	if not se_gira(c):
		return false
	en(c).giro = (en(c).giro + 1) % (2 if en(c).forma == "recto" else 4)
	return true


func _cambiar(a: Vector2i, b: Vector2i) -> void:
	var p := en(a)
	piezas[a.y * n + a.x] = en(b)
	piezas[b.y * n + b.x] = p


## Los lados por los que se conecta.
static func bocas(p: Dictionary) -> Array:
	match p.forma:
		"recto": return [p.giro, p.giro + 2]
		"curvo": return [(1 + p.giro) % 4, (2 + p.giro) % 4]
		"cruce": return [0, 1, 2, 3]
	return []


## Por dónde sale el líquido que entra por `lado`, o -1 si por ahí no puede entrar.
static func sale(p: Dictionary, lado: int) -> int:
	var b := bocas(p)
	if p.tapada or lado not in b:
		return -1
	if p.forma == "curvo":
		return b[1] if b[0] == lado else b[0]
	return (lado + 2) % 4


## Lo que corre el líquido aquí, comparado con un tubo normal.
func prisa() -> float:
	if not dentro(casilla):
		return 1.5
	return [1.0, Ajustes.TUBO_RAPIDO, Ajustes.TUBO_LENTO][en(casilla).ritmo]


func soltar() -> void:
	if estado == ESPERA:
		estado = CORRE


## `cuanto`: casillas de tubo normal que avanza.
func correr(cuanto: float) -> void:
	while estado == CORRE and cuanto > 0.0:
		var falta := (1.0 - avance) / prisa()
		if cuanto < falta:
			avance += cuanto * prisa()
			return
		cuanto -= falta
		avance = 1.0
		_pasar()


## A la casilla siguiente, o se derrama.
func _pasar() -> void:
	if casilla.x == n:
		estado = GANA
		return
	var hacia := DERECHA if casilla.x < 0 else sale(en(casilla), viene)
	var sigue := casilla + LADOS[hacia]
	if sigue == Vector2i(n, salida):
		casilla = sigue
		avance = 0.0
		viene = IZQUIERDA
		return
	var entra := (hacia + 2) % 4
	if not dentro(sigue) or sale(en(sigue), entra) < 0:
		estado = PIERDE
		return
	casilla = sigue
	viene = entra
	avance = 0.0
	if not llenas.has(sigue):
		llenas[sigue] = []
	llenas[sigue].append(entra)


## Dónde se derramaría si se soltara ya, sin tocar nada.
func fallo_al_probar() -> bool:
	return not llega_a_la_salida(piezas)


## Si con esas piezas, destapadas, el líquido llega al manómetro.
func llega_a_la_salida(con: Array[Dictionary]) -> bool:
	var c := Vector2i(0, entrada)
	var lado := IZQUIERDA
	for paso in n * n * 2:
		var p: Dictionary = con[c.y * n + c.x].duplicate()
		p.tapada = false
		var hacia := sale(p, lado)
		if hacia < 0:
			return false
		c += LADOS[hacia]
		if c == Vector2i(n, salida):
			return true
		if not dentro(c):
			return false
		lado = (hacia + 2) % 4
	return false


# --- Resolverlo: para las pruebas --------------------------------------------

## Los toques que lo arreglan, en orden: [casilla] descubre y [a, b] cambia.
func pasos_para_ganar() -> Array:
	var t := Tuberias.new()
	t.n = n
	t.piezas = piezas.duplicate(true)
	var pasos := []
	for c in camino:
		var quiere := solucion[c.y * n + c.x]
		if t.en(c).tapada:
			t.destapar(c)
			pasos.append([c])
		if iguales(t.en(c), quiere):
			continue
		for i in n * n:
			var o := Vector2i(i % n, i / n)
			if o in camino.slice(0, camino.find(c) + 1) or t.en(o).fija or not iguales(t.en(o), quiere):
				continue
			if t.en(o).tapada:
				t.destapar(o)
				pasos.append([o])
			t._cambiar(o, c)
			pasos.append([o, c])
			break
	return pasos
