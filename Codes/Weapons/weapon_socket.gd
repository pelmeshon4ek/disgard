extends Node3D
class_name WeaponSocket

# 📦 Сцены оружия по умолчанию
@export var default_sword_scene: PackedScene
@export var default_bow_scene: PackedScene

# ⚔️ НАСТРОЙКИ МЕЧА
@export_group("⚔️ Настройки Меча")
@export var sword_offset: Vector3 = Vector3(0.28, -0.22, -0.42)
@export var sword_rotation_deg: Vector3 = Vector3.ZERO

# 🏹 НАСТРОЙКИ ЛУКА
@export_group("🏹 Настройки Лука")
@export var bow_offset: Vector3 = Vector3(0.22, -0.12, -0.38)
@export var bow_rotation_deg: Vector3 = Vector3.ZERO

var current_weapon: Weapon = null

# 🔄 Вызывается при смене режима игрока (PlayerMode)
func set_player_mode(mode_index: int) -> void:
	match mode_index:
		0: # PEACEFUL (Мирный)
			clear_weapon()
			
		1: # MELEE_DESTROYER (Мечник)
			if default_sword_scene:
				equip_weapon(default_sword_scene, "sword")
			else:
				_show_existing_child_if_any("sword")
				
		2: # CONSOLE_MAGE (Маг)
			clear_weapon()
			
		3: # ASTRAL_HUNTER (Лучник)
			if default_bow_scene:
				equip_weapon(default_bow_scene, "bow")
			else:
				_show_existing_child_if_any("bow")

# ⚔️ Экипировать любое оружие из сцены (.tscn)
func equip_weapon(weapon_scene: PackedScene, weapon_type: String = "auto") -> void:
	clear_weapon()
	if not weapon_scene: return
	
	var instance = weapon_scene.instantiate()
	if instance is Weapon:
		add_child(instance)
		current_weapon = instance
		_auto_align_weapon(instance, weapon_type)

# 🧹 Мгновенно очистить сокет от старого оружия
func clear_weapon() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	current_weapon = null

func _show_existing_child_if_any(weapon_type: String = "auto") -> void:
	if get_child_count() > 0:
		current_weapon = get_child(0) as Weapon
		visible = true
		_auto_align_weapon(current_weapon, weapon_type)

# ===================================================
# 📐 ИНДИВИДУАЛЬНОЕ ПОЗИЦИОНИРОВАНИЕ ОРУЖИЯ
# ===================================================
func _auto_align_weapon(weapon: Node3D, weapon_type: String = "auto") -> void:
	var target_offset = sword_offset
	var target_rot = sword_rotation_deg
	
	# Определяем тип оружия по классу или параметру
	if weapon_type == "bow" or weapon is Bow:
		target_offset = bow_offset
		target_rot = bow_rotation_deg
	elif weapon_type == "sword":
		target_offset = sword_offset
		target_rot = sword_rotation_deg
		
	weapon.position = target_offset
	weapon.rotation_degrees = target_rot
	
	# Сохраняем рассчитанную позицию для анимаций в самом оружии
	if "default_pos" in weapon:
		weapon.default_pos = weapon.position
	if "default_quat" in weapon:
		weapon.default_quat = weapon.quaternion

# ===================================================
# 🎯 ПЕРЕДАЧА КОМАНД В ТЕКУЩЕЕ ОРУЖИЕ
# ===================================================
func start_charging() -> void:
	if current_weapon and current_weapon.has_method("start_charging"):
		current_weapon.start_charging()

func release_attack(target_point: Vector3, has_target: bool, dist: float, attack_type: String) -> void:
	if current_weapon and current_weapon.has_method("release_attack"):
		current_weapon.release_attack(target_point, has_target, dist, attack_type)

func is_has_weapon() -> bool:
	return current_weapon != null
