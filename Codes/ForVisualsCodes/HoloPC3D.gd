extends Node3D
class_name HoloPC3D

signal pc_closed

@export_group("Диалоги и Файлы")
## Перетащите сюда ваш файл диалога (например, PC.dialogue.dialogue)
@export var dialogue_resource: Resource
@export var start_title: String = "start"
@export var text_speed: float = 0.03

@export_group("Дистанция и Автоматика")
## Автоматически открывать ПК при входе игрока в InteractionArea
@export var auto_open_on_enter: bool = true
## Время задержки (в секундах) перед закрытием, когда игрок отошел от ПК
@export var auto_close_delay: float = 1.5

# Безопасный автоматический поиск узлов по всей сцене (не ломается при изменении дерева)
@onready var sub_viewport: SubViewport = find_child("SubViewport", true, false) as SubViewport
@onready var mesh_instance: MeshInstance3D = find_child("MeshInstance3D", true, false) as MeshInstance3D
@onready var rich_text_label: RichTextLabel = find_child("RichTextLabel", true, false) as RichTextLabel
@onready var btn_option_1: Button = find_child("Button1", true, false) as Button
@onready var btn_option_2: Button = find_child("Button2", true, false) as Button
@onready var interaction_area: Area3D = find_child("InteractionArea", true, false) as Area3D

var current_line = null
var is_pc_active: bool = false
var is_typing: bool = false
var is_player_inside: bool = false
var _close_token: int = 0

var text_tween: Tween
var scale_tween: Tween

# Вставляем в HoloPC3D.gd
func _process(_delta: float) -> void:
	if is_pc_active and visible:
		var cam = get_viewport().get_camera_3d()
		if cam:
			var target_pos = cam.global_position
			target_pos.y = global_position.y # Поворачиваем только по оси Y (Billboard Y)
			look_at(target_pos, Vector3.UP)
			rotate_object_local(Vector3.UP, PI) # Разворачиваем лицевой стороной к игроку

func _setup_hologram_material() -> void:
	if not sub_viewport or not mesh_instance: return
	
	var vp_tex = sub_viewport.get_texture()
	
	# Ищем материал и в Override, и в материале самого меша (Surface 0)
	var mat = mesh_instance.material_override
	if not mat and mesh_instance.mesh:
		mat = mesh_instance.mesh.surface_get_material(0)
	
	# Если мы нашли твой красивый ShaderMaterial с синими полосками
	if mat is ShaderMaterial:
		mesh_instance.material_override = mat
		# Передаем текстуру в шейдер (проверяем два самых частых названия параметров)
		mat.set_shader_parameter("gui_texture", vp_tex)
		mat.set_shader_parameter("albedo_texture", vp_tex)
	else:
		# Резервный вариант, если шейдера нет
		var new_mat = StandardMaterial3D.new()
		new_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		new_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		new_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		new_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		new_mat.albedo_texture = vp_tex
		mesh_instance.material_override = new_mat
		
func _connect_signals() -> void:
	if btn_option_1: btn_option_1.pressed.connect(func(): _on_response_selected(0))
	if btn_option_2: btn_option_2.pressed.connect(func(): _on_response_selected(1))

# --- ЛОГИКА ВХОДА И ВЫХОДА ИЗ ЗОНЫ AREA3D ---

func _on_body_entered(body: Node3D) -> void:
	# Проверяем, что вошел именно Игрок (по имени или группе "player")
	if body.is_in_group("player") or body.name.to_lower().contains("player"):
		is_player_inside = true
		_close_token += 1 # Отменяем запланированное закрытие, если игрок вернулся

		if not is_pc_active and auto_open_on_enter:
			open_pc()

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") or body.name.to_lower().contains("player"):
		is_player_inside = false
		var current_token = _close_token

		# Задержка перед закрытием (ПК немного "висит" после ухода)
		await get_tree().create_timer(auto_close_delay).timeout

		# Закрываем, только если игрок так и не вернулся назад за время задержки
		if current_token == _close_token and not is_player_inside and is_pc_active:
			close_pc()

# --- УПРАВЛЕНИЕ ОКНОМ И АНИМАЦИЕЙ ---

func open_pc(title: String = "") -> void:
	if not dialogue_resource:
		push_error("ОШИБКА: К ПК не прикреплен диалоговый файл dialogue_resource!")
		return

	var entry_title = title if title != "" else start_title
	is_pc_active = true
	show()
	_animate_open(true)

	var line = await DialogueManager.get_next_dialogue_line(dialogue_resource, entry_title)
	_show_line(line)

func close_pc() -> void:
	is_pc_active = false
	_animate_open(false)
	pc_closed.emit()

@onready var projection_beam: MeshInstance3D = find_child("ProjectionBeam", true, false) as MeshInstance3D
@onready var particles: GPUParticles3D = find_child("GPUParticles3D", true, false) as GPUParticles3D

var _beam_original_scale: Vector3 = Vector3.ONE

var beam_editor_scale: Vector3 = Vector3.ONE

func _ready() -> void:
	if not sub_viewport: push_error("HoloPC3D: Не найден узел SubViewport!")
	if not mesh_instance: push_error("HoloPC3D: Не найден узел MeshInstance3D!")

	# 💾 СОХРАНЯЕМ ТВОЙ СПЛЮСНУТЫЙ SCALE (с Z = 0.002 и X = 0.2)!
	if projection_beam:
		beam_editor_scale = projection_beam.scale
		projection_beam.scale = beam_editor_scale * 0.001 # Сворачиваем в 0 при старте

	_setup_hologram_material.call_deferred()
	_connect_signals()

	if interaction_area:
		interaction_area.body_entered.connect(_on_body_entered)
		interaction_area.body_exited.connect(_on_body_exited)

	if mesh_instance:
		mesh_instance.scale = Vector3(0.001, 0.001, 0.001)
	hide()

func _animate_open(open: bool) -> void:
	if not mesh_instance: return
	if scale_tween: scale_tween.kill()

	scale_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var screen_target = Vector3.ONE if open else Vector3(0.001, 0.001, 0.001)
	# 🎯 Раскрываем луч СТРОГО до твоих настроек из инспектора!
	var beam_target = beam_editor_scale if open else (beam_editor_scale * 0.001)

	scale_tween.tween_property(mesh_instance, "scale", screen_target, 0.25)

	if projection_beam:
		scale_tween.tween_property(projection_beam, "scale", beam_target, 0.25)

	if particles:
		particles.emitting = open

	if not open:
		scale_tween.finished.connect(hide)

# --- ОТОБРАЖЕНИЕ ДИАЛОГА И ДИНАМИЧЕСКИХ КНОПОК ---

func _show_line(line) -> void:
	current_line = line

	if not current_line:
		close_pc()
		return

	if btn_option_1: btn_option_1.hide()
	if btn_option_2: btn_option_2.hide()

	var display_text = current_line.text
	if current_line.character != "":
		display_text = current_line.character + ": " + display_text

	if rich_text_label:
		rich_text_label.text = display_text
		rich_text_label.visible_characters = 0

		is_typing = true
		if text_tween: text_tween.kill()
		text_tween = create_tween()

		var duration = display_text.length() * text_speed
		text_tween.tween_property(rich_text_label, "visible_characters", display_text.length(), duration)
		text_tween.finished.connect(_on_typing_finished)
	else:
		_on_typing_finished()

func _on_typing_finished() -> void:
	is_typing = false
	if not current_line: return

	var responses = current_line.responses
	if responses.size() > 0 and btn_option_1:
		btn_option_1.text = responses[0].text
		btn_option_1.show()
	if responses.size() > 1 and btn_option_2:
		btn_option_2.text = responses[1].text
		btn_option_2.show()

	if responses.size() == 0 and current_line.next_id != "" and btn_option_1:
		btn_option_1.text = "Далее..."
		btn_option_1.show()

func _on_response_selected(index: int) -> void:
	if is_typing or not current_line: return

	var responses = current_line.responses
	var next_id = ""

	if responses.size() > index:
		next_id = responses[index].next_id
	elif responses.size() == 0:
		next_id = current_line.next_id

	if next_id != "":
		var next_line = await DialogueManager.get_next_dialogue_line(dialogue_resource, next_id)
		_show_line(next_line)
	else:
		close_pc()

# --- 3D-ПРИЦЕЛИВАНИЕ И КЛИКИ МЫШИ (RAYCAST ИГРОКА) ---

func handle_raycast_interaction(hit_position: Vector3, is_clicking: bool) -> void:
	# 🛡 ЗАЩИТА ОТ ОШИБКИ: Если ПК не активен или масштаб близковат к 0 — не считаем клик
	if not is_pc_active or not mesh_instance or mesh_instance.scale.length_squared() < 0.001: 
		return
	if not mesh_instance.mesh is QuadMesh: 
		return

	var mesh_size = (mesh_instance.mesh as QuadMesh).size
	var local_hit = mesh_instance.global_transform.affine_inverse() * hit_position
	
	var u = (local_hit.x / mesh_size.x) + 0.5
	var v = 0.5 - (local_hit.y / mesh_size.y)
	
	u = clamp(u, 0.0, 1.0)
	v = clamp(v, 0.0, 1.0)
	
	if sub_viewport:
		var vp_size = Vector2(sub_viewport.size)
		var mouse_2d = Vector2(u * vp_size.x, v * vp_size.y)
		
		var motion_event = InputEventMouseMotion.new()
		motion_event.position = mouse_2d
		motion_event.global_position = mouse_2d
		sub_viewport.push_input(motion_event)
		
		if is_clicking and not is_typing:
			if btn_option_1 and btn_option_1.visible and btn_option_1.get_global_rect().has_point(mouse_2d):
				_on_response_selected(0)
			elif btn_option_2 and btn_option_2.visible and btn_option_2.get_global_rect().has_point(mouse_2d):
				_on_response_selected(1)
