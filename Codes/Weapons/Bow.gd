extends Weapon
class_name Bow

@export var min_arrow_speed: float = 18.0
@export var max_arrow_speed: float = 45.0
@export var max_charge_time: float = 0.8

@export var arrow_scene: PackedScene # В инспекторе можно перетащить Arrow.tscn

# Узлы прицела, линии, стрелы и ТЕТИВЫ
var _trajectory_line: MeshInstance3D
var _immediate_mesh: ImmediateMesh
var _target_marker: MeshInstance3D
var _target_marker_mat: StandardMaterial3D

var _visual_arrow: MeshInstance3D
var _bowstring_mesh: ImmediateMesh
var _bowstring_instance: MeshInstance3D

var nock_offset_z: float = 0.0 # Смещение центра тетивы назад
var current_ratio: float = 0.0 # Коэффициент натяжения (0.0 .. 1.0)

func _ready() -> void:
	super._ready()
	_setup_trajectory_ui()
	_setup_visual_arrow()
	_setup_bowstring()
	
	default_pos = position
	default_quat = quaternion

# 🧵 1. Создаем узел отрисовки тетивы
func _setup_bowstring() -> void:
	_bowstring_mesh = ImmediateMesh.new()
	_bowstring_instance = MeshInstance3D.new()
	_bowstring_instance.mesh = _bowstring_mesh
	
	var string_mat = StandardMaterial3D.new()
	string_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	string_mat.albedo_color = Color(0.95, 0.95, 1.0) # Бело-серебристая нить
	_bowstring_instance.material_override = string_mat
	add_child(_bowstring_instance)

# 🏹 2. Создаем визуальную стрелу в руках
func _setup_visual_arrow() -> void:
	_visual_arrow = MeshInstance3D.new()
	_visual_arrow.name = "VisualArrowHolder"
	
	Arrow._build_procedural_3part_arrow(_visual_arrow)
	
	var temp_arrow = Arrow.new()
	temp_arrow._apply_3part_materials(_visual_arrow)
	temp_arrow.queue_free()
	
	_visual_arrow.visible = false
	add_child(_visual_arrow)

# 🎨 3. Создаем неоновый прицел и шарик
func _setup_trajectory_ui() -> void:
	_immediate_mesh = ImmediateMesh.new()
	_trajectory_line = MeshInstance3D.new()
	_trajectory_line.mesh = _immediate_mesh
	
	var line_mat = StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color = Color(0.0, 0.9, 1.0, 0.85)
	_trajectory_line.material_override = line_mat
	_trajectory_line.top_level = true
	_trajectory_line.visible = false
	add_child(_trajectory_line)

	_target_marker = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	_target_marker.mesh = sphere
	
	_target_marker_mat = StandardMaterial3D.new()
	_target_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_marker_mat.albedo_color = Color(0.0, 0.9, 1.0, 0.9)
	_target_marker.material_override = _target_marker_mat
	_target_marker.top_level = true
	_target_marker.visible = false
	add_child(_target_marker)

func _process(delta: float) -> void:
	if is_charging:
		charge_time += delta
		current_ratio = clamp(charge_time / max_charge_time, 0.0, 1.0)
		
		# Смещение тетивы назад
		nock_offset_z = 0.28 * current_ratio
		
		# 🏹 1. СГИБАНИЕ И ДЕФОРМАЦИЯ ЛУКА (Как на рисунке из Paint!)
		# Плечи лука сжимаются по Y и уплощаются по Z
		scale.y = lerp(1.0, 0.91, current_ratio)
		scale.z = lerp(1.0, 0.82, current_ratio)
		
		# 🏹 2. Вибрация и отдача при сильном натяжении
		var charge_offset = Vector3(0.01, -0.02 * current_ratio, 0.05 * current_ratio)
		position = default_pos + charge_offset + Vector3(
			randf_range(-0.001, 0.001) * current_ratio,
			randf_range(-0.001, 0.001) * current_ratio,
			randf_range(-0.001, 0.001) * current_ratio
		)
		
		_update_advanced_trajectory(current_ratio)
	else:
		current_ratio = 0.0
	
	# Отрисовка тетивы и синхронизация стрелы в кадре
	_draw_dynamic_bowstring()

# 🧵 ТОЧНАЯ ОТРИСОВКА ТЕТИВЫ ВНУТРИ ВЫЕМОК ДЕРЕВА
func _draw_dynamic_bowstring() -> void:
	if not _bowstring_mesh: return
	
	var top_tip = Vector3(0.0, 0.38, 0.0)
	var bottom_tip = Vector3(0.0, -0.38, 0.0)
	
	# 📍 1. Считываем маркеры из сцены (если ты их поставил)
	if has_node("TopTip"):
		top_tip = get_node("TopTip").position
	if has_node("BottomTip"):
		bottom_tip = get_node("BottomTip").position
	else:
		# 📍 2. Авто-расчет: утапливаем концы на 87% высоты внутрь дерева + берем глубину Z
		var aabb = _get_combined_aabb(self)
		if aabb.size.y > 0.1:
			var depth_z = aabb.get_center().z
			top_tip = Vector3(0.0, aabb.position.y + aabb.size.y * 0.87, depth_z)
			bottom_tip = Vector3(0.0, aabb.position.y + aabb.size.y * 0.13, depth_z)
			
	# При сгибании лука рога слегка подаются назад
	if is_charging:
		top_tip.z += 0.03 * current_ratio
		bottom_tip.z += 0.03 * current_ratio
			
	# Центр между рогами лука (рукоятка)
	var rest_center = (top_tip + bottom_tip) * 0.5
	
	# Точка натяжения тетивы (уголок)
	var nock_pos = rest_center + Vector3(0.0, 0.0, nock_offset_z)
	
	# 🎯 СТРЕЛА ЛЕЖИТ РОВНО В УГОЛКЕ ТЕТИВЫ
	if _visual_arrow and _visual_arrow.visible:
		_visual_arrow.position = nock_pos - Vector3(0.0, 0.0, 0.32)
		_visual_arrow.rotation_degrees = Vector3.ZERO
		
	_bowstring_mesh.clear_surfaces()
	_bowstring_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	
	# Верхний рог -> Натянутый уголок тетивы
	_bowstring_mesh.surface_add_vertex(top_tip)
	_bowstring_mesh.surface_add_vertex(nock_pos)
	
	# Натянутый уголок тетивы -> Нижний рог
	_bowstring_mesh.surface_add_vertex(nock_pos)
	_bowstring_mesh.surface_add_vertex(bottom_tip)
	
	_bowstring_mesh.surface_end()

# 🎬 СТАРТ ЗАРЯДКИ
func start_charging() -> void:
	if is_swinging or is_charging: return
	is_charging = true
	charge_time = 0.0
	
	if _trajectory_line: _trajectory_line.visible = true
	if _target_marker: _target_marker.visible = true
	if _visual_arrow: _visual_arrow.visible = true

# 💥 ВЫСТРЕЛ
func release_attack(target_point: Vector3 = Vector3.ZERO, has_target: bool = false, distance: float = 0.0, attack_type: String = "auto") -> void:
	if not is_charging: return
	is_charging = false
	
	if _trajectory_line: _trajectory_line.visible = false
	if _target_marker: _target_marker.visible = false
	if _visual_arrow: _visual_arrow.visible = false
	
	var ratio = clamp(charge_time / max_charge_time, 0.15, 1.0)
	var current_speed = lerp(min_arrow_speed, max_arrow_speed, ratio)
	var current_dmg = damage * (0.5 + ratio * 1.0)
	
	# Выстрел реальной стрелы
	_shoot_arrow_from_bow(current_speed, current_dmg)
	
	# ⚡ ПРУЖИНЯЩИЙ ЩЕЛЧОК ТЕТИВЫ И ВОЗВРАТ ЛУКА (Tween Elastic)
	var tw_string = create_tween()
	tw_string.tween_property(self, "nock_offset_z", -0.06, 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_string.tween_property(self, "nock_offset_z", 0.0, 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	# Пружинящий возврат формы лука (Scale обратно в 1.0)
	var tw_scale = create_tween().set_parallel(true)
	tw_scale.tween_property(self, "scale:y", 1.0, 0.20).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw_scale.tween_property(self, "scale:z", 1.0, 0.20).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	# Отдача камеры и позиционирование
	is_swinging = true
	_trigger_camera_impulse(Vector3(-2.0 * ratio, 0.0, 2.0 * ratio), 0.1)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(self, "position", default_pos + Vector3(0, 0, -0.12 * ratio), 0.05)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	
	_return_to_idle(0.25)

func _shoot_arrow_from_bow(speed_val: float, dmg_val: float) -> void:
	var arrow_inst: Arrow = null
	if arrow_scene:
		arrow_inst = arrow_scene.instantiate() as Arrow
	else:
		arrow_inst = Arrow.new()
		
	if not arrow_inst: return
	
	get_tree().root.add_child(arrow_inst)
	
	var cam = get_viewport().get_camera_3d()
	var forward = -cam.global_transform.basis.z.normalized() if cam else -global_transform.basis.z.normalized()
	
	var spawn_pos = global_position
	var launch_vel = forward * speed_val
	
	arrow_inst.launch(spawn_pos, launch_vel, dmg_val)

# 📐 ДУГА И ШАРИК С ПРИЗЕМЛЕНИЕМ НА ЗЕМЛЮ
func _update_advanced_trajectory(ratio: float) -> void:
	if not _immediate_mesh or not _target_marker: return
	
	_immediate_mesh.clear_surfaces()
	_immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	
	var cam = get_viewport().get_camera_3d()
	if not cam: return
	
	var space_state = get_world_3d().direct_space_state
	var player_pos = cam.global_position
	
	var floor_query = PhysicsRayQueryParameters3D.create(player_pos, player_pos + Vector3(0, -10.0, 0))
	floor_query.collision_mask = 1
	if cam.owner and cam.owner.has_method("get_rid"):
		floor_query.exclude = [cam.owner.get_rid()]
	var floor_res = space_state.intersect_ray(floor_query)
	
	var floor_y: float = player_pos.y - 1.6
	if floor_res:
		floor_y = floor_res.position.y

	var forward = -cam.global_transform.basis.z.normalized()
	var speed_val = lerp(min_arrow_speed, max_arrow_speed, ratio)
	
	var pos = global_position
	var vel = forward * speed_val
	var gravity_val = Vector3(0, -9.8, 0)
	var time_step = 0.035
	
	var final_marker_pos = pos
	var hit_enemy = false
	
	for i in range(200):
		var next_pos = pos + vel * time_step + 0.5 * gravity_val * (time_step * time_step)
		vel += gravity_val * time_step
		
		var query = PhysicsRayQueryParameters3D.create(pos, next_pos)
		query.collision_mask = 1 | 2
		if cam.owner and cam.owner.has_method("get_rid"):
			query.exclude = [cam.owner.get_rid()]
			
		var result = space_state.intersect_ray(query)
		
		if result:
			_immediate_mesh.surface_add_vertex(pos)
			_immediate_mesh.surface_add_vertex(result.position)
			final_marker_pos = result.position
			
			var collider = result.collider
			if collider and (collider.is_in_group("enemy") or (collider.get_parent() and collider.get_parent().is_in_group("enemy"))):
				hit_enemy = true
			break
			
		if vel.y < 0.0 and next_pos.y <= floor_y:
			var t = (floor_y - pos.y) / (next_pos.y - pos.y) if (next_pos.y != pos.y) else 0.0
			var ground_pos = pos.lerp(next_pos, clamp(t, 0.0, 1.0))
			ground_pos.y = floor_y
			
			_immediate_mesh.surface_add_vertex(pos)
			_immediate_mesh.surface_add_vertex(ground_pos)
			final_marker_pos = ground_pos
			break
		else:
			_immediate_mesh.surface_add_vertex(pos)
			_immediate_mesh.surface_add_vertex(next_pos)
			pos = next_pos
			final_marker_pos = pos

	_immediate_mesh.surface_end()
	
	_target_marker.visible = true
	_target_marker.global_position = final_marker_pos
	
	if hit_enemy:
		_target_marker_mat.albedo_color = Color(1.0, 0.1, 0.1, 0.95)
	else:
		_target_marker_mat.albedo_color = Color(0.0, 0.9, 1.0, 0.90)

func _get_combined_aabb(node: Node3D) -> AABB:
	var total_aabb = AABB()
	var first = true
	var _scan = func(n: Node, rec_call: Callable) -> void:
		if n is VisualInstance3D and n.visible and n != _bowstring_instance and n != _visual_arrow:
			var mesh_aabb = n.get_aabb()
			var xform = node.global_transform.affine_inverse() * n.global_transform
			var transformed_aabb = xform * mesh_aabb
			if first:
				total_aabb = transformed_aabb
				first = false
			else:
				total_aabb = total_aabb.merge(transformed_aabb)
		for child in n.get_children():
			rec_call.call(child, rec_call)
	_scan.call(node, _scan)
	return total_aabb
