extends Node3D
class_name Weapon

@export_group("Характеристики Оружия")
@export var weapon_name: String = "Разрушитель"
@export var damage: float = 50.0       # Урон
@export var weight: float = 4.0        # Вес (чем выше, тем медленнее мах)
@export var durability: int = 100      # Прочность

var is_swinging: bool = false

# Функция маха, которую вызывает Игрок
func swing(swing_side: bool) -> void:
	if is_swinging: return
	is_swinging = true
	
	var swing_duration: float = 0.08 * weight # Зависит от веса
	
	# Исходная точка: поднимем меч ВВЕРХ перед ударом
	position.y = 0.2
	rotation_degrees = Vector3(20, -30 if swing_side else 30, 0)
	
	var tween = create_tween().set_parallel(true)
	
	# 1. СМЕЩЕНИЕ ВНИЗ ПО Y (Меч рубит сверху-вниз!)
	tween.tween_property(self, "position:y", -0.5, swing_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		
	# 2. Добавляем дугу наклона
	tween.tween_property(self, "rotation_degrees:x", -45, swing_duration)
	tween.tween_property(self, "rotation_degrees:y", 30 if swing_side else -30, swing_duration)
	
	await tween.finished
	
	# ВОЗВРАТ В ИСХОДНОЕ ПОЛОЖЕНИЕ
	var reset_tween = create_tween().set_parallel(true)
	reset_tween.tween_property(self, "position:y", 0.0, 0.2)
	reset_tween.tween_property(self, "rotation_degrees", Vector3.ZERO, 0.2)
		
	await reset_tween.finished
	is_swinging = false
