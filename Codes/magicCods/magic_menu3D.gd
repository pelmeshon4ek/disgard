@tool
extends Node3D
class_name MagicMenu

signal menu_closed

# Перечисление доступных режимов
enum SchoolMode { DIGITAL_GLITCH, ANCIENT_GESTURES, BASIC_MAGIC, ALL_PANELS }

# --- РЕЖИМЫ И ИНСПЕКТОР ---
@export_group("Выбор Активной Школы")
## Выберите активную школу магии (остальные автоматически скроются)
@export var active_school: SchoolMode = SchoolMode.DIGITAL_GLITCH:
	set(value):
		active_school = value
		_apply_school_mode()

@export_group("Позиционирование: Digital Glitch")
@export var digital_distance: float = 1.8
@export var digital_offset_x: float = -0.75
@export var digital_offset_y: float = -0.1
@export var digital_scale: float = 0.85

@export_group("Позиционирование: Ancient Gestures")
@export var ancient_distance: float = 1.8
@export var ancient_offset_x: float = 0.0
@export var ancient_offset_y: float = -0.1
@export var ancient_scale: float = 1.00

@export_group("Позиционирование: Basic Magic")
@export var basic_distance: float = 1.8
@export var basic_offset_x: float = 0.75
@export var basic_offset_y: float = -0.1
@export var basic_scale: float = 0.85

@export_group("Анимация")
@export var open_speed: float = 0.22

# --- Ветки школ магии ---
@onready var digital_glitch: Node3D = $DigitalGlitch
@onready var ancient_gestures: Node3D = $AncientGestures
@onready var basic_magic: Node3D = $BasicMagic

# --- DigitalGlitch ---
@onready var glitch_viewport: SubViewport = get_node_or_null("DigitalGlitch/SubViewport")
@onready var glitch_mesh: MeshInstance3D = get_node_or_null("DigitalGlitch/MagicMenu3D")
@onready var glitch_console_label: Label = find_child("GlitchConsoleLabel", true, false) as Label

# --- AncientGestures ---
@onready var ancient_viewport: SubViewport = get_node_or_null("AncientGestures/SubViewport")
@onready var ancient_mesh: MeshInstance3D = get_node_or_null("AncientGestures/AncientGestures3D")

# --- BasicMagic ---
@onready var basic_viewport: SubViewport = get_node_or_null("BasicMagic/SubViewport")
@onready var basic_mesh: MeshInstance3D = get_node_or_null("BasicMagic/BasicMagic3D")

var is_open: bool = false
var is_aiming_at_panel: bool = false
var target_camera: Camera3D
var current_hovered_viewport: SubViewport
var current_hovered_mouse_2d: Vector2

var scale_tween: Tween
var _default_scale: Vector3 = Vector3.ONE

func _ready() -> void:
	_default_scale = scale
	_set_collisions_enabled(false)
	
	if not Engine.is_editor_hint():
		hide()
		_setup_materials.call_deferred()
		
	_apply_school_mode()

# --- ПРИМЕНЕНИЕ РЕЖИМА ВИДИМОСТИ ПАНЕЛЕЙ ---
func _apply_school_mode() -> void:
	if not is_node_ready(): return
	
	match active_school:
		SchoolMode.DIGITAL_GLITCH:
			if digital_glitch: digital_glitch.show()
			if ancient_gestures: ancient_gestures.hide()
			if basic_magic: basic_magic.hide()
		SchoolMode.ANCIENT_GESTURES:
			if digital_glitch: digital_glitch.hide()
			if ancient_gestures: ancient_gestures.show()
			if basic_magic: basic_magic.hide()
		SchoolMode.BASIC_MAGIC:
			if digital_glitch: digital_glitch.hide()
			if ancient_gestures: ancient_gestures.hide()
			if basic_magic: basic_magic.show()
		SchoolMode.ALL_PANELS:
			if digital_glitch: digital_glitch.show()
			if ancient_gestures: ancient_gestures.show()
			if basic_magic: basic_magic.show()

	if is_open and target_camera:
		_snap_to_camera()

# --- ПОЛУЧЕНИЕ НАСТРОЕК ТЕКУЩЕЙ АКТИВНОЙ ПАНЕЛИ ---
func _get_active_settings() -> Dictionary:
	match active_school:
		SchoolMode.DIGITAL_GLITCH:
			return {"dist": digital_distance, "x": digital_offset_x, "y": digital_offset_y, "scale": digital_scale}
		SchoolMode.ANCIENT_GESTURES:
			return {"dist": ancient_distance, "x": ancient_offset_x, "y": ancient_offset_y, "scale": ancient_scale}
		SchoolMode.BASIC_MAGIC:
			return {"dist": basic_distance, "x": basic_offset_x, "y": basic_offset_y, "scale": basic_scale}
		SchoolMode.ALL_PANELS:
			return {"dist": digital_distance, "x": 0.0, "y": digital_offset_y, "scale": digital_scale}
	return {"dist": 1.8, "x": 0.0, "y": -0.1, "scale": 1.0}

# --- МАТЕРИАЛЫ ПРОЕКЦИИ ---
func _setup_materials() -> void:
	# 🔥 Принудительно включаем перерисовку текста в 3D!
	if glitch_viewport: glitch_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if ancient_viewport: ancient_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if basic_viewport: basic_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	_apply_viewport_material(glitch_mesh, glitch_viewport)
	_apply_viewport_material(ancient_mesh, ancient_viewport)
	_apply_viewport_material(basic_mesh, basic_viewport)

func _apply_viewport_material(mesh_node: MeshInstance3D, viewport_node: SubViewport) -> void:
	if not mesh_node or not viewport_node: return
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = viewport_node.get_texture()
	mesh_node.material_override = mat

# --- ОТКРЫТИЕ И ЗАКРЫТИЕ ---
func open(cam: Camera3D = null) -> void:
	if cam: target_camera = cam
	is_open = true
	
	_apply_school_mode()
	_snap_to_camera()
	_set_collisions_enabled(true)
	
	var settings = _get_active_settings()
	var cur_scale = settings.get("scale", 1.0)
	
	scale = _default_scale * cur_scale * 0.001
	show()
	
	if scale_tween: scale_tween.kill()
	scale_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "scale", _default_scale * cur_scale, open_speed)

func close() -> void:
	is_open = false
	is_aiming_at_panel = false
	current_hovered_viewport = null
	_set_collisions_enabled(false)
	
	var settings = _get_active_settings()
	var cur_scale = settings.get("scale", 1.0)
	
	if scale_tween: scale_tween.kill()
	scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	scale_tween.tween_property(self, "scale", _default_scale * cur_scale * 0.001, open_speed)
	
	# 🟢 Подключаем одноразовый сигнал (CONNECT_ONE_SHOT), чтобы меню гарантированно пряталось!
	scale_tween.finished.connect(hide, CONNECT_ONE_SHOT)
	
	menu_closed.emit()

func toggle(cam: Camera3D = null) -> void:
	if is_open:
		close()
	else:
		open(cam)

# --- МЕТОД ДЛЯ ПЕРЕКЛЮЧЕНИЯ РЕЖИМА ИЗ КОДА (ИГРОКА) ---
func set_school_mode(mode: SchoolMode) -> void:
	active_school = mode

# --- УПРАВЛЕНИЕ КОЛЛИЗИЯМИ ---
func _set_collisions_enabled(enabled: bool) -> void:
	_apply_collision_state_recursive(self, enabled)

func _apply_collision_state_recursive(node: Node, enabled: bool) -> void:
	if node is CollisionShape3D:
		node.disabled = !enabled
	elif node is CollisionObject3D:
		node.process_mode = PROCESS_MODE_INHERIT if enabled else PROCESS_MODE_DISABLED
		
	for child in node.get_children():
		_apply_collision_state_recursive(child, enabled)

# --- ПРИВЯЗКА К КАМЕРЕ С УЧЕТОМ НАСТРОЕК ТЕКУЩЕЙ ПАНЕЛИ ---
func _snap_to_camera() -> void:
	if not target_camera: return
	target_camera.force_update_transform()
	var cam_gt = target_camera.global_transform
	
	var settings = _get_active_settings()
	var dist = settings.get("dist", 1.8)
	var off_x = settings.get("x", 0.0)
	var off_y = settings.get("y", -0.1)
	
	var forward = -cam_gt.basis.z
	forward.y = 0.0
	var right = cam_gt.basis.x
	right.y = 0.0
	
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
		right = Vector3.RIGHT
	else:
		forward = forward.normalized()
		right = right.normalized()
		
	global_position = target_camera.global_position \
		+ (forward * dist) \
		+ (right * off_x) \
		+ Vector3(0, off_y, 0)
	
	var look_target = target_camera.global_position
	look_target.y = global_position.y
	look_at(look_target, Vector3.UP)
	rotate_object_local(Vector3.UP, PI)

# --- ОБНОВЛЕНИЕ ТЕКСТА ВВОДА ---
func update_console_text(code_string: String) -> void:
	if not glitch_console_label:
		glitch_console_label = find_child("GlitchConsoleLabel", true, false) as Label
		
	if glitch_console_label:
		glitch_console_label.text = "ВВОД: " + code_string + "_"

# --- ПЕРЕДАЧА СКРОЛЛА ---
func handle_scroll_input(button_index: MouseButton) -> void:
	if not is_aiming_at_panel or not current_hovered_viewport: return
	
	var scroll_up = (button_index == MOUSE_BUTTON_WHEEL_UP)
	var scroll_down = (button_index == MOUSE_BUTTON_WHEEL_DOWN)
	
	if scroll_up or scroll_down:
		var btn_event = InputEventMouseButton.new()
		btn_event.button_index = button_index
		btn_event.pressed = true
		btn_event.position = current_hovered_mouse_2d
		btn_event.global_position = current_hovered_mouse_2d
		current_hovered_viewport.push_input(btn_event)

# --- УНИВЕРСАЛЬНАЯ ОБРАБОТКА ПРИЦЕЛА RAYCAST3D ПО ВСЕМ ПАНЕЛЯМ ---
func handle_ancient_gestures_aim(hit_collider: Object, hit_position: Vector3, is_click_just_pressed: bool, is_click_released: bool) -> void:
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

# ДЕТЕКТОР ВСЕХ ПАНЕЛЕЙ
func _get_panel_data_by_collider(collider: Object) -> Dictionary:
	if not collider: return {}
	var parent = collider.get_parent()
	
	if parent == ancient_gestures or collider == ancient_gestures or collider.name.contains("AncientGestures") or parent.name.contains("AncientGestures"):
		return {"mesh": ancient_mesh, "viewport": ancient_viewport}
	elif parent == digital_glitch or collider == digital_glitch or collider.name.contains("DigitalGlitch") or parent.name.contains("DigitalGlitch"):
		return {"mesh": glitch_mesh, "viewport": glitch_viewport}
	elif parent == basic_magic or collider == basic_magic or collider.name.contains("BasicMagic") or parent.name.contains("BasicMagic"):
		return {"mesh": basic_mesh, "viewport": basic_viewport}
		
	return {}
