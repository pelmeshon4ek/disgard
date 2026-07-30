@tool
class_name MetroNetwork3D
extends Node3D

@export_group("Сеть Метро")
@export var show_station_meshes: bool = true   ## Показывать визуал капсул станций

@export_group("Действия")
@export var GENERATE_TOPOLOGY_NETWORK: bool = false:
	set(val):
		if val:
			GENERATE_TOPOLOGY_NETWORK = false
			call_deferred("generate_topology_network")

@export var CLEAR_ALL: bool = false:
	set(val):
		if val:
			CLEAR_ALL = false
			call_deferred("clear_all")

var astar: AStar3D = AStar3D.new()
var station_nodes_dict: Dictionary = {}


func _ready() -> void:
	add_to_group("metro_network")
	# При запуске игры воссоздаем сеть из существующих на сцене станций
	call_deferred("initialize_network")


## Умная инициализация: если станции уже есть на сцене — считывает их, если нет — генерирует
func initialize_network() -> void:
	var stations_root = get_node_or_null("Stations")
	
	# Если станции УЖЕ есть в сцене (как на твоем скриншоте)
	if stations_root and stations_root.get_child_count() > 0:
		_build_astar_from_existing_scene_nodes(stations_root)
	else:
		# Если сцены чистая — генерируем заново
		generate_topology_network()


# ==============================================================================
# ВОССОЗДАНИЕ СЕТИ ИЗ УЖЕ СУЩЕСТВУЮЩИХ В СЦЕНЕ НОД (Без отрицательных ID)
# ==============================================================================
func _build_astar_from_existing_scene_nodes(stations_root: Node) -> void:
	station_nodes_dict.clear()
	astar.clear()

	var st_nodes = stations_root.get_children()

	# 1. Добавляем станции в AStar3D по их индексу i (от 0 до 2415)
	for i in range(st_nodes.size()):
		var st = st_nodes[i]
		if st is Node3D:
			station_nodes_dict[st.name] = st
			astar.add_point(i, st.global_position)

	# 2. Соединяем ближние станции между собой
	for i in range(st_nodes.size()):
		var st1 = st_nodes[i] as Node3D
		if not st1: continue

		for j in range(i + 1, st_nodes.size()):
			var st2 = st_nodes[j] as Node3D
			if not st2: continue

			# Если расстояние между станциями меньше 6 метров — соединяем их в граф
			if st1.global_position.distance_to(st2.global_position) <= 6.0:
				if not astar.are_points_connected(i, j):
					astar.connect_points(i, j)

	print("MetroNetwork3D: УРА! Успешно подхвачено ", station_nodes_dict.size(), " станций! Точек AStar: ", astar.get_point_count())


# ==============================================================================
# ГЕНЕРАЦИЯ СТАНЦИЙ В РЕДАКТОРЕ
# ==============================================================================
func generate_topology_network() -> void:
	clear_all()

	var city = _get_city_generator()
	if not city or city.road_nodes_dict.is_empty():
		print("MetroNetwork3D: Сначала сгенерируй улицы в CityGenerator3D!")
		return

	var scene_root = _get_scene_root()
	var stations_root = Node3D.new()
	stations_root.name = "Stations"
	add_child(stations_root)
	_set_node_owner(stations_root, scene_root)

	station_nodes_dict.clear()
	astar.clear()

	var dirs = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var station_counter = 1

	for grid_pos in city.road_nodes_dict.keys():
		var neighbors: Array[Vector2i] = []
		for d in dirs:
			if city.road_nodes_dict.has(grid_pos + d):
				neighbors.append(d)

		var is_station_spot = false
		var degree = neighbors.size()

		if degree == 1 or degree >= 3:
			is_station_spot = true
		elif degree == 2 and (neighbors[0] + neighbors[1] != Vector2i.ZERO):
			is_station_spot = true

		if is_station_spot:
			var st_name = "Station_" + str(station_counter)
			station_counter += 1

			var color = Color.CYAN
			if degree == 1: color = Color.RED
			elif degree >= 3: color = Color.YELLOW

			_create_station_node(st_name, city.road_nodes_dict[grid_pos], color, stations_root, scene_root)

	_build_astar_from_existing_scene_nodes(stations_root)


# ==============================================================================
# ПУБЛИЧНЫЙ API ДЛЯ ПОЕЗДОВ И ИСКИНОМ
# ==============================================================================
func get_route_between_positions(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	if astar.get_point_count() == 0:
		initialize_network()

	if astar.get_point_count() == 0:
		return PackedVector3Array()

	var start_id = astar.get_closest_point(from_pos)
	var end_id = astar.get_closest_point(to_pos)
	return astar.get_point_path(start_id, end_id)


func get_route_between_stations(from_station_name: String, to_station_name: String) -> PackedVector3Array:
	var stations_root = get_node_or_null("Stations")
	if not stations_root: return PackedVector3Array()

	var st1 = stations_root.get_node_or_null(from_station_name) as Node3D
	var st2 = stations_root.get_node_or_null(to_station_name) as Node3D

	if not st1 or not st2:
		return PackedVector3Array()

	return get_route_between_positions(st1.global_position, st2.global_position)


# ==============================================================================
# ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ==============================================================================
func _create_station_node(st_name: String, pos: Vector3, color: Color, parent: Node, scene_root: Node) -> void:
	var station_node = Marker3D.new()
	station_node.name = st_name
	station_node.position = pos
	parent.add_child(station_node)
	_set_node_owner(station_node, scene_root)

	if show_station_meshes:
		var mesh_inst = MeshInstance3D.new()
		mesh_inst.name = "Mesh"
		
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.35
		capsule.height = 1.4

		var mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(color.r, color.g, color.b, 0.7)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		mesh_inst.mesh = capsule
		mesh_inst.material_override = mat
		station_node.add_child(mesh_inst)
		_set_node_owner(mesh_inst, scene_root)


func _pos_to_id(pos: Vector3) -> int:
	return int(pos.x * 100.0) + int(pos.z * 100.0) * 10000


func clear_all() -> void:
	for child in get_children():
		child.queue_free()
	station_nodes_dict.clear()
	astar.clear()


func _get_city_generator() -> CityGenerator3D:
	var city = get_tree().get_first_node_in_group("city_generator") as CityGenerator3D
	if not city and get_tree().current_scene:
		city = get_tree().current_scene.find_child("CityGenerator3D", true, false) as CityGenerator3D
	return city


func _set_node_owner(node: Node, root: Node) -> void:
	if Engine.is_editor_hint() and root and is_instance_valid(root):
		node.owner = root


func _get_scene_root() -> Node:
	if Engine.is_editor_hint():
		var ei = Engine.get_singleton("EditorInterface")
		if ei: return ei.get_edited_scene_root()
	return get_tree().current_scene if get_tree() else null
