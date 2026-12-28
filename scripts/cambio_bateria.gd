class_name CambioBateria
extends RefCounted
## El cambio de batería del toro, sin gráficos: qué se puede hacer en cada momento, lo que
## pesa el otro toro, que la saca y la mete, los fallos y las estrellas. Lo dibuja bateria.gd.

signal fallo(cual: String)  ## "chispazo", "golpe", "roja", "sin_enchufar" o "sin_cargar"

enum Donde { TORO, SACAR, ELEGIR, METER }  ## En su toro, en las palas del otro, o a elegir

var tiempo := 0.0
var fallos := 0
var chispazos := 0
var llave := true  ## El contacto está dado
var puerta := false  ## Abierta
var enchufada := true
var donde := Donde.TORO
var verde := false  ## La que está en juego, cargada
var nueva := false  ## La del toro ya no es la gastada
var elegida := -1
var fuera := false  ## La gastada ya está junto a su cargador
var cargando := false  ## Y enchufada a él
var baterias: Array[bool] = []  ## Las tres para elegir: true, la de la luz verde
var x := 1.0  ## Por dónde va el otro toro: 0, con las palas dentro. 1, fuera
var v := 0.0
var hecho := false

var _carga := -1  # la que se está cargando, si al llegar no hay ninguna llena
var _olvidada := false
var _pasada := false  # ya se ha contado el golpe de este empujón


## `hay_llena`: la última vez se dejó la gastada cargando.
func _init(semilla: int, hay_llena := true) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = semilla
	var cual := d.randi() % 3
	for i in 3:
		baterias.append(i == cual and hay_llena)
	if not hay_llena:
		_carga = cual


## Hay que mover el otro toro.
func empujando() -> bool:
	return puerta and not enchufada and not hecho and donde != Donde.ELEGIR and not (donde == Donde.TORO and nueva)


## La nueva, dentro, y el otro toro, fuera.
func _en_su_sitio() -> bool:
	return donde == Donde.TORO and nueva and x == 1.0


## Dónde tiene que parar el otro toro.
func meta() -> float:
	return 1.0 if donde == Donde.SACAR else 0.0


## Quita o da el contacto.
func tocar_llave() -> void:
	if hecho or v != 0.0:
		return
	if llave:
		llave = false
		return
	if puerta or donde != Donde.TORO:
		return  # con la puerta abierta no se arranca
	llave = true
	if not enchufada:
		llave = false
		_fallar("sin_enchufar")
	elif nueva and not verde:
		# Arranca y se apaga: hay que volver a cambiarla
		llave = false
		_fallar("roja")
		nueva = false
	elif nueva:
		hecho = true


func mover_puerta(abrir: bool) -> void:
	if not hecho and (abrir or donde == Donde.TORO and (enchufada or _en_su_sitio())):
		puerta = abrir


## Separa los enchufes, o los une si la batería está en su sitio.
func mover_enchufe(unir: bool) -> void:
	if hecho or not puerta or unir == enchufada:
		return
	if unir:
		enchufada = _en_su_sitio()
	elif llave:
		chispazos += 1
		tiempo += Ajustes.BATERIA_CHISPAZO
		_fallar("chispazo")
	else:
		enchufada = false


## Conecta la gastada a su cargador.
func enchufar_gastada() -> void:
	if donde == Donde.ELEGIR:
		cargando = true


func elegir(cual: int) -> void:
	if donde != Donde.ELEGIR:
		return
	if not cargando and not _olvidada:
		_olvidada = true
		_fallar("sin_cargar")
	elegida = cual
	verde = baterias[cual]
	donde = Donde.METER
	x = 1.0
	v = 0.0
	_pasada = false


## Un paso. `empuja`: se mantiene pulsado.
func mover(empuja: bool, delta: float) -> void:
	if hecho:
		return
	tiempo += delta
	if _carga >= 0 and tiempo >= Ajustes.BATERIA_CARGA and elegida != _carga:
		baterias[_carga] = true
		_carga = -1
	if not empujando():
		if nueva:
			x = move_toward(x, 1.0, Ajustes.BATERIA_SE_VA * delta)  # la ha dejado y se retira
		return
	var hacia := signf(meta() - x)
	if empuja and absf(meta() - x) > Ajustes.BATERIA_MARCA * 0.5:
		v = move_toward(v, hacia * Ajustes.BATERIA_CORRE, Ajustes.BATERIA_ARRANCA * delta)
	else:
		v = move_toward(v, 0.0, Ajustes.BATERIA_FRENA * delta)
	x += v * delta
	var sale := 1.0 if meta() == 1.0 else -1.0  # hacia dónde se pasa de largo
	var de_mas := (x - meta()) * sale
	if de_mas > Ajustes.BATERIA_MARCA and v * sale > 0.0:
		if not _pasada:
			_pasada = true
			_fallar("golpe")
		if de_mas > Ajustes.BATERIA_TOPE:
			x = meta() + Ajustes.BATERIA_TOPE * sale
			v = 0.0
	if v == 0.0 and absf(x - meta()) <= Ajustes.BATERIA_MARCA:
		x = meta()
		_pasada = false
		match donde:
			Donde.TORO:
				donde = Donde.SACAR
			Donde.SACAR:
				donde = Donde.ELEGIR
				fuera = true
				elegida = -1  # si era una sin carga, vuelve a su cargador
			Donde.METER:
				donde = Donde.TORO
				nueva = true


func _fallar(cual: String) -> void:
	fallos += 1
	fallo.emit(cual)


func estrellas() -> int:
	for e in [3, 2]:
		if fallos <= Ajustes.BATERIA_FALLOS[e] and tiempo <= Ajustes.BATERIA_SEGUNDOS[e]:
			return e
	return 1
