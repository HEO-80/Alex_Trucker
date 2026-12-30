class_name AlexAPie
extends Traspaleta
## Alex sin máquina: anda en cualquier dirección y no lleva carga. Para el nivel es una más de las
## que se manejan, así que la cámara, los pasos y las distancias son los mismos.

const CICLOS := {"lado": [1, 2, 3, 4], "arriba": [1, 2, 1, 2], "abajo": [1, 2, 1, 2]}  ## El tercero, reflejado
const LARGO_PASO := 24.0
const ALCANCE := 26.0  ## Hasta donde llega con las manos
const ESQUINA := 26.0  ## Px que se aparta solo para rodear una esquina


func _ready() -> void:
	y_sort_enabled = true
	add_child(_maquina)
	_maquina.visible = false
	_alex.centered = false
	_alex.scale = Palet.MEDIA_ESCALA
	add_child(_alex)
	for vista: String in CICLOS:
		var lista: Array[Texture2D] = []
		for n in range(1, 5 if vista == "lado" else 3):
			lista.append(load("res://assets/sprites/alex_pie_%s_%d.png" % [vista, n]))
		_fotogramas[vista] = lista
	_dibujar()


func mover(entrada: Vector2, _inclinar: float, delta: float) -> void:
	entrada = entrada.limit_length()
	_girar(entrada, delta)
	vel = _inercia(entrada * tipo.velocidad, delta)
	var paso := vel * delta
	paso.x += nivel._despegar(self, entrada) * delta
	_andar(Vector2(paso.x, 0), entrada)
	_andar(Vector2(0, paso.y), entrada)
	_animar(delta)


func _andar(paso: Vector2, entrada: Vector2) -> void:
	if paso == Vector2.ZERO:
		return
	if _cabe_en(position + paso, dir):
		position += paso
		return
	# En la esquina de algo, la rodea
	var al_lado := paso.orthogonal().normalized()
	if absf(entrada.dot(al_lado)) < 0.3:
		for lejos in range(2, int(ESQUINA), 4):
			for s: float in [1.0, -1.0]:
				if _cabe_en(position + al_lado * s * lejos + paso, dir) and _cabe_en(position + al_lado * s * paso.length(), dir):
					position += al_lado * s * paso.length()
					return
	vel -= vel * paso.abs().normalized()


func _girar(entrada: Vector2, _delta: float) -> void:
	if entrada.length() < 0.2:
		return
	var ventaja := Vector2(1.25, 1.0) if dir.x != 0 else Vector2(1.0, 1.25)
	if absf(entrada.x) * ventaja.x > absf(entrada.y) * ventaja.y:
		dir = Vector2i(int(signf(entrada.x)), 0)
	else:
		dir = Vector2i(0, int(signf(entrada.y)))


func _punto(d: Vector2i) -> Vector2:
	return Vector2(d) * ALCANCE


func _punto_visto() -> Vector2:
	return position


func _huellas(pos: Vector2, _d: Vector2i) -> Array[Rect2]:
	return [Rect2(pos - PIES / 2, PIES)]


func _cabe_en(pos: Vector2, _d: Vector2i) -> bool:
	return nivel.cabe_a_pie(Rect2(pos - PIES / 2, PIES))


func usar_horquilla() -> void:
	pass


func _animar(delta: float) -> void:
	_paso = _paso + vel.length() * delta if vel.length() > 8.0 else 0.0
	if _modelo:
		_modelo.andar(vel, delta)
	_dibujar()


func _dibujar() -> void:
	if Probar.con_modelo() != (_modelo != null):
		_cambiar_dibujo()
		_maquina.visible = false
	if _modelo:
		_modelo.colocar(0.0, Vector2.ZERO)
		return
	var vista := "lado" if dir.x != 0 else ("arriba" if dir.y < 0 else "abajo")
	var n := int(_paso / LARGO_PASO) % 4 if _paso > 0.0 else 1  # parado, el segundo
	_alex.texture = _fotogramas[vista][CICLOS[vista][n] - 1]
	_alex.flip_h = dir.x < 0 if vista == "lado" else n == 2
	_alex.offset = Vector2(-_alex.texture.get_width() / 2.0, -(6 + ALTO_ALEX) * 2.0)
