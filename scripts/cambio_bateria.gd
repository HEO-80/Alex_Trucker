class_name CambioBateria
extends RefCounted
## El cambio de batería del toro, sin gráficos: la llave, la puerta y el enchufe, si la batería ha
## quedado encajada, los fallos y las estrellas. Lo pone en el almacén bateria.gd.

signal fallo(cual: String)  ## "chispazo", "corta", "pasada", "torcida", "roja", "sin_enchufar", "puerta" o "sin_cargar"

var tiempo := 0.0
var fallos := 0
var chispazos := 0
var empezado := false  ## Ya se ha apagado
var hecho := false
var llave := true  ## El contacto está dado
var puerta := false  ## Abierta
var enchufada := true
var encajada := true  ## Hay una batería en su sitio exacto
var carga := 0.0  ## La de la que está dentro
var maquina := ""  ## Con la que se mueven las baterías. Con varias, la que más tiempo da
var cambiada := false  ## Desde que se abrió la puerta, ya se ha enchufado una: toca cerrar


func en_marcha() -> bool:
	return empezado and not hecho


## Se puede conducir.
func listo() -> bool:
	return llave and not puerta and enchufada and encajada


## La mano en la cabina: quita el contacto o lo da.
func tocar_llave() -> void:
	if hecho:
		return
	if llave:
		llave = false
		empezado = true
	elif puerta:
		_fallar("puerta")
	elif not encajada or not enchufada:
		_fallar("sin_enchufar")
	elif carga <= Ajustes.BATERIA_AVISO:
		_fallar("roja")
	else:
		llave = true
		hecho = true


## Lo que toca en el lado de la batería: "abrir", "desenchufar", "enchufar", "cerrar" o nada.
func toca_lado() -> String:
	if not puerta:
		return "abrir"
	if not encajada:
		return ""
	if not enchufada:
		return "enchufar"
	return "cerrar" if cambiada else "desenchufar"


func tocar_lado() -> void:
	match toca_lado():
		"abrir":
			puerta = true
			cambiada = false
			empezado = true
		"desenchufar":
			if llave:
				_chispazo()
			else:
				enchufada = false
		"enchufar":
			enchufada = true
			cambiada = true
		"cerrar":
			puerta = false


## Si la batería del toro se puede levantar. Enchufada, salta.
func levantar() -> bool:
	if not puerta:
		return false
	if enchufada and encajada:
		_chispazo()
		return false
	encajada = false
	return true


## Levantar del cargador una que sigue enchufada.
func tirar_del_cable() -> void:
	_chispazo()


## Dejada dentro, a esa distancia de su sitio. `x`: hacia fuera. Devuelve si encaja.
func encajar(lejos: Vector2, p_carga: float) -> bool:
	carga = p_carga
	encajada = false
	if lejos.x > Ajustes.BATERIA_ENCAJA.x:
		_fallar("corta")
	elif lejos.x < -Ajustes.BATERIA_ENCAJA.x:
		_fallar("pasada")
	elif absf(lejos.y) > Ajustes.BATERIA_ENCAJA.y:
		_fallar("torcida")
	else:
		encajada = true
	return encajada


func _chispazo() -> void:
	chispazos += 1
	tiempo += Ajustes.BATERIA_CHISPAZO
	_fallar("chispazo")


func _fallar(cual: String) -> void:
	fallos += 1
	fallo.emit(cual)


func con(id: String) -> void:
	if maquina == "" or Ajustes.BATERIA_SEGUNDOS[id][3] > Ajustes.BATERIA_SEGUNDOS[maquina][3]:
		maquina = id


func estrellas() -> int:
	var segundos: Dictionary = Ajustes.BATERIA_SEGUNDOS[maquina if maquina else "traspaleta"]
	for e in [3, 2]:
		if fallos <= Ajustes.BATERIA_FALLOS[e] and tiempo <= segundos[e]:
			return e
	return 1


const DATOS: Array[String] = ["tiempo", "fallos", "chispazos", "empezado", "llave", "puerta", "enchufada", "encajada", "carga", "cambiada", "maquina"]


func guardar() -> Dictionary:
	var d := {}
	for c in DATOS:
		d[c] = get(c)
	return d


func seguir(d: Dictionary) -> void:
	for c in DATOS:
		set(c, d.get(c, get(c)))  # las partidas de antes no lo tienen todo
