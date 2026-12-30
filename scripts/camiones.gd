class_name Camiones
extends Node
## Los camiones que pasan por el muelle mientras Alex carga el suyo. En un pedido normal
## llega uno que hay que vaciar. Lo que se saca se queda en el muelle, y cada palet lleva escrito
## a dónde va: 1, 2 o 3, su camión; M, el muelle. Los de Alex son los del 2. En el muelle lleno
## llegan varios, para vaciar o para llenar, cada uno con su tiempo y su prisa. Si no hay
## puerta libre, hacen cola. Por los pasos de los lados entran palets, y también esperan.
## Lo que toca en cada puerta está en `nivel.muelle`: negativo, sacar; positivo, meter.

const NUESTRA := 1  ## La puerta del camión de Alex

enum { LIBRE, VIENE, AQUI, SE_VA }

const Nivel := preload("res://scripts/pantalla_1.gd")
const ENTRA := 0.7  ## Segundos que tarda un camión en arrimarse o en irse
const COLORES: Array[String] = ["trasera_verde", "trasera_naranja"]

var nivel: Nivel
var lleno := false  ## Muelle lleno: con tiempos, prisas y cola
var nuestros := 0  ## Palets que lleva el camión de Alex
var fase: Array[int] = [LIBRE, LIBRE, LIBRE]
var datos: Array[Dictionary] = [{}, {}, {}]  ## {palets, prisa, queda}. El nuestro, vacío
var por_venir: Array[Dictionary] = []  ## Los que aún no han llegado
var cola: Array[Dictionary] = []  ## Los que esperan puerta
var por_lado: Array[Array] = []  ## Palets que esperan sitio para entrar por los lados: [tipo, destino]
var euros := 0.0
var hechos := 0  ## Camiones terminados a tiempo
var idos := 0  ## Los que se han marchado sin terminar
var aviso := ""

var _total := 0
var _segundos := 0.0
var _hecho := 0  # palets de los camiones que ya se han ido
var _ver_aviso := 0.0
var _cada := 0.0  # segundos hasta el siguiente camión
var _lado := 0.0  # segundos hasta el siguiente palet por los lados
var _izquierda := true
var _color := 0
var trayendo: Array[Array] = []  ## Los que van por el paso ahora mismo


## Qué camiones llegan. "D": hay que vaciarlo. "C": hay que llenarlo. "!": con prisa.
## "^": ocupa la puerta del centro antes que el nuestro.
static func lista(n: int, semilla: int) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var opciones: Array = Ajustes.MUELLE_CAMIONES[mini(Vueltas.grado(n), Ajustes.MUELLE_CAMIONES.size() - 1)]
	var toro := int(Partida.tiene("toro"))
	for s: String in opciones[posmod(semilla, opciones.size())]:
		var cuantos: int = -Ajustes.MUELLE_SACAR[toro] if "D" in s else Ajustes.MUELLE_METER[toro]
		var tiempo: float = Ajustes.CAMION_BASE + absi(cuantos) * Ajustes.CAMION_PALET
		r.append({"palets": cuantos, "prisa": "!" in s, "centro": "^" in s,
			"queda": tiempo * (1.0 if "!" in s else Ajustes.CAMION_SIN_PRISA[Vueltas.grado(n)])})
	return r


func _init(p_nivel: Nivel, cuantos: int, semilla: int) -> void:
	nivel = p_nivel
	nuestros = cuantos
	lleno = Pedido.especial(nivel.pedido) == "muelle"
	_total = cuantos
	if not lleno:
		var trae: int = Ajustes.VACIAR_ANTES[int(Partida.tiene("toro"))]
		_total += trae
		_poner(0, {"palets": -trae, "prisa": false, "queda": INF})
		_poner(1, {})
		return
	por_venir = lista(nivel.pedido, semilla)
	for c in por_venir:
		_total += absi(c.palets)
		_segundos += absi(c.palets) * Ajustes.MUELLE_SEGUNDOS[int(c.palets > 0)] + maxi(0, -c.palets) * Ajustes.MUELLE_APARTAR[Vueltas.grado(nivel.pedido)]
	# Al empezar ya hay uno en cada puerta de los lados
	for i: int in [1, 0, 2]:
		var j := por_venir.find_custom(func(c: Dictionary) -> bool: return c.centro == (i == 1))
		if j >= 0:
			_poner(i, por_venir.pop_at(j))
	if fase[1] == LIBRE:
		_poner(1, {})
	_cada = Ajustes.CAMION_CADA


func _poner(i: int, c: Dictionary) -> void:
	fase[i] = AQUI
	datos[i] = c
	nivel.muelle[i] = c.get("palets", nuestros)


## Lo que se tarda, más o menos, con todos los camiones de los demás.
func segundos() -> float:
	return _segundos


func es_nuestro(i: int) -> bool:
	return fase[i] == AQUI and datos[i].is_empty()


func se_va(i: int) -> bool:
	return fase[i] != AQUI


func prisa(i: int) -> bool:
	return fase[i] == AQUI and datos[i].get("prisa", false)


## Segundos que le quedan. El nuestro no tiene prisa.
func queda(i: int) -> float:
	return datos[i].get("queda", INF) if fase[i] == AQUI else INF


## Palets que hacen falta en total y los que ya están.
func total() -> int:
	return _total


func hecho() -> int:
	var suma := _hecho
	for i in 3:
		if fase[i] == AQUI:
			suma += absi(nivel.muelle[i]) - nivel.falta_en(i)
	return suma


func listo() -> bool:
	if not es_nuestro(1) or nivel.falta_en(1) > 0 or cola or por_venir:
		return false
	return [0, 2].all(func(i: int) -> bool: return fase[i] in [LIBRE, SE_VA] or nivel.falta_en(i) == 0)


## Se ha perdido un palet suelto. Si era nuestro, uno menos en nuestro camión.
func uno_menos(destino: int) -> void:
	if destino == NUESTRA:
		if not es_nuestro(NUESTRA):
			_total -= 1
		elif nivel.falta_en(NUESTRA) > 0:
			nivel.muelle[NUESTRA] -= 1
			_total -= 1
		nuestros -= 1
	equilibrar()


## Los de Alex llevan las cajas que ha elegido; los demás, cartón.
static func tipo(id: String, destino: int) -> TipoPalet:
	return Pedido.tipo(id, destino not in [Palet.SIN_NUMERO, NUESTRA])


## Si ahora se puede meter un palet en ese camión.
func se_llena(i: int) -> bool:
	return fase[i] == AQUI and nivel.muelle[i] > 0 and nivel.falta_en(i) > 0


## Si a ese palet le falta algo: salir de su camión o entrar en el que pone.
func pendiente(p: Palet) -> bool:
	if p.casilla.x >= 0 and not nivel.traspaleta.lleva(p):
		return nivel.muelle[p.puerta] < 0 and fase[p.puerta] == AQUI
	return p.destino >= 0 and se_llena(p.destino)


## Que cada camión que se llena tenga los suyos. Los que falten entran por los lados. Los que se
## sacan de un camión nunca van a otro. Si uno se marcha sin terminar, los suyos se quedan en el muelle.
func equilibrar() -> void:
	for i in 3:
		var falta := 0
		if i == NUESTRA:
			falta = nuestros - nivel.palets.filter(func(p: Palet) -> bool: return p.destino == i and p.casilla.x >= 0 and not nivel.traspaleta.lleva(p)).size()
		elif fase[i] == AQUI and nivel.muelle[i] > 0:
			falta = nivel.falta_en(i)
		var libres := nivel.palets.filter(func(p: Palet) -> bool: return p.destino == i and (p.casilla.x < 0 or nivel.traspaleta.lleva(p)))
		libres.append_array(nivel.en_paradas().filter(func(p: Palet) -> bool: return p.destino == i))
		while libres.size() > falta and i != NUESTRA:
			libres.pop_back().numerar(Palet.AL_MUELLE)
		var suyo := func(x: Array) -> bool: return x[1] == i
		var hay: int = libres.size() + trayendo.filter(suyo).size() + nivel.por_volver(i)
		var fuera := por_lado.filter(suyo)
		while fuera.size() + hay > falta and fuera:
			por_lado.erase(fuera.pop_back())
		for k in falta - hay - fuera.size():
			var nuevo := [tipo("estandar", i), i]
			if i == NUESTRA:
				por_lado.append(nuevo)
			else:
				por_lado.push_front(nuevo)  # el suyo tiene el tiempo contado


func tic(delta: float) -> void:
	_ver_aviso -= delta
	if _ver_aviso <= 0:
		aviso = ""
	for i in 3:
		if fase[i] != AQUI or datos[i].is_empty():
			continue
		datos[i].queda -= Probar.pasa(delta)
		if nivel.falta_en(i) == 0:
			_terminar(i)
		elif datos[i].queda <= 0:
			_marcharse(i)
	_llegar(delta)
	_por_los_lados(delta)
	if nivel.estado == Almacen.Estado.JUGANDO and listo():
		nivel._ganar()


func _decir(texto: String) -> void:
	aviso = texto
	_ver_aviso = Ajustes.AVISO_MATERIAL


func _terminar(i: int) -> void:
	hechos += 1
	if lleno:
		euros += absi(nivel.muelle[i]) * Ajustes.MUELLE_LLENO_EUROS * (2 if datos[i].prisa else 1)
	_hecho += absi(nivel.muelle[i])
	Sonido.sonar("puntos")
	if lleno:
		nivel._reponer_flejes()
		_decir("¡CAMIÓN LISTO!")
	_salir(i)


## Se acabó su tiempo: se va como esté y no se cobra.
func _marcharse(i: int) -> void:
	idos += 1
	_total -= absi(nivel.muelle[i])
	_decir("¡UN CAMIÓN SE HA IDO SIN TERMINAR! NO SE COBRA")
	_salir(i)


func _salir(i: int) -> void:
	fase[i] = SE_VA
	equilibrar()
	Sonido.sonar("claxon", -6)
	# Con Alex dentro no arranca
	while nivel._dentro(i):
		if nivel.parada_en(i):
			_decir("EL CAMIÓN %d NO PUEDE SALIR: QUITA LA MÁQUINA DE LA RAMPA" % (i + 1))
		await get_tree().create_timer(0.2, false).timeout
	nivel._cerrar_puerta(i)
	nivel.vestir_puerta(i, COLORES[_color % 2], -ENTRA)
	await get_tree().create_timer(ENTRA, false).timeout
	fase[i] = LIBRE
	datos[i] = {}
	nivel.vestir_puerta(i, "persiana")
	equilibrar()


## Van llegando cada cierto tiempo. Si hay una puerta esperando y nadie en cola, antes.
func _llegar(delta: float) -> void:
	_cada -= delta
	if fase[1] == LIBRE:
		_entrar(1, {})  # el nuestro, cuando se va el del centro
	if por_venir and (_cada <= 0 or (cola.is_empty() and (fase[0] == LIBRE or fase[2] == LIBRE))):
		cola.append(por_venir.pop_front())
		_cada = Ajustes.CAMION_CADA
	for i: int in [0, 2]:
		if fase[i] == LIBRE and cola:
			# Los que tienen prisa pasan delante
			var j := maxi(0, cola.find_custom(func(c: Dictionary) -> bool: return c.prisa))
			_entrar(i, cola.pop_at(j))


func _entrar(i: int, c: Dictionary) -> void:
	fase[i] = VIENE
	datos[i] = c
	_color += 1
	nivel.vestir_puerta(i, COLORES[_color % 2], ENTRA)
	Sonido.sonar("frenada", -8)
	await get_tree().create_timer(ENTRA + 0.3, false).timeout
	fase[i] = AQUI
	nivel.muelle[i] = c.get("palets", nuestros)
	nivel._abrir_puerta(i)
	if c.get("prisa", false):
		_decir("¡ESTE CAMIÓN TIENE PRISA!")
	equilibrar()


## Por los lados entran los palets que hacen falta, uno cada vez, si hay sitio.
func _por_los_lados(delta: float) -> void:
	_lado -= delta
	if por_lado.is_empty() or _lado > 0:
		return
	_lado = Ajustes.LADO_CADA
	for vez in 2:
		_izquierda = not _izquierda
		var sitio := nivel.sitio_lado(_izquierda)
		if sitio != Vector2.INF:
			_traer(por_lado.pop_front(), sitio, _izquierda)
			return


func _traer(cual: Array, sitio: Vector2, izquierda: bool) -> void:
	trayendo.append(cual)
	var p := Palet.crear(cual[0], Vector2(320 if izquierda else 971, 900), false, 0)
	p.numerar(cual[1])
	nivel._mundo.add_child(p)
	var t := create_tween()
	t.tween_property(p, "position", sitio, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t.finished
	p.queue_free()
	trayendo.erase(cual)
	var zona := Rect2(sitio - Palet.HUELLA / 2, Palet.HUELLA)
	if nivel.cabe(zona, []) and not nivel.traspaleta.pisa(zona):
		nivel._poner_palet(cual[0], sitio)
		nivel.palets[-1].numerar(cual[1])
		Sonido.sonar("palet_suelto", -8)
	else:
		por_lado.push_front(cual)  # Alex se ha puesto en medio
	equilibrar()  # su camión puede haberse ido mientras
