# RoadStationResource.gd
class_name RoadStationResource
extends Resource

@export var station_name: String = "Станция"
@export var station_color: Color = Color(0.2, 0.6, 1.0, 0.6) # Полупрозрачная по умолчанию
@export var position: Vector3 = Vector3.ZERO
