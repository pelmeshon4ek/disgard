extends Node3D
class_name SystemMenu3D

@export_group("Настройки Движения")
## Скорость плавного следования за игроком
@export var follow_speed: float = 6.0
## Дистанция от глаз игрока до центрального меню
@export var distance_from_camera: float = 1.8
## Смещение по высоте относительно глаз
@export var height_offset: float = -0.1

@onready var left_viewport: SubViewport = $LeftPanel/SubViewport
@onready var left_mesh: MeshInstance3D = $LeftPanel/MeshInstance3D

@onready var center_viewport: SubViewport = $CenterPanel/SubViewport
@onready var center_mesh: MeshInstance3D = $CenterPanel/MeshInstance3D

@onready var right_viewport: SubViewport = $RightPanel/SubViewport
@onready var right_mesh: MeshInstance3D = $RightPanel/MeshInstance3D

var is_open: bool = false
var target_camera: Camera3D

func _ready() -> void:
	hide()
	_setup_materials.call_deferred()

func _setup_materials() -> void:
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

func open(cam: Camera3D) -> void:
	if not cam: return
	target_camera = cam
	is_open = true
	show()
	_snap_to_camera()

func close() -> void:
	is_open = false
	hide()

func toggle(cam: Camera3D) -> void:
	if is_open:
		close()
	else:
		open(cam)

func _snap_to_camera() -> void:
	if not target_camera: return
	var cam_transform = target_camera.global_transform
	var forward = -cam_transform.basis.z.normalized()
	
	global_position = target_camera.global_position + forward * distance_from_camera + Vector3(0, height_offset, 0)
	
	var look_target = target_camera.global_position
	look_target.y = global_position.y
	look_at(look_target, Vector3.UP)
	rotate_object_local(Vector3.UP, PI)

func _process(delta: float) -> void:
	if not is_open or not target_camera: return
	
	# Вычисляем идеальную позицию перед камерой
	var cam_transform = target_camera.global_transform
	var forward = -cam_transform.basis.z.normalized()
	var target_pos = target_camera.global_position + forward * distance_from_camera + Vector3(0, height_offset, 0)
	
	# Плавное движение позиции (Lerp)
	global_position = global_position.lerp(target_pos, delta * follow_speed)
	
	# Плавный поворот лицевой стороной к игроку (только по оси Y)
	var look_target = target_camera.global_position
	look_target.y = global_position.y
	
	if global_position.distance_squared_to(look_target) > 0.001:
		var target_basis = Transform3D().looking_at(look_target - global_position, Vector3.UP).basis.rotated(Vector3.UP, PI)
		global_transform.basis = global_transform.basis.slerp(target_basis, delta * follow_speed)
		
		## Вызывается каждый кадр из player.gd, когда меню открыто
func handle_crosshair_aim(hit_collider: Object, hit_position: Vector3, is_click_just_pressed: bool, is_click_released: bool) -> void:
	if not is_open or not hit_collider: return
	
	# Определяем, на какую из 3-х панелей указывает прицел
	var panel_data = _get_panel_data_by_collider(hit_collider)
	if panel_data.is_empty(): return
	
	var mesh_inst: MeshInstance3D = panel_data.mesh
	var viewport: SubViewport = panel_data.viewport
	
	if not mesh_inst or not viewport or not (mesh_inst.mesh is QuadMesh): return
	
	# 1. Считаем UV-координаты попадания (от 0.0 до 1.0)
	var cur_mesh_size = mesh_inst.mesh.size
	var local_hit = mesh_inst.global_transform.affine_inverse() * hit_position
	var u = (local_hit.x / cur_mesh_size.x) + 0.5
	var v = 0.5 - (local_hit.y / cur_mesh_size.y)
	
	u = clamp(u, 0.0, 1.0)
	v = clamp(v, 0.0, 1.0)
	
	# 2. Переводим UV в 2D-пиксели SubViewport'а
	var vp_size = Vector2(viewport.size)
	var mouse_2d = Vector2(u * vp_size.x, v * vp_size.y)
	
	# 3. Передаем движение "мыши" (чтобы работали ховеры, подсветка кнопок и подсказки)
	var motion_event = InputEventMouseMotion.new()
	motion_event.position = mouse_2d
	motion_event.global_position = mouse_2d
	viewport.push_input(motion_event)
	
	# 4. Передаем настоящие клики ЛКМ
	if is_click_just_pressed:
		_send_mouse_button(viewport, mouse_2d, MOUSE_BUTTON_LEFT, true)
	elif is_click_released:
		_send_mouse_button(viewport, mouse_2d, MOUSE_BUTTON_LEFT, false)

func _send_mouse_button(viewport: SubViewport, pos: Vector2, button_index: MouseButton, pressed: bool) -> void:
	var btn_event = InputEventMouseButton.new()
	btn_event.position = pos
	btn_event.global_position = pos
	btn_event.button_index = button_index
	btn_event.pressed = pressed
	viewport.push_input(btn_event)

func _get_panel_data_by_collider(collider: Object) -> Dictionary:
	var parent = collider.get_parent()
	if parent == $LeftPanel:
		return {"mesh": left_mesh, "viewport": left_viewport}
	elif parent == $CenterPanel:
		return {"mesh": center_mesh, "viewport": center_viewport}
	elif parent == $RightPanel:
		return {"mesh": right_mesh, "viewport": right_viewport}
	return {}
