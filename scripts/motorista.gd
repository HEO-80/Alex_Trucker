class_name Motorista
extends RefCounted
## La moto del paquete urgente: por el suelo sigue la cuesta y, si va rápido, vuela en las
## cimas. Se calcula a pasos fijos y no dibuja nada: eso lo hace moto.gd.

enum { RUEDA, VUELA, CAIDO, LLEGA }

var pista: PistaMoto
var x := 60.0
var y := 0.0  ## Donde tocan las ruedas
var angulo := 0.0
var estado := RUEDA
var v := 0.0  ## Por el suelo
var vel := Vector2.ZERO
var golpes := 0  ## Los que lleva el paquete
var buenos := 0  ## Saltos bien caídos
var caidas := 0
var vueltas := 0
var tirabuzones := 0
var s_caballito := 0.0  ## Segundos a una rueda
var morro := 0.0  ## Lo que lleva levantada la rueda de delante
var tirabuzon := -1.0  ## De 0 a 1 mientras lo hace. -1: ninguno
var pasa: Array[String] = []  ## Lo de este paso: "salta", "buena", "vuelta", "tirabuzon", "cae", "golpe", "tope" o "charco"
var en_charco := false

var _via: Dictionary
var _aire := 0.0
var _giro := 0.0
var _dado := 0.0  # lo que ha girado en este salto
var _apretado := 0.0  # segundos inclinando hacia el mismo lado
var _reloj := 0.0
var _hechas := {}  # cosas con las que ya se ha dado


func _init(p_pista: PistaMoto) -> void:
	pista = p_pista
	_via = pista.vias[0]
	y = PistaMoto.alto(_via, x)


## Lo que se cobra por las piruetas.
func estilo() -> float:
	return minf(Ajustes.MOTO_EUROS_ESTILO, (vueltas + tirabuzones) * Ajustes.MOTO_EUROS_PIRUETA + roundf(s_caballito * Ajustes.MOTO_EUROS_CABALLITO))


func roto() -> bool:
	return golpes >= Ajustes.MOTO_GOLPES


## `inclina`: de -1, atrás, a 1, adelante.
func mover(gas: bool, freno: bool, inclina: float, delta: float) -> void:
	pasa.clear()
	match estado:
		RUEDA: _rodar(gas, freno, inclina, delta)
		VUELA: _volar(freno, inclina, delta)
		CAIDO:
			_reloj -= delta
			if _reloj <= 0:
				estado = RUEDA
				v = Ajustes.MOTO_VUELVE
				angulo = PistaMoto.pendiente(_via, x)
	if estado != CAIDO:
		_mirar_cosas(delta)
	if x >= pista.largo and estado != CAIDO:
		estado = LLEGA


func _rodar(gas: bool, freno: bool, inclina: float, delta: float) -> void:
	_hacer_caballito(inclina, freno, delta)
	if estado != RUEDA:
		return
	var cuesta := PistaMoto.pendiente(_via, x)
	if freno:
		v = move_toward(v, 0, Ajustes.MOTO_FRENADA * delta)
	elif gas:
		if v < Ajustes.MOTO_VELOCIDAD:
			v += Ajustes.MOTO_ACELERACION * (1.15 - v / Ajustes.MOTO_VELOCIDAD) * delta
		else:
			v = move_toward(v, Ajustes.MOTO_VELOCIDAD, 90 * delta)
	else:
		v = move_toward(v, 0, 110 * delta)
	v = clampf(v + Ajustes.MOTO_GRAVEDAD * 0.45 * sin(cuesta) * delta, 0, Ajustes.MOTO_VELOCIDAD * 1.35)
	if gas and not freno:
		v = maxf(v, 90)  # siempre puede con la cuesta
	vel = Vector2.from_angle(cuesta) * v
	x += vel.x * delta
	var balistica := y + vel.y * delta + 0.5 * Ajustes.MOTO_GRAVEDAD * delta * delta
	# Otra superficie más alta, como el principio de una rampa
	var otra := pista.debajo(x, y - 14)
	if x > _via.x1 or (otra != _via and PistaMoto.alto(otra, x) < PistaMoto.alto(_via, x)):
		_via = otra
	var h := PistaMoto.alto(_via, x)
	if h > balistica + 0.05:
		estado = VUELA
		y = balistica
		vel.y += Ajustes.MOTO_GRAVEDAD * delta
		_aire = 0.0
		_giro = 0.0
		_dado = 0.0
		_apretado = 0.0
		angulo -= morro
		morro = 0.0
		if v > 300:
			pasa.append("salta")
		return
	y = h
	angulo = lerp_angle(angulo, PistaMoto.pendiente(_via, x), 1.0 - exp(-18.0 * delta))


## A una rueda: se sube inclinando atrás y hay que soltar antes de pasarse.
func _hacer_caballito(inclina: float, freno: bool, delta: float) -> void:
	if inclina < -0.3 and v > 120 and not freno:
		morro += Ajustes.MOTO_CABALLITO[0] * delta
	else:
		morro = move_toward(morro, 0, Ajustes.MOTO_CABALLITO[1] * delta * (1.0 if not freno else 2.5))
	if morro > Ajustes.MOTO_CABALLITO_BIEN:
		s_caballito += delta
	if morro > Ajustes.MOTO_CABALLITO_TOPE:
		_al_suelo()


func _volar(freno: bool, inclina: float, delta: float) -> void:
	_aire += delta
	if freno and tirabuzon < 0.0 and _aire > 0.08:
		tirabuzon = 0.0
	if tirabuzon >= 0.0 and tirabuzon < 1.0:
		tirabuzon = minf(1.0, tirabuzon + delta / Ajustes.MOTO_SEGUNDOS_TIRABUZON)
	var antes := y
	x += vel.x * delta
	y += vel.y * delta + 0.5 * Ajustes.MOTO_GRAVEDAD * delta * delta
	vel.y += Ajustes.MOTO_GRAVEDAD * delta
	# Sin tocar nada se endereza sola, un poco, hacia donde va
	# Un toque la endereza; dejándolo pulsado coge fuerza y da la vuelta entera
	_apretado = _apretado + delta if inclina != 0.0 else 0.0
	var quiere := inclina * lerpf(Ajustes.MOTO_INCLINA, Ajustes.MOTO_VOLTEA, clampf((_apretado - 0.32) / 0.15, 0, 1))
	if inclina == 0.0:
		quiere = clampf(angle_difference(angulo, vel.angle() * 0.55) * 2.0, -1, 1) * Ajustes.MOTO_AYUDA
	_giro = lerpf(_giro, quiere, 1.0 - exp(-9.0 * delta))
	angulo += _giro * delta
	_dado += _giro * delta
	var abajo := pista.debajo(x, antes - 3)
	var h := PistaMoto.alto(abajo, x)
	if y >= h:
		y = h
		_via = abajo
		_caer()


func _caer() -> void:
	var cuesta := PistaMoto.pendiente(_via, x)
	var torcida := absf(angle_difference(angulo, cuesta))
	var tangente := Vector2.from_angle(cuesta)
	var fuerza := absf(vel.cross(tangente))
	v = maxf(vel.dot(tangente), 0)
	estado = RUEDA
	var enrosca := tirabuzon
	tirabuzon = -1.0
	angulo = wrapf(angulo, -PI, PI)
	if _aire < 0.25 and enrosca < 0.0:
		return
	if torcida > Ajustes.MOTO_TORCIDA or (enrosca >= 0.0 and enrosca < 0.88):
		_al_suelo()
		return
	var dadas := int((absf(_dado) + 2.0) / TAU)
	if dadas > 0:
		vueltas += dadas
		pasa.append("vuelta")
	if enrosca >= 0.0:
		tirabuzones += 1
		pasa.append("tirabuzon")
	if dadas > 0 or enrosca >= 0.0:
		v = minf(v + Ajustes.MOTO_EMPUJON, Ajustes.MOTO_VELOCIDAD * 1.35)
	if fuerza > Ajustes.MOTO_GOLPE_FUERTE:
		_abollar()
		v *= 0.75
	elif torcida < Ajustes.MOTO_BIEN and _aire > 0.45:
		buenos += 1
		v = minf(v + Ajustes.MOTO_EMPUJON, Ajustes.MOTO_VELOCIDAD * 1.35)
		pasa.append("buena")


func _al_suelo() -> void:
	caidas += 1
	golpes += 1
	estado = CAIDO
	_reloj = Ajustes.MOTO_SEGUNDOS_CAIDA
	v = 0
	morro = 0.0
	pasa.append("cae")


func _abollar() -> void:
	golpes += 1
	pasa.append("golpe")


func _mirar_cosas(delta: float) -> void:
	en_charco = false
	for c in pista.cosas:
		if absf(c.x - x) > 130:
			continue
		if c.que in ["charco", "agua"]:
			if estado == RUEDA and _via.tipo == "suelo" and absf(c.x - x) < 100:
				en_charco = true
				v = lerpf(v, minf(v, Ajustes.MOTO_CHARCO if c.que == "charco" else Ajustes.MOTO_AGUA), 1.0 - exp(-7.0 * delta))
				if not _hechas.has(c):
					pasa.append("charco")
				_hechas[c] = true
		elif absf(c.x - x) < 62 and y > c.y - 34 and not _hechas.has(c):
			_hechas[c] = true
			if estado == RUEDA and morro > Ajustes.MOTO_CABALLITO_BIEN:
				pasa.append("tope")  # a una rueda, pasa por encima
				v *= 0.8
				continue
			if maxf(v, vel.x) > Ajustes.MOTO_TOPE:
				_abollar()
			else:
				pasa.append("tope")  # despacio, pasa por encima sin más
			v = minf(v, 130)
			if estado == VUELA:
				vel.x = 130


## Lo que falta para caer y la cuesta que habrá ahí. Para el bot.
func donde_cae() -> Vector2:
	var px := x
	var py := y
	var vy := vel.y
	for i in 240:
		var antes := py
		px += vel.x / 60.0
		py += vy / 60.0
		vy += Ajustes.MOTO_GRAVEDAD / 60.0
		var via := pista.debajo(px, antes - 3)
		if py >= PistaMoto.alto(via, px):
			return Vector2(i / 60.0, PistaMoto.pendiente(via, px))
	return Vector2(4, 0)
