@tool
class_name MetroNetwork3D
extends Node3D

@export_group("Сеть Метро")
@export var show_tracks: bool = true
@export var rail_thickness: float = 0.5

@export_group("Настройки Сетки")
@export var snap_to_grid: bool = true   # Включить авто-выравнивание
@export var grid_size: float = 1.0      # Шаг сетки (например, 1 метр)

@export_group("Маршруты")
@export var routes: Array[RoadRouteResource] = []

@export_group("Действия")
@export var GENERATE_STATIONS: bool = false:
	set(val):
		if val:
			GENERATE_STATIONS = false
			call_deferred("generate_stations")

@export var BUILD_RAILS: bool = false:
	set(val):
		if val:
			BUILD_RAILS = false
			call_deferred("build_rails")

@export var CLEAR_ALL: bool = false:
	set(val):
		if val:
			CLEAR_ALL = false
			call_deferred("clear_all")


func _ready() -> void:
	add_to_group("metro_network")


# 1. Спавним только станции
func generate_stations() -> void:
	clear_all()

	if routes.is_empty():
		print("MetroNetwork3D: Массив Routes пуст!")
		return

	var scene_root = _get_scene_root()

	var stations_root = Node3D.new()
	stations_root.name = "Stations"
	add_child(stations_root)
	_set_node_owner(stations_root, scene_root)

	var total_stations = 0

	for route_idx in range(routes.size()):
		var route = routes[route_idx]
		if not route or route.stations.is_empty():
			continue

		var route_name = route.route_name if not route.route_name.is_empty() else "Route_" + str(route_idx + 1)
		var route_node = Node3D.new()
		route_node.name = route_name
		stations_root.add_child(route_node)
		_set_node_owner(route_node, scene_root)

		for st_idx in range(route.stations.size()):
			var station_data = route.stations[st_idx]
			if not station_data:
				continue

			var station_name = station_data.station_name if not station_data.station_name.is_empty() else "Station_" + str(st_idx + 1)
			var station_node = Marker3D.new()
			station_node.name = station_name
			
			var pos = station_data.position
			if snap_to_grid:
				pos.x = snappedf(pos.x, grid_size)
				pos.z = snappedf(pos.z, grid_size)
				station_data.position = pos

			station_node.position = pos
			route_node.add_child(station_node)
			_set_node_owner(station_node, scene_root)

			var mesh_inst = MeshInstance3D.new()
			mesh_inst.name = "Mesh"
			
			var capsule = CapsuleMesh.new()
			capsule.radius = 0.4
			capsule.height = 1.8

			var mat = StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = station_data.station_color
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

			mesh_inst.mesh = capsule
			mesh_inst.material_override = mat
			station_node.add_child(mesh_inst)
			_set_node_owner(mesh_inst, scene_root)

			total_stations += 1

	print("MetroNetwork3D: Создано ", total_stations, " станций!")


# 2. Строим рельсы
func build_rails() -> void:
	_clear_tracks_only()

	if not show_tracks:
		return

	var stations_root = get_node_or_null("Stations")
	if not stations_root:
		print("MetroNetwork3D: Сначала нажми 'GENERATE_STATIONS'!")
		return

	var scene_root = _get_scene_root()
	var total_rails = 0

	for route_idx in range(routes.size()):
		var route = routes[route_idx]
		if not route: continue

		var route_name = route.route_name if not route.route_name.is_empty() else "Route_" + str(route_idx + 1)
		var route_node = stations_root.get_node_or_null(route_name)
		if not route_node: continue

		var station_nodes = route_node.get_children()
		if station_nodes.size() < 2:
			continue

		if snap_to_grid:
			for i in range(station_nodes.size()):
				var st_node = station_nodes[i] as Node3D
				if st_node:
					st_node.global_position.x = snappedf(st_node.global_position.x, grid_size)
					st_node.global_position.z = snappedf(st_node.global_position.z, grid_size)
					if i < route.stations.size() and route.stations[i]:
						route.stations[i].position = st_node.position

		var segment_count = station_nodes.size() if route.is_loop else station_nodes.size() - 1

		for i in range(segment_count):
			var current_st_node = station_nodes[i] as Node3D
			var next_st_node = station_nodes[(i + 1) % station_nodes.size()] as Node3D
			
			if not current_st_node or not next_st_node: continue

			var start_pos: Vector3 = current_st_node.global_position
			var end_pos: Vector3 = next_st_node.global_position
			var corner_pos: Vector3 = Vector3(end_pos.x, start_pos.y, start_pos.z)

			var line_color = Color.WHITE
			if i < route.stations.size() and route.stations[i]:
				line_color = route.stations[i].station_color

			var rail_holder = Node3D.new()
			rail_holder.name = "RailTo_" + next_st_node.name
			current_st_node.add_child(rail_holder)
			_set_node_owner(rail_holder, scene_root)

			_spawn_tube_segment(start_pos, corner_pos, line_color, rail_holder, scene_root)
			_spawn_tube_segment(corner_pos, end_pos, line_color, rail_holder, scene_root)

			total_rails += 1

	print("MetroNetwork3D: Построено ", total_rails, " объемных рельсов!")


func get_route_waypoints(p_route_name: String) -> Array[Vector3]:
	var waypoints: Array[Vector3] = []
	var stations_root = get_node_or_null("Stations")
	if not stations_root: return waypoints

	var route_node = stations_root.get_node_or_null(p_route_name)
	if not route_node: return waypoints

	var station_nodes = route_node.get_children()
	if station_nodes.size() < 2: return waypoints

	var route_res: RoadRouteResource = null
	for r in routes:
		if r and r.route_name == p_route_name:
			route_res = r
			break

	var is_loop = route_res.is_loop if route_res else false
	var count = station_nodes.size() if is_loop else station_nodes.size() - 1

	for i in range(count):
		var curr_pos = (station_nodes[i % station_nodes.size()] as Node3D).global_position
		waypoints.append(curr_pos)

		var next_pos = (station_nodes[(i + 1) % station_nodes.size()] as Node3D).global_position
		var corner_pos = Vector3(next_pos.x, curr_pos.y, curr_pos.z)

		if curr_pos.distance_to(corner_pos) > 0.2 and next_pos.distance_to(corner_pos) > 0.2:
			waypoints.append(corner_pos)

	if not is_loop:
		waypoints.append((station_nodes.back() as Node3D).global_position)

	return waypoints


func _spawn_tube_segment(from: Vector3, to: Vector3, color: Color, parent_node: Node, scene_root: Node) -> void:
	var distance: float = from.distance_to(to)
	if distance < 0.1: return

	var mesh_inst = MeshInstance3D.new()
	mesh_inst.name = "RailTube"

	var safe_thickness: float = float(rail_thickness)
	if safe_thickness <= 0.05: safe_thickness = 0.5
	var radius: float = safe_thickness / 2.0

	var cyl = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = distance

	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.6)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat

	parent_node.add_child(mesh_inst)
	_set_node_owner(mesh_inst, scene_root)

	mesh_inst.global_position = (from + to) / 2.0

	var dir = (to - from).normalized()
	if dir.length_squared() > 0.001:
		var up_dir = Vector3.UP
		if abs(dir.dot(Vector3.UP)) > 0.99: up_dir = Vector3.FORWARD
		mesh_inst.look_at(to, up_dir)
		mesh_inst.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))


func clear_all() -> void:
	for child in get_children():
		child.queue_free()
	print("MetroNetwork3D: Очищено всё!")


func _clear_tracks_only() -> void:
	var stations_root = get_node_or_null("Stations")
	if not stations_root: return
	
	for route_node in stations_root.get_children():
		for st_node in route_node.get_children():
			for child in st_node.get_children():
				if child.name.begins_with("RailTo_"):
					child.queue_free()


func _set_node_owner(node: Node, root: Node) -> void:
	if Engine.is_editor_hint() and root and is_instance_valid(root):
		node.owner = root


func _get_scene_root() -> Node:
	if Engine.is_editor_hint():
		var ei = Engine.get_singleton("EditorInterface")
		if ei: return ei.get_edited_scene_root()
	return get_tree().current_scene if get_tree() else null
