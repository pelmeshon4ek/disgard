extends Node3D
class_name PC3D

@export var dialogue_resource: Resource
@export var start_title: String = "start"
@export var text_speed: float = 0.03

@export_group("Настройки Позиционирования")
## Дистанция от глаз игрока до меню
@export var distance_from_camera: float = 1.8
## Смещение по высоте относительно глаз
@export var height_offset: float = -0.1

@onready var mainPC = $MainMonitor/SubViewport/MainPC


@export_group("3D Mesh Sizes")
@export var dialogue_mesh_size: Vector2 = Vector2(2.0, 1.2)
@export var prompt_mesh_size: Vector2 = Vector2(0.5, 0.15)

@export_group("3D Позиции (Y, Z)")
## Твои настройки позиции
@export var prompt_position: Vector3 = Vector3(-0.5, 0.8, -1.0)
@export var dialogue_position: Vector3 = Vector3(-1.5, 1.2, 0.0)

@export_group("Размеры Шрифта")
## Твои настройки шрифта
@export var prompt_font_size: int = 65
@export var dialogue_font_size: int = 25

@onready var sub_viewport: SubViewport = get_node_or_null("%SubViewport") if has_node("%SubViewport") else get_node_or_null("SubViewport")
@onready var mesh_instance: MeshInstance3D = get_node_or_null("MeshInstance3D")
@onready var dialogue_text: RichTextLabel = get_node_or_null("%DialogueText")
@onready var btn_option_1: Button = get_node_or_null("%Button1")
@onready var btn_option_2: Button = get_node_or_null("%Button2")

var current_line = null
var is_active: bool = false
var is_typing: bool = false
var text_tween: Tween
var board_tween: Tween

func _ready() -> void:
	hide()
	_setup_material.call_deferred()
	
	if btn_option_1:
		btn_option_1.pressed.connect(_on_btn_1_pressed)
	if btn_option_2:
		btn_option_2.pressed.connect(_on_btn_2_pressed)

func _process(_delta: float) -> void:
	if visible:
		var cam = get_viewport().get_camera_3d()
		if cam:
			var target_pos = cam.global_position
			target_pos.y = global_position.y
			look_at(target_pos, Vector3.UP)
			rotate_object_local(Vector3.UP, PI)

func _setup_material() -> void:
	if not sub_viewport or not mesh_instance: return
	
	if mesh_instance.mesh is QuadMesh:
		mesh_instance.mesh.size = prompt_mesh_size
		
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.albedo_texture = sub_viewport.get_texture()
	mesh_instance.material_override = mat

func _animate_board(target_size: Vector2, target_pos: Vector3) -> void:
	if not mesh_instance or not mesh_instance.mesh is QuadMesh: return
	if board_tween: board_tween.kill()
	
	board_tween = create_tween().set_parallel(true)
	board_tween.tween_property(mesh_instance.mesh, "size", target_size, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	board_tween.tween_property(self, "position", target_pos, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_font_size(size: int) -> void:
	if dialogue_text:
		dialogue_text.add_theme_font_size_override("normal_font_size", size)

func show_prompt(prompt_text: String = "[ E ] Включить") -> void:
	if is_active: return
	show()
	_animate_board(prompt_mesh_size, prompt_position)
	_set_font_size(prompt_font_size)
	
	if btn_option_1: btn_option_1.hide()
	if btn_option_2: btn_option_2.hide()
	if dialogue_text:
		dialogue_text.text = prompt_text
		dialogue_text.visible_characters = -1

func start_dialogue(resource: Resource = null, title: String = "") -> void:
	if resource: dialogue_resource = resource
	if title != "": start_title = title
	if not dialogue_resource: return

	is_active = true
	show()
	_animate_board(dialogue_mesh_size, dialogue_position)
	_set_font_size(dialogue_font_size)
	
	var dm = DialogueManager
	var line = await dm.get_next_dialogue_line(dialogue_resource, start_title)
	_show_line(line)

func _show_line(line) -> void:
	current_line = line
	if not current_line:
		_end_dialogue()
		return
		
	if btn_option_1: btn_option_1.hide()
	if btn_option_2: btn_option_2.hide()
	
	var full_text = current_line.character + ": " + current_line.text if current_line.character != "" else current_line.text
	
	if dialogue_text:
		dialogue_text.text = full_text
		dialogue_text.visible_characters = 0
		
		is_typing = true
		if text_tween: text_tween.kill()
		text_tween = create_tween()
		
		var duration = full_text.length() * text_speed
		text_tween.tween_property(dialogue_text, "visible_characters", full_text.length(), duration)
		text_tween.finished.connect(_on_typing_finished)
	else:
		_on_typing_finished()

func _on_typing_finished() -> void:
	is_typing = false
	
	if current_line and current_line.responses.size() > 0:
		if btn_option_1:
			btn_option_1.text = current_line.responses[0].text
			btn_option_1.show()
		if current_line.responses.size() > 1 and btn_option_2:
			btn_option_2.text = current_line.responses[1].text
			btn_option_2.show()
	else:
		if btn_option_1:
			btn_option_1.text = "Далее..."
			btn_option_1.show()

func _on_btn_1_pressed() -> void:
	if is_typing or not current_line: return
	var dm = DialogueManager
	if current_line.responses.size() > 0:
		var next_line = await dm.get_next_dialogue_line(dialogue_resource, current_line.responses[0].next_id)
		_show_line(next_line)
	else:
		var next_line = await dm.get_next_dialogue_line(dialogue_resource, current_line.next_id)
		_show_line(next_line)

func _on_btn_2_pressed() -> void:
	if is_typing or not current_line: return
	if current_line.responses.size() > 1:
		var dm = DialogueManager
		var next_line = await dm.get_next_dialogue_line(dialogue_resource, current_line.responses[1].next_id)
		_show_line(next_line)

# НАДЕЖНАЯ ПРОВЕРКА КЛИКА КНОПОК ДАЖЕ С КРУПНЫМ ШРИФТОМ
func handle_crosshair_aim(hit_position: Vector3, is_clicking: bool) -> void:
	if not is_active or not visible or not sub_viewport or not mesh_instance or not mesh_instance.mesh is QuadMesh: return
	
	var cur_mesh_size = mesh_instance.mesh.size
	var local_hit = mesh_instance.global_transform.affine_inverse() * hit_position
	var u = (local_hit.x / cur_mesh_size.x) + 0.5
	var v = 0.5 - (local_hit.y / cur_mesh_size.y)
	
	u = clamp(u, 0.0, 1.0)
	v = clamp(v, 0.0, 1.0)
	
	var vp_size = Vector2(sub_viewport.size)
	var mouse_2d = Vector2(u * vp_size.x, v * vp_size.y)
	
	var motion_event = InputEventMouseMotion.new()
	motion_event.position = mouse_2d
	motion_event.global_position = mouse_2d
	sub_viewport.push_input(motion_event)
	
	if is_clicking:
		if btn_option_1 and btn_option_1.visible:
			var rect1 = btn_option_1.get_global_rect()
			if rect1.has_point(mouse_2d):
				_on_btn_1_pressed()
				return
				
		if btn_option_2 and btn_option_2.visible:
			var rect2 = btn_option_2.get_global_rect()
			# Расширяем зону клика вниз на +40px под крупный шрифт
			var expanded_rect2 = Rect2(rect2.position, Vector2(rect2.size.x, rect2.size.y + 40.0))
			if expanded_rect2.has_point(mouse_2d):
				_on_btn_2_pressed()
				return

func _end_dialogue() -> void:
	is_active = false
	is_typing = false
	hide()
