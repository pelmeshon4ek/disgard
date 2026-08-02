class_name SpellParser
extends Node

# Прелоады сцен снарядов и щитов
const BALL_SCENE = preload("res://Scene/magicSpells/BaseProjectileBall.tscn")
const SHIELD_SCENE = preload("res://Scene/magicSpells/shield.tscn")
const SHIELD_ORBIT_SCRIPT = preload("res://Codes/magicCods/shield_orbit.gd")

# --- ЭНЦИКЛОПЕДИЯ СТИХИЙ (ТВОЙ ВСЕЛЕНСКИЙ СПРАВОЧНИК) ---
const ELEMENTS_DB = {
	# 1 УРОВЕНЬ
	"1": "Огонь", "2": "Вода", "3": "Земля", "4": "Воздух",
	"11": "Синее Пламя", "12": "Кипяток", "21": "Кипяток", "13": "Магма", "31": "Магма",
	"14": "Горячий Воздух", "41": "Горячий Воздух", "22": "Лёд", "23": "Яд", "32": "Яд",
	"24": "Облако", "42": "Облако", "33": "Камень", "34": "Песок", "43": "Песок", "44": "Энергия",
	
	# 2 УРОВЕНЬ
	"111": "Белое Пламя", "112": "Пар", "121": "Пар", "113": "Лава", "131": "Лава",
	"114": "Горячий Туман", "141": "Горячий Туман", "123": "Ядовитый Кипяток", "132": "Ядовитый Кипяток",
	"133": "Раскаленная Магма", "144": "Жидкая Плазма", "222": "Усиленный Лёд", "223": "Дерево", "232": "Дерево",
	"224": "Ледяное Облако", "233": "Глино-Грязь", "244": "Грозовое Облако", "333": "Алмаз", "334": "Железо", "444": "Молния",
	
	# 3 УРОВЕНЬ (СУПЕР-СТИХИИ)
	"1111": "☠️ ЧЕРНОЕ ПЛАМЯ", "2222": "❄️ АБСОЛЮТНЫЙ НОЛЬ", "3333": "💎 АБСОЛЮТНЫЙ АЛМАЗ", "4444": "⚡ АБСОЛЮТНАЯ МОЛНИЯ",
	"2221": "Холодное Пламя", "2223": "Столетний Яд", "3332": "Усиленный Яд", "3331": "Ядро Земли",
	"3334": "Золото", "1144": "Плазма", "1134": "Раскаленное Стекло"
}

# 🔥 Главная точка входа парсера (Возвращает true при успехе, false при ошибке)
static func execute_procedural(code: String, player: CharacterBody3D, manager: Node) -> bool:
	var clean_code = code.strip_edges()
	var blocks = clean_code.split(" ")
	
	if blocks.size() == 0 or blocks[0].length() < 2:
		print("ПАРСЕР: Ошибка! Код слишком короткий.")
		return false

	var form_id = blocks[0][0] # '4'
	var sub_form = blocks[0]   # '41'

	# 1. ПРОВЕРКА ФОРМЫ (Существуют формы 1, 2, 3, 4)
	if form_id not in ["1", "2", "3", "4"]:
		print("ПАРСЕР: Ошибка! Несуществующая форма '%s'." % form_id)
		return false

	# 2. ИЗВЛЕЧЕНИЕ И ПРОВЕРКА СТИХИИ
	var element_code = ""
	if blocks.size() > 1:
		element_code = blocks[1]
	elif blocks[0].length() >= 3:
		element_code = blocks[0].substr(2)

	# БЛОКИРОВКА ПУСТЫХ ФОРМ (Код типа '41' без стихии не пройдет!)
	if element_code.is_empty():
		print("ПАРСЕР: Ошибка каста! Нельзя выстрелить пустрой формой [%s]. Укажите стихию, например: '41 1' или '41 23'!" % sub_form)
		return false

	var modifier_tail = ""
	if blocks.size() > 2:
		modifier_tail = blocks[2]

	# 3. РАСЧЕТ ХАРАКТЕРИСТИК И МАНЫ
	var stats = _calculate_stats(form_id, sub_form, element_code, modifier_tail)

	if not _has_resources(player, stats.mana_cost):
		print("ПАРСЕР: Недостаточно маны! Требуется: %.1f" % stats.mana_cost)
		return false

	# Списываем ресурсы при успешной проверке
	_consume_resources(player, stats.mana_cost)

	# 4. ВЫЗОВ ИСПОЛНЕНИЯ
	match form_id:
		"4": _cast_projectile(player, stats)
		"3": _cast_shield(player, stats)
		"1": _cast_stream(player, stats)
		"2": _cast_buff(player, stats)

	return true


# --- МАТЕМАТИЧЕСКИЙ ДВИЖОК РАСЧЕТА ---
static func _calculate_stats(form_id: String, sub_form: String, elem: String, mods: String) -> Dictionary:
	var elem_name = ELEMENTS_DB.get(elem, "Неизвестная Магия (%s)" % elem)
	
	var base_damage = 20.0
	var base_speed = 18.0
	var base_scale = 1.0
	var duration = 5.0

	var is_super = (mods in ["1111", "2222", "3333", "4444"]) or (elem in ["1111", "2222", "3333", "4444"])
	
	# ДЕТЕКТОР ОБЛАКОВ И ТУМАНОВ
	var is_cloud_spell = elem in [
		"24", "42", "114", "141", "124", "142", 
		"224", "242", "234", "243", "244", "2224", "2244"
	]

	# Если это Туман/Облако — снижаем скорость и увеличиваем объем!
	if is_cloud_spell:
		base_speed = 5.0     # Медленно дрейфует по воздуху
		base_scale = 2.8     # Огромное густое облако
		duration = 8.0       # Долго висит на арене

	# Модификаторы хвоста (1=Урон, 2=Масштаб, 3=Время, 4=Скорость)
	for char in mods:
		match char:
			"1": base_damage += 15.0
			"2": base_scale += 0.6
			"3": duration += 2.0
			"4": base_speed += 8.0

	if is_super:
		base_damage *= 3.0
		base_scale *= 1.5

	# Временная мана для удобства тестов
	var test_mana_cost = 2.0 if is_super else 1.0

	return {
		"form": form_id,
		"sub_form": sub_form,
		"element_code": elem,
		"element_name": elem_name,
		"damage": base_damage,
		"speed": base_speed,
		"scale": base_scale,
		"mana_cost": test_mana_cost,
		"duration": duration,
		"is_super_spell": is_super,
		"can_hurt_caster": is_super or base_scale > 3.0
	}

	
# --- КАСТ ФОРМЫ 4: СНАРЯДЫ (ШАР, КУБ, СТЕНА, ДИСК) ---
static func _cast_projectile(player: CharacterBody3D, stats: Dictionary) -> void:
	if BALL_SCENE == null: return

	var proj = BALL_SCENE.instantiate()
	
	# Передаем параметры снаряду
	if "base_speed" in proj: proj.base_speed = stats.speed
	if "base_damage" in proj: proj.base_damage = stats.damage
	if "element_type" in proj: proj.element_type = stats.element_code
	if "sub_form" in proj: proj.sub_form = stats.sub_form
	if "can_hurt_caster" in proj: proj.can_hurt_caster = stats.can_hurt_caster

	player.get_tree().current_scene.add_child(proj)

	# Вычисляем направление каста
	var cast_node = player.get_node_or_null("Head/CastPoint")
	var spawn_pos = cast_node.global_position if cast_node else player.global_position

	var cast_dir = Vector3.FORWARD
	if player.get("head"):
		cast_dir = -player.head.global_transform.basis.z.normalized()
	else:
		cast_dir = -player.global_transform.basis.z.normalized()

	proj.direction = cast_dir

	# 🔥 ВЫДВИГАЕМ ГИГАНТСКИЕ СНАРЯДЫ ВПЕРЕД (Чтобы не взрывались в голове у мага!)
	var forward_offset = max(stats.scale * 0.9, 0.5)
	proj.global_position = spawn_pos + (cast_dir * forward_offset)

	# Поворачиваем снаряд лицом в сторону полёта
	var look_target = proj.global_position + cast_dir
	if proj.global_position.distance_squared_to(look_target) > 0.001:
		proj.look_at(look_target, Vector3.UP)

	# Расчет пропорций геометрии (41=Шар, 42=Куб, 43=Стена, 44=Диск)
	var is_cloud = stats.element_code in ["24", "42", "114", "141", "124", "142", "224", "242", "234", "243", "244", "2224", "2244"]
	var final_scale = Vector3.ONE * stats.scale

	match stats.sub_form:
		"41": final_scale = Vector3(stats.scale, stats.scale, stats.scale) # ШАР
		"42": final_scale = Vector3(stats.scale, stats.scale, stats.scale) # КУБ
		"43": final_scale = Vector3(stats.scale * 2.5, stats.scale * 3.5, stats.scale * 0.25) # 🔥 ВЫСОКАЯ СТЕНА!
		"44": # ДИСК / ЛЕЗВИЕ
			var y_h = stats.scale * 0.4 if is_cloud else stats.scale * 0.12
			final_scale = Vector3(stats.scale * 1.8, y_h, stats.scale * 1.8)

	proj.scale = final_scale

	# Обновляем материал и меш снаряда
	if proj.has_method("_setup_visuals"):
		proj._setup_visuals()

	print("КАСТ: [%s] (%s). Урон: %.1f, Мана: %.1f" % [stats.element_name, stats.sub_form, stats.damage, stats.mana_cost])


# --- КАСТ ФОРМЫ 3: ЩИТ (ОРБИТАЛЬНЫЙ) ---
static func _cast_shield(player: CharacterBody3D, stats: Dictionary) -> void:
	if player.has_node("ActiveShieldOrbit"):
		print("СИСТЕМА: Щит уже активен!")
		return

	var count = clamp(int(stats.scale * 2), 1, 6)
	var orbit = SHIELD_ORBIT_SCRIPT.new()
	orbit.name = "ActiveShieldOrbit"
	orbit.lifetime = stats.duration
	orbit.rotation_speed = 2.0
	
	player.add_child(orbit)
	orbit.position = Vector3(0, 1.2, 0)

	var mat = _create_element_material(stats.element_code)

	for i in range(count):
		var shield_instance = SHIELD_SCENE.instantiate()
		var angle = (PI * 2.0 / count) * i
		var radius = 1.3 * stats.scale
		
		shield_instance.position = Vector3(sin(angle) * radius, 0, cos(angle) * radius)
		shield_instance.rotation.y = angle
		
		# Обычная пропорциональная высота щита
		shield_instance.scale = Vector3.ONE * stats.scale
		
		_apply_material_to_node(shield_instance, mat)
		orbit.add_child(shield_instance)

	print("СИСТЕМА: Активирован щит [%s]. Куполов: %d, Время: %.1fs" % [stats.element_name, count, stats.duration])


# --- КАСТ ФОРМЫ 1: ПОТОК / СПРЕЙ (ОГНЕМЕТ) ---
static func _cast_stream(player: CharacterBody3D, stats: Dictionary) -> void:
	print("СИСТЕМА: Запуск Потока [%s]. Урон тика: %.1f, Длительность: %.1fs" % [stats.element_name, stats.damage * 0.15, stats.duration])

	if player.get("flamethrower_particles"):
		player.flamethrower_particles.emitting = true
	if player.get("flamethrower_area"):
		player.flamethrower_area.monitoring = true

	_recolor_stream_particles(player, stats.element_code)

	var elapsed = 0.0
	var tick_rate = 0.15
	var damage_per_tick = stats.damage * 0.15

	while elapsed < stats.duration:
		if not is_instance_valid(player) or player.get("is_dead"):
			break

		if player.get("flamethrower_area"):
			var bodies = player.flamethrower_area.get_overlapping_bodies()
			for body in bodies:
				if body != player and body.has_method("take_damage"):
					body.take_damage(damage_per_tick)

		await player.get_tree().create_timer(tick_rate).timeout
		elapsed += tick_rate

	if is_instance_valid(player):
		if player.get("flamethrower_particles"):
			player.flamethrower_particles.emitting = false
		if player.get("flamethrower_area"):
			player.flamethrower_area.monitoring = false


# --- КАСТ ФОРМЫ 2: БАФФ ---
static func _cast_buff(player: CharacterBody3D, stats: Dictionary) -> void:
	print("СИСТЕМА: Активация Баффа [%s]" % stats.element_name)


# --- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ МАТЕРИАЛОВ И ЧАСТИЦ ---
static func _create_element_material(element: String) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	
	match element:
		"1", "11": 
			mat.albedo_color = Color(1.0, 0.3, 0.0, 0.7)
			mat.emission = Color(1.0, 0.2, 0.0)
		"2", "22": 
			mat.albedo_color = Color(0.0, 0.5, 1.0, 0.7)
			mat.emission = Color(0.0, 0.3, 0.8)
		"3", "33": 
			mat.transparency = StandardMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color = Color(0.4, 0.3, 0.2)
		"4", "44": 
			mat.albedo_color = Color(0.7, 0.9, 1.0, 0.3)
			mat.emission = Color(0.5, 0.8, 1.0)
		"23", "32": 
			mat.albedo_color = Color(0.2, 1.0, 0.2, 0.7)
			mat.emission = Color(0.1, 0.8, 0.1)
		"1111": 
			mat.albedo_color = Color(0.05, 0.05, 0.05, 0.8)
			mat.emission = Color(0.8, 0.0, 0.3)
		_: 
			mat.albedo_color = Color(0.9, 0.1, 0.4, 0.7)
			mat.emission = Color(0.8, 0.0, 0.3)
			
	return mat

static func _apply_material_to_node(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = material
	for child in node.get_children():
		_apply_material_to_node(child, material)

static func _recolor_stream_particles(player: CharacterBody3D, elem: String) -> void:
	var particles = player.get("flamethrower_particles")
	if not particles: return

	var stream_color = Color(1.0, 0.4, 0.0)
	match elem:
		"11": stream_color = Color(0.0, 0.5, 1.0)
		"23", "32": stream_color = Color(0.2, 1.0, 0.2)
		"1111": stream_color = Color(0.1, 0.0, 0.2)
		"22", "12": stream_color = Color(0.8, 0.95, 1.0)
		"13": stream_color = Color(1.0, 0.2, 0.0)
		"444": stream_color = Color(1.0, 1.0, 0.3)

	if "color" in particles:
		particles.color = stream_color


# --- РЕСУРСЫ ---
static func _has_resources(player: CharacterBody3D, mana: float) -> bool:
	return player.mana >= mana

static func _consume_resources(player: CharacterBody3D, mana: float) -> void:
	player.mana -= mana
