class_name Persecucion
extends Control
## La policía: ve el móvil en la mano, persigue y, si para o lo alcanza, multa.
## Si Alex aguanta unos segundos sin que lo vea, se ha escapado.

const TrayectoEscena := preload("res://scripts/trayecto.gd")

signal multa(doble: bool)  ## Ha parado o lo ha alcanzado
signal fuga
signal empieza

var patrulla: Patrulla
var huyendo := false  ## Ya no vale parar por las buenas
var ultima: Patrulla  ## La que lo acaba de parar
var alto := false  ## Le ha dado el alto por la prisa, no por el móvil
var golpe := false  ## Lo persigue porque le ha dado un golpe
var aviso := ""  ## Lo que hay que enseñar arriba

var _viaje: TrayectoEscena
var _visto := 0.0  # segundos viéndole con el móvil
var _tiempo := 0.0
var _perdida := 0.0  # segundos sin verlo
var _quieto := 0.0
var _frenando := 0.0  # lo que ha perdido de golpe el camión
var _antes := 0.0  # a qué velocidad iba
var _pillado := 0.0
var _descanso := 0.0  # segundos sin que otra patrulla pueda empezar
var _sirena: AudioStreamPlayer
var _barra := Control.new()
var _relleno := ColorRect.new()
var _marco := TextureRect.new()


func _init(viaje: Node2D) -> void:
	_viaje = viaje


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sirena = Sonido.bucle(self, "sirena")
	add_child(_barra)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_barra.offset_left = -190
	_barra.offset_right = 190
	_barra.offset_top = 150
	_barra.offset_bottom = 186
	_marco.texture = load("res://assets/sprites/barra_vacia.png")
	_marco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_marco.size = Vector2(380, 36)
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(_marco)
	_relleno.color = Ui.VERDE
	_relleno.position = Vector2(19, 11)
	_relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(_relleno)
	_barra.visible = false


func activa() -> bool:
	return patrulla != null


## La sirena no suena en la pausa ni en las escenas.
func _process(_delta: float) -> void:
	_sirena.volume_linear = 0.55 if activa() and _viaje.estado == _viaje.Estado.CONDUCIENDO else 0.0


func tic(con_movil: bool, delta: float) -> void:
	aviso = ""
	_descanso -= delta
	if activa():
		_perseguir(delta)
	else:
		_vigilar(con_movil, delta)


# --- Antes -------------------------------------------------------------------

func _vigilar(con_movil: bool, delta: float) -> void:
	var cerca: Coche = null
	for c: Coche in _viaje.coches:
		if c.es_policia() and (cerca == null or _lejos(c) < _lejos(cerca)):
			cerca = c
	var peligro := con_movil and cerca != null and _descanso <= 0 and not _viaje.cerca_del_final()
	if not peligro:
		_visto = 0
		return
	if _lejos(cerca) < Ajustes.POLICIA_AVISO:
		aviso = "¡PATRULLA CERCA! CUELGA" + ("" if Ui.tactil else ": " + Mando.tecla("inclinar_izquierda"))
	_visto = _visto + delta if _lejos(cerca) < Ajustes.POLICIA_VE else 0.0
	if _visto >= Ajustes.SEGUNDOS_VISTO:
		_empezar(cerca)


func _lejos(c: Node2D) -> float:
	return c.position.distance_to(_viaje.camion.position)


## La de un viaje a medias sigue detrás.
func recuperar(d: Dictionary, donde: Vector2) -> void:
	_soltar_patrulla(donde, d.rumbo, d.vel)
	patrulla.parada = d.parada
	huyendo = d.huyendo
	alto = d.get("alto", false)
	golpe = d.get("golpe", false)
	_tiempo = d.tiempo
	_perdida = d.perdida


func _empezar(c: Coche) -> void:
	_viaje.coches.erase(c)
	c.queue_free()
	_soltar_patrulla(c.position, c.rumbo().angle(), c.vel)
	empieza.emit()


## Alex ha chocado con ella. Se queda parada un momento: da tiempo a decidir.
func por_golpe(c: Coche) -> void:
	_viaje.coches.erase(c)
	c.queue_free()
	_soltar_patrulla(c.position, c.rumbo().angle(), 0.0)
	golpe = true
	patrulla.aturdir(Ajustes.GOLPE_POLICIA_VENTAJA)
	_quieto = -Ajustes.GOLPE_POLICIA_VENTAJA
	empieza.emit()


## En la contrarreloj: sale por detrás, vaya con el móvil o no.
func dar_el_alto(donde: Vector2, p_rumbo: float) -> void:
	_soltar_patrulla(donde, p_rumbo, _viaje.camion.vel)
	alto = true
	empieza.emit()


func _soltar_patrulla(donde: Vector2, p_rumbo: float, p_vel: float) -> void:
	patrulla = Patrulla.new()
	patrulla.position = donde
	patrulla.rumbo = p_rumbo
	patrulla.vel = p_vel
	_viaje._mundo.add_child(patrulla)
	patrulla.dibujar()
	huyendo = false
	alto = false
	golpe = false
	_tiempo = 0
	_perdida = 0
	_quieto = 0
	_pillado = 0
	Sonido.tocar("persecucion")


# --- Durante -----------------------------------------------------------------

func _perseguir(delta: float) -> void:
	var camion := _viaje.camion
	_tiempo += delta
	var estorbos := _viaje._cruzando()
	for c: Coche in _viaje.coches:
		if c.position.distance_to(patrulla.position) < 300:
			estorbos.append_array(c.circulos())
	patrulla.perseguir(camion, estorbos, huyendo, delta)
	_tocarse()
	if not activa():
		return
	var d := _lejos(patrulla)
	_frenazo(d)
	if not huyendo and _tiempo > Ajustes.SEGUNDOS_DECIDIR and camion.vel > 60:
		huyendo = true
	# Parar por las buenas
	_quieto = _quieto + delta if camion.vel < 12 else minf(_quieto, 0.0)
	if _quieto > 0.5 and (not huyendo or d < 260):
		_atrapar()
		return
	# Alcanzado: lo tiene pegado y casi no se mueve
	_pillado = _pillado + delta if d < 200 and camion.vel < 75 and patrulla.parada <= 0 else maxf(0, _pillado - delta)
	if huyendo and _pillado > 1.0:
		_atrapar()
		return
	_perdida = _perdida + delta if d > Ajustes.POLICIA_PIERDE else maxf(0, _perdida - delta)
	_barra.visible = huyendo or _perdida > 0
	_relleno.size = Vector2(342 * minf(1, _perdida / Ajustes.SEGUNDOS_FUGA), 14)
	if _perdida >= Ajustes.SEGUNDOS_FUGA:
		terminar()
		Guardado.sumar("fugas", 1)
		Guardado.guardar()
		fuga.emit()
		return
	if _perdida > 0:
		aviso = "¡NO TE VEN! AGUANTA"
	elif huyendo:
		aviso = "¡HUYES! ESQUÍVALA O EMBÍSTELA"
	else:
		aviso = "¡POLICÍA! FRENA PARA PARAR O ESCAPA: %d" % ceili(Ajustes.SEGUNDOS_DECIDIR - _tiempo)


## Si Alex frena en seco con ella encima, se pasa de largo.
func _frenazo(d: float) -> void:
	var vel := _viaje.camion.vel
	_frenando = _frenando + _antes - vel if vel < _antes - 1.0 else 0.0
	_antes = vel
	if huyendo and _frenando > 130.0 and d < 300.0 and patrulla.parada <= 0:
		_frenando = 0.0
		patrulla.aturdir(Ajustes.POLICIA_FRENAZO[Partida.pieza("frenos")])


## Choque entre los dos. Con fuerza y dándole por detrás, es una embestida.
func _tocarse() -> void:
	if not huyendo:
		return  # solo va detrás
	var camion := _viaje.camion
	for a in camion.circulos():
		for b in patrulla.circulos():
			var junta := CamionReparto.RADIO + Patrulla.RADIO - a.distance_to(b)
			if junta <= 0:
				continue
			var hacia := (b - a).normalized()
			var fuerza := camion.vel - patrulla.vel * cos(angle_difference(camion.rumbo, patrulla.rumbo))
			# De frente no cuenta: solo si va en el mismo sentido
			var delante := hacia.dot(Vector2.from_angle(camion.rumbo)) > 0.3 and absf(angle_difference(camion.rumbo, patrulla.rumbo)) < 1.0
			patrulla.position += hacia * junta
			if delante and fuerza > Ajustes.POLICIA_EMBISTE and patrulla.parada <= 0:
				patrulla.aturdir(Ajustes.POLICIA_ATURDIDA)
				patrulla.position += hacia.orthogonal() * signf(hacia.orthogonal().dot(b - camion.position) + 0.01) * 46
				camion.vel *= 0.5
				_viaje.embestida(fuerza)
			elif delante and patrulla.parada <= 0:
				camion.vel = minf(camion.vel, maxf(patrulla.vel, 0))
			return


func _atrapar() -> void:
	var doble := huyendo
	terminar()
	multa.emit(doble)


## Llega al destino con ella detrás: si la ve, lo ha alcanzado.
func al_llegar() -> void:
	if _lejos(patrulla) < Ajustes.POLICIA_PIERDE:
		_atrapar()
	else:
		terminar()


## Deja de perseguir. El coche se queda donde está hasta que nadie lo ve.
func terminar() -> void:
	var coche := patrulla
	ultima = patrulla
	patrulla = null
	_descanso = 12.0
	_visto = 0
	_barra.visible = false
	Sonido.tocar("carretera")
	coche._dibujo.modulate = Color.WHITE
	var t := coche.create_tween()
	t.tween_interval(6.0)
	t.tween_property(coche, "modulate:a", 0.0, 0.5)
	t.tween_callback(coche.queue_free)
