# RoadRouteResource.gd
class_name RoadRouteResource
extends Resource

@export var route_name: String = "Новый Маршрут"
@export var is_loop: bool = false # Галочка: Зациклить маршрут по кругу!
@export var stations: Array[RoadStationResource] = []
