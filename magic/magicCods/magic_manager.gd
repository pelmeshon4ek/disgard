extends Node

# Загружаем сцены снарядов и щитов
const FIREBALL_SCENE = preload("res://magic/magicSpells/fireball.tscn")
const WATER_BALL_SCENE = preload("res://magic/magicSpells/water_ball.tscn")
const STONE_BALL_SCENE = preload("res://magic/magicSpells/stone_ball.tscn")
const AIR_BALL_SCENE = preload("res://magic/magicSpells/air_ball.tscn")


# Загружаем щит и его скрипт орбиты
const SHIELD_SCENE = preload("res://magic/magicSpells/shield.tscn")
const SHIELD_ORBIT_SCRIPT = preload("res://magic/magicCods/shield_orbit.gd")

@onready var player: CharacterBody3D = get_parent()
@onready var glitch_console_label: Label = $"../HUD/UI_Root/SpellBookMenu/VBoxContainer/TabContainer/Digital Glitch/VBoxContainer/GlitchConsoleLabel"

var current_code_string: String = ""
const MAX_CODE_LENGTH = 8

func process_magic_input(action_name: String):
	if action_name == "code_1": _add_digit("1")
	if action_name == "code_2": _add_digit("2")
	if action_name == "code_3": _add_digit("3")
	if action_name == "code_4": _add_digit("4")
	if action_name == "code_enter": _execute_code()
	if action_name == "code_backspace": _remove_last_digit()
	
func _add_digit(digit: String):
	if current_code_string.length() < MAX_CODE_LENGTH:
		current_code_string += digit
		_update_console_ui()

func _update_console_ui():
	if glitch_console_label:
		glitch_console_label.text = "ВВОД: " + current_code_string + "_"

func _remove_last_digit():
	if current_code_string.length() > 0:
		current_code_string = current_code_string.substr(0, current_code_string.length() - 1)
		_update_console_ui()

func cast_spell_by_code(code_string: String) -> void:
	current_code_string = code_string
	_execute_code()

# --- ЯДРО ВЫПОЛНЕНИЯ КОДА ---
func _execute_code():
	if current_code_string == "": return
	
	if await _try_execute_special_recipe(current_code_string):
		_finish_cast()
		return
		
	_execute_procedural_cast(current_code_string)
	_finish_cast()

# Уникальные комбо-рецепты
func _try_execute_special_recipe(code: String) -> bool:
	match code:
		"414141": # Пулемет
			if player.mana >= 3.0:
				_spawn_projectile(FIREBALL_SCENE, 25.0, 0.8, 0.8, 1.0)
				await get_tree().create_timer(0.15).timeout
				_spawn_projectile(FIREBALL_SCENE, 25.0, 0.8, 0.8, 1.0)
				await get_tree().create_timer(0.15).timeout
				_spawn_projectile(FIREBALL_SCENE, 25.0, 0.8, 0.8, 1.0)
				print("ВЗЛОМ: Активирован пулеметный каст!")
				return true
			else:
				print("Недостаточно маны для пулемета!")
				return true
				
		"41231": # Магма
			_spawn_projectile(FIREBALL_SCENE, 8.0, 3.0, 8.0, 3.5)
			print("ВЗЛОМ: Сгенерирована нестабильная магма!")
			return true
			
	return false

# --- ПРОЦЕДУРНЫЙ ПАРСЕР ---
func _execute_procedural_cast(code: String):
	if code.length() < 2:
		print("ОШИБКА: Код слишком короткий.")
		return

	var first_digit = code[0]
	var last_digit = code[code.length() - 1]
	var modifiers_string = code.substr(1, code.length() - 2)
	
	# Проверяем форму заклинания (первый символ)
	match first_digit:
		"4": # --- ФОРМА СНАРЯДА ---
			var base_speed: float = 15.0
			var base_damage: float = 1.0
			var base_scale: float = 1.0
			var mana_cost: float = 1.0
			
			for char in modifiers_string:
				match char:
					"1":
						base_damage += 2.0
						base_scale += 0.3
						base_speed -= 2.5
						mana_cost += 0.4
					"4":
						base_speed += 5.0
						base_scale -= 0.1
						base_damage -= 0.5
						mana_cost += 0.2
					"2":
						mana_cost -= 0.15
						base_speed -= 0.5
						base_damage += 0.5
					"3":
						base_damage += 3.0
						base_scale += 0.4
						base_speed -= 4.0
						mana_cost += 0.6

			base_scale = max(base_scale, 0.1)
			base_speed = max(base_speed, 1.0)
			base_damage = max(base_damage, 0.1)

			var target_scene: PackedScene = null
			match last_digit:
				"1": target_scene = FIREBALL_SCENE
				"2": target_scene = WATER_BALL_SCENE
				"3": target_scene = STONE_BALL_SCENE
				"4": target_scene = AIR_BALL_SCENE

			_spawn_projectile(target_scene, base_speed, base_scale, base_damage, mana_cost)
			
		"2": # --- ВРЕМЕННАЯ ЗАГЛУШКА ДЛЯ ФОРМЫ 2 (БАФФЫ) ---
			# Просто стреляем базовым синим водяным снарядом
			print("ИНФО: Сработала заглушка формы 2. Спавню синий снаряд!")
			_spawn_projectile(WATER_BALL_SCENE, 18.0, 1.0, 1.0, 1.0)
			
		"1": # --- ФОРМА СПРЕЯ (ОГНЕМЕТА) ---
			var spray_duration: float = 3.0  # Горит 3 секунды по умолчанию
			var damage_per_tick: float = 0.4 # Снизили урон за один тик для баланса
			var mana_cost: float = 1.5
			
			# Читаем модификаторы
			for char in modifiers_string:
				match char:
					"1": # Огонь увеличивает урон тика ощутимо (+0.3)
						damage_per_tick += 0.3
						mana_cost += 0.3
					"2": # Вода продлевает горение на 0.7 сек
						spray_duration += 0.7
						mana_cost += 0.2
					"3": # Камень утяжеляет поток и добавляет урона чуть меньше (+0.2)
						damage_per_tick += 0.2
						mana_cost += 0.25
					"4": # Воздух удешевляет каст
						mana_cost = max(mana_cost - 0.2, 0.5)

			_spawn_spray_flow(last_digit, spray_duration, damage_per_tick, mana_cost)

		"3": # --- ФОРМА ЩИТА (ОРБИТАЛЬНОГО) ---
			var shield_count: int = 1
			var shield_lifetime: float = 6.0
			var mana_cost: float = 1.5
			
			# Модификаторы для щита
			for char in modifiers_string:
				match char:
					"3": # Камень увеличивает число куполов
						shield_count += 1
					"2": # Вода увеличивает время жизни на 2 сек
						shield_lifetime += 2.0
						mana_cost += 0.3
					"1": # Огонь увеличивает стоимость, но в будущем добавит урон
						mana_cost += 0.5
					"4": # Воздух удешевляет щит
						mana_cost = max(mana_cost - 0.2, 0.5)
						
						# Зажимаем время жизни щита строго от 5.0 до 20.0 секунд
			shield_lifetime = clamp(shield_lifetime, 5.0, 20.0)
			shield_count = clamp(shield_count, 1, 6)
			
			_spawn_shield_orbit(last_digit, shield_count, shield_lifetime, mana_cost)

			# Ограничиваем количество, чтобы не забить сцену кубами (макс 6)
			shield_count = clamp(shield_count, 1, 6)
			
			_spawn_shield_orbit(last_digit, shield_count, shield_lifetime, mana_cost)
			
		_:
			print("ИНФО: Форма '%s' пока не поддерживается." % first_digit)

# --- УНИВЕРСАЛЬНЫЙ СПАВНЕР СНАРЯДОВ ---
func _spawn_projectile(scene: PackedScene, f_speed: float, f_scale: float, f_damage: float, m_cost: float):
	if scene == null: return
	
	if player.mana >= m_cost and player.stamina >= player.MAGIC_STAMINA_COST:
		player.mana -= m_cost
		player.stamina -= player.MAGIC_STAMINA_COST
		
		var projectile = scene.instantiate()
		get_tree().current_scene.add_child(projectile)
		
		var cast_node = player.get_node_or_null("Head/CastPoint")
		projectile.global_position = cast_node.global_position if cast_node else player.head.global_position
		
		projectile.direction = -player.head.global_transform.basis.z.normalized()
		projectile.base_speed = f_speed
		projectile.base_damage = f_damage
		projectile.scale = Vector3(f_scale, f_scale, f_scale)
		
		print("СИСТЕМА: Заспавнен снаряд. Скор:%d, Урон:%.1f, Разм:%.1f" % [f_speed, f_damage, f_scale])
	else:
		print("Недостаточно ресурсов!")

# --- СПАВНЕР ОРБИТАЛЬНОГО ЩИТА ---
func _spawn_shield_orbit(element: String, count: int, lifetime: float, m_cost: float):
	if player.has_node("ActiveShieldOrbit"):
		print("СИСТЕМА: Сбой каста! На вас уже висит активный щит.")
		return
		
	if player.mana >= m_cost and player.stamina >= player.MAGIC_STAMINA_COST:
		player.mana -= m_cost
		player.stamina -= player.MAGIC_STAMINA_COST
		
		# НАДЕЖНЫЙ СПОСОБ ДЛЯ GODOT 4: Создаем орбиту напрямую из класса скрипта!
		var orbit = SHIELD_ORBIT_SCRIPT.new()
		orbit.name = "ActiveShieldOrbit"
		orbit.lifetime = lifetime
		orbit.rotation_speed = 2.0
		
		# Прикрепляем к игроку на уровень пояса/груди
		player.add_child(orbit)
		orbit.position = Vector3(0, 1.2, 0) # Приподняли повыше
		
		var element_mat = _create_element_material(element)
		
		# Спавним щиты по кругу
		for i in range(count):
			var shield_instance = SHIELD_SCENE.instantiate()
			
			var angle = (PI * 2.0 / count) * i
			var radius = 1.3
			
			shield_instance.position = Vector3(sin(angle) * radius, 0, cos(angle) * radius)
			shield_instance.rotation.y = angle
			
			_apply_material_to_meshes(shield_instance, element_mat)
			
			orbit.add_child(shield_instance)
			
		print("СИСТЕМА: Создана орбита щитов. Штук:%d, Время:%.1f" % [count, lifetime])
	else:
		print("Недостаточно ресурсов для каста щита!")

# Функция создания полупрозрачных цветных материалов
func _create_element_material(element: String) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	
	match element:
		"1": # Огонь (Полупрозрачный оранжевый с легким свечением)
			mat.albedo_color = Color(1.0, 0.25, 0.0, 0.6)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.2, 0.0)
		"2": # Вода (Синий)
			mat.albedo_color = Color(0.0, 0.5, 1.0, 0.65)
		"3": # Камень (Темный непрозрачный серый)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color = Color(0.35, 0.3, 0.28)
		"4": # Воздух (Очень прозрачный бирюзовый)
			mat.albedo_color = Color(0.7, 0.9, 1.0, 0.2)
	return mat

# Рекурсивный обход всех дочерних нод щита для покраски кубов
func _apply_material_to_meshes(node: Node, material: Material):
	if node is MeshInstance3D:
		node.material_override = material
		
	for child in node.get_children():
		_apply_material_to_meshes(child, material)

func _finish_cast():
	player.magic_hotbar.add_spell_to_hotbar(current_code_string)
	current_code_string = ""
	_update_console_ui()
	
	# Очистка консоли при закрытии меню
func reset_input():
	current_code_string = ""
	_update_console_ui()

# --- УПРАВЛЕНИЕ ПОТОКОМ ОГНЕМЕТА (СПРЕЕМ) ---
func _spawn_spray_flow(element: String, duration: float, damage: float, m_cost: float):
	if player.mana >= m_cost and player.stamina >= player.MAGIC_STAMINA_COST:
		player.mana -= m_cost
		player.stamina -= player.MAGIC_STAMINA_COST
		
		print("СИСТЕМА: Запуск спрея. Время: %.1fs, Урон тика: %.1f" % [duration, damage])
		
		# --- НАША НОВАЯ ПРАВКА: Перекрашиваем градиент под нужную стихию перед выстрелом! ---
		_recolor_flamethrower(element)
		
		# Теперь запускаем частицы (они подойдут под любую стихию!)
		if player.flamethrower_particles:
			player.flamethrower_particles.emitting = true
			
		if player.flamethrower_area:
			player.flamethrower_area.monitoring = true
			
		# ЦИКЛ НАНЕСЕНИЯ УРОНА (Тики каждые 0.15 секунды)
		var elapsed_time = 0.0
		var tick_rate = 0.15
		
		while elapsed_time < duration:
			# Проверяем, жив ли еще игрок во время каста
			if not is_instance_valid(player) or player.is_dead:
				break
				
			# Ищем всех врагов в зоне поражения
			if player.flamethrower_area:
				var bodies = player.flamethrower_area.get_overlapping_bodies()
				for body in bodies:
					# Исключаем самого игрока и наносим урон тем, у кого есть метод take_damage
					if body != player and body.has_method("take_damage"):
						body.take_damage(damage)
						
			# Ждем до следующего тика
			await player.get_tree().create_timer(tick_rate).timeout
			elapsed_time += tick_rate
			
		# ВЫКЛЮЧЕНИЕ: Гасим пламя и отключаем зону урона
		if is_instance_valid(player):
			if player.flamethrower_particles:
				player.flamethrower_particles.emitting = false
			if player.flamethrower_area:
				player.flamethrower_area.monitoring = false
				
		print("СИСТЕМА: Поток спрея иссяк.")
	else:
		print("Недостаточно ресурсов для спрея!")

# Функция динамического перекрашивания градиента огнемета под стихии
func _recolor_flamethrower(element: String):
	var particles = player.flamethrower_particles
	if not particles or not particles.color_ramp: return
	
	# Приводим ресурс к типу Gradient
	var gradient = particles.color_ramp as Gradient
	if not gradient: return
	
	match element:
		"1": # --- ОГОНЬ (Желтый -> Оранжевый -> Красный) ---
			gradient.set_color(0, Color(1.0, 0.9, 0.0)) # Бело-желтый старт
			gradient.set_color(1, Color(1.0, 0.4, 0.0)) # Оранжевый центр
			gradient.set_color(2, Color(0.8, 0.0, 0.0)) # Темно-красный хвост
			
		"2": # --- ВОДА / ПАР (Более густой и белый пар) ---
			gradient.set_color(0, Color(1.0, 1.0, 1.0)) # Чисто белый старт
			gradient.set_color(1, Color(0.92, 0.96, 1.0)) # Бело-парообразный (едва заметный оттенок голубого)
			gradient.set_color(2, Color(0.8, 0.8, 0.85)) # Светло-серый влажный дым
			
		"3": # --- КАМЕНЬ / КИСЛОТА (Ярко-салатовый -> Ядовито-зеленый -> Темный изумруд) ---
			gradient.set_color(0, Color(0.7, 1.0, 0.2)) # Салатовый старт
			gradient.set_color(1, Color(0.15, 0.8, 0.15)) # Ядовито-зеленый
			gradient.set_color(2, Color(0.05, 0.4, 0.05)) # Глубокий болотный цвет
			
		"4": # --- ВОЗДУХ (Небесно-голубой -> Бирюзовый -> Синий ураган) ---
			gradient.set_color(0, Color(0.65, 0.9, 1.0)) # Воздушный небесный
			gradient.set_color(1, Color(0.2, 0.6, 1.0)) # Бирюзово-синий
			gradient.set_color(2, Color(0.1, 0.3, 0.8)) # Ураганно-синий
