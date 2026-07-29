@tool
extends Node3D

enum ShapeType { BOX, SPHERE }

@export_group("Форма Зоны")
@export var show_zone: bool = true:
	set(val):
		show_zone = val
		_update_debug_mesh()

@export var zone_color: Color = Color(0.2, 0.6, 1.0, 0.3):
	set(val):
		zone_color = val
		_update_debug_mesh()

@export var shape: ShapeType = ShapeType.BOX:
	set(val):
		shape = val
		_update_debug_mesh()

@export var zone_size: Vector3 = Vector3(20, 5, 20):
	set(val):
		zone_size = val
		_update_debug_mesh()

@export var zone_radius: float = 10.0:
	set(val):
		zone_radius = val
		_update_debug_mesh()

@export_group("Ассеты и Шансы Спавна")
@export var assets: Array[PackedScene] = []          # Ваши .tscn или .gltf сцены
@export var spawn_chances: Array[float] = []       # Шанс в % (0 -> Трава 90%, 1 -> Дерево 1%)

@export_group("Настройки Спавна")
@export var amount: int = 1000:
	set(val):
		amount = max(1, val)

@export_group("Прилипание к земле")
@export var snap_to_ground: bool = true
@export var ground_offset: float = 0.0             # Смещение по Y (если нужно чуть притопить)
@export var raycast_distance: float = 50.0
@export_flags_3d_physics var collision_mask: int = 1

@export_group("Рандомизация Размера")
@export var random_rotation_y: bool = true
@export var scale_y_only: bool = true
@export var min_scale: float = 0.8
@export var max_scale: float = 1.4

@export_group("Действия")
@export var GENERATE: bool = false:
	set(val):
		if val:
			generate_multimeshes()
			GENERATE = false

@export var CLEAR: bool = false:
	set(val):
		if val:
			clear_multimeshes()
			CLEAR = false

var _debug_mesh_node: MeshInstance3D


func _ready() -> void:
	if Engine.is_editor_hint():
		_update_debug_mesh()


func generate_multimeshes() -> void:
	var valid_assets: Array[PackedScene] = []
	for a in assets:
		if a != null:
			valid_assets.append(a)

	if valid_assets.is_empty():
		printerr("MultiMeshScatter: Добавь хотя бы один ассет в массив Assets!")
		return

	clear_multimeshes()

	var asset_spawn_data: Dictionary = {}
	for i in range(assets.size()):
		if assets[i] != null:
			asset_spawn_data[i] = []

	for i in range(amount):
		var rand_index = _pick_weighted_asset_index()

		var local_spawn_pos = _get_random_position_in_shape()
		var global_point = global_transform * local_spawn_pos

		if snap_to_ground:
			var ray_start = global_point + Vector3.UP * (raycast_distance / 2.0)
			var ray_end = global_point + Vector3.DOWN * (raycast_distance / 2.0)

			var hit_pos = _get_ground_pos_from_ray(ray_start, ray_end)
			if hit_pos != Vector3.ZERO:
				global_point = hit_pos
			else:
				continue

		var final_local_pos = to_local(global_point)

		var sy = randf_range(min_scale, max_scale)
		var sxz = 1.0 if scale_y_only else sy

		(asset_spawn_data[rand_index] as Array).append({
			"pos": final_local_pos,
			"scale": Vector3(sxz, sy, sxz)
		})

	var total_spawned = 0
	for asset_idx in asset_spawn_data.keys():
		var items: Array = asset_spawn_data[asset_idx]
		if items.is_empty():
			continue

		var scene = assets[asset_idx]
		var sub_meshes_data: Array = _extract_all_meshes_with_materials(scene)

		if sub_meshes_data.is_empty():
			continue

		for sub_idx in range(sub_meshes_data.size()):
			var mesh_info = sub_meshes_data[sub_idx]
			var mesh: Mesh = mesh_info["mesh"]
			var local_sub_transform: Transform3D = mesh_info["local_transform"]

			var mm_instance = MultiMeshInstance3D.new()
			mm_instance.name = "MultiMesh_" + str(asset_idx) + "_Part" + str(sub_idx)

			var multimesh = MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = mesh
			multimesh.instance_count = items.size()

			for j in range(items.size()):
				var item = items[j]
				var item_pos: Vector3 = item["pos"]
				var item_scale: Vector3 = item["scale"]

				item_pos.y += ground_offset

				var basis = Basis.from_scale(item_scale)
				if random_rotation_y:
					basis = Basis().rotated(Vector3.UP, randf_range(0, TAU)).scaled(item_scale)

				var t = Transform3D(basis, item_pos)
				t = t * local_sub_transform

				multimesh.set_instance_transform(j, t)

			mm_instance.multimesh = multimesh
			add_child(mm_instance)

			if Engine.is_editor_hint():
				var edited_scene = Engine.get_singleton("EditorInterface").get_edited_scene_root()
				if edited_scene:
					mm_instance.owner = edited_scene

		total_spawned += items.size()

	print("MultiMeshScatter: Успешно расставлено ", total_spawned, " объектов!")


func _pick_weighted_asset_index() -> int:
	var total_weight: float = 0.0

	for i in range(assets.size()):
		if assets[i] != null:
			var w = spawn_chances[i] if i < spawn_chances.size() else 100.0
			total_weight += max(0.1, w)

	if total_weight <= 0.0:
		return 0

	var roll = randf_range(0.0, total_weight)

	for i in range(assets.size()):
		if assets[i] != null:
			var w = spawn_chances[i] if i < spawn_chances.size() else 100.0
			w = max(0.1, w)
			if roll <= w:
				return i
			roll -= w

	return 0


func clear_multimeshes() -> void:
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.queue_free()
	print("MultiMeshScatter: Очищено!")


# Безопасное извлечение мешей через временно привязанный нод
func _extract_all_meshes_with_materials(scene: PackedScene) -> Array:
	if not scene: return []
	var temp_node = scene.instantiate() as Node3D
	if not temp_node: return []

	# Гарантируем чистые координаты без влияния родителя
	add_child(temp_node)
	temp_node.top_level = true
	temp_node.global_transform = Transform3D.IDENTITY

	var extracted_items: Array = []
	var mesh_nodes: Array[MeshInstance3D] = []
	_find_all_mesh_instances(temp_node, mesh_nodes)

	for mesh_instance in mesh_nodes:
		if not mesh_instance or not mesh_instance.mesh:
			continue

		var mesh = mesh_instance.mesh.duplicate() as Mesh

		for i in range(mesh.get_surface_count()):
			var mat: Material = mesh_instance.material_override
			if not mat:
				mat = mesh_instance.get_surface_override_material(i)
			if not mat:
				mat = mesh_instance.mesh.surface_get_material(i)
			if not mat and mesh_instance.get_parent() is GeometryInstance3D:
				mat = (mesh_instance.get_parent() as GeometryInstance3D).material_override

			if mat:
				mesh.surface_set_material(i, mat.duplicate(true))

		extracted_items.append({
			"mesh": mesh,
			"local_transform": mesh_instance.global_transform # Точный глобальный масштаб цветка
		})

	remove_child(temp_node)
	temp_node.free()

	return extracted_items


func _find_all_mesh_instances(node: Node, result_list: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result_list.append(node)
	for child in node.get_children():
		_find_all_mesh_instances(child, result_list)


func _update_debug_mesh() -> void:
	if not Engine.is_editor_hint(): return

	if not _debug_mesh_node or not is_instance_valid(_debug_mesh_node):
		_debug_mesh_node = MeshInstance3D.new()
		_debug_mesh_node.name = "_DebugZoneMesh"
		add_child(_debug_mesh_node)

	if not show_zone:
		_debug_mesh_node.visible = false
		return

	_debug_mesh_node.visible = true

	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = zone_color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_debug_mesh_node.material_override = mat

	if shape == ShapeType.BOX:
		var box = BoxMesh.new()
		box.size = zone_size
		_debug_mesh_node.mesh = box
	elif shape == ShapeType.SPHERE:
		var sphere = SphereMesh.new()
		sphere.radius = zone_radius
		sphere.height = zone_radius * 2.0
		_debug_mesh_node.mesh = sphere


func _get_random_position_in_shape() -> Vector3:
	var pos = Vector3.ZERO
	if shape == ShapeType.BOX:
		pos.x = randf_range(-zone_size.x / 2.0, zone_size.x / 2.0)
		pos.y = randf_range(-zone_size.y / 2.0, zone_size.y / 2.0)
		pos.z = randf_range(-zone_size.z / 2.0, zone_size.z / 2.0)
	elif shape == ShapeType.SPHERE:
		var u = randf()
		var dir = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		pos = dir * (u ** (1.0/3.0)) * zone_radius
	return pos


func _get_ground_pos_from_ray(ray_start: Vector3, ray_end: Vector3) -> Vector3:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collision_mask = collision_mask

	var result = space_state.intersect_ray(query)
	if result:
		return result.position
	return Vector3.ZERO
