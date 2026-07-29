class_name DialogueUI
extends Control

signal dialogue_ended

@export_group("UI Position Offsets")
# Переименовали переменные, чтобы не было конфликта с движком:
@export var ui_offset_right: float = 0.6   # Смещение вправо (чем меньше, тем ближе к прицелу)
@export var ui_offset_up: float = 1.3    # Смещение по высоте (чем меньше/минусовее, тем ВЫШЕ кнопки)

@onready var panel: Panel = $Panel
@onready var text_label: RichTextLabel = $Panel/RichTextLabel
@onready var btn_option_1: Button = $Panel/VBoxContainer/Button1
@onready var btn_option_2: Button = $Panel/VBoxContainer/Button2

var is_typing: bool = false
var text_tween: Tween
var target_node: Node3D = null
var hovered_button: Button = null

# Данные текущего диалога
var current_tree: Dictionary = {}
var current_node_data: Dictionary = {}

func _ready() -> void:
	hide()
	btn_option_1.pressed.connect(func(): _choose_option(0))
	btn_option_2.pressed.connect(func(): _choose_option(1))

func _process(_delta: float) -> void:
	if not visible:
		return

	if target_node:
		var camera = get_viewport().get_camera_3d()
		if camera:
			if camera.is_position_behind(target_node.global_position):
				panel.hide()
			else:
				panel.show()
				var cam_right = camera.global_transform.basis.x
				var cam_up = camera.global_transform.basis.y
				
				# Используем новые имена ui_offset_right и ui_offset_up
				var target_3d_pos = target_node.global_position + (cam_right * ui_offset_right) + (cam_up * ui_offset_up)
				var screen_pos = camera.unproject_position(target_3d_pos)
				panel.global_position = screen_pos

	if not is_typing:
		_check_center_screen_aim()

func _input(event: InputEvent) -> void:
	if not visible or is_typing:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if hovered_button == btn_option_1:
			_choose_option(0)
		elif hovered_button == btn_option_2:
			_choose_option(1)

func _check_center_screen_aim() -> void:
	var screen_center = get_viewport_rect().size / 2.0
	var prev_hovered = hovered_button
	hovered_button = null

	if btn_option_1.visible and btn_option_1.get_global_rect().has_point(screen_center):
		hovered_button = btn_option_1
	elif btn_option_2.visible and btn_option_2.get_global_rect().has_point(screen_center):
		hovered_button = btn_option_2

	if hovered_button != prev_hovered:
		if prev_hovered:
			prev_hovered.release_focus()
		if hovered_button:
			hovered_button.grab_focus()

# ЗАПУСК ДИАЛОГА ИЗ СЛОВАРЯ
func start_tree_dialogue(dialogue_tree: Dictionary, start_node_id: String = "start", speaker: Node3D = null) -> void:
	current_tree = dialogue_tree
	target_node = speaker
	show()
	if panel: panel.show()

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	show_node(start_node_id)

# ОТОБРАЖЕНИЕ КОНКРЕТНОГО УЗЛА ДИАЛОГА
func show_node(node_id: String) -> void:
	if not current_tree.has(node_id) or node_id == "end":
		_close_dialogue()
		return

	current_node_data = current_tree[node_id]

	btn_option_1.hide()
	btn_option_2.hide()

	var speech_text = current_node_data.get("text", "")
	text_label.text = speech_text
	text_label.visible_characters = 0
	is_typing = true

	if text_tween: text_tween.kill()
	text_tween = create_tween()
	var duration: float = speech_text.length() * 0.04
	text_tween.tween_property(text_label, "visible_characters", speech_text.length(), duration)
	text_tween.finished.connect(_on_typing_done)

func _on_typing_done() -> void:
	is_typing = false
	var options = current_node_data.get("options", [])
	
	if options.size() > 0:
		btn_option_1.text = "[1] " + options[0].get("text", "")
		btn_option_1.show()
	if options.size() > 1:
		btn_option_2.text = "[2] " + options[1].get("text", "")
		btn_option_2.show()

func _choose_option(option_index: int) -> void:
	var options = current_node_data.get("options", [])
	if option_index < options.size():
		var next_id = options[option_index].get("next_id", "end")
		
		if next_id != "end":
			show_node(next_id)
		else:
			_close_dialogue()

func _close_dialogue() -> void:
	hide()
	target_node = null
	dialogue_ended.emit()
