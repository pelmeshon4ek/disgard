class_name MetroPod3D
extends Node3D

@export var speed: float = 5.0                ## Скорость движения паровозика (м/с)
@export var debug_visible: bool = true        ## Видимость паровозика для отладки
@export var max_stuck_time: float = 4.0       ## Секунд до авто-коррекции при застревании
@export var turn_smoothness: float = 12.0     ## Плавность поворота корпуса

var waypoints: PackedVector3Array = []
var current_target_idx: int = 0
var is_moving: bool = false
var stuck_timer: float = 0.0

signal route_finished                         ## Сигнал о завершении маршрута


func _ready() -> void:
	add_to_group("metro_pod")
	visible = debug_visible


## Установка маршрута (без телепортации при стыковке станций!)
func set_waypoints(p_waypoints: Variant, _p_loop: bool = false) -> void:
	var raw_points = PackedVector3Array(p_waypoints)
	
	if raw_points.size() < 2:
		is_moving = false
		return

	waypoints = raw_points

	# БЕЗ ТЕЛЕПОРТАЦИИ: Изменяем позицию только если мы совсем далеко или стояли на месте
	if not is_moving or global_position.distance_to(waypoints[0]) > 1.2:
		global_position = waypoints[0]

	current_target_idx = 1
	is_moving = true
	stuck_timer = 0.0


## Команда от Искина: закончить движение на ближайшей точке
func stop_at_next_waypoint() -> void:
	if is_moving and waypoints.size() > current_target_idx + 1:
		# Оставляем только следующую близлежащую точку и останавливаемся на ней
		waypoints = waypoints.slice(0, current_target_idx + 1)


func _process(delta: float) -> void:
	if not is_moving or waypoints.size() < 2:
		return

	if current_target_idx >= waypoints.size():
		_on_route_ended()
		return

	var target_pos = waypoints[current_target_idx]
	var target_flat = Vector3(target_pos.x, global_position.y, target_pos.z)

	# 1. Защита от застревания
	stuck_timer += delta
	if stuck_timer > max_stuck_time:
		global_position = target_flat
		_advance_to_next_waypoint()
		return

	# 2. Плавное перемещение
	global_position = global_position.move_toward(target_flat, speed * delta)

	# 3. Мягкий и плавный поворот корпуса
	var dir = (target_flat - global_position)
	if dir.length_squared() > 0.001:
		var target_rot_y = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_rot_y, delta * turn_smoothness)

	# 4. Дистанция взятия точки (0.2м) — строго по оранжевой мостовой!
	if global_position.distance_to(target_flat) <= 0.2:
		_advance_to_next_waypoint()


func _advance_to_next_waypoint() -> void:
	stuck_timer = 0.0
	current_target_idx += 1

	if current_target_idx >= waypoints.size():
		_on_route_ended()


func _on_route_ended() -> void:
	is_moving = false
	route_finished.emit()
