# shield_orbit.gd
extends Node3D

var rotation_speed: float = 2.5 # Скорость вращения
var lifetime: float = 8.0       # Время жизни щита в секундах

func _ready() -> void:
	# Запускаем таймер удаления. Когда время выйдет, вся группа щитов удалится сама
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _process(delta: float) -> void:
	# Крутим родительский узел вокруг своей оси Y
	rotate_y(rotation_speed * delta)
