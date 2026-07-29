# NPCManager.gd
extends Node

# Храним зарегистрированные НПС для каждого тагета (Таверны)
var _target_slots: Dictionary = {}

# Базовая дистанция от входа таверны
@export var slot_radius: float = 4.0

# Запросить персональную позицию ожидания
func get_slot_position(target_node: Node3D, npc: Node3D) -> Vector3:
	if not is_instance_valid(target_node):
		return npc.global_position

	if not _target_slots.has(target_node):
		_target_slots[target_node] = []

	var npcs: Array = _target_slots[target_node]
	
	# Очищаем от удаленных НПС
	npcs = npcs.filter(func(item): return is_instance_valid(item))
	_target_slots[target_node] = npcs

	if not npcs.has(npc):
		npcs.append(npc)

	var index = npcs.find(npc)
	var total_npcs = npcs.size()

	# 1. ВЕЕР ПЕРЕД ДВЕРЬЮ: Угол дуги от -60 до +60 градусов
	var min_angle = deg_to_rad(-60.0)
	var max_angle = deg_to_rad(60.0)

	var angle = 0.0
	if total_npcs > 1:
		var step = (max_angle - min_angle) / (total_npcs - 1)
		angle = min_angle + (index * step)

	# 2. ДОБАВЛЯЕМ СЛУЧАЙНОСТЬ (Уникальный фиксированный рандом для каждого НПС)
	var rng = RandomNumberGenerator.new()
	rng.seed = npc.get_instance_id() # Используем ID НПС, чтобы слот не прыгал каждый кадр!

	var random_radius_offset = rng.randf_range(-0.8, 0.8) # Рандомная глубина
	var random_angle_offset = rng.randf_range(-0.1, 0.1)   # Рандомный угол

	var final_radius = slot_radius + random_radius_offset
	var final_angle = angle + random_angle_offset

	# 3. НАПРАВЛЕНИЕ "ВПЕРЕД" ОТ ТАВЕРНЫ (перед дверью на улицу)
	var forward = -target_node.global_transform.basis.z
	var right = target_node.global_transform.basis.x

	# Считаем позицию веером перед дверью
	var offset = (forward * cos(final_angle) + right * sin(final_angle)) * final_radius

	return target_node.global_position + offset

# Освободить слот при удалении НПС
func unregister_npc(target_node: Node3D, npc: Node3D) -> void:
	if _target_slots.has(target_node):
		_target_slots[target_node].erase(npc)
