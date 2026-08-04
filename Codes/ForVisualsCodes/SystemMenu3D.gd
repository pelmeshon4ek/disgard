extends Node3D
class_name SystemMenu3D

signal stat_upgrade_requested(stat_name: String)

@export_group("Настройки Позиционирования")
## Дистанция от глаз игрока до меню
@export var distance_from_camera: float = 1.8
## Смещение по высоте относительно глаз
@export var height_offset: float = -0.1

# Ссылки на панели
@onready var left_viewport: SubViewport = $LeftPanel/SubViewport
@onready var left_mesh: MeshInstance3D = $LeftPanel/MeshInstance3D

@onready var center_viewport: SubViewport = $CenterPanel/SubViewport
@onready var center_mesh: MeshInstance3D = $CenterPanel/MeshInstance3D

@onready var right_viewport: SubViewport = $RightPanel/SubViewport
@onready var right_mesh: MeshInstance3D = $RightPanel/MeshInstance3D

# Ссылка на 2D UI внутри левого Viewport
@onready var left_ui: LeftUI = $LeftPanel/SubViewport/LeftUI

var is_open: bool = false
var target_camera: Camera3D
var is_aiming_at_panel: bool = false

func _ready() -> void:
	hide()
	_set_collisions_enabled(false) # 🔥 Выключаем физику меню при запуске игры!
	_setup_materials.call_deferred()
	
	if left_ui:
		if not left_ui.stat_upgrade_requested.is_connected(_on_left_ui_stat_upgrade):
			left_ui.stat_upgrade_requested.connect(_on_left_ui_stat_upgrade)

func _on_left_ui_stat_upgrade(stat_name: String) -> void:
	print("2. Перехвачено в SystemMenu3D: ", stat_name)
	stat_upgrade_requested.emit(stat_name)

func _setup_materials() -> void:
	# 🔥 Включаем обновление 2D-текстуры для полоски опыта и статов!
	if left_viewport: left_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if center_viewport: center_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if right_viewport: right_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	_apply_viewport_material(left_mesh, left_viewport)
	_apply_viewport_material(center_mesh, center_viewport)
	_apply_viewport_material(right_mesh, right_viewport)

func _apply_viewport_material(mesh_inst: MeshInstance3D, viewport: SubViewport) -> void:
	if not mesh_inst or not viewport: return
	
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.albedo_texture = viewport.get_texture()
	mesh_inst.material_override = mat

# --- ОТКРЫТИЕ И ЗАКРЫТИЕ С УПРАВЛЕНИЕМ КОЛЛИЗИЕЙ ---
func open(cam: Camera3D) -> void:
	if not cam: return
	target_camera = cam
	is_open = true
	_snap_to_camera()
	
	_set_collisions_enabled(true) # 🔥 Включаем физику только когда меню открыто!
	
	# Сжимаем меню в крошечную точку
	scale = Vector3(0.001, 0.001, 0.001)
	show()
	
	# Плавно раскрываем с эффектом лёгкой пружины (TRANS_BACK)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
func close() -> void:
	is_open = false
	is_aiming_at_panel = false
	current_hovered_viewport = null
	
	_set_collisions_enabled(false) # 🔥 Выключаем физику, чтобы не блокировать НПС!
	hide()

func toggle(cam: Camera3D) -> void:
	if is_open:
		close()
	else:
		open(cam)

# --- УПРАВЛЕНИЕ ФИЗИЧЕСКИМИ КОЛЛАЙДЕРАМИ ---
func _set_collisions_enabled(enabled: bool) -> void:
	var panels = [$LeftPanel, $CenterPanel, $RightPanel]
	for panel in panels:
		if panel:
			_apply_collision_state_recursive(panel, enabled)

func _apply_collision_state_recursive(node: Node, enabled: bool) -> void:
	if node is CollisionShape3D:
		node.disabled = !enabled
	elif node is CollisionObject3D: # StaticBody3D или Area3D
		node.process_mode = PROCESS_MODE_INHERIT if enabled else PROCESS_MODE_DISABLED
		
	for child in node.get_children():
		_apply_collision_state_recursive(child, enabled)

# Встает перед камерой в момент вызова
func _snap_to_camera() -> void:
	if not target_camera: return
	
	target_camera.force_update_transform()
	var cam_gt = target_camera.global_transform
	
	var forward = -cam_gt.basis.z
	forward.y = 0.0
	
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
		
	global_position = target_camera.global_position + forward * distance_from_camera + Vector3(0, height_offset, 0)
	
	var look_target = target_camera.global_position
	look_target.y = global_position.y
	look_at(look_target, Vector3.UP)
	rotate_object_local(Vector3.UP, PI)

func _process(_delta: float) -> void:
	pass

# --- ПЕРЕДАЧА ДАННЫХ В 2D UI ---
func update_player_stats(data: Dictionary) -> void:
	if left_ui and left_ui.has_method("update_stats_ui"):
		left_ui.update_stats_ui(data)

var current_hovered_viewport: SubViewport
var current_hovered_mouse_2d: Vector2

# --- ПРЯМАЯ ПЕРЕДАЧА СКРОЛЛА В ТУ ПАНЕЛЬ, НА КОТОРУЮ СМОТРИТ ПРИЦЕЛ ---
func handle_scroll_input(button_index: MouseButton) -> void:
	if not is_aiming_at_panel: return
	
	if left_ui and left_ui.has_method("scroll_menu"):
		if button_index == MOUSE_BUTTON_WHEEL_UP:
			left_ui.scroll_menu(true)
		elif button_index == MOUSE_BUTTON_WHEEL_DOWN:
			left_ui.scroll_menu(false)

# --- ОБРАБОТКА ПРИЦЕЛА В 3D ---
func handle_crosshair_aim(hit_collider: Object, hit_position: Vector3, is_click_just_pressed: bool, is_click_released: bool) -> void:
	if not is_open or not hit_collider:
		is_aiming_at_panel = false
		current_hovered_viewport = null
		return
	
	var panel_data = _get_panel_data_by_collider(hit_collider)
	is_aiming_at_panel = not panel_data.is_empty()
	if not is_aiming_at_panel:
		current_hovered_viewport = null
		return
	
	var mesh_inst: MeshInstance3D = panel_data.mesh
	var viewport: SubViewport = panel_data.viewport
	
	if not mesh_inst or not viewport or not (mesh_inst.mesh is QuadMesh): return
	
	current_hovered_viewport = viewport
	
	var cur_mesh_size = mesh_inst.mesh.size
	var local_hit = mesh_inst.global_transform.affine_inverse() * hit_position
	var u = (local_hit.x / cur_mesh_size.x) + 0.5
	var v = 0.5 - (local_hit.y / cur_mesh_size.y)
	
	u = clamp(u, 0.0, 1.0)
	v = clamp(v, 0.0, 1.0)
	
	var vp_size = Vector2(viewport.size)
	current_hovered_mouse_2d = Vector2(u * vp_size.x, v * vp_size.y)
	
	var motion_event = InputEventMouseMotion.new()
	motion_event.position = current_hovered_mouse_2d
	motion_event.global_position = current_hovered_mouse_2d
	viewport.push_input(motion_event)
	
	if is_click_just_pressed:
		_send_mouse_button(viewport, current_hovered_mouse_2d, MOUSE_BUTTON_LEFT, true)
	elif is_click_released:
		_send_mouse_button(viewport, current_hovered_mouse_2d, MOUSE_BUTTON_LEFT, false)

func _send_mouse_button(viewport: SubViewport, pos: Vector2, button_index: MouseButton, pressed: bool) -> void:
	var btn_event = InputEventMouseButton.new()
	btn_event.position = pos
	btn_event.global_position = pos
	btn_event.button_index = button_index
	btn_event.pressed = pressed
	viewport.push_input(btn_event)

func _get_panel_data_by_collider(collider: Object) -> Dictionary:
	if not collider: return {}
	var parent = collider.get_parent()
	if parent == $LeftPanel or collider == $LeftPanel:
		return {"mesh": left_mesh, "viewport": left_viewport}
	elif parent == $CenterPanel or collider == $CenterPanel:
		return {"mesh": center_mesh, "viewport": center_viewport}
	elif parent == $RightPanel or collider == $RightPanel:
		return {"mesh": right_mesh, "viewport": right_viewport}
	return {}
