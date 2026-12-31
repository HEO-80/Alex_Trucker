class_name AlexAPie
extends Traspaleta
## Alex sin máquina: anda en cualquier dirección y no lleva carga. Para el nivel es una más de las
## que se manejan, así que la cámara, los pasos y las distancias son los mismos.

const ALCANCE := 26.0  ## Hasta donde llega con las manos
const ESQUINA := 26.0  ## Px que se aparta solo para rodear una esquina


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


func usar_horquilla(_junta := true) -> void:
	pass


func _animar(delta: float) -> void:
	_dibujar(delta)
	_ordenar()


## Alex se gira solo al andar: no mira a los cuatro lados.
func _dibujar(delta := 0.0) -> void:
	_modelo.andar(vel, delta)
