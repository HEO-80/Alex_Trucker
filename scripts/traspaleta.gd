class_name Traspaleta
extends Node2D
## Alex con un vehículo: movimiento con inercia, horquilla y equilibrio.
## La posición es el centro de la máquina en el suelo. El nivel (almacen.gd)
## dice qué sitios están libres.

signal carga_caida(palet: Palet, cajas_rotas: int)

const CUERPO := Vector2(44, 26)
const PIES := Vector2(24, 14)
const ALTO_ALEX := 108.0
const ALZADO := 9.0
const VUELTA_VISTA := 8.0  ## Radianes por segundo que gira el dibujo
const VISTA_DIAGONAL := 60.0  ## Desde esta velocidad, se ve hacia donde va de verdad
const VISTA_RECTA := deg_to_rad(8)  ## Torciéndose menos que esto, se ve recta
const VUELTA_CARGA := 7.0  ## Radianes por segundo que se tuerce la carga con el dibujo

var tipo: TipoVehiculo
var nivel: Node  ## Tiene cabe(), palet_en(), donde_soltar(), factor_suelo(), bache_en()...
var vel := Vector2.ZERO
var dir := Vector2i.RIGHT
var palet: Palet
var juntos: Array[Palet] = []  ## Los que lleva debajo de `palet`, de abajo arriba
var equilibrio := 0.0

var vacia := false  ## Alex se ha bajado: está parada donde la dejó

var _vista := 0.0  # hacia dónde mira el dibujo
var _octavo := 0  # el dibujo que toca, en octavos de vuelta
var _giro := 0.0  # lo que se inclina ese dibujo para llegar al ángulo de verdad
var _giro_carga := 0.0  # y la carga con él, sin saltar al cambiar de dibujo
var _pies := Vector2.INF  # dónde está Alex: tampoco salta, y no se funde para que no se vean dos
var _antes: Array[Sprite2D] = []  # el dibujo anterior, mientras se funde con el nuevo
var _modelo: DibujoModelo  # el sacado del modelo 3D, si toca
var _maquina := Sprite2D.new()
var _alex := Sprite2D.new()
var _fotogramas := {}
var _paso := 0.0
var _alzado := 0.0
var _desvio_palet := Vector2.ZERO  # el palet llega a su sitio con suavidad
var _desvio := Vector2.ZERO  # y la máquina también, si al girar se aparta
var _bache_actual := -1
var _ignorados: Array[Palet] = []  # el palet que lleva y los que acaba de soltar


func _ready() -> void:
	_vista = Vector2(dir).angle()
	y_sort_enabled = true
	for s: Sprite2D in [_maquina, _alex]:
		s.centered = false
		s.scale = Palet.MEDIA_ESCALA
		add_child(s)
	for vista in ["lado", "arriba", "abajo", "diagonal_arriba", "diagonal_abajo"]:
		var lista: Array[Texture2D] = []
		for n in range(1, 5):
			var ruta := "res://assets/sprites/alex_%s_%d.png" % [vista, n]
			if ResourceLoader.exists(ruta):
				lista.append(load(ruta))
		_fotogramas[vista] = lista
	_dibujar()


## Un paso de juego. `entrada`: dirección de 0 a 1. `inclinar`: de -1 a 1.
func mover(entrada: Vector2, inclinar: float, delta: float) -> void:
	_revisar_ignorados()
	_girar(entrada, delta)
	var vmax := tipo.velocidad * (palet.tipo.velocidad if palet else 1.0)
	vmax *= nivel.factor_maquina()
	vmax *= pow(Ajustes.JUNTOS_VELOCIDAD, juntos.size())
	if palet and palet.tipo.caja and tipo.nota_el_peso:
		vmax *= palet.tipo.caja.velocidad_traspaleta
	var suelo: float = nivel.factor_suelo(_punto_apoyo())
	if suelo < 1.0 and vel.length() > vmax * suelo:
		_empujar(-vel * 0.6)
		vel = vel.normalized() * vmax * suelo
	var objetivo := _objetivo(entrada.limit_length() * vmax * suelo)
	var antes := vel
	vel = _acercar(objetivo, delta)
	_empujar(vel - antes)

	var paso: Vector2 = vel * delta
	_mover_paso(paso, entrada, delta)
	_revisar_bache()

	if palet:
		equilibrio = move_toward(equilibrio, 0.0, Ajustes.RECUPERACION * delta)
		equilibrio += inclinar * Ajustes.INCLINAR * delta
		if absf(equilibrio) >= 100.0 and not nivel.aguanta(equilibrio):
			_volcar()
	_animar(delta)


## Se queda sin Alex, con la horquilla y la carga como estén, o vuelve a llevarla él.
func dejar(sola: bool) -> void:
	vacia = sola
	vel = Vector2.ZERO
	_desvio = Vector2.ZERO
	_desvio_palet = Vector2.ZERO
	_vista = _mira().angle()
	_pies = Vector2.INF
	_ver_alex()
	for s in _antes:
		s.modulate.a = 0.0
	_animar(0.0)
	_giro_carga = _giro
	_animar(0.0)


func _ver_alex() -> void:
	_alex.visible = not vacia and _modelo == null


## Pasa de los 8 dibujos a los del modelo 3D, o al revés. Se puede hacer jugando.
func _cambiar_dibujo() -> void:
	if _modelo:
		_modelo.quitar()
		_modelo = null
	else:
		_modelo = DibujoModelo.new(self)
	for s in _piezas():
		s.visible = _modelo == null
	for s in _antes:
		s.modulate.a = 0.0
	_giro = 0.0
	_giro_carga = 0.0
	_ver_alex()


## Hacia dónde puede ir la máquina con lo que se pulsa.
func _objetivo(pedido: Vector2) -> Vector2:
	return pedido


func _mover_paso(paso: Vector2, entrada: Vector2, delta: float) -> void:
	paso.x += nivel.ayuda(self, entrada) * delta
	_avanzar(Vector2(paso.x, 0))
	_avanzar(Vector2(0, paso.y))


## Si está encarada para coger o dejar.
func recta() -> bool:
	return true


## La velocidad que toca, con la inercia de la máquina.
func _acercar(objetivo: Vector2, delta: float) -> Vector2:
	return _inercia(objetivo, delta)


func _inercia(objetivo: Vector2, delta: float) -> Vector2:
	var frena := objetivo.length() < vel.length() or objetivo.dot(vel) < 0
	return vel.move_toward(objetivo, (tipo.frenada if frena else tipo.aceleracion) * delta)


func punto_horquilla(d := dir) -> Vector2:
	return position + _punto(d)


## Dónde se ve la horquilla mientras el dibujo gira.
func _punto_visto() -> Vector2:
	return position + tipo.punto_en(_modelo.rumbo() if _modelo else _vista)


## Del centro de la máquina a la horquilla, mirando hacia `d`.
func _punto(d: Vector2i) -> Vector2:
	return tipo.punto_palet(d)


func _punto_apoyo() -> Vector2:
	return palet.position if palet and not palet.tipo.placa else position


## Cambio de velocidad -> desequilibrio. La carga se va al lado contrario. Lo que cambia hacia los
## lados es un giro, y con la carga alta es mucho peor que arrancar o frenar en recto.
func _empujar(cambio: Vector2) -> void:
	if palet:
		var recto := cambio.project(_mira())
		_desequilibrar(_lado(recto))
		_desequilibrar(_lado(cambio - recto), true)


func _lado(cambio: Vector2) -> float:
	return -(cambio.x + cambio.y * Ajustes.EMPUJE_VERTICAL) * Ajustes.EMPUJE


## Hacia dónde apunta la máquina.
func _mira() -> Vector2:
	return Vector2(dir)


## Todo lo que mueve la carga pasa por aquí: lo que lleva, cómo va y la habilidad de Alex.
func _desequilibrar(cantidad: float, girando := false) -> void:
	if palet:
		equilibrio += cantidad * _meneo_carga(girando) * Partida.calma() * Partida.meneo()


## Uno bajo se mueve según su tipo. Desde ahí cuenta la altura de todo lo que lleva, la velocidad y
## si va atado.
func _meneo_carga(girando: bool) -> float:
	var carga := todos()
	var altura: int = carga.reduce(func(a: int, p: Palet) -> int: return a + p.tipo.altura(), 0)
	if altura < 2:
		return palet.tipo.inestabilidad
	var tipos: float = carga.reduce(func(a: float, p: Palet) -> float: return a + (1.0 if p.tipo.nada_encima else p.tipo.inestabilidad), 0.0) / carga.size()
	var atados: float = carga.filter(func(p: Palet) -> bool: return p.precintado).size() / float(carga.size())
	var tabla := Ajustes.ALTURA_GIRO if girando else Ajustes.ALTURA_RECTO
	return tipos * tabla[mini(altura, tabla.size()) - 1] * (_giro_propio() if girando else 1.0) \
		* lerpf(Ajustes.ALTURA_DESPACIO, 1.0, minf(1.0, vel.length() / tipo.velocidad)) * lerpf(1.0, Ajustes.ALTURA_ATADA, atados)


func _giro_propio() -> float:
	return Ajustes.GIRO_AGIL


func _girar(entrada: Vector2, _delta: float) -> void:
	if entrada.length() < 0.2:
		return
	# El eje actual tiene ventaja, para que en diagonal no cambie sin parar
	var ventaja := Vector2(1.25, 1.0) if dir.x != 0 else Vector2(1.0, 1.25)
	var nueva := Vector2i(0, int(signf(entrada.y)))
	if absf(entrada.x) * ventaja.x > absf(entrada.y) * ventaja.y:
		nueva = Vector2i(int(signf(entrada.x)), 0)
	if nueva == dir:
		return
	# Dentro del camión, atrás es marcha atrás
	if nueva == -dir and nivel.en_camion(self):
		return
	if _ignorados.any(func(p: Palet) -> bool: return not lleva(p)):
		return
	var sitio := _sitio_para_girar(nueva)
	if sitio == Vector2.INF:
		return
	var antes := _punto_visto() + _desvio
	_desvio += position - sitio
	position = sitio
	dir = nueva
	if palet:
		_desvio_palet += antes - _punto_visto() - _desvio
		_desequilibrar(Ajustes.EMPUJE_GIRO * vel.length() / tipo.velocidad * (dir.x if dir.x != 0 else -dir.y), true)
	_dibujar()


## Dónde queda la máquina al girar, o Vector2.INF si no puede.
func _sitio_para_girar(nueva: Vector2i) -> Vector2:
	return position if _cabe_en(position, nueva) else Vector2.INF


## Si la máquina o Alex pisan una zona del suelo.
func pisa(zona: Rect2) -> bool:
	return _huellas(position, dir).any(func(r: Rect2) -> bool: return r.grow(8).intersects(zona))


func _cabe_en(pos: Vector2, d: Vector2i) -> bool:
	for r in _huellas(pos, d):
		if not nivel.cabe(r, _ignorados):
			return false
	if palet:
		var centro := pos + tipo.punto_palet(d)
		var h := Palet.HUELLA * float(nivel.escala_en(centro))
		return nivel.cabe(Rect2(centro - h / 2, h), _ignorados)
	return true


## Lo que ocupan en el suelo la máquina y Alex.
func _huellas(pos: Vector2, d: Vector2i) -> Array[Rect2]:
	# De lado, el palet llega más cerca del centro de la máquina
	var centro := pos - Vector2(14.0 * d.x, 0)
	return [Rect2(centro - CUERPO / 2, CUERPO), Rect2(pos + tipo.punto_alex(d) - PIES / 2, PIES)]


## Lo que lleva, de abajo arriba.
func todos() -> Array[Palet]:
	var lista := juntos.duplicate()
	if palet:
		lista.append(palet)
	return lista


func lleva(p: Palet) -> bool:
	return p != null and (p == palet or p in juntos)


## Un palet recién soltado puede tocar la máquina al encajar en su casilla.
## No la bloquea mientras se separa, pero no deja acercarse más.
func _revisar_ignorados() -> void:
	_ignorados = _ignorados.filter(func(p: Palet) -> bool:
		return is_instance_valid(p) and (lleva(p) or _huellas(position, dir).any(
			func(r: Rect2) -> bool: return r.intersects(p.huella()))))


func _se_acerca_a_ignorado(paso: Vector2) -> bool:
	return _ignorados.any(func(p: Palet) -> bool:
		return not lleva(p) and paso.dot(p.position - position) > 0)


func _avanzar(paso: Vector2) -> void:
	if paso == Vector2.ZERO:
		return
	if _cabe_en(position + paso, dir) and not _se_acerca_a_ignorado(paso):
		position += paso
		return
	# Choque: se para en seco ese eje
	var golpe := vel * paso.abs().normalized()
	if golpe.length() > 25.0:
		_empujar(-golpe)
		_desequilibrar(signf(golpe.x + golpe.y) * golpe.length() * Ajustes.EMPUJE_CHOQUE)
	vel -= golpe


func _revisar_bache() -> void:
	var bache: int = nivel.bache_en(_punto_apoyo())
	if bache != _bache_actual and bache >= 0 and vel.length() > Ajustes.VELOCIDAD_BACHE:
		var lado := signf(equilibrio) if absf(equilibrio) > 1.0 else -signf(vel.x + vel.y)
		_desequilibrar(lado * Ajustes.EMPUJE_BACHE * vel.length() / tipo.velocidad)
	_bache_actual = bache


## Sube o baja la horquilla: coge el palet que tenga debajo o suelta el que lleva.
func usar_horquilla() -> void:
	if not recta():
		return
	if palet == null:
		var p: Palet = nivel.palet_en(punto_horquilla())
		if p == null:
			_alzado = ALZADO  # sube y vuelve a bajar en vacío
			return
		palet = p
		_ignorados.append(p)
		# Si centrado en la horquilla no cabe, la máquina se arrima al palet
		if not _cabe_en(position, dir):
			var arrimada := p.position - _punto(dir)
			if not _cabe_en(arrimada, dir):
				palet = null
				_ignorados.erase(p)
				_alzado = ALZADO
				return
			position = arrimada
		palet.casilla = Vector2i(-1, -1)
		_desvio_palet = palet.position - _punto_visto() - _desvio
		equilibrio = 0.0
		nivel.palet_cogido(palet)
		return
	var otro: Palet = nivel.para_juntar()
	if otro:
		_juntar(otro)
		return
	if not nivel.puede_soltar(palet):
		return
	var suelto := palet
	palet = juntos.pop_back() if juntos else null
	suelto.tambalear(0)
	suelto.levantar(0)
	suelto.rotation = 0.0
	equilibrio = equilibrio * 0.5 if palet else 0.0
	_desvio_palet = Vector2.ZERO
	if suelto.tipo.placa:
		_ignorados.erase(suelto)  # se puede pasar por encima
	nivel.palet_soltado(suelto)


## Pone otro palet con los que ya lleva: los pesados abajo y las torres arriba del todo.
func _juntar(otro: Palet) -> void:
	juntos.append(palet)
	juntos.append(otro)
	juntos.sort_custom(func(a: Palet, b: Palet) -> bool: return _orden(a) < _orden(b))
	palet = juntos.pop_back()
	_ignorados.append(otro)
	otro.casilla = Vector2i(-1, -1)
	otro.set_meta("viene", otro.position - punto_horquilla())
	Sonido.sonar("palet_suelto")
	nivel.palet_cogido(otro)


func _orden(p: Palet) -> int:
	return 0 if p.tipo.aplasta_cajas else (2 if p.tipo.nada_encima else 1)


func _volcar() -> void:
	# Se cae todo lo que lleva, pero cuenta como una sola caída
	for p in juntos:
		_ignorados.erase(p)
		p.levantar(0)
		p.rotation = 0.0
		nivel._al_caer_carga(p, p.volcar(signf(equilibrio)))
	juntos.clear()
	var caido := palet
	palet = null
	_ignorados.erase(caido)
	caido.levantar(0)
	caido.rotation = 0.0
	var rotas := caido.volcar(signf(equilibrio))
	equilibrio = 0.0
	carga_caida.emit(caido, rotas)


func _altura_horquilla() -> float:
	return ALZADO if palet else 0.0


func _velocidad_horquilla() -> float:
	return 50.0


## El dibujo gira poco a poco, y en marcha apunta hacia donde va de verdad. Es solo lo que se ve:
## para coger y soltar cuenta `dir`.
func _girar_vista(delta: float) -> void:
	var va := Vector2(dir).angle()
	if vel.length() > VISTA_DIAGONAL and vel.dot(Vector2(dir)) > 0 and not nivel.en_camion(self):
		var tuerce := angle_difference(va, vel.angle())
		if absf(tuerce) > VISTA_RECTA:
			va += minf((absf(tuerce) - VISTA_RECTA) * 45.0 / 37.0, PI / 3) * signf(tuerce)
	_vista = rotate_toward(_vista, va, VUELTA_VISTA * delta)


## Lo que hay que torcer un dibujo para que apunte a donde toca. Se mide en la pantalla, hacia la
## horquilla: el suelo se ve inclinado y un cuarto de vuelta no siempre son 90 grados.
func _falta_dibujo(octavo: int) -> float:
	return angle_difference(tipo.punto_en(octavo * PI / 4).angle(), tipo.punto_en(_vista).angle())


## El dibujo que más se parece, de los 8, y lo que se inclina. Como los coches: ver Vista.
func _elegir_octavo() -> void:
	var mejor := _octavo
	for i in 8:
		if absf(_falta_dibujo(i)) < absf(_falta_dibujo(mejor)) - (Vista.MARGEN if mejor == _octavo else 0.0):
			mejor = i
	if mejor != _octavo:
		_fundir()
		_octavo = mejor
	_giro = clampf(_falta_dibujo(_octavo), -Vista.INCLINA, Vista.INCLINA)


func _vuelta_carga() -> float:
	return 1e6 if _modelo else VUELTA_CARGA


## Las piezas del dibujo que se funden.
func _piezas() -> Array[Sprite2D]:
	return [_maquina]


## De lado, lo que lleva va por delante de la horquilla aunque se tuerza hacia arriba. Baja el
## orden de la máquina lo justo, sin mover lo que se ve.
func _ordenar() -> void:
	if _modelo:
		_modelo.colocar(_alzado, _desvio)
		return
	if palet == null:
		return
	var baja := position.y + _desvio.y - palet.position.y + 0.5
	if _octavo % 4 != 0 or baja <= 0:
		return
	for s in _piezas():
		s.position.y -= baja
		s.offset += Vector2(0, baja * 2.0).rotated(-s.rotation)


## Deja encima el dibujo de antes, que se va borrando.
func _fundir() -> void:
	var piezas := _piezas()
	if piezas[0].texture == null:
		return
	if _antes.is_empty():
		for s in piezas:
			var nuevo := Sprite2D.new()
			nuevo.centered = false
			nuevo.scale = s.scale
			add_child(nuevo)
			_antes.append(nuevo)
	for i in piezas.size():
		var s := piezas[i]
		var a := _antes[i]
		a.texture = s.texture
		a.region_enabled = s.region_enabled
		a.region_rect = s.region_rect
		a.flip_h = s.flip_h
		a.offset = s.offset
		a.rotation = s.rotation
		a.position = s.position + Vector2(0, 0.01)  # se dibuja justo después
		a.visible = s.visible
		a.modulate.a = 1.0


func _animar(delta: float) -> void:
	_girar_vista(delta)
	if not vacia:
		_alzado = move_toward(_alzado, _altura_horquilla(), _velocidad_horquilla() * delta)
	_desvio = _desvio.move_toward(Vector2.ZERO, 260.0 * delta)
	for s in _antes:
		s.modulate.a = move_toward(s.modulate.a, 0.0, delta / Vista.SEGUNDOS)
	_paso += vel.length() * delta
	if _modelo:
		_modelo.andar(vel, delta)
	_dibujar()
	_giro_carga = rotate_toward(_giro_carga, _giro, _vuelta_carga() * delta)
	_pies = _pies.lerp(_alex.position, 1.0 - exp(-18.0 * delta)) if _pies.is_finite() else _alex.position
	_alex.position = _pies
	_alex.rotation = _giro_carga
	if palet:
		_desvio_palet = _desvio_palet.move_toward(Vector2.ZERO, 620.0 * delta)
		var alto := 0.0
		for p: Palet in juntos + [palet]:
			var viene: Vector2 = p.get_meta("viene", Vector2.ZERO).move_toward(Vector2.ZERO, 420.0 * delta)
			p.set_meta("viene", viene)
			# El de arriba, un pelo más abajo para que se dibuje después
			p.position = _punto_visto() + _desvio + _desvio_palet + viene + Vector2(0, 0.2 if alto else 0.0) * (1 + juntos.find(p) if p != palet else juntos.size())
			p.scale = Vector2.ONE * float(nivel.escala_en(p.position))
			p.rotation = _giro_carga
			p.levantar(_alzado + alto)
			p.tambalear(equilibrio)
			# Cuanto más arriba, más se va hacia el lado
			p._carga.position.x = equilibrio * 0.0016 * alto
			p._base.position.x = p._carga.position.x
			if p != palet:
				alto += p.alto_para_apilar()
	_ordenar()


func _dibujar() -> void:
	if Probar.con_modelo() != (_modelo != null):
		_cambiar_dibujo()
	if _modelo:
		_modelo.mirar(_vista)
		return
	_elegir_octavo()
	var mira := Vector2.from_angle(_octavo * PI / 4)
	var refleja := mira.x < -0.1
	var baja := mira.y > 0.1
	var vista := "lado"
	var ancla := tipo.ancla_lado
	var pies := tipo.alex_lado
	_maquina.texture = tipo.textura_lado
	if _octavo % 2 == 1:
		vista = "diagonal_abajo" if baja else "diagonal_arriba"
		ancla = tipo.ancla_diagonal_abajo if baja else tipo.ancla_diagonal_arriba
		pies = tipo.alex_diagonal_abajo if baja else tipo.alex_diagonal_arriba
		_maquina.texture = tipo.textura_diagonal_abajo if baja else tipo.textura_diagonal_arriba
	elif absf(mira.y) > 0.5:
		vista = "abajo" if baja else "arriba"
		ancla = tipo.ancla_abajo if baja else tipo.ancla_arriba
		pies = tipo.alex_abajo if baja else tipo.alex_arriba
		_maquina.texture = tipo.textura_abajo if baja else tipo.textura_arriba
	_maquina.flip_h = refleja
	if refleja:
		ancla.x = _maquina.texture.get_width() * 0.5 - ancla.x
		pies.x = -pies.x
	_maquina.offset = -ancla * 2.0
	_maquina.position = _desvio
	_maquina.rotation = _giro
	_dibujar_mas(vista, refleja)

	var fotos: Array = _fotogramas[vista]
	var tiempo := int(_paso / 24.0)
	var foto: Texture2D = fotos[tiempo % fotos.size()]
	if vista in ["arriba", "abajo"]:  # 1, 2, 1 reflejada, 2
		refleja = tiempo % 4 == 2
	_alex.texture = foto
	_alex.flip_h = refleja
	_alex.position = _desvio + pies.rotated(_giro)
	_alex.rotation = _giro
	_alex.offset = Vector2(-foto.get_width() / 2.0, -(6 + ALTO_ALEX) * 2.0)


## Lo que se dibuja aparte de la máquina y de Alex.
func _dibujar_mas(_que: String, _refleja: bool) -> void:
	pass


func parte_mas_alta() -> float:
	var alto := juntos.reduce(func(a: float, p: Palet) -> float: return a + p.alto_para_apilar(), 0.0) as float
	return palet.position.y - palet.alto_carga() * palet.scale.y - _alzado - alto
