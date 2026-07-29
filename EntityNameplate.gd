@tool
class_name EntityNameplate
extends Node3D

@export var entity_name: String = "Безымянный ":
	set(value):
		entity_name = value
		_update_ui()

@export var level: int = 1:
	set(value):
		level = value
		_update_ui()

func _ready() -> void:
	_update_ui()

func setup(p_name: String, p_level: int) -> void:
	entity_name = p_name
	level = p_level
	_update_ui()

func _update_ui() -> void:
	# Безопасно ищем узлы меток прямо в момент вызова
	var name_label: Label = get_node_or_null("SubViewport/UI/PanelContainer/VBoxContainer/NameLabel")
	var level_label: Label = get_node_or_null("SubViewport/UI/PanelContainer/VBoxContainer/LevelLabel")
	
	if name_label:
		name_label.text = entity_name
	if level_label:
		level_label.text = "[ %d Уровень ]" % level
