class_name BotMuelle
extends Node
## Juega el muelle con los mismos mandos que el jugador, y es torpe: tarda medio segundo en
## reaccionar cada vez que cambia de dirección o de tarea, endereza la carga medio segundo tarde y
## de vez en cuando se va de lado y roza lo que haya. Busca el camino rodeando lo que estorba.

const PASO := 22.0
const REACCION := 0.5
const TORCERSE := 0.22  ## Probabilidad de irse de lado en cada tramo
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var e: Node2D
var aparta := false  ## Lleva lo que sobra a la antesala. Si no, lo deja en el muelle
var tics := 0
var atascos := 0
var viajes := 0  ## A la antesala
var esperas := 0  ## Tics sin nada que hacer o sin sitio
var teclas := 0  ## 1: solo teclado, con la C si lleva carga alta. 2: sin la C, parando antes de girar
var _azar := RandomNumberGenerator.new()
var _memoria: Array[float] = []


func _init(escena: Node2D, p_aparta: bool, semilla := 1) -> void:
	e = escena
	aparta = p_aparta
	_azar.seed = semilla


func _t() -> Traspaleta:
	return e.traspaleta


func sigue() -> bool:
	return is_instance_valid(e) and e.estado == Almacen.Estado.JUGANDO


func _tic(mando: Vector2) -> void:
	if teclas:
		_teclear(mando)
	else:
		e._arrastre = mando
	_memoria.append(_t().equilibrio if _t().palet else 0.0)
	var visto: float = _memoria.pop_front() if _memoria.size() > int(REACCION * 60) else 0.0
	if teclas:
		_tecla("inclinar_derecha", visto < -30)
		_tecla("inclinar_izquierda", visto > 30)
	else:
		e._inclinar_tactil = clampf(-visto / 70.0, -1, 1) if absf(visto) > 12.0 else 0.0
	tics += 1
	await e.get_tree().physics_frame
	if is_instance_valid(e):
		e._arrastre = Vector2.ZERO


func _alta() -> bool:
	return _t().palet != null and not _t().palet.tipo.placa and e._altura(_t().todos()) >= 2


func _tecla(accion: String, si: bool) -> void:
	if si:
		Input.action_press(accion)
	else:
		Input.action_release(accion)


## Las teclas de verdad: o se pulsan o no. Cerca del sitio se suelta y, ya despacio, a toques.
func _teclear(mando: Vector2) -> void:
	_tecla("despacio", teclas == 1 and _alta())
	for d: Array in [["derecha", mando.x], ["izquierda", -mando.x], ["abajo", mando.y], ["arriba", -mando.y]]:
		var cuanto: float = d[1]
		var va := _t().vel.dot({"derecha": Vector2.RIGHT, "izquierda": Vector2.LEFT, "abajo": Vector2.DOWN, "arriba": Vector2.UP}[d[0]])
		_tecla(d[0], cuanto >= 0.5 or (cuanto > 0.05 and va < 60.0 and tics % 12 < maxf(5, 12 * cuanto)))


func esperar(segundos := REACCION) -> void:
	for i in int(segundos * 60):
		if not sigue():
			return
		await _tic(Vector2.ZERO)


## Anda en un eje hasta ese punto. Falso si se atasca.
func _ir(eje: int, hasta: float) -> bool:
	if absf(hasta - _t().position[eje]) < 5.0:
		return true
	var sala: int = e.sala
	var torcido := 14 if _azar.randf() < TORCERSE else 0
	if teclas == 2 and _alta():
		torcido = 0  # sin la C, con carga alta no se gira en marcha
	if _t() is ToroBarato and e.sala == Nave.MAQUINAS:
		torcido = 0  # un toque de lado lo gira entero, y ahí se va con cuidado
	var lado := 1.0 if _azar.randf() < 0.5 else -1.0
	var parado := 0
	var prisa := 0.75 if _t().palet and not _t().palet.precintado else 1.0  # suelto, con cuidado
	if _t().palet and _t().palet.tipo.nada_encima:
		prisa = 0.8 if _t().palet.precintado else 0.6  # y con cajas altas, más
	for i in 1200:
		if not sigue() or e.sala != sala:
			return true
		var falta: float = hasta - _t().position[eje]
		if absf(falta) < 5.0:
			return true
		var m := Vector2.ZERO
		m[eje] = clampf(falta / (130.0 if teclas and e.con_toro else 60.0), -prisa, prisa)  # con teclas se suelta antes
		var flojo := 0.45 if _t() is ToroBarato and e.sala == Nave.MAQUINAS else 0.25  # marcha atrás, con menos ni se mueve
		if absf(m[eje]) < flojo:
			m[eje] = flojo * signf(falta)
		if torcido > 0 and i > 8:
			torcido -= 1
			m[1 - eje] = lado
		var antes: float = _t().position[eje]
		await _tic(m)
		parado = parado + 1 if absf(_t().position[eje] - antes) < 0.2 else 0
		if parado > 40:
			return false
	return false


func _frenar() -> void:
	for i in 60:
		if not sigue() or _t().vel.length() < 4.0:
			return
		await _tic(Vector2.ZERO)


## El camino hasta una de las metas [posición, dirección], por la sala en la que está.
func _camino(metas: Array) -> Array:
	var t := _t()
	var desde := t.position
	var cabe := {}
	var vale := func(c: Vector2i, d: int) -> bool:
		var k := Vector3i(c.x, c.y, d)
		if not cabe.has(k):
			cabe[k] = t._cabe_en(desde + Vector2(c) * PASO, DIRS[d])
		return cabe[k]
	var feos: Array = e.baches + e.huecos
	var malo := func(c: Vector2i) -> bool:
		var p := desde + Vector2(c) * PASO
		return e.sala == Nave.MUELLE and feos.any(func(h: Vector2) -> bool: return h.distance_to(p) < 70)
	var finales := {}
	for m: Array in metas:
		if t._cabe_en(m[0], m[1]):
			finales[Vector3i(roundi((m[0].x - desde.x) / PASO), roundi((m[0].y - desde.y) / PASO), DIRS.find(m[1]))] = m
	if finales.is_empty():
		return []
	var estrecho: bool = t is ToroBarato and e.sala == Nave.MAQUINAS
	var centro := Vector3i.ZERO
	centro = finales.keys()[0]
	var inicio := Vector3i(0, 0, DIRS.find(t.dir))
	var coste := {inicio: 0.0}
	var viene := {}
	var cubos := {0: [inicio]}  # por coste, en trozos: basta para esto
	var actual := 0
	var ultimo := 0
	while actual <= ultimo and coste.size() < 9000:
		if not cubos.has(actual) or cubos[actual].is_empty():
			actual += 1
			continue
		var n: Vector3i = cubos[actual].pop_back()
		if int(coste[n]) != actual:
			continue
		if finales.has(n):
			var pasos := [n]
			while viene.has(pasos[-1]):
				pasos.append(viene[pasos[-1]])
			pasos.reverse()
			# En tramos rectos
			var tramos := []
			for i in range(1, pasos.size()):
				if pasos[i].x == pasos[i - 1].x and pasos[i].y == pasos[i - 1].y:
					continue
				var p := desde + Vector2(pasos[i].x, pasos[i].y) * PASO
				var eje := 0 if pasos[i].x != pasos[i - 1].x else 1
				if tramos and tramos[-1][0] == eje and tramos[-1][2] == pasos[i].z:
					tramos[-1][1] = p[eje]
				else:
					tramos.append([eje, p[eje], pasos[i].z])
			return [tramos, finales[n]]
		for giro in (5 if estrecho else 4):
			var d: int = giro if giro < 4 else n.z
			var s := Vector3i(n.x, n.y, d) if d != n.z else Vector3i(n.x + DIRS[d].x, n.y + DIRS[d].y, d)
			if giro == 4:  # marcha atrás
				s = Vector3i(n.x - DIRS[d].x, n.y - DIRS[d].y, d)
			if not vale.call(Vector2i(s.x, s.y), d) or (estrecho and d != n.z and not _da_la_vuelta(desde + Vector2(n.x, n.y) * PASO, DIRS[n.z], DIRS[d])):
				continue
			var c: int = actual + (4 if d != n.z else 1 + int(giro == 4)) + (3 if malo.call(Vector2i(s.x, s.y)) else 0)
			if c < coste.get(s, 1 << 30):
				coste[s] = c
				viene[s] = n
				if not cubos.has(c):
					cubos[c] = []
				cubos[c].append(s)
				ultimo = maxi(ultimo, c)
	return []


## El toro barato, en la sala de máquinas, gira en el sitio antes de moverse.
func _encarar(d: Vector2i) -> void:
	if not (_t() is ToroBarato and e.sala == Nave.MAQUINAS):
		return
	if absf(angle_difference(_t().rumbo, Vector2(d).angle())) > 1.9:  # para dar la vuelta, primero a un lado
		await _encarar(Vector2i(-d.y, d.x) if _da_la_vuelta(_t().position, d, Vector2i(-d.y, d.x)) else Vector2i(d.y, -d.x))
	for k in 90:
		if absf(angle_difference(_t().rumbo, Vector2(d).angle())) < 0.02:
			return
		await _tic(Vector2(d) * 0.3)


## Si el toro barato cabe en todos los ángulos de ese cuarto de vuelta. Media vuelta de golpe no sabe.
func _da_la_vuelta(p: Vector2, de: Vector2i, a: Vector2i) -> bool:
	if de == -a:
		return false
	for k in range(1, 7):
		if not _t()._cabe_a(p, lerp_angle(Vector2(de).angle(), Vector2(a).angle(), k / 7.0)):
			return false
	return true


## Va a una de las metas, dentro de la sala, y se queda encarado.
func _a_metas(metas: Array) -> bool:
	if _t() is TraspaletaTimon:
		return await _maniobrar(metas)
	var sala: int = e.sala
	for intento in 5:
		var c := _camino(metas)
		if c.is_empty():
			_anota("sin camino", metas)
			return false
		var bien := true
		for tramo: Array in c[0]:
			await esperar()
			await _encarar(DIRS[tramo[2]])
			bien = await _ir(tramo[0], tramo[1])
			if sigue() and e.sala != sala:  # ha cruzado un paso antes de tiempo: ese camino ya no vale
				await _frenar()
				return false
			if not bien or not sigue():
				break
		if not sigue():
			return false
		if bien:
			await _frenar()
			var meta: Array = c[1]
			var a_lo_largo := int(meta[1].x == 0)
			if _t() is ToroBarato and e.sala == Nave.MAQUINAS:  # primero de lado, y ya encarado no se tuerce
				await _ir(1 - a_lo_largo, meta[0][1 - a_lo_largo])
				await _frenar()
				await _encarar(meta[1])
				await _ir(a_lo_largo, meta[0][a_lo_largo])
			else:
				await _ir(0, meta[0].x)
				await _ir(1, meta[0].y)
			for k in 3:
				await _tic(Vector2(meta[1]) * (1.0 if teclas else 0.3))
			await _frenar()
			if e.sala != sala:
				return false
			if _t().dir == meta[1] and _t().position.distance_to(meta[0]) < 24:
				return true
		atascos += 1
		_anota("no encarado", [c[1]])
		await _soltarse()
	return false


# --- Las traspaletas, que no giran en el sitio ---------------------------------

const TRAMO := 32.0  ## Px de cada trozo de maniobra
const CELDA := 20.0
const RUMBOS := 16
const TUERCE := 0.85  ## Algo menos que el tope, para poder corregir
const ANTES := 170.0  ## A cuánto del sitio se empieza a ir recto

var _suelo := {}


## Va a una de las metas maniobrando: tira de ella, se coloca enfrente y la empuja recta. Una meta con
## un tercer valor en verdadero se hace tirando.
func _maniobrar(metas: Array) -> bool:
	var sala: int = e.sala
	for intento in 5:
		var c := _ruta_timon(metas)
		if c.is_empty():
			_anota("sin maniobra", metas)
			await _soltarse()
			continue
		await esperar()
		var bien := true
		for tramo: Array in c[0]:
			bien = await _seguir(tramo)
			if diario:
				print("      tramo %s de %d: llega a %s con %d grados; quería %s con %d. %s" % ["tirando" if tramo[0] else "empujando", tramo[1].size(), _t().position.round(), rad_to_deg(_t().rumbo), tramo[1][-1][0].round(), rad_to_deg(wrapf(tramo[1][-1][1], -PI, PI)), bien])
			if sigue() and e.sala != sala:
				await _frenar()
				return false
			if not bien or not sigue():
				break
		if not sigue():
			return false
		var lado := absf((_t().position - c[1][0]).dot(Vector2(c[1][1]).orthogonal()))
		if bien and lado > 20.0 and not _enfilado([_t().position, _t().rumbo], c[1]) and _t().position.distance_to(c[1][0]) < 170.0 and intento < 4:
			continue  # se ha ido de lado: maniobra otra vez antes de meterse
		if bien:
			await _enfilar(c[1])
			await _frenar()
			if e.sala != sala:
				return false
			var t := _t()
			if t.dir == c[1][1] and t.recta() and t.position.distance_to(c[1][0]) < 24:
				return true
		atascos += 1
		_anota("no encarado", [c[1]])
		await _soltarse()
	return false


## Si cabe esa parte (0 la máquina, 1 Alex, 2 la carga) con el centro ahí, con algo de margen.
func _libre(parte: int, p: Vector2) -> bool:
	var k := Vector3i(roundi(p.x / 8.0), roundi(p.y / 8.0), parte)
	if not _suelo.has(k):
		var c := Vector2(k.x, k.y) * 8.0
		if parte == 2:
			_suelo[k] = _t()._cabe_carga(c) and _t()._cabe_carga(c + Vector2(4, 0)) and _t()._cabe_carga(c - Vector2(4, 0))
		else:
			var tam: Vector2 = [Traspaleta.CUERPO, Traspaleta.PIES][parte] + Vector2(8, 6)
			_suelo[k] = e.cabe(Rect2(c - tam / 2, tam), _t()._ignorados)
	return _suelo[k]


func _cabe_timon(p: Vector2, a: float, tira: bool) -> bool:
	var t := _t()
	var pie := t.tipo.alex_en(a) - Vector2.from_angle(a) * (Ajustes.TIMON_BRAZO if tira else 0.0)
	return _libre(0, p - Vector2(14.0 * cos(a), 0)) and _libre(1, p + pie) and (t.palet == null or _libre(2, p + t.tipo.punto_en(a)))


## Los tramos de la maniobra, [si tira, puntos [centro, rumbo]], y la meta a la que lleva.
func _ruta_timon(metas: Array) -> Array:
	var t: TraspaletaTimon = _t()
	_suelo.clear()
	var utiles := metas.filter(func(m: Array) -> bool: return _t()._cabe_a(m[0], Vector2(m[1]).angle()))
	if utiles.is_empty():
		return []
	var feos: Array = e.baches + e.huecos if e.sala == Nave.MUELLE else []
	var clave := func(p: Vector2, a: float, tira: bool) -> Vector4i:
		return Vector4i(roundi(p.x / CELDA), roundi(p.y / CELDA), posmod(roundi(a / TAU * RUMBOS), RUMBOS), int(tira))
	# Cada nodo: [centro, rumbo, si tira, de cuál viene, coste]
	var nodos := [[t.position, t.rumbo, t.tirando, -1, 0.0]]
	var vistos := {}
	var cubos := {0: [0]}
	var actual := 0
	var ultimo := 0
	var abiertos := 0
	while actual <= ultimo and abiertos < 9000:
		if not cubos.has(actual) or cubos[actual].is_empty():
			actual += 1
			continue
		var i: int = cubos[actual].pop_back()
		var n: Array = nodos[i]
		var k: Vector4i = clave.call(n[0], n[1], n[2])
		if vistos.has(k) and i != 0:
			continue
		vistos[k] = true
		abiertos += 1
		for m: Array in utiles:
			if _enfilado(n, m):
				var puntos := []
				var j := i
				while j >= 0:
					puntos.push_front(nodos[j])
					j = nodos[j][3]
				var tramos := []
				for q in range(1, puntos.size()):
					if tramos.is_empty() or tramos[-1][0] != puntos[q][2]:
						tramos.append([puntos[q][2], [[puntos[q - 1][0], puntos[q - 1][1]]]])
					tramos[-1][1].append([puntos[q][0], puntos[q][1]])
				return [tramos, m]
		for tira: bool in [true, false]:
			for tuerce: float in [0.0, TUERCE, -TUERCE]:
				var p: Vector2 = n[0]
				var a: float = n[1]
				var cabe := true
				for paso in 2:
					p = t.avanza(p, a, tuerce, TRAMO / 2, tira)
					a += TRAMO / 2 * sin(tuerce) / Ajustes.TIMON_LARGO
					if not _cabe_timon(p, a, tira):
						cabe = false
						break
				if not cabe or vistos.has(clave.call(p, a, tira)):
					continue
				var coste: float = n[4] + TRAMO + (6.0 if tuerce else 0.0) + (60.0 if tira != n[2] else 0.0)
				if feos.any(func(h: Vector2) -> bool: return h.distance_to(p) < 60):
					coste += 60.0
				var cerca := INF
				for m: Array in utiles:
					cerca = minf(cerca, p.distance_to(m[0] - Vector2(m[1]) * 90.0 * (-1.0 if m.size() > 2 and m[2] else 1.0)))
				var cubo := int((coste + cerca * 1.4) / 8.0)
				nodos.append([p, a, tira, i, coste])
				if not cubos.has(cubo):
					cubos[cubo] = []
				cubos[cubo].append(nodos.size() - 1)
				ultimo = maxi(ultimo, cubo)
				actual = mini(actual, cubo)
	return []


## Si desde ahí ya se llega a la meta: hace la cuenta del tramo final, con lo que tuerce de verdad.
func _enfilado(n: Array, m: Array) -> bool:
	var mira := Vector2(m[1])
	var tira: bool = m.size() > 2 and m[2]
	if absf(angle_difference(n[1], mira.angle())) > 0.6:
		return false
	var va := -mira if tira else mira
	var lejos: float = (m[0] - n[0]).dot(va)
	if lejos > ANTES or lejos < -3.0 or absf((m[0] - n[0]).dot(va.orthogonal())) > 60.0:
		return false
	var t: TraspaletaTimon = _t()
	var p: Vector2 = n[0]
	var a: float = n[1]
	while (m[0] - p).dot(va) > 4.0:
		var quiere := _hacia(p, a, m).angle()
		var tuerce := clampf(angle_difference(a + (PI if tira else 0.0), quiere) * Ajustes.TIMON_VIVO, -TUERCE, TUERCE)
		p = t.avanza(p, a, tuerce, 6.0, tira)
		a += 6.0 * sin(tuerce) / Ajustes.TIMON_LARGO
		if not _cabe_timon(p, a, tira) and (m[0] - p).dot(va) > 10.0:
			return false
	return p.distance_to(m[0]) < 10.0 and absf(angle_difference(a, mira.angle())) < 0.2


## Hacia dónde pulsar para acabar recto en la meta.
func _hacia(p: Vector2, a: float, m: Array) -> Vector2:
	var tira: bool = m.size() > 2 and m[2]
	var va := Vector2(m[1]) * (-1.0 if tira else 1.0)
	var lado := (_delantera(m[0], Vector2(m[1]).angle(), tira) - _delantera(p, a, tira)).dot(va.orthogonal())
	return va.rotated(-signf(lado) * clampf(absf(lado) * 0.05, 0.24, 1.1)) if absf(lado) > 3.0 else va


## La rueda, si tira, o los rodillos, si empuja: lo que va por delante.
func _delantera(p: Vector2, a: float, tira: bool) -> Vector2:
	return p + Vector2.from_angle(a) * (Ajustes.TIMON_RODILLOS - Ajustes.TIMON_LARGO if tira else Ajustes.TIMON_RODILLOS)


func _prisa() -> float:
	var p := _t().palet
	if p and p.tipo.nada_encima:
		return 0.8 if p.precintado else 0.6
	return 0.75 if p and not p.precintado else 1.0


## Para pasar de tirar a empujar, o al revés, se pulsa primero justo hacia donde toca.
func _de_modo(u: Vector2, tira: bool) -> Vector2:
	var t: TraspaletaTimon = _t()
	return u if t.tirando == tira else Vector2.from_angle(t.rumbo) * (-1.0 if tira else 1.0)


## Persigue un punto un poco más adelante, como quien mira hacia dónde va.
func _seguir(tramo: Array) -> bool:
	var tira: bool = tramo[0]
	var guia: Array = tramo[1].map(func(x: Array) -> Vector2: return _delantera(x[0], x[1], tira))
	var fin: Vector2 = guia[-1]
	var sale: Vector2 = (fin - guia[-2]).normalized()
	guia.append(fin + sale * 60.0)
	var i := 0
	var parado := 0
	var sala: int = e.sala
	for vez in 1500:
		if not sigue() or e.sala != sala:
			return true
		var yo := _delantera(_t().position, _t().rumbo, tira)
		while i < guia.size() - 1 and yo.distance_to(guia[i]) < 26.0:
			i += 1
		var falta := (fin - yo).dot(sale)
		if i >= guia.size() - 2 and falta < 4.0:
			await _frenar()
			return true
		var antes := _t().position
		await _tic(_de_modo((guia[i] - yo).normalized(), tira) * clampf(falta / 70.0 if i >= guia.size() - 2 else 1.0, 0.3, _prisa()))
		parado = parado + 1 if _t().position.distance_to(antes) < 0.2 else 0
		if parado > 40:
			return false
	return false


## Recto hasta la meta, corrigiendo lo que se vaya de lado.
func _enfilar(m: Array) -> void:
	var va := Vector2(m[1]) * (-1.0 if m.size() > 2 and m[2] else 1.0)
	var parado := 0
	var sala: int = e.sala
	for vez in 600:
		if not sigue() or e.sala != sala:
			return
		var falta: Vector2 = m[0] - _t().position
		var lejos := falta.dot(va)
		if lejos < 4.0:
			return
		var u := _de_modo(_hacia(_t().position, _t().rumbo, m), m.size() > 2 and m[2])
		var antes := _t().position
		await _tic(u * clampf(lejos / 60.0, 0.25, _prisa()))
		parado = parado + 1 if _t().position.distance_to(antes) < 0.2 else 0
		if parado > 40:
			return


## Atascado: prueba a apartarse un poco hacia cualquier lado.
func _soltarse() -> void:
	var sale := _azar.randi() % 8
	var antes := _t().position
	for d in 8:  # hacia donde se pueda
		for i in 25:
			if sigue():
				await _tic(Vector2.from_angle((sale + d * 3) % 8 * PI / 4))
		if not _t() is TraspaletaTimon or _t().position.distance_to(antes) > 25:
			break
	await _frenar()


## Con `diario`, dice dónde se ha atascado.
var diario := false
func _anota(que: String, metas: Array) -> void:
	if diario:
		print("   %d s, %s en sala %d, %s mirando %s %s -> %s" % [tics / 60.0, que, e.sala, _t().position.round(), _t().dir, "con palet" if _t().palet else "vacío", metas.map(func(m: Array) -> String: return "%s %s" % [m[0].round(), m[1]])])


func _metas_de(sitio: Vector2) -> Array:
	return DIRS.map(func(d: Vector2i) -> Array: return [sitio - _t()._punto(d), d])


## Cambia de sala si hace falta, por el paso más cercano al que se llegue.
func a_sala(cual: int) -> bool:
	for vez in 6:
		if e.sala == cual:
			return true
		var i := Nave.paso_hacia(e.sala, cual, _t().position)
		var lado: Vector2i = Nave.PASOS[i].lado
		var delante := Nave.centro_paso(i) - Vector2(lado) * ((150.0 if _t().palet else 70.0) + (45.0 if e.con_toro else 0.0))
		var aqui: int = e.sala
		if not await _a_metas([[delante, lado], [delante, -lado, true]] if _t() is TraspaletaTimon else [[delante, lado]]):
			if e.sala == aqui:
				await _soltarse()
			continue
		await esperar()
		var antes: int = e.sala
		for k in 200:
			if e.sala != antes or not sigue():
				break
			await _tic(Vector2(lado))
		await _frenar()
	return e.sala == cual


func _pulsar() -> void:
	await esperar()
	if sigue():
		e._pulsar_accion()
		e._soltar_accion()
	await _tic(Vector2.ZERO)


func _recular(px: float) -> void:
	var desde := _t().position
	var atras := -Vector2(_t().dir)
	for i in 160:
		if not sigue() or _t().position.distance_to(desde) >= px:
			break
		await _tic(atras)
	await _frenar()


## En un camión, sale marcha atrás hasta la rampa.
func _salir_del_camion() -> void:
	for i in 500:
		if not sigue() or _t().punto_horquilla().y > 335:
			break
		await _tic(Vector2.DOWN)
	await _frenar()


func coger(p: Palet) -> bool:
	if p.casilla.x >= 0:
		if not await a_sala(Nave.MUELLE) or not is_instance_valid(p) or not await _a_metas([[Vector2(p.position.x, 400), Vector2i.UP]]):
			return false
		await esperar()
		for i in 500:
			if not sigue() or not is_instance_valid(p):
				return false
			var d := p.position - _t().punto_horquilla()
			if d.y > -6:
				break
			await _tic(Vector2(clampf(d.x / 20.0, -0.25, 0.25), clampf(d.y / (130.0 if teclas and e.con_toro else 50.0), -1, -0.3)))
		await _frenar()
		await _pulsar()
		var bien := _t().palet != null
		await _salir_del_camion()
		return bien
	if not await a_sala(Nave.sala_de(p.position)):
		return false
	if not is_instance_valid(p) or not await _a_metas(_metas_de(p.position)):
		return false
	await _pulsar()
	return _t().palet != null


func dejar_en(sitio: Vector2) -> bool:
	if not await a_sala(Nave.sala_de(sitio)):
		return false
	if not await _a_metas(_metas_de(sitio)):
		return false
	await _pulsar()
	if _t().palet == null:
		await _recular(46)
		return true
	return false


func meter(puerta: int) -> bool:
	if not await a_sala(Nave.MUELLE):
		return false
	var p := _t().palet
	var c: Vector2i = e.casilla_que_conviene(p, puerta)
	if c.x < 0:
		return false
	var centro: Vector2 = e._cajas_camion[puerta].centro(c, p.casillas())
	var x: float = e._cajas_camion[puerta].x_de_columna(c.x + 1, 175)
	if not await _a_metas([[Vector2(x, 420), Vector2i.UP]]):
		return false
	await esperar()
	for i in 600:
		if not sigue() or _t().palet == null:
			return false
		var d := centro - _t().punto_horquilla()
		if d.y > -5:
			break
		await _tic(Vector2(0, clampf(d.y / (130.0 if teclas and e.con_toro else 50.0), -1, -0.3)))
	await _frenar()
	await _pulsar()
	var bien := _t().palet == null
	await _salir_del_camion()
	return bien


## Un sitio donde soltar lo que sobra.
func _sitio_para_dejar() -> Vector2:
	if aparta:
		for s: Vector2 in e._antesala:
			if e._pila_sin(s, _t().palet).is_empty():
				return s
	return e.sitio_libre(_t().palet)


## Con poca batería, deja la eléctrica en su plaza y sigue con la normal.
func _dejar_electrica() -> void:
	if not await a_sala(Nave.MAQUINAS):
		return
	var plaza: Vector2 = e._plaza("electrica")
	if await _a_metas([[plaza, Vector2i.RIGHT], [plaza, Vector2i.LEFT]]):
		e._bajarse()
		e._subir("traspaleta")
	if diario:
		print("   %d s, cambia: lleva %s" % [tics / 60.0, e.maquina])


func jugar(limite := 60 * 60 * 25) -> void:
	var fallos := 0
	var con_flejes: Palet = null
	if e.maquina == "":
		e._subir("traspaleta")
	while sigue() and tics < limite:
		var t := _t()
		if t.palet == null and e.maquina == "electrica" and Electrica.avisa():
			await _dejar_electrica()
			continue
		if t.palet == null:
			var p: Palet = e.siguiente_palet()
			if e.cinta and p and p.has_meta("cinta"):  # la primera, cuando ya está parada en el tope
				var fila: Array[Palet] = e.cinta.cola()
				if fila:
					p = fila[0]
				if fila and p.position.x < Cinta.TOPE - 1:
					if t.position.y > 520:  # si se queda en medio, la cinta no la trae
						await _a_metas([[Vector2(900, 470), Vector2i.LEFT], [Vector2(900, 470), Vector2i.UP]])
					p = null
			if p == null or p == con_flejes and p.fleje < 1.0 and e._para_precintar(e.FLEJES) == p:
				esperas += 15
				if esperas % 1800 == 0:
					_anota("espera: siguiente %s, con flejes %s %s, en puesto %s, flejes %d, camiones %s" % [p, con_flejes, con_flejes.fleje if con_flejes else -1.0, e.palet_en_puesto(e.FLEJES), e.flejes, e.camiones.fase if e.camiones else ""], [])
				await esperar(0.25)
				continue
			if not await coger(p):
				fallos += 1
				await _soltarse()
			continue
		if e.descarga:
			var z: int = e.zona_que_conviene(t.palet)
			viajes += 1
			if z < 0 or not await dejar_en(e._zonas[z]):
				fallos += 1
				await _soltarse()
			continue
		var puerta: int = e.puerta_que_conviene()
		if t.palet.girado:
			e._girar_palet()
		if puerta >= 0:
			if puerta == 1 and e.cinta == null and not t.palet.precintado and e.flejes > 0 and e.palet_en_puesto(e.FLEJES) == null:
				con_flejes = t.palet
				if await dejar_en(e.FLEJES):
					continue
			if not await meter(puerta):
				fallos += 1
				await _soltarse()
			continue
		var s := _sitio_para_dejar()
		if s == Vector2.INF:
			esperas += 30
			await esperar()
			continue
		if Nave.sala_de(s) == Nave.ANTESALA:
			viajes += 1
		if not await dejar_en(s):
			fallos += 1
			await _soltarse()
	atascos += fallos
