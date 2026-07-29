# tavern.gd
extends Area3D

# Настройка расписания в инспекторе
@export var open_hour: int = 9   # Час открытия (9 утра)
@export var close_hour: int = 21 # Час закрытия (9 вечера)

# Переменная состояния (теперь она вычисляется автоматически)
var is_open: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(_delta: float) -> void:
	# Проверяем, существует ли глобальный менеджер времени
	if not Engine.is_editor_hint() and has_node("/root/TimeManager"):
		# Таверна открыта, если текущий час между временем открытия и закрытия
		if TimeManager.hour >= open_hour and TimeManager.hour < close_hour:
			is_open = true
		else:
			is_open = false

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("NPC"):
		# NPC может войти только в открытую таверну
		if is_open and body.has_method("enter_tavern"):
			body.enter_tavern()
