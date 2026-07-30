@tool
class_name CityGenerator3D
extends Node3D

# ==============================================================================
# ШАГ 1: МНОГОУГОЛЬНЫЕ СТЕНЫ В СТИЛЕ WATABOU
# ==============================================================================
@export_group("Размеры и Форма Города")
@export var city_radius: float = 90.0            ## Радиус города от центра
@export_range(6, 16, 1) var wall_sides: int = 10  ## Количество граней стен (Башен)
@export_range(0.0, 1.0, 0.05) var squareness: float = 0.0 ## 0.0 = Круг/Овал, 1.0 = Квадрат
@export_range(0.0, 0.3, 0.02) var organic_randomness: float = 0.12 ## Неровность формы
@export var wall_height: float = 16.0            ## Высота стен
@export var wall_thickness: float = 4.0          ## Толщина стен

@export_group("Башни и Ворота")
@export var tower_radius: float = 5.0            ## Радиус 8-угольной башни
@export var tower_height: float = 20.0          
@export var gate_width: float = 12.0            
@export var gate_height: float = 9.0             ## Высота проема ворот
@export_range(1, 4, 1) var gate_count: int = 3   ## Количество ворот в стене

@export_group("--- ДЕЙСТВИЯ: ШАГ 1 ---")
@export var GENERATE_WALLS: bool = false:
	set(val):
		if val:
			GENERATE_WALLS = false
			call_deferred("generate_watabou_walls")

@export var CLEAR_WALLS: bool = false:
	set(val):
		if val:
			CLEAR_WALLS = false
			call_deferred("clear_walls")


# ==============================================================================
# ШАГ 2: ГЕНЕРАЦИЯ СЕТКИ УЛИЦ И КВАРАТАЛОВ (90°)
# ==============================================================================
@export_group("ШАГ 2: Настройки Сетки Улиц (90°)")
@export_range(3.0, 6.0, 0.5) var grid_cell_size: float = 4.0          ## Размер базового модуля
@export_range(2, 6, 1) var plaza_size_cells: int = 3                 ## Размер Рыночной Площади
@export var wall_inner_buffer_meters: float = 6.0                   ## Отступ зданий от стены
@export var random_seed_val: int = 0                                 ## Зерно генерации

@export var road_color: Color = Color(0.22, 0.21, 0.24) 
@export var show_debug_rays: bool = false                           ## Оранжевые рельсы для NPC
@export var ray_rail_thickness: float = 0.4

@export_group("--- ДЕЙСТВИЯ: ШАГ 2 ---")
@export var act_1_build_street_grid: bool = false:
	set(val):
		if val:
			act_1_build_street_grid = false
			call_deferred("_generate_street_grid_from_blocks")

@export var act_2_clear_roads: bool = false:
	set(val):
		if val:
			act_2_clear_roads = false
			call_deferred("_clear_roads")


# ==============================================================================
# ШАГ 3: ПОСТРОЙКА ДОМОВ И МЭРИИ
# ==============================================================================
@export_group("ШАГ 3: Настройки Зданий")
@export_range(3.5, 6.0, 0.2) var house_height_min: float = 3.8       ## Мин. высота домов
@export_range(6.0, 14.0, 0.5) var house_height_max: float = 8.5      ## Макс. высота домов в центре
@export var town_hall_height: float = 16.0                           ## Высота Мэрии

@export_group("--- ДЕЙСТВИЯ: ШАГ 3 ---")
@export var act_1_build_houses: bool = false:
	set(val):
		if val:
			act_1_build_houses = false
			call_deferred("_build_houses_in_blocks")

@export var act_2_clear_houses: bool = false:
	set(val):
		if val:
			act_2_clear_houses = false
			call_deferred("_clear_houses")


# ==============================================================================
# ШАГ 3.1: СКАТНЫЕ КРЫШИ
# ==============================================================================
@export_group("ШАГ 3.1: Настройки Крыш")
@export_range(1.5, 4.5, 0.2) var roof_height: float = 2.6            ## Высота конька крыши
@export_range(0.2, 0.8, 0.05) var roof_overhang: float = 0.45        ## Вынос крыши

@export_group("--- ДЕЙСТВИЯ: ШАГ 3.1 ---")
@export var act_1_build_roofs: bool = false:
	set(val):
		if val:
			act_1_build_roofs = false
			call_deferred("_build_roofs")

@export var act_2_clear_roofs: bool = false:
	set(val):
		if val:
			act_2_clear_roofs = false
			call_deferred("_clear_roofs")


# ==============================================================================
# ШАГ 3.2: ЗАЧИСТКА ДЕФЕКТОВ (ПОЛИГОНАЛЬНАЯ МОСТОВАЯ)
# ==============================================================================
@export_group("ШАГ 3.2: Мостовая Города")
@export var city_pavement_color: Color = Color(0.25, 0.24, 0.26)    ## Цвет мостовой

@export_group("--- ДЕЙСТВИЯ: ШАГ 3.2 ---")
@export var act_1_apply_pavement_foundation: bool = false:
	set(val):
		if val:
			act_1_apply_pavement_foundation = false
			call_deferred("_build_city_pavement_foundation")

@export var act_2_clear_pavement_foundation: bool = false:
	set(val):
		if val:
			act_2_clear_pavement_foundation = false
			call_deferred("_clear_pavement_foundation")


# ==============================================================================
# ШАГ 4: ЗАПЕКАНИЕ ВСЕГО ГОРОДА В 1 ЕДИНЫЙ МЕШ
# ==============================================================================
@export_group("--- ШАГ 4: ФИНАЛЬНОЕ ЗАПЕКАНИЕ ---")
@export var BAKE_CITY_TO_SINGLE_MESH: bool = false:
	set(val):
		if val:
			BAKE_CITY_TO_SINGLE_MESH = false
			call_deferred("_bake_city_to_single_mesh")


enum CellType { EMPTY, ROAD, BLOCK_RESERVED, PLAZA }

class BlockUnit:
	var grid_pos: Vector2i
	var size_cells: Vector2i
	var world_pos: Vector3
	var world_size: Vector3
	var height: float
	var is_town_hall: bool = false

var tower_positions: Array[Vector3] = []
var gate_positions: Array[Vector3] = []
var wall_polygon_2d: PackedVector2Array = []
var inner_build_polygon_2d: PackedVector2Array = []

var grid_map: Dictionary = {}
var road_nodes_dict: Dictionary = {}
var generated_blocks: Array[BlockUnit] = []

var grid_cols: int = 0
var grid_rows: int = 0


# ==============================================================================
# ОЧИСТКА
# ==============================================================================
func _atomic_clear_container(container_name: String) -> void:
	var old_node = get_node_or_null(container_name)
	if old_node:
		remove_child(old_node)
		old_node.queue_free()


func clear_walls() -> void:
	tower_positions.clear()
	gate_positions.clear()
	wall_polygon_2d.clear()
	inner_build_polygon_2d.clear()
	_clear_roads()
	_clear_houses()
	_clear_roofs()
	_clear_pavement_foundation()
	_atomic_clear_container("WallsContainer")
	_atomic_clear_container("BakedCityContainer")


func _clear_roads() -> void:
	grid_map.clear()
	road_nodes_dict.clear()
	generated_blocks.clear()
	_clear_houses()
	_clear_roofs()
	_atomic_clear_container("RoadsContainer")


func _clear_houses() -> void:
	_clear_roofs()
	_atomic_clear_container("HousesContainer")


func _clear_roofs() -> void:
	_atomic_clear_container("RoofsContainer")


func _clear_pavement_foundation() -> void:
	_atomic_clear_container("PavementContainer")
	
func _ready() -> void:
	add_to_group("city_generator")
	
	# Если город/дороги уже сгенерированы в редакторе, при запуске игры воссоздаем граф AStar
	if not road_nodes_dict.is_empty():
		_build_navigation_graph()	

# ==============================================================================
# ШАГ 1: ГЕНЕРАЦИЯ СТЕН
# ==============================================================================
func generate_watabou_walls() -> void:
	clear_walls()

	if random_seed_val != 0: seed(random_seed_val)
	else: randomize()

	var root = Node3D.new()
	root.name = "WallsContainer"
	add_child(root)
	_set_owner(root, _get_scene_root())

	_generate_ground_floor(root)

	var safe_tower_radius: float = tower_radius if tower_radius != null and tower_radius > 0.1 else 5.0
	var safe_tower_height: float = tower_height if tower_height != null and tower_height > 0.1 else 20.0

	for i in range(wall_sides):
		var angle = (float(i) / float(wall_sides)) * PI * 2.0
		
		var circle_x = cos(angle)
		var circle_z = sin(angle)
		var max_c = maxf(abs(circle_x), abs(circle_z))
		if max_c < 0.0001: max_c = 0.0001
		var square_x = circle_x / max_c
		var square_z = circle_z / max_c

		var blend_x = lerpf(circle_x, square_x, squareness)
		var blend_z = lerpf(circle_z, square_z, squareness)

		var r_offset = randf_range(-organic_randomness, organic_randomness) * city_radius
		var current_r = city_radius + r_offset
		
		var pos = Vector3(blend_x * current_r, 0, blend_z * current_r)
		tower_positions.append(pos)
		wall_polygon_2d.append(Vector2(pos.x, pos.z))

	var offset_polys = Geometry2D.offset_polygon(wall_polygon_2d, -wall_inner_buffer_meters)
	if offset_polys.size() > 0:
		inner_build_polygon_2d = offset_polys[0]
	else:
		inner_build_polygon_2d = wall_polygon_2d

	var gate_indices: Array[int] = []
	var gate_step = wall_sides / gate_count
	for g in range(gate_count):
		gate_indices.append((g * gate_step) % wall_sides)

	var wall_st = SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var tower_st = SurfaceTool.new()
	tower_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(wall_sides):
		var p1 = tower_positions[i]
		var p2 = tower_positions[(i + 1) % wall_sides]

		_add_octagonal_tower(p1 + Vector3(0, safe_tower_height / 2.0, 0), safe_tower_radius, safe_tower_height, tower_st)

		var is_gate = gate_indices.has(i)
		_build_wall_segment(p1, p2, is_gate, wall_st, tower_st)

	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.32, 0.30, 0.28)

	var tower_mat = StandardMaterial3D.new()
	tower_mat.albedo_color = Color(0.24, 0.22, 0.20)

	_commit_flat_mesh(wall_st, wall_mat, "WallsMesh", root, true)
	_commit_flat_mesh(tower_st, tower_mat, "TowersMesh", root, true)


func _build_wall_segment(p1: Vector3, p2: Vector3, has_gate: bool, wall_st: SurfaceTool, tower_st: SurfaceTool) -> void:
	var dir = p2 - p1
	var dist = dir.length()
	var center = (p1 + p2) / 2.0
	var angle = atan2(dir.x, dir.z)

	var safe_wall_h: float = wall_height if wall_height != null else 16.0
	var safe_wall_t: float = wall_thickness if wall_thickness != null else 4.0
	var safe_tower_h: float = tower_height if tower_height != null else 20.0

	if has_gate:
		var seg_len = (dist - gate_width) / 2.0
		if seg_len > 0:
			var offset_dist = (gate_width / 2.0) + (seg_len / 2.0)
			var forward_dir = dir.normalized()
			
			var left_center = center - forward_dir * offset_dist
			var right_center = center + forward_dir * offset_dist

			_add_rotated_box(left_center + Vector3(0, safe_wall_h / 2.0, 0), Vector3(safe_wall_t, safe_wall_h, seg_len), angle, wall_st)
			_add_rotated_box(right_center + Vector3(0, safe_wall_h / 2.0, 0), Vector3(safe_wall_t, safe_wall_h, seg_len), angle, wall_st)

			var pylon_size = Vector3(safe_wall_t * 1.5, safe_tower_h, safe_wall_t * 1.5)
			var pylon_y = safe_tower_h / 2.0
			_add_rotated_box(center - forward_dir * (gate_width / 2.0) + Vector3(0, pylon_y, 0), pylon_size, angle, tower_st)
			_add_rotated_box(center + forward_dir * (gate_width / 2.0) + Vector3(0, pylon_y, 0), pylon_size, angle, tower_st)

			var lintel_h = max(0.5, safe_wall_h - gate_height)
			var lintel_pos = center + Vector3(0, gate_height + (lintel_h / 2.0), 0)
			_add_rotated_box(lintel_pos, Vector3(safe_wall_t, lintel_h, gate_width), angle, wall_st)

			var crown_size = Vector3(safe_wall_t * 1.8, 2.5, gate_width + 1.5)
			var crown_pos = center + Vector3(0, safe_wall_h + 1.25, 0)
			_add_rotated_box(crown_pos, crown_size, angle, tower_st)

			gate_positions.append(center)
	else:
		_add_rotated_box(center + Vector3(0, safe_wall_h / 2.0, 0), Vector3(safe_wall_t, safe_wall_h, dist), angle, wall_st)


# ==============================================================================
# ШАГ 2: СОЗДАНИЕ УЛИЦ
# ==============================================================================
func _generate_street_grid_from_blocks() -> void:
	_clear_roads()

	if wall_polygon_2d.is_empty():
		push_error("Сначала сгенерируйте стены!")
		return

	if random_seed_val != 0: seed(random_seed_val)
	else: randomize()

	var max_dim = city_radius * 2.2
	grid_cols = int(max_dim / grid_cell_size)
	grid_rows = int(max_dim / grid_cell_size)
	var start_pos = Vector3(-max_dim / 2.0, 0, -max_dim / 2.0)

	for x in range(grid_cols):
		for z in range(grid_rows):
			var world_p = _grid_to_world(Vector2i(x, z), start_pos)
			if Geometry2D.is_point_in_polygon(Vector2(world_p.x, world_p.z), inner_build_polygon_2d):
				grid_map[Vector2i(x, z)] = CellType.EMPTY

	var center_grid = Vector2i(grid_cols / 2, grid_rows / 2)

	for g_pos in gate_positions:
		var g_grid = _world_to_grid(g_pos, start_pos)
		for ox in range(-3, 4):
			for oz in range(-3, 4):
				var g_cell = g_grid + Vector2i(ox, oz)
				if grid_map.has(g_cell):
					grid_map[g_cell] = CellType.ROAD

	for px in range(center_grid.x - plaza_size_cells, center_grid.x + plaza_size_cells + 1):
		for pz in range(center_grid.y - plaza_size_cells, center_grid.y + plaza_size_cells + 1):
			var p_cell = Vector2i(px, pz)
			if grid_map.has(p_cell):
				grid_map[p_cell] = CellType.PLAZA

	var town_hall_grid = center_grid + Vector2i(plaza_size_cells + 1, -1)
	if _can_fit_block_with_street_margin(town_hall_grid, 4, 3):
		_place_block_and_carve_streets(town_hall_grid, 4, 3, start_pos, city_radius, true)

	var all_cells = grid_map.keys()
	all_cells.shuffle()

	var max_dist = city_radius

	for cell in all_cells:
		if grid_map[cell] != CellType.EMPTY: continue

		var w = 0
		var h = 0
		var rnd = randf()

		if rnd < 0.22 and _can_fit_block_with_street_margin(cell, 4, 1): w = 4; h = 1
		elif rnd < 0.44 and _can_fit_block_with_street_margin(cell, 1, 4): w = 1; h = 4
		elif rnd < 0.60 and _can_fit_block_with_street_margin(cell, 3, 2): w = 3; h = 2
		elif rnd < 0.76 and _can_fit_block_with_street_margin(cell, 2, 3): w = 2; h = 3
		elif rnd < 0.90 and _can_fit_block_with_street_margin(cell, 3, 1): w = 3; h = 1
		elif rnd < 0.98 and _can_fit_block_with_street_margin(cell, 1, 3): w = 1; h = 3
		elif _can_fit_block_with_street_margin(cell, 2, 2): w = 2; h = 2

		if w > 0 and h > 0:
			_place_block_and_carve_streets(cell, w, h, start_pos, max_dist, false)
		else:
			grid_map[cell] = CellType.ROAD

	road_nodes_dict.clear()
	for cell in grid_map.keys():
		if grid_map[cell] == CellType.ROAD or grid_map[cell] == CellType.PLAZA or grid_map[cell] == CellType.EMPTY:
			grid_map[cell] = CellType.ROAD
			road_nodes_dict[cell] = _grid_to_world(cell, start_pos)

	_build_roads_mesh()
	_build_navigation_graph()


func _can_fit_block_with_street_margin(start_cell: Vector2i, w: int, h: int) -> bool:
	for x in range(start_cell.x, start_cell.x + w):
		for z in range(start_cell.y, start_cell.y + h):
			var c = Vector2i(x, z)
			if not grid_map.has(c) or grid_map[c] != CellType.EMPTY:
				return false
	return true


func _place_block_and_carve_streets(start_cell: Vector2i, w: int, h: int, start_pos: Vector3, max_dist: float, is_town_hall: bool) -> void:
	for x in range(start_cell.x, start_cell.x + w):
		for z in range(start_cell.y, start_cell.y + h):
			grid_map[Vector2i(x, z)] = CellType.BLOCK_RESERVED

	for x in range(start_cell.x - 1, start_cell.x + w + 1):
		for z in range(start_cell.y - 1, start_cell.y + h + 1):
			var border_c = Vector2i(x, z)
			if grid_map.has(border_c) and grid_map[border_c] == CellType.EMPTY:
				grid_map[border_c] = CellType.ROAD

	var block = BlockUnit.new()
	block.grid_pos = start_cell
	block.size_cells = Vector2i(w, h)
	block.is_town_hall = is_town_hall
	
	var center_cell_p = _grid_to_world(start_cell, start_pos)
	var offset = Vector3((w - 1) * grid_cell_size / 2.0, 0, (h - 1) * grid_cell_size / 2.0)
	block.world_pos = center_cell_p + offset
	block.world_size = Vector3(w * grid_cell_size - 0.25, 0, h * grid_cell_size - 0.25)

	if is_town_hall:
		block.height = town_hall_height
	else:
		var dist_to_c = block.world_pos.length()
		var center_factor = clamp(1.0 - (dist_to_c / max_dist), 0.0, 1.0)
		block.height = lerpf(house_height_min, house_height_max, center_factor)

	block.world_size.y = block.height
	generated_blocks.append(block)


# ==============================================================================
# ШАГ 3: ПОСТРОЙКА ДОМОВ
# ==============================================================================
func _build_houses_in_blocks() -> void:
	_clear_houses()

	if generated_blocks.is_empty():
		push_error("Сначала сгенерируйте сетку улиц на Шаге 2!")
		return

	var root = Node3D.new()
	root.name = "HousesContainer"
	add_child(root)
	_set_owner(root, _get_scene_root())

	var house_st = SurfaceTool.new()
	house_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	var house_mat = StandardMaterial3D.new()
	house_mat.albedo_color = Color(0.55, 0.48, 0.40)

	for b in generated_blocks:
		_add_flat_box(b.world_pos + Vector3(0, b.height / 2.0, 0), b.world_size, house_st)

	_commit_flat_mesh(house_st, house_mat, "HousesMesh", root, true)


# ==============================================================================
# ШАГ 3.1: ОБЪЕМНЫЕ СКАТНЫЕ КРЫШИ
# ==============================================================================
func _build_roofs() -> void:
	_clear_roofs()

	if generated_blocks.is_empty(): return

	var root = Node3D.new()
	root.name = "RoofsContainer"
	add_child(root)
	_set_owner(root, _get_scene_root())

	var roof_st = SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var roof_mat = StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.45, 0.15, 0.12)
	roof_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var r_h = maxf(1.2, float(roof_height))
	var overhang = maxf(0.1, float(roof_overhang))

	for b in generated_blocks:
		_add_solid_minecraft_style_roof(b, r_h, overhang, roof_st)

	_commit_flat_mesh(roof_st, roof_mat, "RoofsMesh", root, true)


func _add_solid_minecraft_style_roof(b: BlockUnit, r_height: float, overhang_val: float, st: SurfaceTool) -> void:
	var h_x = (b.world_size.x / 2.0) + overhang_val
	var h_z = (b.world_size.z / 2.0) + overhang_val
	var base_y = b.world_pos.y + b.height
	var center = b.world_pos

	var is_long_x = b.world_size.x >= b.world_size.z

	if is_long_x:
		var p_top_1 = Vector3(-h_x, base_y + r_height, 0)
		var p_top_2 = Vector3(h_x, base_y + r_height, 0)

		var p_front_left  = Vector3(-h_x, base_y, h_z)
		var p_front_right = Vector3(h_x, base_y, h_z)
		var p_back_left   = Vector3(-h_x, base_y, -h_z)
		var p_back_right  = Vector3(h_x, base_y, -h_z)

		var n_front = Vector3(0, h_z, r_height).normalized()
		st.set_normal(n_front); st.add_vertex(center + p_front_left); st.add_vertex(center + p_top_1); st.add_vertex(center + p_top_2)
		st.set_normal(n_front); st.add_vertex(center + p_top_2); st.add_vertex(center + p_front_right); st.add_vertex(center + p_front_left)

		var n_back = Vector3(0, h_z, -r_height).normalized()
		st.set_normal(n_back); st.add_vertex(center + p_top_1); st.add_vertex(center + p_back_left); st.add_vertex(center + p_back_right)
		st.set_normal(n_back); st.add_vertex(center + p_back_right); st.add_vertex(center + p_top_2); st.add_vertex(center + p_top_1)

		st.set_normal(Vector3.LEFT); st.add_vertex(center + p_back_left); st.add_vertex(center + p_top_1); st.add_vertex(center + p_front_left)
		st.set_normal(Vector3.RIGHT); st.add_vertex(center + p_front_right); st.add_vertex(center + p_top_2); st.add_vertex(center + p_back_right)

	else:
		var p_top_1 = Vector3(0, base_y + r_height, -h_z)
		var p_top_2 = Vector3(0, base_y + r_height, h_z)

		var p_left_back   = Vector3(-h_x, base_y, -h_z)
		var p_left_front  = Vector3(-h_x, base_y, h_z)
		var p_right_back  = Vector3(h_x, base_y, -h_z)
		var p_right_front = Vector3(h_x, base_y, h_z)

		var n_left = Vector3(-r_height, h_x, 0).normalized()
		st.set_normal(n_left); st.add_vertex(center + p_left_back); st.add_vertex(center + p_top_1); st.add_vertex(center + p_top_2)
		st.set_normal(n_left); st.add_vertex(center + p_top_2); st.add_vertex(center + p_left_front); st.add_vertex(center + p_left_back)

		var n_right = Vector3(r_height, h_x, 0).normalized()
		st.set_normal(n_right); st.add_vertex(center + p_top_1); st.add_vertex(center + p_right_back); st.add_vertex(center + p_right_front)
		st.set_normal(n_right); st.add_vertex(center + p_right_front); st.add_vertex(center + p_top_2); st.add_vertex(center + p_top_1)

		st.set_normal(Vector3.BACK); st.add_vertex(center + p_left_front); st.add_vertex(center + p_top_2); st.add_vertex(center + p_right_front)
		st.set_normal(Vector3.FORWARD); st.add_vertex(center + p_right_back); st.add_vertex(center + p_top_1); st.add_vertex(center + p_left_back)

	var n_down = Vector3.DOWN
	var p_b_lb = Vector3(-h_x, base_y, -h_z)
	var p_b_rb = Vector3(h_x, base_y, -h_z)
	var p_b_rf = Vector3(h_x, base_y, h_z)
	var p_b_lf = Vector3(-h_x, base_y, h_z)

	st.set_normal(n_down); st.add_vertex(center + p_b_lb); st.add_vertex(center + p_b_rb); st.add_vertex(center + p_b_rf)
	st.set_normal(n_down); st.add_vertex(center + p_b_rf); st.add_vertex(center + p_b_lf); st.add_vertex(center + p_b_lb)


# ==============================================================================
# ШАГ 3.2: ПОЛИГОНАЛЬНАЯ МОСТОВАЯ
# ==============================================================================
func _build_city_pavement_foundation() -> void:
	_clear_pavement_foundation()

	if wall_polygon_2d.size() < 3: return

	var root = Node3D.new()
	root.name = "PavementContainer"
	add_child(root)
	_set_owner(root, _get_scene_root())

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var indices = Geometry2D.triangulate_polygon(wall_polygon_2d)
	if indices.is_empty(): return

	for idx in indices:
		var p2d = wall_polygon_2d[idx]
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(p2d.x, 0.01, p2d.y))

	var pave_mat = StandardMaterial3D.new()
	pave_mat.albedo_color = city_pavement_color

	_commit_flat_mesh(st, pave_mat, "CityPavementMesh", root, false)


# ==============================================================================
# ШАГ 4: ЗАПЕКАНИЕ ВСЕГО ГОРОДА В 1 МЕШ
# ==============================================================================
func _bake_city_to_single_mesh() -> void:
	var container_names = ["WallsContainer", "RoadsContainer", "HousesContainer", "RoofsContainer", "PavementContainer"]
	var mesh_nodes: Array[MeshInstance3D] = []

	for c_name in container_names:
		var cont = get_node_or_null(c_name)
		if cont:
			for child in cont.get_children():
				if child is MeshInstance3D and child.mesh:
					mesh_nodes.append(child)

	if mesh_nodes.is_empty():
		push_error("Нет сгенерированных объектов для запекания!")
		return

	_atomic_clear_container("BakedCityContainer")

	var baked_root = Node3D.new()
	baked_root.name = "BakedCityContainer"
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
		st.commit(final_mesh)
		if mat:
			final_mesh.surface_set_material(final_mesh.get_surface_count() - 1, mat)

	var baked_inst = MeshInstance3D.new()
	baked_inst.name = "CombinedCityMesh"
	baked_inst.mesh = final_mesh
	baked_root.add_child(baked_inst)
	_set_owner(baked_inst, _get_scene_root())

	baked_inst.create_trimesh_collision()

	for c_name in container_names:
		_atomic_clear_container(c_name)

	print("ГОРОД УСПЕШНО ЗАПЕЧЕН В 1 МЕШ!")


# ==============================================================================
# ВСПОМОГАТЕЛЬНЫЕ СЕТКИ И ОТРИСОВКА
# ==============================================================================
func _world_to_grid(world_p: Vector3, start_pos: Vector3) -> Vector2i:
	var local = world_p - start_pos
	return Vector2i(int(local.x / grid_cell_size), int(local.z / grid_cell_size))


func _grid_to_world(grid_p: Vector2i, start_pos: Vector3) -> Vector3:
	return start_pos + Vector3(grid_p.x * grid_cell_size + grid_cell_size/2.0, 0, grid_p.y * grid_cell_size + grid_cell_size/2.0)


func _build_roads_mesh() -> void:
	_atomic_clear_container("RoadsContainer")
	if road_nodes_dict.is_empty(): return

	var root = Node3D.new()
	root.name = "RoadsContainer"
	add_child(root)
	_set_owner(root, _get_scene_root())

	# 1. Строим покрытие мостовой (1 меш)
	var road_st = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var road_tile_size = Vector3(grid_cell_size * 1.02, 0.04, grid_cell_size * 1.02)

	for grid_key in road_nodes_dict:
		var pos = road_nodes_dict[grid_key] as Vector3
		_add_flat_box(pos + Vector3(0, 0.02, 0), road_tile_size, road_st)

	var r_mat = StandardMaterial3D.new()
	r_mat.albedo_color = road_color
	_commit_flat_mesh(road_st, r_mat, "RoadsGroundMesh", root, false)

	# 2. Отрисовываем ВСЕ оранжевые рельсы В 1 ЕДИНЫЙ МЕШ (Оптимизация!)
	if show_debug_rays:
		var ray_st = SurfaceTool.new()
		ray_st.begin(Mesh.PRIMITIVE_TRIANGLES)

		for grid_pos in road_nodes_dict.keys():
			var current_pos = road_nodes_dict[grid_pos] as Vector3

			var right_key = grid_pos + Vector2i(1, 0)
			if road_nodes_dict.has(right_key):
				_add_ray_cylinder_to_st(current_pos, road_nodes_dict[right_key], ray_st)

			var down_key = grid_pos + Vector2i(0, 1)
			if road_nodes_dict.has(down_key):
				_add_ray_cylinder_to_st(current_pos, road_nodes_dict[down_key], ray_st)

		var ray_mat = StandardMaterial3D.new()
		ray_mat.albedo_color = Color(1.0, 0.35, 0.0)
		ray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_commit_flat_mesh(ray_st, ray_mat, "DebugRailsMesh", root, false)


# Вспомогательная функция сборки оранжевого цилиндра в общий SurfaceTool
func _add_ray_cylinder_to_st(from: Vector3, to: Vector3, st: SurfaceTool) -> void:
	var dist = from.distance_to(to)
	if dist < 0.2: return

	var center_p = (from + to) / 2.0 + Vector3(0, 0.3, 0)
	var dir = (to - from).normalized()
	if dir.length_squared() < 0.001: return

	var angle = atan2(dir.x, dir.z)
	var radius = ray_rail_thickness / 2.0

	# Рисуем простой 4-гранный брус/цилиндр для рельса
	_add_rotated_box(center_p, Vector3(radius * 2.0, radius * 2.0, dist), angle, st)


func _spawn_ray_cylinder(from: Vector3, to: Vector3, mat: Material, parent: Node) -> void:
	var dist = from.distance_to(to)
	if dist < 0.2: return

	var mesh_inst = MeshInstance3D.new()
	mesh_inst.name = "RailRay"

	var cyl = CylinderMesh.new()
	cyl.top_radius = ray_rail_thickness / 2.0
	cyl.bottom_radius = ray_rail_thickness / 2.0
	cyl.height = dist

	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	_set_owner(mesh_inst, _get_scene_root())

	var center_p = (from + to) / 2.0
	mesh_inst.global_position = center_p + Vector3(0, 0.3, 0)

	var dir = (to - from).normalized()
	if dir.length_squared() > 0.001:
		var up_dir = Vector3.UP
		if abs(dir.dot(Vector3.UP)) > 0.99: up_dir = Vector3.FORWARD
		mesh_inst.look_at(to + Vector3(0, 0.3, 0), up_dir)
		mesh_inst.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))


# ==============================================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕШИ И ГЕОМЕТРИЯ
# ==============================================================================
func _add_octagonal_tower(center: Vector3, radius: float, height: float, st: SurfaceTool) -> void:
	var sides = 8
	var h = height / 2.0
	var top_verts: Array[Vector3] = []
	var bot_verts: Array[Vector3] = []

	for i in range(sides):
		var a = (float(i) / float(sides)) * PI * 2.0
		var x = cos(a) * radius
		var z = sin(a) * radius
		top_verts.append(center + Vector3(x, h, z))
		bot_verts.append(center + Vector3(x, -h, z))

	for i in range(sides):
		var next_i = (i + 1) % sides
		var v1 = bot_verts[i]
		var v2 = bot_verts[next_i]
		var v3 = top_verts[next_i]
		var v4 = top_verts[i]

		var norm = (Vector3(v1.x - center.x, 0, v1.z - center.z) + Vector3(v2.x - center.x, 0, v2.z - center.z)).normalized()

		st.set_normal(norm); st.add_vertex(v1); st.add_vertex(v2); st.add_vertex(v3)
		st.set_normal(norm); st.add_vertex(v3); st.add_vertex(v4); st.add_vertex(v1)

	for i in range(1, sides - 1):
		st.set_normal(Vector3.UP)
		st.add_vertex(top_verts[0])
		st.add_vertex(top_verts[i])
		st.add_vertex(top_verts[i + 1])


func _generate_ground_floor(parent: Node) -> void:
	var floor_size = city_radius * 2.5
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_flat_box(Vector3(0, -0.25, 0), Vector3(floor_size, 0.5, floor_size), st)
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.18, 0.22, 0.15)
	_commit_flat_mesh(st, floor_mat, "GroundFloorMesh", parent, true)


func _add_rotated_box(center: Vector3, size: Vector3, angle_y: float, st: SurfaceTool) -> void:
	var t = Transform3D()
	t = t.rotated(Vector3.UP, angle_y)
	t.origin = center

	var h = size / 2.0
	var local_verts = [
		Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z)
	]

	var world_verts = []
	for v in local_verts:
		world_verts.append(t * v)

	_add_box_faces_from_verts(world_verts, st)


func _add_flat_box(center: Vector3, size: Vector3, st: SurfaceTool) -> void:
	_add_rotated_box(center, size, 0.0, st)


func _add_box_faces_from_verts(v: Array, st: SurfaceTool) -> void:
	var quads = [
		[0, 1, 2, 3, Vector3.UP],      # Верх
		[4, 5, 7, 6, Vector3.DOWN],    # Низ
		[6, 7, 1, 0, Vector3.FORWARD], # Вперед
		[3, 2, 5, 4, Vector3.BACK],    # Назад
		[0, 3, 4, 6, Vector3.LEFT],    # Лево
		[1, 7, 5, 2, Vector3.RIGHT]    # Право
	]

	for q in quads:
		var norm = q[4]
		st.set_normal(norm); st.add_vertex(v[q[0]]); st.add_vertex(v[q[1]]); st.add_vertex(v[q[2]])
		st.set_normal(norm); st.add_vertex(v[q[2]]); st.add_vertex(v[q[3]]); st.add_vertex(v[q[0]])


func _commit_flat_mesh(st: SurfaceTool, mat: Material, name_str: String, parent: Node, add_collision: bool = true) -> void:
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

# ==============================================================================
# НАВИГАЦИЯ И КЛЮЧЕВЫЕ СТАНЦИИ
# ==============================================================================
var astar: AStar3D = AStar3D.new()
var key_stations: Dictionary = {} # Хранит станции: "MARKET": Vector3, "GUILD": Vector3 и т.д.

# ==============================================================================
# ПОСТРОЕНИЕ ГРАФА ASTAR3D И КЛЮЧЕВЫХ СТАНЦИЙ
# ==============================================================================
func _build_navigation_graph() -> void:
	astar.clear()
	key_stations.clear()

	if road_nodes_dict.is_empty():
		return

	# 1. Добавляем все клетки дорог как точки в AStar3D
	for grid_pos in road_nodes_dict.keys():
		var point_id = _grid_pos_to_id(grid_pos)
		var world_pos = road_nodes_dict[grid_pos] as Vector3
		astar.add_point(point_id, world_pos)

	# 2. Соединяем соседние клетки (создаем рельсы для поиска путей)
	for grid_pos in road_nodes_dict.keys():
		var current_id = _grid_pos_to_id(grid_pos)

		var neighbors = [
			grid_pos + Vector2i(1, 0),
			grid_pos + Vector2i(-1, 0),
			grid_pos + Vector2i(0, 1),
			grid_pos + Vector2i(0, -1)
		]

		for n_pos in neighbors:
			if road_nodes_dict.has(n_pos):
				var neighbor_id = _grid_pos_to_id(n_pos)
				if not astar.are_points_connected(current_id, neighbor_id):
					astar.connect_points(current_id, neighbor_id)

	# 3. Размечаем Ключевые Станции
	_register_key_stations()
	print("CityGenerator3D: Граф AStar3D построен! Точек: ", astar.get_point_count(), " Станций: ", key_stations.size())


# Преобразование Vector2i координаты сетки в уникальный ID для AStar
func _grid_pos_to_id(grid_pos: Vector2i) -> int:
	return grid_pos.x + grid_pos.y * 10000


# Автоматическая разметка Ключевых Станций в городе
func _register_key_stations() -> void:
	# Станция: Мэрия / Гильдия
	for b in generated_blocks:
		if b.is_town_hall:
			key_stations["GUILD"] = b.world_pos
			break

	# Станция: Рынок (Центр площади PLAZA)
	if not road_nodes_dict.is_empty():
		var center_grid = Vector2i(grid_cols / 2, grid_rows / 2)
		if road_nodes_dict.has(center_grid):
			key_stations["MARKET"] = road_nodes_dict[center_grid]

	# Станции: Ворота города
	for i in range(gate_positions.size()):
		key_stations["GATE_" + str(i + 1)] = gate_positions[i]

	# Станции: Жилые кварталы (берем случайные блоки)
	var residential_count = 0
	for b in generated_blocks:
		if not b.is_town_hall and randf() < 0.2:
			residential_count += 1
			key_stations["HOUSE_" + str(residential_count)] = b.world_pos

# Поиск маршрута между двумя мировыми точками Vector3
func get_route_between_positions(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	if astar.get_point_count() == 0:
		return []

	var start_id = astar.get_closest_point(from_pos)
	var end_id = astar.get_closest_point(to_pos)

	return astar.get_point_path(start_id, end_id)


# Поиск маршрута между Ключевыми Станциями по имени (например, "MARKET" -> "GUILD")
func get_route_between_key_stations(from_key: String, to_key: String) -> Array[Vector3]:
	if not key_stations.has(from_key) or not key_stations.has(to_key):
		print("CityGenerator3D: Станции не найдены: ", from_key, " или ", to_key)
		return []

	return get_route_between_positions(key_stations[from_key], key_stations[to_key])


# Случайный маршрут по улицам города (с авто-проверкой графа)
func get_random_street_route(_point_count: int = 8) -> Array[Vector3]:
	if astar.get_point_count() < 2:
		if not road_nodes_dict.is_empty():
			_build_navigation_graph()
			
		if astar.get_point_count() < 2:
			print("CityGenerator3D: Не удалось построить маршрут, граф пуст!")
			return []

	var all_ids = astar.get_point_ids()
	var start_id = all_ids[randi() % all_ids.size()]
	var end_id = all_ids[randi() % all_ids.size()]

	return astar.get_point_path(start_id, end_id)
