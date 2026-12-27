class_name TipoVehiculo
extends Resource
## Un vehículo de almacén. Los datos están en datos/vehiculos/.
## Los puntos se miden desde el centro de la máquina en el suelo y mirando a la derecha.

@export var id: StringName
@export var nombre := ""
@export_group("Movimiento")
@export var velocidad := 215.0  ## px/s
@export var aceleracion := 420.0
@export var frenada := 520.0
@export var apila := false  ## Sube la carga: puede llevar varios palets juntos
@export var nota_el_peso := true  ## Las cajas que pesan lo frenan
@export_group("Imágenes")
@export var textura_lado: Texture2D
@export var textura_arriba: Texture2D
@export var textura_abajo: Texture2D
## Punto de cada imagen que va sobre el centro de la máquina
@export var ancla_lado := Vector2.ZERO
@export var ancla_arriba := Vector2.ZERO
@export var ancla_abajo := Vector2.ZERO
@export_group("Posiciones")
@export var palet_lado := Vector2.ZERO
@export var palet_arriba := Vector2.ZERO
@export var palet_abajo := Vector2.ZERO
@export var alex_lado := Vector2.ZERO
@export var alex_arriba := Vector2.ZERO
@export var alex_abajo := Vector2.ZERO

@export_group("Suelo que ocupa")
## Solo si el conductor va en el dibujo. La traspaleta usa sus propias medidas.
@export var cuerpo_lado := Rect2()
@export var cuerpo_arriba := Rect2()
@export var cuerpo_abajo := Rect2()


static func _segun(dir: Vector2i, lado: Vector2, arriba: Vector2, abajo: Vector2) -> Vector2:
	if dir.y < 0:
		return arriba
	if dir.y > 0:
		return abajo
	return Vector2(lado.x * dir.x, lado.y)


func punto_palet(dir: Vector2i) -> Vector2:
	return _segun(dir, palet_lado, palet_arriba, palet_abajo)


func punto_alex(dir: Vector2i) -> Vector2:
	return _segun(dir, alex_lado, alex_arriba, alex_abajo)


func cuerpo(dir: Vector2i) -> Rect2:
	if dir.y != 0:
		return cuerpo_arriba if dir.y < 0 else cuerpo_abajo
	if dir.x < 0:
		return Rect2(Vector2(-cuerpo_lado.end.x, cuerpo_lado.position.y), cuerpo_lado.size)
	return cuerpo_lado
