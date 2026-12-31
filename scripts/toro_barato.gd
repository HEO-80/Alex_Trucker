class_name ToroBarato
extends Toro
## El toro barato. Se mueve como uno de verdad: gira casi sobre sí mismo, pero solo avanza y
## retrocede hacia donde apunta. De lado no va. Lo que se pulsa es hacia dónde se quiere ir.

var rumbo := 0.0  ## Hacia dónde apunta. `dir` es el lado que más se le parece
var atras := false  ## Va marcha atrás
var sin_sitio := 0.0  ## Segundos que lleva queriendo girar sin poder

var _falta := 0.0  # radianes que le faltan para llegar a lo que se pulsa
var _girado := 0.0  # radianes girados con velocidad desde la última nube
var _dejado: Palet  # el último que ha soltado: con la horquilla dentro no se puede girar


func _ready() -> void:
	rumbo = Vector2(dir).angle()
	super()


## Sin derrapes: la inercia normal.
func _acercar(objetivo: Vector2, delta: float) -> Vector2:
	return _inercia(objetivo, delta)


## Gira hacia lo que se pulsa, en el sitio si hace falta. Si es hacia atrás, no da la vuelta:
## va marcha atrás. Para darla, se gira a un lado y luego al otro.
func _girar(entrada: Vector2, delta: float) -> void:
	_falta = 0.0
	var metida := _horquilla_metida()
	if entrada.length() < 0.05:
		sin_sitio = 0.0
		return
	var quiere := entrada.angle()
	var recto := snappedf(quiere, PI / 2)
	if absf(angle_difference(quiere, recto)) < Ajustes.TORO_ENCARA:
		quiere = recto  # con el dedo o la palanca no se acierta justo
	var lejos := absf(angle_difference(rumbo, quiere))
	atras = lejos > deg_to_rad(110 if atras else 125)
	if atras:
		quiere += PI
	else:
		# Para encarar un palet o el camión se tuerce un poco: no resbala de lado
		quiere += clampf(nivel.ayuda(self, entrada) / 90.0, -1, 1) * Ajustes.TORO_AYUDA * -signf(sin(quiere))
	_falta = angle_difference(rumbo, quiere)
	if absf(_falta) < 0.001:
		sin_sitio = 0.0
		return
	var paso := clampf(_falta * 12.0, -Ajustes.TORO_VUELTA, Ajustes.TORO_VUELTA) * delta
	if metida or not _cabe_a(position, rumbo + paso):
		if absf(_falta) > 0.5:
			sin_sitio += delta
		return
	sin_sitio = 0.0
	rumbo = wrapf(rumbo + paso, -PI, PI)
	var rapido := vel.length() / tipo.velocidad
	_nube(absf(paso) * rapido)
	# La carga se va hacia fuera de la curva
	var gira := vel.rotated(paso) - vel
	vel += gira
	_empujar(gira)
	_desequilibrar(-signf(gira.x + gira.y) * Ajustes.EMPUJE_GIRO * rapido * absf(paso) / (PI / 2), true)
	# El dibujo cambia un poco después de los 45 grados, para que no baile
	if absf(angle_difference(rumbo, Vector2(dir).angle())) > deg_to_rad(50):
		dir = Vector2i(Vector2.from_angle(snappedf(rumbo, PI / 2)).round())


## Solo hacia delante o hacia atrás. Mientras le falta mucho por girar, no avanza.
func _objetivo(pedido: Vector2) -> Vector2:
	var recto := pow(maxf(0.0, cos(_falta)), 6)
	return Vector2.from_angle(rumbo) * pedido.length() * recto * (-Ajustes.TORO_ATRAS if atras else 1.0)


func _mover_paso(paso: Vector2, _entrada: Vector2, _delta: float) -> void:
	if paso == Vector2.ZERO:
		return
	if _cabe_en(position + paso, dir) and not _estorbado(paso):
		position += paso
		return
	# Rozando una pared casi recto, se desliza por ella
	var recto := paso.project(Vector2(dir))
	if recta() and not _estorbado(recto) and _cabe_en(position + recto, dir):
		position += recto
		return
	var golpe := vel
	if golpe.length() > 25.0:
		_empujar(-golpe)
		_desequilibrar(signf(golpe.x + golpe.y) * golpe.length() * Ajustes.EMPUJE_CHOQUE)
	vel = Vector2.ZERO


func recta() -> bool:
	return absf(angle_difference(rumbo, Vector2(dir).angle())) < deg_to_rad(25)


func cuadrar() -> void:
	if _cabe_a(position, Vector2(dir).angle()):
		rumbo = Vector2(dir).angle()


func usar_horquilla(junta := true) -> void:
	var llevaba := palet
	super(junta)
	if llevaba and palet != llevaba and not llevaba.tipo.placa and not lleva(llevaba):
		_dejado = llevaba


func _horquilla_metida() -> bool:
	if _dejado == null or not is_instance_valid(_dejado) or lleva(_dejado):
		_dejado = null
		return false
	if punto_horquilla().distance_to(_dejado.position) > Ajustes.TORO_SACAR:
		_dejado = null
		return false
	return true


## Al girar lanzado, las ruedas chirrían y levantan polvo.
func _nube(cuanto: float) -> void:
	if cuanto < 0.02:
		_girado = 0.0
		return
	if _girado == 0.0:
		Sonido.sonar("frenada", -16)
	_girado += cuanto
	if _girado > 0.3:
		_girado = 0.01
		_echar_polvo()


func _giro_propio() -> float:
	return 1.0


func _mira() -> Vector2:
	return Vector2.from_angle(rumbo)


func _angulo(d: Vector2i) -> float:
	return rumbo if d == dir else Vector2(d).angle()


func _punto(d: Vector2i) -> Vector2:
	return tipo.punto_en(_angulo(d))


func _huellas(pos: Vector2, d: Vector2i) -> Array[Rect2]:
	var r := tipo.cuerpo_en(_angulo(d))
	r.position += pos
	return [r]


func _cabe_en(pos: Vector2, d: Vector2i) -> bool:
	return _cabe_a(pos, _angulo(d))


func _cabe_a(pos: Vector2, a: float) -> bool:
	var r := tipo.cuerpo_en(a)
	r.position += pos
	return nivel.cabe(r, _ignorados) and _cabe_horquilla(pos + tipo.punto_en(a))


func _girar_vista(_delta: float) -> void:
	_vista = rumbo
