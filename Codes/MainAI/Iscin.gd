class_name Iscin
extends Node3D

@export var pod_node: MetroPod3D                    ## Ссылка на наш Чух-Чух / Поезд
@export var metro_network: MetroNetwork3D          ## Ссылка на сеть метро

@export_group("Расписание Городских Событий")
@export var city_events: Array[CityEventResource] = []  ## Массив событий (настраивается через + в Инспекторе)

var active_event: CityEventResource = null
var current_station_idx: int = -1

func _ready() -> void:
	add_to_group("iscin")

	if not metro_network:
		metro_network = get_tree().get_first_node_in_group("metro_network") as MetroNetwork3D

	if not pod_node:
		pod_node = get_tree().get_first_node_in_group("metro_pod") as MetroPod3D
		if not pod_node and get_tree().current_scene:
			pod_node = get_tree().current_scene.find_child("ChuhChuh", true, false) as MetroPod3D

	var time_mgr = _get_time_manager()
	if time_mgr:
		time_mgr.minute_changed.connect(_on_minute_changed)

	if pod_node and pod_node.has_signal("route_finished"):
		pod_node.route_finished.connect(_on_pod_route_finished)

	get_tree().create_timer(0.2).timeout.connect(func():
		var tm = _get_time_manager()
		if tm:
			_check_events_and_schedule(tm.hour, tm.minute)
	)


func _get_time_manager() -> Node:
	if get_tree().current_scene:
		var tm = get_tree().current_scene.find_child("time_manager", true, false)
		if tm: return tm
	return get_tree().root.get_node_or_null("TimeManager")


func _on_minute_changed(_m: int) -> void:
	var time_mgr = _get_time_manager()
	if time_mgr:
		_check_events_and_schedule(time_mgr.hour, time_mgr.minute)


## Проверка наступления и завершения городских событий
func _check_events_and_schedule(hour: int, minute: int) -> void:
	var current_total_mins = hour * 60 + minute

	# 1. Проверяем, не закончилось ли текущее активное событие
	if active_event != null:
		var event_start_mins = active_event.start_hour * 60 + active_event.start_minute
		var event_end_mins = event_start_mins + active_event.duration_minutes

		if current_total_mins >= event_end_mins or current_total_mins < event_start_mins:
			print("Искин (Iscin): Событие '", active_event.event_name, "' завершено! Сбрасываем эмоции жителей.")
			active_event = null
			
			# Сбрасываем ивентовые эмоции у всех жителей обратно на обычные
			for npc in get_tree().get_nodes_in_group("npcs"):
				if npc.has_method("clear_event_action"):
					npc.clear_event_action()

	# 2. Проверяем, не пора ли запустить новое событие из инспектора
	if active_event == null:
		for event in city_events:
			if not event: continue
			var event_start_mins = event.start_hour * 60 + event.start_minute
			var event_end_mins = event_start_mins + event.duration_minutes

			if current_total_mins >= event_start_mins and current_total_mins < event_end_mins:
				active_event = event
				print("Искин (Iscin): [СОБЫТИЕ] Началось: '", event.event_name, "'! Все отправляются на станцию: ", event.target_station_name)
				_send_pod_to_station_name(event.target_station_name)
				return

## Отправка Чух-Чуха на конкретную станцию по её имени
func _send_pod_to_station_name(target_st_name: String) -> void:
	if not pod_node or not metro_network: return

	if metro_network.station_nodes_dict.is_empty():
		metro_network.initialize_network()

	# Ищем от какой станции едем
	if current_station_idx < 0:
		current_station_idx = _find_nearest_station_number()

	var from_st_name = "Station_" + str(current_station_idx)
	var route = metro_network.get_route_between_stations(from_st_name, target_st_name)

	if not route.is_empty():
		print("Искин (Iscin): Отправляем Чух-Чух от ", from_st_name, " -> к станции события: ", target_st_name)
		pod_node.set_waypoints(route, false)
		
		# Обновляем текущий индекс, если целевая станция имела формат "Station_X"
		if target_st_name.begins_with("Station_"):
			current_station_idx = target_st_name.replace("Station_", "").to_int()


func _on_pod_route_finished() -> void:
	if active_event != null:
		print("Искин (Iscin): Чух-Чух прибыл на событие '", active_event.event_name, "'! Меням эмоции у всех жителей на: ", active_event.npc_action)
		
		# Рассылаем команду эмоции всем NPC на сцене
		for npc in get_tree().get_nodes_in_group("npcs"):
			if npc.has_method("apply_event_action"):
				npc.apply_event_action(active_event.npc_action)
				
func _find_nearest_station_number() -> int:
	if not metro_network or metro_network.station_nodes_dict.is_empty():
		return 1

	var pod_pos = pod_node.global_position if pod_node else Vector3.ZERO
	var closest_num = 1
	var min_dist = 999999.0

	for st_name in metro_network.station_nodes_dict.keys():
		var st_node = metro_network.station_nodes_dict[st_name] as Node3D
		if st_node:
			var d = pod_pos.distance_to(st_node.global_position)
			if d < min_dist:
				min_dist = d
				var num_str = st_name.replace("Station_", "")
				closest_num = num_str.to_int()

	return closest_num
