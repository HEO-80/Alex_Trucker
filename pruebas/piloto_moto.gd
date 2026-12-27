class_name PilotoMoto
extends RefCounted
## Conduce la moto en las pruebas, por el camino fácil o por el arriesgado.

var moto: Motorista
var arriesga := true


func _init(p_moto: Motorista, p_arriesga: bool) -> void:
	moto = p_moto
	arriesga = p_arriesga


## [gas, freno, inclina]
func mandos() -> Array:
	var gas := true
	var freno := false
	if not arriesga:
		for c in moto.pista.cruces:
			if moto.x > c.x - 420 and moto.x < c.x + 330:  # despacio en la rampa: cae al de abajo
				gas = moto.v < Ajustes.MOTO_TOPE - 40
				freno = moto.v > Ajustes.MOTO_TOPE
	var inclina := 0.0
	if moto.estado == Motorista.VUELA:
		var cae := moto.donde_cae()
		var falta := angle_difference(moto.angulo + moto._giro * 0.1, cae.y)
		inclina = signf(falta) if absf(falta) > 0.1 else 0.0
	return [gas, freno, inclina]
