extends Node
## Música y efectos (autoload Sonido). Los archivos están en assets/audio/.
## Dos canales con volumen propio, que se guarda en la partida.

const CARPETA := "res://assets/audio/"
const FUNDIDO := 0.7  ## Segundos al cambiar de canción
const DIALOGO_DB := -11.0  ## Lo que baja la música mientras se habla
const MUSICA_DB := -5.0  ## Las canciones vienen más altas que los efectos
const CANALES := ["musica", "efectos"]

var _bus := {}
var _altavoz: AudioStreamPlayer  # el que suena ahora
var _sonando := ""
var _dialogos := 0
var _baja: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Un canal aparte para bajar la música en los diálogos sin tocar su volumen
	for canal: String in CANALES + ["dialogo"]:
		AudioServer.add_bus()
		_bus[canal] = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus[canal], canal)
	AudioServer.set_bus_send(_bus.dialogo, "musica")
	for canal in CANALES:
		_aplicar(canal)


# --- Música ------------------------------------------------------------------

## Pone la canción en bucle con un fundido. Si ya suena, la deja seguir.
func tocar(nombre: String) -> void:
	if nombre == _sonando:
		return
	_sonando = nombre
	if _altavoz:
		var viejo := _altavoz
		var fuera := create_tween()
		fuera.tween_property(viejo, "volume_linear", 0.0, FUNDIDO)
		fuera.tween_callback(viejo.queue_free)
	_altavoz = _nuevo(self, "musica_" + nombre, "dialogo", true)
	if _altavoz == null:
		return
	_altavoz.volume_linear = 0.0
	create_tween().tween_property(_altavoz, "volume_linear", db_to_linear(MUSICA_DB), FUNDIDO)


## Lo llama Dialogo al abrirse y al cerrarse.
func en_dialogo(si: bool) -> void:
	_dialogos = maxi(0, _dialogos + (1 if si else -1))
	if _baja:
		_baja.kill()
	_baja = create_tween()
	_baja.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(_bus.dialogo, db),
		AudioServer.get_bus_volume_db(_bus.dialogo), DIALOGO_DB if _dialogos > 0 else 0.0, 0.35)


# --- Efectos -----------------------------------------------------------------

## Suena una vez. Sigue sonando aunque se cambie de pantalla.
func sonar(nombre: String, db := 0.0) -> void:
	var a := _nuevo(self, nombre, "efectos", false)
	if a:
		a.volume_db = db
		a.finished.connect(a.queue_free)


## Sonido continuo que vive dentro de `padre` y se acaba con él. Empieza mudo.
func bucle(padre: Node, nombre: String) -> AudioStreamPlayer:
	var a := _nuevo(padre, nombre, "efectos", true)
	if a:
		a.volume_linear = 0.0
	return a


func _nuevo(padre: Node, nombre: String, bus: String, en_bucle: bool) -> AudioStreamPlayer:
	for ext in ["ogg", "mp3"]:
		var ruta: String = CARPETA + nombre + "." + ext
		if ResourceLoader.exists(ruta):
			var a := AudioStreamPlayer.new()
			a.stream = load(ruta)
			a.stream.loop = en_bucle
			a.bus = bus
			padre.add_child(a)
			a.play()
			return a
	push_warning("Falta el sonido " + nombre)
	return null


# --- Volumen -----------------------------------------------------------------

func volumen(canal: String) -> float:
	return Guardado.leer("volumen_" + canal)


func silenciado(canal: String) -> bool:
	return Guardado.leer("silencio_" + canal)


## `guardar` en falso mientras se arrastra, para no escribir en disco sin parar.
func poner_volumen(canal: String, valor: float, guardar := true) -> void:
	Guardado.escribir("volumen_" + canal, clampf(valor, 0, 1), guardar)
	_aplicar(canal)


func silenciar(canal: String, si: bool) -> void:
	Guardado.escribir("silencio_" + canal, si)
	_aplicar(canal)


func _aplicar(canal: String) -> void:
	# Al cuadrado: así la mitad del recorrido se oye como la mitad
	AudioServer.set_bus_volume_linear(_bus[canal], pow(volumen(canal), 2))
	AudioServer.set_bus_mute(_bus[canal], silenciado(canal) or volumen(canal) <= 0.0)
