class_name Toro
extends Traspaleta
## El toro, con Alex sentado. Lleva la carga en alto: el palet pasa por encima
## de los demás y se puede dejar sobre otro. El nivel es pantalla_1.gd.
## Se mueve como uno de verdad: gira casi sobre sí mismo, pero solo avanza y retrocede
## hacia donde apunta. De lado no va. Lo que se pulsa es hacia dónde se quiere ir.

## Trozos de las imágenes, para que la horquilla suba y baje aparte
const HORQUILLA_LADO := Rect2(243, 98, 137, 150)
const HORQUILLA_ABAJO := Rect2(0, 307, 166, 90)
const HORQUILLA_ARRIBA := 40.0  # con palet, las puntas quedan debajo de él
const INCLINA := deg_to_rad(22)  ## Lo más que se tuerce cada dibujo. Solo hay de lado, de frente y de espaldas
const INCLINA_LADO := deg_to_rad(12)  ## De lado, menos: parecería que vuelca
const PUNTAS := Vector2(40, 24)  ## Lo que ocupan las puntas de la horquilla vacía

var _horquilla := Sprite2D.new()
var _polvo := 0.0  # radianes girados con velocidad desde la última nube
var rumbo := 0.0  ## Hacia dónde apunta. `dir` es el lado que más se le parece
var atras := false  ## Va marcha atrás
var _falta := 0.0  # radianes que le faltan para llegar a lo que se pulsa
var _dejado: Palet  # el último que ha soltado: con la horquilla dentro no se puede girar
var sin_sitio := 0.0  ## Segundos que lleva queriendo girar sin poder


func _ready() -> void:
	_horquilla.centered = false
	_horquilla.scale = Palet.MEDIA_ESCALA
	_horquilla.region_enabled = true
	_maquina.region_enabled = true
	rumbo = Vector2(dir).angle()
	super()
	add_child(_horquilla)
	_alex.visible = false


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
	_desequilibrar(-signf(gira.x + gira.y) * Ajustes.EMPUJE_GIRO * rapido * absf(paso) / (PI / 2))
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
	if _cabe_en(position + paso, dir) and not _se_acerca_a_ignorado(paso):
		position += paso
		return
	# Rozando una pared casi recto, se desliza por ella
	var recto := paso.project(Vector2(dir))
	if recta() and not _se_acerca_a_ignorado(recto) and _cabe_en(position + recto, dir):
		position += recto
		return
	var golpe := vel
	if golpe.length() > 25.0:
		_empujar(-golpe)
		_desequilibrar(signf(golpe.x + golpe.y) * golpe.length() * Ajustes.EMPUJE_CHOQUE)
	vel = Vector2.ZERO


func recta() -> bool:
	return absf(angle_difference(rumbo, Vector2(dir).angle())) < deg_to_rad(25)


func usar_horquilla() -> void:
	var llevaba := palet
	super()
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
		_polvo = 0.0
		return
	if _polvo == 0.0:
		Sonido.sonar("frenada", -16)
	_polvo += cuanto
	if _polvo > 0.3:
		_polvo = 0.01
		_echar_polvo()


func _echar_polvo() -> void:
	var h := Sprite2D.new()
	h.texture = load("res://assets/sprites/humo.png")
	h.scale = Vector2.ONE * 0.25
	h.modulate.a = 0.6
	h.position = position - Vector2.from_angle(rumbo) * 30 + Vector2(0, 6)
	get_parent().add_child(h)
	var t := h.create_tween().set_parallel()
	t.tween_property(h, "scale", Vector2.ONE * 0.6, 0.5)
	t.tween_property(h, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(h.queue_free)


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


## El palet va en alto: no le estorban los palets, pero sí las paredes y el resto.
func _cabe_a(pos: Vector2, a: float) -> bool:
	var r := tipo.cuerpo_en(a)
	r.position += pos
	if not nivel.cabe(r, _ignorados):
		return false
	var centro := pos + tipo.punto_en(a)
	var h := Palet.HUELLA * float(nivel.escala_en(centro))
	if palet == null:
		# Dentro del camión, las puntas tampoco atraviesan la pared
		return centro.y > Almacen.SUELO.position.y or nivel.cabe_en_alto(Rect2(centro - PUNTAS / 2, PUNTAS))
	return nivel.cabe_en_alto(Rect2(centro - h / 2, h))


## Los baches y los huecos los pisan las ruedas, no la carga.
func _punto_apoyo() -> Vector2:
	return position


func _altura_horquilla() -> float:
	return nivel.altura_en(punto_horquilla()) + ALZADO if palet else nivel.altura_para_coger(punto_horquilla())


func _velocidad_horquilla() -> float:
	return 170.0


func _dibujar() -> void:
	var refleja := dir.x < 0
	var tex := tipo.textura_lado
	var ancla := tipo.ancla_lado
	var cuerpo := Rect2(0, 0, HORQUILLA_LADO.position.x, tex.get_height())
	var trozo := HORQUILLA_LADO
	if dir.y < 0:
		tex = tipo.textura_arriba
		ancla = tipo.ancla_arriba
		cuerpo = Rect2(Vector2.ZERO, tex.get_size())
		if palet:
			cuerpo = cuerpo.grow_side(SIDE_TOP, -HORQUILLA_ARRIBA)
	elif dir.y > 0:
		tex = tipo.textura_abajo
		ancla = tipo.ancla_abajo
		cuerpo = Rect2(0, 0, tex.get_width(), HORQUILLA_ABAJO.position.y)
		trozo = HORQUILLA_ABAJO
	_horquilla.visible = dir.y >= 0
	_colocar(_maquina, tex, cuerpo, ancla, refleja, 0.0)
	_colocar(_horquilla, tex, trozo, ancla, refleja, _alzado)


func _colocar(s: Sprite2D, tex: Texture2D, trozo: Rect2, ancla: Vector2, refleja: bool, sube: float) -> void:
	s.texture = tex
	s.region_rect = trozo
	var tope := INCLINA if dir.y else INCLINA_LADO
	s.rotation = clampf(angle_difference(Vector2(dir).angle(), rumbo), -tope, tope)
	s.flip_h = refleja
	var x := trozo.position.x
	if refleja:
		x = tex.get_width() - trozo.end.x
		ancla.x = tex.get_width() * 0.5 - ancla.x
	s.offset = Vector2(x, trozo.position.y) - ancla * 2.0 + Vector2(_desvio.x, _desvio.y - sube) * 2.0
