class_name BotEstanterias
## Juega el almacén de las estanterías con los mismos mandos que el jugador: lleva la máquina
## con la palanca del dedo y entra en la estantería manteniendo el botón.

const DT := 1.0 / 60.0
const PASILLO := 436.0
const ABAJO := 692.0
const CENTRO := 640.0

var e: Estanterias
var tics := 0


func _init(escena: Estanterias) -> void:
	e = escena
	e.set_physics_process(false)


func _tic(mando: Vector2) -> void:
	e._arrastre = mando
	e._physics_process(DT)
	e._arrastre = Vector2.ZERO
	tics += 1


## Anda en un eje hasta ese punto, frenando antes para no pasarse. Falso si se atasca.
func ir(eje: int, hasta: float) -> bool:
	if absf(hasta - e.traspaleta.position[eje]) < 16.0:
		return true
	for i in 900:
		var falta: float = hasta - e.traspaleta.position[eje]
		if absf(falta) < 7.0:
			for k in 90:
				if e.traspaleta.vel.length() < 2.0:
					break
				_tic(Vector2.ZERO)
			return absf(hasta - e.traspaleta.position[eje]) < 16.0
		var m := Vector2.ZERO
		m[eje] = clampf(falta / 90.0, -1, 1)
		if absf(m[eje]) < 0.22:
			m[eje] = 0.22 * signf(falta)
		_tic(m)
	return false


func _fila() -> float:
	return PASILLO if e.traspaleta.position.y < 520 else ABAJO


## Al pasillo o a la parte de abajo, por el centro.
func cambiar_fila(y: float) -> bool:
	if absf(e.traspaleta.position.y - y) < 60:
		return ir(1, y)
	return ir(1, _fila()) and ir(0, CENTRO) and ir(1, y)


func a_estante(letra: String) -> bool:
	var s: Vector2 = Estanterias.ESTANTES[letra.unicode_at(0) - 65]
	if not (cambiar_fila(PASILLO if s.y < 400 else ABAJO) and ir(0, s.x)):
		return false
	for i in 200:
		if e._delante() == letra:
			return true
		_tic(Vector2.UP * 0.6)
	return false


## Abre la estantería, centra, sube y entra a golpecitos.
func trabajar(altura: int, torcido := 0.0) -> bool:
	e._pulsar_accion()
	e._soltar_accion()
	if e.vista == null:
		return false
	for i in 1500:
		var v := e.vista
		if v == null:
			return true
		var m := Vector2.ZERO
		if v.fondo < Ajustes.ESTANTE_TOCA:
			m = Vector2(clampf((torcido - v.x) / 15.0, -1, 1), clampf((v.alto - altura) * 12.0, -1, 1))
		e._entra = m.length() < 0.35 and v.v < Ajustes.ESTANTE_SUAVE - 0.08
		var golpes := e.hoja.golpes
		_tic(m)
		if e.hoja.golpes > golpes:
			return false
	return false


func a_la_zona(zona: Vector2) -> bool:
	if not cambiar_fila(PASILLO):
		return false
	var punto: Vector2 = zona - Vector2(e.traspaleta.tipo.palet_lado.x * signf(zona.x - CENTRO), 0)
	return ir(0, punto.x)


func cambiar_maquina() -> bool:
	if not (cambiar_fila(ABAJO) and ir(0, 75)):
		return false
	var antes := e.maquina
	e._pulsar_accion()
	return e.maquina != antes and ir(0, 200)
