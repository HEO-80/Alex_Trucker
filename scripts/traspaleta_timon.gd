class_name TraspaletaTimon
extends Traspaleta
## La traspaleta de la nave, como una de verdad: la rueda que gira está debajo del timón y los rodillos,
## en las puntas de las púas, así que no gira en el sitio y hace falta espacio. Lo normal es llevarla
## detrás, tirando de ella; si se pulsa hacia donde apuntan las púas, Alex se da la vuelta y la empuja,
## para meterla. De ella hereda la eléctrica.

var rumbo := 0.0:  ## Hacia dónde apuntan las púas. `dir` es el lado que más se le parece
	set(r):
		rumbo = r
		_dir_del_rumbo = dir
var tirando := false  ## Alex va delante y la lleva detrás
var sin_sitio := 0.0  ## Segundos que lleva queriendo moverse sin poder

var _dir_del_rumbo := Vector2i.ZERO
var _volante := 0.0  # lo que tuerce la rueda, en radianes
var _cambia := false  # frena antes de pasar de tirar a empujar, o al revés
var _brazo := 0.0  # lo separado que va Alex: tirando, con el brazo estirado; empujando, pegado. Sin sitio, al revés
var _pisa: Array[Palet] = []  # los que ya toca al darse la vuelta: puede salir de ellos, pero no entrar en otros
var _dejado: Palet  # el último que ha soltado: con las púas dentro no se puede girar


func _ready() -> void:
	_al_dia()
	super()


## Si la han puesto mirando a otro lado, el rumbo va con ella.
func _al_dia() -> void:
	if _dir_del_rumbo != dir:
		rumbo = Vector2(dir).angle()


## Alex se da la vuelta según hacia dónde se pulse, y la rueda tuerce hasta su tope.
func _girar(entrada: Vector2, delta: float) -> void:
	_al_dia()
	_cambia = false
	if entrada.length() < 0.05:
		sin_sitio = 0.0
		return
	var quiere := entrada.angle()
	var recto := snappedf(quiere, PI / 2)
	if absf(angle_difference(quiere, recto)) < Ajustes.TORO_ENCARA:
		quiere = recto  # con el dedo o la palanca no se acierta justo
	var lejos := absf(angle_difference(rumbo, quiere))
	var tira := lejos > deg_to_rad(Ajustes.TIMON_EMPUJA if tirando else Ajustes.TIMON_TIRA)
	if tira != tirando:
		if vel.length() > 25.0:
			_cambia = true
			return
		tirando = tira
		vel = Vector2.ZERO
		_volante = 0.0
	# Para encarar un palet o el camión se tuerce un poco: no resbala de lado
	quiere += clampf(nivel.ayuda(self, entrada) / 90.0, -1, 1) * Ajustes.TORO_AYUDA * -signf(sin(quiere))
	var va := rumbo + (PI if tirando else 0.0)
	var tuerce := clampf(angle_difference(va, quiere) * Ajustes.TIMON_VIVO, -Ajustes.TIMON_TOPE, Ajustes.TIMON_TOPE)
	if _metida():
		tuerce = 0.0
	_volante = move_toward(_volante, tuerce, Ajustes.TIMON_RAPIDO * delta)


## Siempre hacia las púas o hacia Alex: de lado no va.
func _objetivo(pedido: Vector2) -> Vector2:
	return Vector2.ZERO if _cambia else _avance() * pedido.length()


func _avance() -> Vector2:
	return Vector2.from_angle(rumbo) * (-1.0 if tirando else 1.0)


func _mover_paso(paso: Vector2, entrada: Vector2, delta: float) -> void:
	_colocarse()
	var largo := paso.length()
	if largo < 0.001:
		return
	# Los rodillos siguen a las púas y la rueda va hacia donde tuerce. Si así no cabe, la cruza del todo
	# y gira sobre las puntas, más despacio: es como se sale de una pared
	for tuerce: float in ([_volante, signf(_volante) * Ajustes.TIMON_CRUZADO] if absf(_volante) > 0.02 else []):
		var anda := largo * (1.0 if tuerce == _volante else 0.6)
		var nuevo := rumbo + anda * sin(tuerce) / Ajustes.TIMON_LARGO
		if _girar_a(avanza(position, rumbo, tuerce, anda), nuevo):
			sin_sitio = 0.0
			return
	var recto := _avance() * largo * cos(_volante)
	# Sin sitio para girar, sigue recta; y rozando algo casi de lado, se desliza
	for p: Vector2 in [recto, recto.project(Vector2(dir)) if recta() else recto]:
		if _cabe_a(position + p, rumbo) and not _estorbado(p):
			position += p
			sin_sitio = sin_sitio + delta if absf(_volante) > 0.5 and not _metida() else 0.0
			return
	# La esquina de un palet o de un poste no la clava: se aparta un poco
	var al_lado := _avance().orthogonal()
	for lejos in range(2, Ajustes.TIMON_ROCE, 3):
		for s: float in [1.0, -1.0]:
			if _cabe_a(position + al_lado * s * lejos + recto, rumbo) and _cabe_a(position + al_lado * s * largo * 0.6, rumbo) and not _estorbado(recto):
				position += al_lado * s * largo * 0.6
				return
	if entrada.length() > 0.2:
		sin_sitio += delta
	var golpe := vel
	if golpe.length() > 25.0:
		_empujar(-golpe)
		_desequilibrar(signf(golpe.x + golpe.y) * golpe.length() * Ajustes.EMPUJE_CHOQUE)
	vel = Vector2.ZERO


## Alex, tan separado como toca si cabe. Si no cabe de ninguna manera, no se queda clavado.
func _colocarse() -> void:
	_pisa.clear()
	for b: float in ([Ajustes.TIMON_BRAZO, 0.0] if tirando else [0.0, Ajustes.TIMON_BRAZO]):
		_brazo = b
		if _cabe_a(position, rumbo):
			return
	_brazo = Ajustes.TIMON_BRAZO if tirando else 0.0
	var toca := _huellas_a(position, rumbo)
	if palet:
		toca.append(Rect2(punto_horquilla() - Palet.HUELLA / 2, Palet.HUELLA))
	for r in toca:
		for p: Palet in nivel.palets:
			if p != palet and p.huella().intersects(r):
				_pisa.append(p)


## Dónde acaba el centro andando eso con la rueda torcida, desde ese sitio y ese rumbo.
func avanza(pos: Vector2, a: float, tuerce: float, anda: float, tira := tirando) -> Vector2:
	var hacia := Vector2.from_angle(a)
	return pos + hacia * anda * cos(tuerce) * (-1.0 if tira else 1.0) + (hacia - Vector2.from_angle(a + anda * sin(tuerce) / Ajustes.TIMON_LARGO)) * Ajustes.TIMON_RODILLOS


func _girar_a(sitio: Vector2, nuevo: float) -> bool:
	if not _cabe_a(sitio, nuevo) or _estorbado(sitio - position):
		return false
	var gira := nuevo - rumbo
	position = sitio
	rumbo = wrapf(nuevo, -PI, PI)
	var antes := vel
	vel = vel.rotated(gira)
	_empujar((vel - antes) * Ajustes.TIMON_CARGA)
	_desequilibrar(-signf(vel.x - antes.x + vel.y - antes.y) * Ajustes.TIMON_CARGA * Ajustes.EMPUJE_GIRO * vel.length() / tipo.velocidad * absf(gira) / (PI / 2), true)
	if absf(angle_difference(rumbo, Vector2(dir).angle())) > deg_to_rad(50):
		dir = Vector2i(Vector2.from_angle(snappedf(rumbo, PI / 2)).round())
		_dir_del_rumbo = dir
	return true


func recta() -> bool:
	_al_dia()
	return absf(angle_difference(rumbo, Vector2(dir).angle())) < deg_to_rad(25)


func cuadrar() -> void:
	if _cabe_a(position, Vector2(dir).angle()):
		rumbo = Vector2(dir).angle()


func usar_horquilla(junta := true) -> void:
	var llevaba := palet
	super(junta)
	if llevaba and palet != llevaba and not llevaba.tipo.placa and not lleva(llevaba):
		_dejado = llevaba


func _metida() -> bool:
	if _dejado and (not is_instance_valid(_dejado) or lleva(_dejado) or punto_horquilla().distance_to(_dejado.position) > Ajustes.TORO_SACAR):
		_dejado = null
	return _dejado != null


func _mira() -> Vector2:
	_al_dia()
	return Vector2.from_angle(rumbo)


func _angulo(d: Vector2i) -> float:
	_al_dia()
	return rumbo if d == dir else Vector2(d).angle()


func _punto(d: Vector2i) -> Vector2:
	return tipo.punto_en(_angulo(d))


func _huellas(pos: Vector2, d: Vector2i) -> Array[Rect2]:
	return _huellas_a(pos, _angulo(d))


func _cabe_en(pos: Vector2, d: Vector2i) -> bool:
	return _cabe_a(pos, _angulo(d))


## Lo que ocupan la máquina y Alex en cualquier ángulo. Tirando, él va más separado.
func _huellas_a(pos: Vector2, a: float) -> Array[Rect2]:
	return [Rect2(pos - Vector2(14.0 * cos(a), 0) - CUERPO / 2, CUERPO), Rect2(pos + pies(a) - PIES / 2, PIES)]


func pies(a := rumbo) -> Vector2:
	return tipo.alex_en(a) - Vector2.from_angle(a) * _brazo


func _cabe_a(pos: Vector2, a: float) -> bool:
	return _huellas_a(pos, a).all(func(r: Rect2) -> bool: return nivel.cabe(r, _ignorados + _pisa)) and (palet == null or _cabe_carga(pos + tipo.punto_en(a)))


func _cabe_carga(centro: Vector2) -> bool:
	var h := Palet.HUELLA * float(nivel.escala_en(centro))
	return nivel.cabe(Rect2(centro - h / 2, h), _ignorados + _pisa)


func _girar_vista(_delta: float) -> void:
	_al_dia()
	_vista = rumbo
