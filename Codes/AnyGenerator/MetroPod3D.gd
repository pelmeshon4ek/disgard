class_name MetroPod3D
extends Node3D

@export var speed: float = 2.2               ## Скорость движения паровозика
@export var route_name: String = "New1"       ## Имя маршрута (для сети метро)
@export var loop_movement: bool = true        ## Движение по кругу

var waypoints: Array[Vector3] = []
var current_target_idx: int = 0
var is_moving: bool = false


func _ready() -> void:
	visible = false # Сразу делаем невидимым
	await get_tree().process_frame
	start_route(route_name)


## Функция запуска маршрута
func start_route(p_route_name: String = "") -> void:
	waypoints.clear()

	# 1. Пробуем взять случайный маршрут из Генератора Города
	var city = get_tree().get_first_node_in_group("city_generator") as CityGenerator3D
	if not city and get_tree().current_scene:
		city = get_tree().current_scene.find_child("CityGenerator3D", true, false) as CityGenerator3D

	if city:
		waypoints = city.get_random_street_route(8)

	# 2. Если в городе пусто, проверяем старую сеть метро
	if waypoints.is_empty():
		var metro_net = get_tree().get_first_node_in_group("metro_network") as MetroNetwork3D
		if not metro_net and get_tree().current_scene:
			metro_net = get_tree().current_scene.find_child("MetroNetwork3D", true, false) as MetroNetwork3D

		if metro_net:
			waypoints = metro_net.get_route_waypoints(p_route_name)

	if waypoints.is_empty():
		print("MetroPod3D: Маршрут пуст или не найден!")
		return

	global_position = waypoints[0]
	current_target_idx = 1
	is_moving = true


func _process(delta: float) -> void:
	if not is_moving or waypoints.size() < 2:
		return

	var target_pos = waypoints[current_target_idx]
	target_pos.y = global_position.y # Удерживаем высоту

	# Плавное перемещение к следующей точке
	global_position = global_position.move_toward(target_pos, speed * delta)

	# Поворот в сторону движения
	var dir = (target_pos - global_position)
	if dir.length_squared() > 0.01:
		var target_rot_y = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_rot_y, delta * 6.0)

	# Прибыли в очередную точку пути
	if global_position.distance_to(target_pos) < 0.2:
		if loop_movement:
			current_target_idx = (current_target_idx + 1) % waypoints.size()
		else:
			current_target_idx += 1
			if current_target_idx >= waypoints.size():
				is_moving = false # Дошли до конца и остановились
