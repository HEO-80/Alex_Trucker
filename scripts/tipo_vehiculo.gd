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
## Solo los que giran poco a poco. Mirando a la derecha, con la horquilla aparte
@export var textura_diagonal_arriba: Texture2D
@export var textura_diagonal_abajo: Texture2D
@export var horquilla_diagonal_arriba: Texture2D
@export var horquilla_diagonal_abajo: Texture2D
@export var ancla_diagonal_arriba := Vector2.ZERO
@export var ancla_diagonal_abajo := Vector2.ZERO
@export_group("Posiciones")
@export var palet_lado := Vector2.ZERO
@export var palet_arriba := Vector2.ZERO
@export var palet_abajo := Vector2.ZERO
@export var alex_lado := Vector2.ZERO
@export var alex_arriba := Vector2.ZERO
@export var alex_abajo := Vector2.ZERO
@export var alex_diagonal_arriba := Vector2.ZERO
@export var alex_diagonal_abajo := Vector2.ZERO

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


## Lo mismo en cualquier ángulo, para el que no gira de golpe. Va por una elipse: el suelo
## se ve inclinado.
func punto_en(a: float) -> Vector2:
	var y := sin(a)
	return Vector2(cos(a) * palet_lado.x, y * (-palet_arriba.y if y < 0 else palet_abajo.y) + palet_lado.y * absf(cos(a)))


func cuerpo_en(a: float) -> Rect2:
	var de_lado := 1.0 - absf(angle_difference(0.0 if cos(a) >= 0 else PI, a)) / (PI / 2)
	var recto := cuerpo_arriba if sin(a) < 0 else cuerpo_abajo
	var lado := cuerpo(Vector2i.RIGHT if cos(a) >= 0 else Vector2i.LEFT)
	return Rect2(recto.position.lerp(lado.position, de_lado), recto.size.lerp(lado.size, de_lado))


func cuerpo(dir: Vector2i) -> Rect2:
	if dir.y != 0:
		return cuerpo_arriba if dir.y < 0 else cuerpo_abajo
	if dir.x < 0:
		return Rect2(Vector2(-cuerpo_lado.end.x, cuerpo_lado.position.y), cuerpo_lado.size)
	return cuerpo_lado
