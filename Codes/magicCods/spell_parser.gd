class_name SpellParser
extends Node

# Прелоады сцен снарядов и щитов
const BALL_SCENE = preload("res://Scene/magicSpells/BaseProjectileBall.tscn")
const SHIELD_SCENE = preload("res://Scene/magicSpells/shield.tscn")
const SHIELD_ORBIT_SCRIPT = preload("res://Codes/magicCods/shield_orbit.gd")

# --- ЭНЦИКЛОПЕДИЯ СТИХИЙ (8 ОСНОВНЫХ СТИХИЙ + КЛЮЧЕВЫЕ РЕЦЕПТЫ) ---
const ELEMENTS_DB = {
	# 🔹 1 УРОВЕНЬ (ОСНОВНЫЕ)
	"1": "Огонь", "2": "Вода", "3": "Земля", "4": "Воздух",
	"5": "Свет", "6": "Тьма", "7": "Энергия", "8": "Пустота",
	
	# 🔹 1 УРОВЕНЬ (ПАРЫ / ГИБРИДЫ)
	"11": "Синее Пламя", "12": "Кипяток", "13": "Магма", "14": "Горячий Воздух",
	"15": "Священное Пламя", "16": "Теневое Пламя", "17": "Плазма", "18": "Обсидиан",
	"22": "Лёд", "23": "Яд", "24": "Облако / Туман", "25": "Живая Вода",
	"26": "Лед Тьмы", "27": "Электро-Шок", "28": "Глубинный Поток",
	"33": "Камень", "34": "Песок", "35": "Кристалл", "36": "Темный Камень",
	"37": "Металл", "38": "Гравитация",
	"44": "Сжатый Воздух", "45": "Свечение", "46": "Тень", "47": "Гром", "48": "Астрал",
	"55": "Святость", "56": "Космос", "57": "Световая Молния", "58": "Созидание",
	"66": "Темная Материя", "67": "Излучение", "68": "Смерть",
	"77": "Перегрузка", "78": "Стазис",
	"88": "Черная Дыра",

	# ☠️ СУПЕР-СТИХИИ (4 ОДИНАКОВЫЕ ЦИФРЫ)
	"1111": "☠️ ФИОЛЕТОВОЕ ПЛАМЯ", 
	"2222": "❄️ АБСОЛЮТНЫЙ 0",
	"3333": "💎 АБСОЛЮТНЫЙ АЛМАЗ", 
	"4444": "⚡ АБСОЛЮТНАЯ МОЛНИЯ",
	"5555": "☀️ АБСОЛЮТНЫЙ СВЕТ", 
	"6666": "🕳️ АБСОЛЮТНАЯ БЕЗДНА",
	"7777": "🔋 АБСОЛЮТНЫЙ ИМПУЛЬС", 
	"8888": "🌌 АБСОЛЮТНЫЙ КОСМОС"
}

# 🔥 Главная точка входа парсера
static func execute_procedural(code: String, player: CharacterBody3D, manager: Node) -> bool:
	var clean_code = code.strip_edges()
	var blocks = clean_code.split(" ")
	
	if blocks.size() == 0 or blocks[0].length() < 2:
		print("ПАРСЕР: Ошибка! Код слишком короткий.")
		return false

	var form_id = blocks[0][0] # '1', '2', '3', '4'
	var sub_form = blocks[0]   # '41', '42', '43', '44', '45' и т.д.

	if form_id not in ["1", "2", "3", "4"]:
		print("ПАРСЕР: Ошибка! Несуществующая форма '%s'." % form_id)
		return false

	var element_code = ""
	if blocks.size() > 1:
		element_code = blocks[1]
	elif blocks[0].length() >= 3:
		element_code = blocks[0].substr(2)

	if element_code.is_empty():
		print("ПАРСЕР: Ошибка каста! Не указана стихия.")
		return false

	var modifier_tail = ""
	if blocks.size() > 2:
		modifier_tail = blocks[2]

	# 🔀 НОРМАЛИЗАЦИЯ: Сортируем цифры стихии для поддержки любых перестановок (8111 -> 1118)
	var normalized_elem = _normalize_code(element_code)

	# Расчет характеристик
	var stats = _calculate_stats(form_id, sub_form, normalized_elem, modifier_tail)

	if not _has_resources(player, stats.mana_cost):
		print("ПАРСЕР: Недостаточно маны! Требуется: %.1f" % stats.mana_cost)
		return false

	_consume_resources(player, stats.mana_cost)

	# Вызов исполнения в зависимости от формы
	match form_id:
		"4": _cast_projectile(player, stats)
		"3": _cast_shield(player, stats)
		"1": _cast_stream(player, stats)
		"2": _cast_buff(player, stats)

	return true


# --- ВСПОМОГАТЕЛЬНАЯ ФУНКЦИЯ СОРТИРОВКИ КОДА (8111 -> 1118) ---
static func _normalize_code(code: String) -> String:
	var chars = code.split("")
	chars.sort()
	return "".join(chars)


# --- ДИНАМИЧЕСКИЙ СИНТЕЗАТОР НАЗВАНИЙ ДЛЯ 4-ЗНАЧНЫХ КОДОВ ---
static func _get_element_name(elem: String) -> String:
	if elem in ELEMENTS_DB:
		return ELEMENTS_DB[elem]
	
	# Если кода нет в БД, пробуем синтезировать из двух пар (например, 11 + 23)
	if elem.length() == 4:
		var pair1 = elem.substr(0, 2)
		var pair2 = elem.substr(2, 2)
		var name1 = ELEMENTS_DB.get(pair1, "Магия")
		var name2 = ELEMENTS_DB.get(pair2, "Стихия")
		return "%s-%s" % [name1, name2]

	return "Неизвестная Магия (%s)" % elem


# --- МАТЕМАТИЧЕСКИЙ ДВИЖОК РАСЧЕТА ---
static func _calculate_stats(form_id: String, sub_form: String, elem: String, mods: String) -> Dictionary:
	var elem_name = _get_element_name(elem)
	
	var base_damage = 20.0
	var base_speed = 18.0
	var base_scale = 1.0
	var duration = 5.0
	var shield_count_bonus = 0
	var knockback_power = 0.0

	var is_super = elem in ["1111", "2222", "3333", "4444", "5555", "6666", "7777", "8888"]
	var is_cloud_spell = "Облако" in elem_name or "Туман" in elem_name or "24" in elem or "42" in elem

	if is_cloud_spell:
		base_speed = 5.0
		base_scale = 2.8
		duration = 8.0

	# 🧠 МОДИФИКАТОРЫ ХВОСТА (Из AllElement_8Digits.txt)
	for char in mods:
		match form_id:
			"4": # СНАРЯДЫ
				match char:
					"1": base_damage += 15.0
					"2": base_scale += 0.6
					"3": duration += 2.0
					"4": base_speed += 8.0
					"8": knockback_power += 8.0 # Гравитационное притяжение
			"3": # ЩИТЫ
				match char:
					"1": duration += 3.0
					"2": shield_count_bonus += 1
					"3": base_scale += 0.4
					"4": base_speed += 1.5
			"1": # ПОТОК
				match char:
					"1": base_damage += 10.0
					"2": base_scale += 0.5
					"3": knockback_power += 5.0
					"4": base_speed += 5.0

	if is_super:
		base_damage *= 3.0
		base_scale *= 1.5

	var test_mana_cost = 3.0 if is_super else 1.0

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
		"shield_count_bonus": shield_count_bonus,
		"knockback_power": knockback_power,
		"is_super_spell": is_super,
		"can_hurt_caster": is_super or base_scale > 3.0
	}


# --- КАСТ ФОРМЫ 4: СНАРЯДЫ (С АВТО-ЗАМЕНОЙ МЕШЕЙ) ---
static func _cast_projectile(player: CharacterBody3D, stats: Dictionary) -> void:
	if BALL_SCENE == null: return
	var proj = BALL_SCENE.instantiate()
	
	if "base_speed" in proj: proj.base_speed = stats.speed
	if "base_damage" in proj: proj.base_damage = stats.damage
	if "element_type" in proj: proj.element_type = stats.element_code
	if "sub_form" in proj: proj.sub_form = stats.sub_form
	if "can_hurt_caster" in proj: proj.can_hurt_caster = stats.can_hurt_caster

	player.get_tree().current_scene.add_child(proj)

	var cast_node = player.get_node_or_null("Head/CastPoint")
	var spawn_pos = cast_node.global_position if cast_node else player.global_position

	var cast_dir = Vector3.FORWARD
	if player.get("head"):
		cast_dir = -player.head.global_transform.basis.z.normalized()
	else:
		cast_dir = -player.global_transform.basis.z.normalized()

	proj.direction = cast_dir

	var forward_offset = max(stats.scale * 0.9, 0.5)
	proj.global_position = spawn_pos + (cast_dir * forward_offset)

	var look_target = proj.global_position + cast_dir
	if proj.global_position.distance_squared_to(look_target) > 0.001:
		proj.look_at(look_target, Vector3.UP)

	# 📐 СМЕНА ГЕОМЕТРИИ / МЕША НА ЛЕТУ
	var mesh_instance = proj.get_node_or_null("MeshInstance3D") as MeshInstance3D
	var final_scale = Vector3.ONE * stats.scale

	match stats.sub_form:
		"41": # ШАР
			if mesh_instance: mesh_instance.mesh = SphereMesh.new()
			final_scale = Vector3(stats.scale, stats.scale, stats.scale)
		"42": # КУБ
			if mesh_instance: mesh_instance.mesh = BoxMesh.new()
			final_scale = Vector3(stats.scale, stats.scale, stats.scale)
		"43": # СТЕНА / ВОЛНА
			if mesh_instance: mesh_instance.mesh = BoxMesh.new()
			final_scale = Vector3(stats.scale * 2.5, stats.scale * 3.5, stats.scale * 0.25)
		"44": # ЛЕЗВИЕ / ДИСК
			if mesh_instance: mesh_instance.mesh = CylinderMesh.new()
			final_scale = Vector3(stats.scale * 1.8, stats.scale * 0.12, stats.scale * 1.8)
		"45": # ПИРАМИДА / КОНУС
			if mesh_instance: mesh_instance.mesh = PrismMesh.new()
			final_scale = Vector3(stats.scale * 1.5, stats.scale * 2.0, stats.scale * 1.5)

	proj.scale = final_scale

	if proj.has_method("_setup_visuals"):
		proj._setup_visuals()

	var mat = _create_element_material(stats.element_code)
	_apply_material_to_node(proj, mat)

	print("КАСТ: [%s] (%s). Урон: %.1f, Скорость: %.1f" % [stats.element_name, stats.sub_form, stats.damage, stats.speed])


# --- КАСТ ФОРМЫ 3: ЩИТ ---
static func _cast_shield(player: CharacterBody3D, stats: Dictionary) -> void:
	if player.has_node("ActiveShieldOrbit"):
		print("СИСТЕМА: Щит уже активен!")
		return

	var count = clamp(int(stats.scale * 2) + stats.shield_count_bonus, 1, 10)
	var orbit = SHIELD_ORBIT_SCRIPT.new()
	orbit.name = "ActiveShieldOrbit"
	orbit.lifetime = stats.duration
	orbit.rotation_speed = stats.speed * 0.1 if stats.speed != 18.0 else 2.0
	
	player.add_child(orbit)
	orbit.position = Vector3(0, 1.2, 0)

	var mat = _create_element_material(stats.element_code)

	for i in range(count):
		var shield_instance = SHIELD_SCENE.instantiate()
		var angle = (PI * 2.0 / count) * i
		var radius = 1.3 * stats.scale
		
		shield_instance.position = Vector3(sin(angle) * radius, 0, cos(angle) * radius)
		shield_instance.rotation.y = angle
		shield_instance.scale = Vector3.ONE * stats.scale
		
		_apply_material_to_node(shield_instance, mat)
		orbit.add_child(shield_instance)

	print("СИСТЕМА: Щит [%s]. Куполов: %d, Время: %.1fs" % [stats.element_name, count, stats.duration])


# --- КАСТ ФОРМЫ 1: ПОТОК ---
static func _cast_stream(player: CharacterBody3D, stats: Dictionary) -> void:
	print("СИСТЕМА: Поток [%s]. Урон тика: %.1f" % [stats.element_name, stats.damage * 0.15])

	var area = player.get("flamethrower_area") as Area3D
	var particles = player.get("flamethrower_particles")

	if particles: particles.emitting = true
	if area:
		area.monitoring = true
		await player.get_tree().physics_frame

	_recolor_stream_particles(player, stats.element_code)

	var elapsed = 0.0
	var tick_rate = 0.15
	var damage_per_tick = stats.damage * 0.15

	while elapsed < stats.duration:
		if not is_instance_valid(player) or player.get("is_dead"): break

		if is_instance_valid(area) and area.monitoring:
			var bodies = area.get_overlapping_bodies()
			for body in bodies:
				if body != player and body.has_method("take_damage"):
					body.take_damage(damage_per_tick)
					if stats.knockback_power > 0 and body is CharacterBody3D:
						var push_dir = (body.global_position - player.global_position).normalized()
						body.velocity += push_dir * stats.knockback_power

		await player.get_tree().create_timer(tick_rate).timeout
		elapsed += tick_rate

	if is_instance_valid(player):
		if particles: particles.emitting = false
		if area: area.monitoring = false


# --- КАСТ ФОРМЫ 2: БАФФ ---
static func _cast_buff(player: CharacterBody3D, stats: Dictionary) -> void:
	print("СИСТЕМА: Активация Баффа [%s]. Время: %.1fs" % [stats.element_name, stats.duration])
	# Здесь будет логика применения эффекта на игрока (хил, защита, скорость)


# --- ПОЛНАЯ СИСТЕМА МАТЕРИАЛОВ ДЛЯ 8 ЭЛЕМЕНТОВ ---
static func _create_element_material(element: String) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 4.0
	mat.roughness = 0.2

	# Берем первую цифру для определения основного цвета стихии
	var primary_char = element[0] if element.length() > 0 else "1"

	match primary_char:
		"1": # ОГОНЬ (Оранжево-красный)
			mat.albedo_color = Color(1.0, 0.3, 0.0, 0.8)
			mat.emission = Color(1.0, 0.2, 0.0)
		"2": # ВОДА (Голубой)
			mat.albedo_color = Color(0.1, 0.4, 0.9, 0.6)
			mat.emission = Color(0.0, 0.2, 0.6)
		"3": # ЗЕМЛЯ (Коричневый)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_DISABLED
			mat.emission_enabled = false
			mat.albedo_color = Color(0.4, 0.25, 0.1)
			mat.roughness = 0.9
		"4": # ВОЗДУХ (Прозрачно-бирюзовый)
			mat.albedo_color = Color(0.8, 0.95, 1.0, 0.25)
			mat.emission = Color(0.4, 0.8, 1.0)
		"5": # СВЕТ (Золотисто-белый)
			mat.albedo_color = Color(1.0, 0.95, 0.7, 0.85)
			mat.emission = Color(1.0, 0.9, 0.4)
			mat.emission_energy_multiplier = 6.0
		"6": # ТЬМА / КРОВЬ (Иссиня-черный / Тёмно-фиолетовый)
			mat.albedo_color = Color(0.1, 0.0, 0.15, 0.9)
			mat.emission = Color(0.4, 0.0, 0.5)
			mat.emission_energy_multiplier = 5.0
		"7": # ЭНЕРГИЯ / МОЛНИЯ (Ярко-желтый)
			mat.albedo_color = Color(1.0, 1.0, 0.2, 0.9)
			mat.emission = Color(1.0, 0.9, 0.0)
			mat.emission_energy_multiplier = 8.0
		"8": # ПУСТОТА / КОСМОС (Черный с фиолетовым свечением)
			mat.albedo_color = Color(0.02, 0.0, 0.05, 0.95)
			mat.emission = Color(0.2, 0.0, 0.4)
			mat.emission_energy_multiplier = 10.0
		_: 
			mat.albedo_color = Color(0.9, 0.1, 0.4, 0.7)
			mat.emission = Color(0.8, 0.0, 0.3)

	# Спец-эффекты для Супер-Стихий (1111, 2222 и т.д.)
	if element in ["1111", "6666", "8888"]:
		mat.albedo_color = Color(0.02, 0.0, 0.04, 0.98)
		mat.emission = Color(0.5, 0.0, 0.8)
		mat.emission_energy_multiplier = 12.0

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
	if elem.length() > 0:
		match elem[0]:
			"2": stream_color = Color(0.1, 0.4, 0.9)
			"3": stream_color = Color(0.4, 0.25, 0.1)
			"5": stream_color = Color(1.0, 0.9, 0.4)
			"6": stream_color = Color(0.3, 0.0, 0.4)
			"7": stream_color = Color(1.0, 1.0, 0.2)
			"8": stream_color = Color(0.1, 0.0, 0.2)

	if "color" in particles:
		particles.color = stream_color

# --- РЕСУРСЫ ---
static func _has_resources(player: CharacterBody3D, mana: float) -> bool:
	return player.mana >= mana

static func _consume_resources(player: CharacterBody3D, mana: float) -> void:
	player.mana -= mana
