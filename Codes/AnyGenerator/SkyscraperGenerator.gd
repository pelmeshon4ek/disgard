@tool
class_name SkyscraperProceduralGenerator
extends Node3D

# ==============================================================================
# ШАГ 1: ВЫБОР НЕБОСКРЕБА ИЗ СЦЕНЫ
# ==============================================================================
@export_group("ШАГ 1: Выбор Здания из Сцены")
## Перетащите сюда ваш Куб / Небоскреб (MeshInstance3D) из сцены
@export var target_building: MeshInstance3D:
	set(val):
		target_building = val
		if target_building and Engine.is_editor_hint():
			_auto_detect_building_size()

@export var building_size: Vector3 = Vector3(100.0, 200.0, 100.0) ## Габариты здания
@export var generate_front: bool = true
@export var generate_back: bool = true
@export var generate_left: bool = true
@export var generate_right: bool = true

@export_group("--- ДЕЙСТВИЯ: ШАГ 1 ---")
@export var GENERATE_WINDOWS: bool = false:
	set(val):
		if val:
			GENERATE_WINDOWS = false
			call_deferred("generate_procedural_building")

@export var CLEAR_WINDOWS: bool = false:
	set(val):
		if val:
			CLEAR_WINDOWS = false
			call_deferred("clear_building")


# ==============================================================================
# ШАГ 2: 3D-КОРОБКИ ОКОН И ШЕЙДЕР
# ==============================================================================
@export_group("ШАГ 2: Размеры 3D-Коробок Окон")
@export var window_size: Vector2 = Vector2(1.2, 1.8)     ## Ширина и Высота окна
@export var window_inset_depth: float = 0.4              ## Глубина утопления рамы внутрь (0.4м)
@export var gap_x: float = 0.6                          ## Расстояние между окнами по горизонтали
@export var gap_y: float = 0.8                          ## Расстояние между этажами по вертикали

@export_group("Материал Рамы и Шейдер Стекла")
@export var frame_concrete_color: Color = Color(0.08, 0.09, 0.11) ## Темно-серый бетон рамок
## Перетащите сюда ваш готовый Шейдер Окон (StudioMegacity / DystopianHiveWindows)
@export var glass_shader_material: ShaderMaterial


# ==============================================================================
# ШАГ 3: ЗАПЕКАНИЕ (1 DRAW CALL)
# ==============================================================================
@export_group("--- ШАГ 3: ЗАПЕКАНИЕ (1 DRAW CALL) ---")
@export var BAKE_TO_SINGLE_MESH: bool = false:
	set(val):
		if val:
			BAKE_TO_SINGLE_MESH = false
			call_deferred("bake_building_to_single_mesh")


# ==============================================================================
# АВТО-ОПРЕДЕЛЕНИЕ РАЗМЕРОВ
# ==============================================================================
func _auto_detect_building_size() -> void:
	if not target_building or not target_building.mesh: return
	
	var aabb = target_building.mesh.get_aabb()
	building_size = aabb.size * target_building.scale
	global_position = target_building.global_position
	global_rotation = target_building.global_rotation


func _atomic_clear_container(container_name: String) -> void:
	var old_node = get_node_or_null(container_name)
	if old_node:
		remove_child(old_node)
		old_node.queue_free()

func clear_building() -> void:
	_atomic_clear_container("BuildingContainer")
	_atomic_clear_container("BakedBuildingContainer")


# ==============================================================================
# ГЕНЕРАЦИЯ 3D-КОРОБОК ОКОН + ШЕЙДЕР
# ==============================================================================
func generate_procedural_building() -> void:
	clear_building()

	if target_building and Engine.is_editor_hint():
		_auto_detect_building_size()

	var root = Node3D.new()
	root.name = "BuildingContainer"
	add_child(root)
	_set_owner(root, _get_scene_root())

	var frame_st = SurfaceTool.new()
	frame_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var glass_st = SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step_x = window_size.x + gap_x
	var step_y = window_size.y + gap_y
	var cols_x = int(building_size.x / step_x)
	var cols_z = int(building_size.z / step_x)
	var rows_y = int(building_size.y / step_y)

	var h_x = building_size.x / 2.0
	var h_y = building_size.y / 2.0
	var h_z = building_size.z / 2.0

	# 1. Передний Фасад (Front Z+)
	if generate_front:
		_build_facade_windows(
			Vector3(-h_x, -h_y, h_z), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1),
			cols_x, rows_y, step_x, step_y, frame_st, glass_st
		)

	# 2. Задний Фасад (Back Z-)
	if generate_back:
		_build_facade_windows(
			Vector3(h_x, -h_y, -h_z), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1),
			cols_x, rows_y, step_x, step_y, frame_st, glass_st
		)

	# 3. Правый Фасад (Right X+)
	if generate_right:
		_build_facade_windows(
			Vector3(h_x, -h_y, h_z), Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0),
			cols_z, rows_y, step_x, step_y, frame_st, glass_st
		)

	# 4. Левый Фасад (Left X-)
	if generate_left:
		_build_facade_windows(
			Vector3(-h_x, -h_y, -h_z), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0),
			cols_z, rows_y, step_x, step_y, frame_st, glass_st
		)

	# Настройка Материала Рамы (Бетон)
	var frame_mat = StandardMaterial3D.new()
	frame_mat.albedo_color = frame_concrete_color
	frame_mat.roughness = 0.7
	frame_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Используем твой готовый Шейдер для Стекла
	var glass_mat: Material = glass_shader_material
	if not glass_mat:
		# Резервный материал, если забыли прикрепить шейдер
		var default_mat = StandardMaterial3D.new()
		default_mat.albedo_color = Color(1.0, 0.7, 0.3)
		default_mat.emission_enabled = true
		default_mat.emission = Color(1.0, 0.7, 0.3)
		glass_mat = default_mat

	_commit_flat_mesh(frame_st, frame_mat, "WindowFramesMesh", root, true)
	_commit_flat_mesh(glass_st, glass_mat, "GlassShaderMesh", root, false)

	print("3D-Коробки окон сгенерированы! Окон: ", cols_x * rows_y * 4)


# ==============================================================================
# ПОСТРОЕНИЕ 3D-КОРОБОК ОКОН (РАМА ВНУТРЬ + СТЕКЛО)
# ==============================================================================
func _build_facade_windows(
	origin: Vector3, right_dir: Vector3, up_dir: Vector3, normal_dir: Vector3,
	cols: int, rows: int, step_x: float, step_y: float,
	frame_st: SurfaceTool, glass_st: SurfaceTool
) -> void:
	var inset_dir = -normal_dir # Направление утопления коробки внутрь здания

	for r in range(rows):
		for c in range(cols):
			var win_pos = origin + right_dir * (c * step_x + gap_x / 2.0) + up_dir * (r * step_y + gap_y / 2.0)

			# 1. СТЕКЛО (Утоплено вглубь здания на window_inset_depth)
			var glass_pos = win_pos + inset_dir * window_inset_depth
			_add_quad(glass_pos, right_dir * window_size.x, up_dir * window_size.y, normal_dir, glass_st)

			# 2. 3D-КОРОБКА РАМЫ (4 стенки откоса без верха и дна, идущие внутрь)
			if window_inset_depth > 0.001:
				# Нижняя стенка (подоконник)
				_add_quad(win_pos, right_dir * window_size.x, inset_dir * window_inset_depth, up_dir, frame_st)
				# Верхняя стенка
				_add_quad(win_pos + up_dir * window_size.y, right_dir * window_size.x, inset_dir * window_inset_depth, -up_dir, frame_st)
				# Левая стенка
				_add_quad(win_pos, inset_dir * window_inset_depth, up_dir * window_size.y, right_dir, frame_st)
				# Правая стенка
				_add_quad(win_pos + right_dir * window_size.x, inset_dir * window_inset_depth, up_dir * window_size.y, -right_dir, frame_st)


func _add_quad(pos: Vector3, size_a: Vector3, size_b: Vector3, norm: Vector3, st: SurfaceTool) -> void:
	var v0 = pos
	var v1 = pos + size_a
	var v2 = pos + size_a + size_b
	var v3 = pos + size_b

	st.set_normal(norm); st.add_vertex(v0); st.add_vertex(v1); st.add_vertex(v2)
	st.set_normal(norm); st.add_vertex(v2); st.add_vertex(v3); st.add_vertex(v0)


# ==============================================================================
# ЗАПЕКАНИЕ В 1 ЕДИНЫЙ МЕШ
# ==============================================================================
func bake_building_to_single_mesh() -> void:
	var cont = get_node_or_null("BuildingContainer")
	if not cont:
		push_error("Сначала нажмите GENERATE_WINDOWS = ON!")
		return

	var mesh_nodes: Array[MeshInstance3D] = []
	for child in cont.get_children():
		if child is MeshInstance3D and child.mesh:
			mesh_nodes.append(child)

	if mesh_nodes.is_empty(): return

	_atomic_clear_container("BakedBuildingContainer")

	var baked_root = Node3D.new()
	baked_root.name = "BakedBuildingContainer"
	add_child(baked_root)
	_set_owner(baked_root, _get_scene_root())

	var mat_map: Dictionary = {}

	for mi in mesh_nodes:
		var m = mi.mesh
		var mat = mi.material_override
		if not mat_map.has(mat):
			mat_map[mat] = SurfaceTool.new()
			mat_map[mat].begin(Mesh.PRIMITIVE_TRIANGLES)

		var st: SurfaceTool = mat_map[mat]
		st.append_from(m, 0, mi.global_transform)

	var final_mesh = ArrayMesh.new()
	for mat in mat_map.keys():
		var st: SurfaceTool = mat_map[mat]
		st.generate_normals()
		st.commit(final_mesh)
		if mat:
			final_mesh.surface_set_material(final_mesh.get_surface_count() - 1, mat)

	var baked_inst = MeshInstance3D.new()
	baked_inst.name = "CombinedSkyscraperMesh"
	baked_inst.mesh = final_mesh
	baked_root.add_child(baked_inst)
	_set_owner(baked_inst, _get_scene_root())

	baked_inst.create_trimesh_collision()
	_atomic_clear_container("BuildingContainer")

	print("ГОТОВО: ОКНА ЗАПЕЧЕНЫ В 1 ЕДИНЫЙ МЕШ!")


func _commit_flat_mesh(st: SurfaceTool, mat: Material, name_str: String, parent: Node, add_collision: bool = true) -> void:
	st.generate_normals()
	var mesh = st.commit()
	if mesh == null or mesh.get_surface_count() == 0: return

	var inst = MeshInstance3D.new()
	inst.name = name_str
	inst.mesh = mesh
	inst.material_override = mat

	parent.add_child(inst)
	_set_owner(inst, _get_scene_root())

	if add_collision:
		inst.create_trimesh_collision()

func _set_owner(node: Node, root: Node) -> void:
	if Engine.is_editor_hint() and root and is_instance_valid(root):
		node.owner = root

func _get_scene_root() -> Node:
	if Engine.is_editor_hint():
		var ei = Engine.get_singleton("EditorInterface")
		if ei: return ei.get_edited_scene_root()
	return get_tree().current_scene if get_tree() else null
