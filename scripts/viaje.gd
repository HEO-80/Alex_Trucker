extends "res://scripts/trayecto.gd"
## El viaje de cada pedido: camino al azar hasta el destino, con tiempo límite.
## Cada golpe a un coche cuesta dinero y rompe una caja. De frente y rápido, game over.
## Los frenazos, los baches y las curvas rápidas mueven la carga: ver carga_viaje.gd.

var pedido := 1
var tiempo := 0.0
var limite := 0.0
var carga: CargaViaje

var _semilla := 0
var _sin_choque := 0.0  # segundos que quedan sin poder recibir otro golpe
var _c_tiempo: Contador
var _c_metros: Contador
var _c_rotas: Contador
var _c_dinero: Contador
var _c_kmh: Contador
var _dolor := 0.0  # segundos que queda a la vista el aviso del golpe
var _que_duele := ""
var _baches: Array[Vector2] = []
var _pisados := {}  # los que está pisando ahora
var _cruces: Array[Cruce] = []
var _desvios := []  # carreteras cortadas: {desde, hasta, piquete, caminos}
var _elegido: Array[int] = []  # por cuál de los caminos se rodea cada una. -1: ninguno
var _s_desde: Array[float] = []  # px de la ruta en los que está cada desvío
var _frenada := 0.0  # px/s perdidos en este frenazo
var _hay_golpe := false
var _txt_carga: Label


func _preparar() -> void:
	pedido = int(Guardado.leer("pedido"))
	_semilla = int(Guardado.leer("semilla"))
	var c := Pedido.camino(pedido, _semilla)
	mapa = c.recorrido
	salida = c.salida
	llegada = c.llegada
	cortes = c.cortes
	_desvios = c.desvios
	for v in _desvios:
		_elegido.append(-1)
	for k in _aviso_dado:
		_aviso_dado[k] = true  # ya sabe conducir


func _trafico(largo: float, vuelta: bool) -> Array:
	return Pedido.trafico(pedido, _semilla, largo, vuelta)


## Las casillas de la ruta, rodeando cada carretera cortada por el camino que se diga.
func _casillas(elegido: Array) -> Array[Vector2i]:
	var r := mapa.ruta_completa()
	for i in _desvios.size():
		if elegido[i] < 0:
			continue
		var v: Dictionary = _desvios[i]
		var a := r.find(v.desde)
		var b := r.find(v.hasta)
		var nueva: Array[Vector2i] = r.slice(0, a + 1)
		nueva.append_array(v.caminos[elegido[i]])
		nueva.append_array(r.slice(b))
		r = nueva
	return r


func _ruta_trafico() -> Array[Vector2i]:
	return _casillas(_desvios.map(func(_v: Dictionary) -> int: return 0))


## Reparte los baches y los que cruzan por todos los caminos, y monta los piquetes.
func _llenar_carretera() -> void:
	var fin := Carretera.centro(llegada)
	for k in 2:
		var curva := carretera.trazar(_casillas(_desvios.map(func(v: Dictionary) -> int: return mini(k, v.caminos.size() - 1))))
		var final := curva.get_closest_offset(fin)
		limite = maxf(limite, Pedido.segundos_viaje(pedido, final - recorrido) + _desvios.size() * Ajustes.SEGUNDOS_PIQUETE)
		# La segunda vez, solo lo que hay en el otro camino
		var tramos := []
		for v in _desvios:
			if v.caminos.size() > 1:
				tramos.append([curva.get_closest_offset(Carretera.centro(v.desde)) + 400, curva.get_closest_offset(Carretera.centro(v.hasta)) - 400])
		var vale := func(s: float) -> bool:
			return k == 0 or tramos.any(func(t: Array) -> bool: return s > t[0] and s < t[1])
		for s in Pedido.baches_camino(pedido, _semilla, recorrido, final):
			if vale.call(s):
				_baches.append(curva.sample_baked(s))
		for c in Pedido.cruces_camino(pedido, _semilla, recorrido, final):
			var via := curva.sample_baked(c[1] + 150) - curva.sample_baked(c[1] - 150)
			# Solo en recta: en una curva o una rotonda no se les ve venir
			if not vale.call(c[1]) or via.length() < 298 or carretera.recorrido.letra(Carretera.casilla_en(curva.sample_baked(c[1]))) not in ["─", "│"]:
				continue
			var x := Cruce.crear(c[0], curva.sample_baked(c[1]), via.normalized(), c[2])
			_cruces.append(x)
			_mundo.add_child(x)
	for v in _desvios:
		_poner_piquete(Carretera.centro(v.piquete), Vector2(v.hasta - v.desde).normalized())
		_s_desde.append(_ida.get_closest_offset(Carretera.centro(v.desde)))


## Corta la calzada y la hierba de los lados, para que no compense rodearlo por fuera.
func _poner_piquete(sitio: Vector2, via: Vector2) -> void:
	var ancho := via.orthogonal()
	var paso := 128.0 if absf(ancho.x) > 0.5 else 84.0
	var lados := ceili(430.0 / paso)
	for i in range(-lados, lados + 1):
		var p := sitio + ancho * i * paso
		_mundo.add_child(_imagen("piquete_barricada", p, 0.7))
		_muros.append(p)
		_muros.append(p + ancho * paso / 2)
	for i in [-1, 1]:
		_mundo.add_child(_imagen("piquete_grupo", sitio + via * 135 + ancho * i * 95, 0.9))


func _ready() -> void:
	super()
	_llenar_carretera()
	tiempo = limite
	for p in _baches:
		var b := _imagen("bache", p, 0.5)
		b.scale = Vector2.ONE * 0.36
		b.modulate = Color(0.62, 0.62, 0.68)  # del gris del asfalto
		add_child(b)
		move_child(b, carretera.get_index() + 1)
	# El almacén de destino, al lado de la carretera
	var via := Vector2.from_angle(_direccion(_s_accidente))
	var fuera := Vector2(0, -250) if absf(via.x) > 0.5 else Vector2(330, 60)
	var sitio := Carretera.centro(llegada) + fuera
	var almacen := _imagen("tienda_almacen", sitio, 0.8)
	almacen.scale = Vector2.ONE
	_mundo.add_child(almacen)
	var rotulo := Ui.texto("DESTINO", 40, Ui.AMARILLO, 12)
	rotulo.size = Vector2(300, 50)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.position = sitio + Vector2(-150, 60)
	rotulo.z_index = 5
	add_child(rotulo)
	_marcar()


func _montar_interfaz() -> void:
	super()
	_c_tiempo = _contador("icono_tiempo", 176, 4)
	_c_metros = _contador("flecha_ruta", 200, 66)
	_c_dinero = _contador("icono_moneda", 200, 128)
	_c_rotas = _contador("icono_caja_rota", 150, 190)
	_c_kmh = _contador("icono_acelerar", 200, 252)
	_c_dinero.poner(Ui.euros(Guardado.leer("dinero")))
	_contador("icono_trofeo", 150, 314).poner(str(int(Guardado.leer("meritos"))))
	# La carga, arriba en el centro, y los avisos debajo
	carga = CargaViaje.new(Guardado.leer("carga"))
	var marco := Ui.panel(0.82)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	marco.add_child(fila)
	fila.add_child(carga)
	_txt_carga = Ui.texto("OK", 26, Ui.VERDE)
	_txt_carga.custom_minimum_size.x = 104
	_txt_carga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fila.add_child(_txt_carga)
	_interfaz.add_child(marco)
	marco.set_anchors_preset(Control.PRESET_CENTER_TOP)
	marco.grow_horizontal = Control.GROW_DIRECTION_BOTH
	marco.offset_left = 0
	marco.offset_right = 0
	marco.offset_top = 6
	_aviso.offset_top = 86


func _contador(icono: String, ancho: float, y: float) -> Contador:
	var c := Contador.new(icono, ancho)
	_interfaz.add_child(c)
	c.position = Vector2(4, y)
	return c


func _marcar() -> void:
	var s := ceili(tiempo)
	@warning_ignore("integer_division")
	_c_tiempo.poner("%02d:%02d" % [s / 60, s % 60])
	_c_tiempo.color(Ui.ROJO if tiempo < Ajustes.AVISO_TIEMPO else Color.WHITE)
	_c_metros.poner("%d m" % maxi(0, int((_s_accidente - recorrido) / 10.0)))
	_c_rotas.poner(str(carga.rotas))
	var e := carga.estado()
	_txt_carga.text = ["OK", "CUIDADO", "PELIGRO"][e]
	_txt_carga.add_theme_color_override("font_color", [Ui.VERDE, Ui.AMARILLO, Ui.ROJO][e])
	_c_kmh.poner("%d km/h" % roundi(absf(camion.vel) / Ajustes.CAMION_VELOCIDAD * Ajustes.CAMION_KMH))


# --- Carreteras cortadas -----------------------------------------------------

## La que hay delante sin rodear, o -1.
func _cortada() -> int:
	for i in _desvios.size():
		if _elegido[i] < 0 and recorrido > _s_desde[i] - 800 and recorrido < _s_desde[i] + Carretera.CASILLA * 2 + 100:
			return i
	return -1


## Cerca del cruce, la flecha que se pulsa decide por dónde se rodea.
func _al_pedir(pide: Vector2) -> void:
	var c := _cortada()
	_media_vuelta = c >= 0 and recorrido > _s_desde[c] + 200
	if pide == Vector2.ZERO:
		return
	for i in _desvios.size():
		var v: Dictionary = _desvios[i]
		if camion.position.distance_to(Carretera.centro(v.desde)) > 420:
			continue
		for k in v.caminos.size():
			if k != _elegido[i] and absf(angle_difference(pide.angle(), Vector2(v.caminos[k][0] - v.desde).angle())) < 0.3:
				_cambiar_camino(i, k)
				return


func _cambiar_camino(i: int, k: int) -> void:
	_elegido[i] = k
	_ida = carretera.trazar(_casillas(_elegido))
	_adelanta = false
	recorrido = _ida.get_closest_offset(camion.position)
	_s_accidente = _ida.get_closest_offset(Carretera.centro(llegada))
	for j in _desvios.size():
		_s_desde[j] = _ida.get_closest_offset(Carretera.centro(_desvios[j].desde))


## Qué flechas llevan a otro camino.
func _salidas(i: int) -> String:
	var v: Dictionary = _desvios[i]
	return " O ".join(v.caminos.map(func(c: Array) -> String: return _lado_del_angulo(Vector2(c[0] - v.desde).angle()).to_upper()))


func _poner_flecha() -> void:
	super()
	_flecha.visible = _cortada() < 0


# --- Los que se cruzan -------------------------------------------------------

func _cruzando() -> PackedVector2Array:
	var lista := PackedVector2Array()
	for c in _cruces:
		if c.estorba():
			lista.append(c.position)
	return lista


func _mover_cruces(delta: float) -> void:
	for c in _cruces:
		if c.mover(camion, delta):
			camion.vel *= Ajustes.SUSTO_FRENA
			_hay_golpe = true  # para que no cuente además como frenazo
			Sonido.sonar("frenazo")
			_dolor = 2.0
			_que_duele = "¡CUIDADO! FRENAZO"
			_doler(carga.sacudir(Ajustes.DANO_SUSTO), "¡CUIDADO! FRENAZO")


func _physics_process(delta: float) -> void:
	var vel := camion.vel
	var rumbo := camion.rumbo
	_hay_golpe = false
	var rodando := estado == Estado.CONDUCIENDO
	super(delta)
	if rodando and estado == Estado.CONDUCIENDO:
		_mover_cruces(delta)
		_mover_carga(vel, rumbo, delta)
	if estado != Estado.CONDUCIENDO:
		return
	tiempo = maxf(0, tiempo - delta)
	_contar_inmune(delta)
	_marcar()
	if tiempo <= 0:
		_perder()


## Frenazos, curvas y baches de este tick.
func _mover_carga(vel: float, rumbo: float, delta: float) -> void:
	var pierde := vel - camion.vel
	if pierde > 200.0 * delta and vel > 0 and not _hay_golpe:
		_frenada += pierde
		var fuerte := minf(pierde, _frenada - Ajustes.FRENADA_SUAVE)
		if fuerte > 0:
			_sacudir(fuerte / Ajustes.CAMION_VELOCIDAD * Ajustes.DANO_FRENAZO, "¡FRENAZO!")
	else:
		_frenada = 0.0
	var pasado := inverse_lerp(Ajustes.VELOCIDAD_CURVA, Ajustes.CAMION_VELOCIDAD, camion.vel)
	if pasado > 0:
		_sacudir(absf(angle_difference(rumbo, camion.rumbo)) * pasado * Ajustes.DANO_CURVA, "¡CURVA MUY RÁPIDA!")
	for b in _baches:
		var encima := camion.position.distance_to(b) < 52
		if encima and not _pisados.has(b) and absf(camion.vel) > Ajustes.VELOCIDAD_BACHE_CARRETERA:
			_sacudir(absf(camion.vel) / Ajustes.CAMION_VELOCIDAD * Ajustes.DANO_BACHE, "¡BACHE!")
			Sonido.sonar("palet_suelto")
		if encima:
			_pisados[b] = true
		else:
			_pisados.erase(b)


func _sacudir(fuerza: float, motivo: String) -> void:
	_doler(carga.sacudir(fuerza), motivo)


func _doler(nuevas: int, motivo: String) -> void:
	if nuevas == 0:
		return
	Sonido.sonar("cajas_rotas")
	_dolor = 2.0
	_que_duele = "%s  %d %s" % [motivo, nuevas, "CAJA ROTA" if nuevas == 1 else "CAJAS ROTAS"]


func _inmune() -> bool:
	return _sin_choque > 0


## El camión parpadea mientras no se le puede dar. No acaba encima de un coche.
func _contar_inmune(delta: float) -> void:
	if _sin_choque <= 0:
		return
	_sin_choque -= delta
	if _sin_choque <= 0 and coches.any(func(c: Coche) -> bool: return c.position.distance_to(camion.position) < 190):
		_sin_choque = 0.1
	camion.modulate.a = 0.45 if _sin_choque > 0 and fmod(_sin_choque, 0.3) > 0.15 else 1.0


func _golpe(fuerza: float) -> void:
	_hay_golpe = true
	if fuerza >= Ajustes.CHOQUE_GRAVE and not en_su_carril():
		_accidente_grave()
		return
	_sin_choque = Ajustes.SEGUNDOS_SIN_CHOQUE
	var rotas := carga.golpear(fuerza / 100.0 * Ajustes.DANO_GOLPE)
	var multa := "¡GOLPE!  -%s" % Ui.euros(Ajustes.MULTA_CHOQUE)
	if rotas:
		_doler(rotas, multa + " Y")
	else:
		_dolor = 2.0
		_que_duele = multa
	var antes: float = Guardado.leer("dinero")
	Partida.multar(Ajustes.MULTA_CHOQUE)
	_c_dinero.contar(antes, Guardado.leer("dinero"), Ui.euros, 0.6)


func _avisar(pide: Vector2, sigue: bool, delta: float) -> void:
	super(pide, sigue, delta)
	_dolor -= delta
	_txt_aviso.add_theme_color_override("font_color", Ui.ROJO if _dolor > 0 else Ui.AMARILLO)
	var c := _cortada()
	if _dolor > 0:
		_aviso.visible = true
		_txt_aviso.text = _que_duele
	elif c >= 0:
		_aviso.visible = true
		if recorrido > _s_desde[c] + 200:
			_txt_aviso.text = "CARRETERA CORTADA: DA LA VUELTA"
		else:
			_txt_aviso.text = "¡CARRETERA CORTADA! OTRO CAMINO: " + _salidas(c)


## Las cajas saltan por los aires y se pierde el pedido.
func _accidente_grave() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	camion.vel = 0
	Partida.multar(Ajustes.MULTA_CHOQUE)
	Partida.game_over(carga.rotas)
	Sonido.sonar("frenazo")
	Sonido.sonar("cajas_accidente")
	for i in CAJAS.size() + 4:
		var caja := _imagen(CAJAS[i % CAJAS.size()], camion.position, 0.85)
		_mundo.add_child(caja)
		var destino := camion.position + Vector2.from_angle(i * 2.4) * randf_range(90, 210)
		create_tween().tween_property(caja, "position", destino, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(caja, "rotation", TAU * (1 if i % 2 else -1), 0.6)
	for i in 14:
		_camara.offset = Vector2(randf_range(-14, 14), randf_range(-14, 14)) * (1 - i / 14.0)
		await get_tree().create_timer(0.04).timeout
	_camara.offset = Vector2.ZERO
	await get_tree().create_timer(1.2).timeout
	_cuadro = Ui.game_over(_interfaz, "GAME OVER", "Accidente grave: has perdido toda la carga.\nHay que repetir el pedido.", [
		["REPETIR PEDIDO", func() -> void: Partida.continuar(get_tree())], ["MENÚ", _al_menu]])


func _ha_llegado() -> bool:
	return recorrido >= _s_accidente


func _final() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	var c := Partida.acabar_viaje(carga.carga, carga.rotas, tiempo, limite)
	var frena := create_tween()
	frena.tween_property(camion, "position", _ida.sample_baked(recorrido + camion.vel * 0.5), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	camion.vel = 0
	Sonido.sonar("claxon")
	await get_tree().create_timer(1.3).timeout
	_cuadro = Llegada.new(carga.carga, c, func() -> void: Partida.continuar(get_tree()))
	_interfaz.add_child(_cuadro)


func _perder() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	Partida.tarde()
	Partida.anotar(0, carga.rotas)
	_cuadro = Ui.cuadro(_interfaz, "TIEMPO AGOTADO", [], [
		["REINTENTAR", func() -> void: get_tree().reload_current_scene()], ["MENÚ", _al_menu]])


func _botones_pausa() -> Array:
	return [["CONTINUAR", _pausar], ["CONTROLES", _ver_controles], ["MENÚ", _al_menu]]


func _objetivo() -> Array[String]:
	return ["PEDIDO %d: VIAJE" % pedido, "OBJETIVO: llega al destino antes de que acabe el tiempo.\nLos frenazos, los baches y las curvas rápidas rompen cajas,\nsobre todo en los palets sueltos. Frena si se cruza alguien.\nSi hay un piquete, busca otro camino. Cada golpe a un coche\ncuesta %s y puede romper cajas. Si es de frente y rápido, ¡game over!" % Ui.euros(Ajustes.MULTA_CHOQUE)]


func _clave_ayuda() -> String:
	return "viaje%d" % pedido
