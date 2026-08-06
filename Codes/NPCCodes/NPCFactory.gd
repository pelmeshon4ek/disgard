@tool
class_name NPCFactory
extends Node3D

## Дефолтная сцена НПС (если папка с моделями пустая)
@export var default_npc_scene: PackedScene

@export_group("Список Фракций")
@export var factions: Array[FactionData] = []

@export_group("Шаг 1: Спавн Моделей")
## КНОПКА 1: Спавнит пустышек НПС в сцене
@export var button_1_spawn_base: bool = false:
	set(val):
		if val:
			spawn_base_npcs()
			button_1_spawn_base = false

@export_group("Шаг 2: Настройка Параметров")
## КНОПКА 2: Рандомизирует Имена, Уровни и Лица уже созданным НПС
@export var button_2_apply_data: bool = false:
	set(val):
		if val:
			apply_data_to_npcs()
			button_2_apply_data = false

@export_group("Очистка")
## КНОПКА 3: Удаляет созданных НПС
@export var button_clear: bool = false:
	set(val):
		if val:
			clear_all_factions()
			button_clear = false
			
			
func _ready() -> void:
	# Если мы запустили саму ИГРУ (а не работаем в редакторе)
	if not Engine.is_editor_hint():
		# Автоматически спавним и наполняем данные при старте игры!
		spawn_base_npcs()
		apply_data_to_npcs()	
		

# --- КНОПКА 1: СПАВН ПУСТЫШЕК ---
func spawn_base_npcs() -> void:
	clear_all_factions()
	
	if factions.is_empty():
		print("[NPCFactory] Список фракций пуст!")
		return

	for faction in factions:
		if faction == null: continue

		var faction_root := Node3D.new()
		faction_root.name = faction.faction_name
		add_child(faction_root)
		if Engine.is_editor_hint():
			faction_root.owner = get_tree().edited_scene_root

		var model_paths := _get_files_in_directory(faction.models_folder, ["tscn", "scn"])

		for i in range(faction.spawn_count):
			var npc_instance: Node3D = null
			
			if not model_paths.is_empty():
				var random_model_path = model_paths.pick_random()
				var loaded_scene = load(random_model_path) as PackedScene
				if loaded_scene:
					npc_instance = loaded_scene.instantiate()
			elif default_npc_scene:
				npc_instance = default_npc_scene.instantiate()

			if not npc_instance:
				print("[NPCFactory] Ошибка загрузки модели!")
				continue

			faction_root.add_child(npc_instance)
			if Engine.is_editor_hint():
				npc_instance.owner = get_tree().edited_scene_root

			# Раставляем по кругу
			var angle = (float(i) / faction.spawn_count) * TAU
			var radius = randf_range(2.0, 4.0)
			npc_instance.position = Vector3(cos(angle) * radius, 0, sin(angle) * radius)

	print("[NPCFactory] Кнопка 1: Спавн пустышек завершен!")

# --- КНОПКА 2: НАВЕШИВАНИЕ ИМЕН, УРОВНЕЙ И ЛИЦ ---
func apply_data_to_npcs() -> void:
	if get_child_count() == 0:
		print("[NPCFactory] Сначала нажмите Кнопку 1 (Спавн)!")
		return

	for faction_idx in range(factions.size()):
		var faction = factions[faction_idx]
		if faction == null or faction_idx >= get_child_count():
			continue

		var faction_root = get_child(faction_idx)
		var names_list := _load_names_from_txt(faction.names_file)
		var emotion_paths := _get_files_in_directory(faction.emotions_folder, ["png", "jpg", "jpeg", "webp"])

		var npcs = faction_root.get_children()
		for i in range(npcs.size()):
			var npc = npcs[i]

			# 1. Имя и Уровень
			var random_name = names_list.pick_random() if not names_list.is_empty() else "НПС_%d" % (i + 1)
			var random_level = randi_range(faction.min_level, faction.max_level)

			var nameplate = npc.find_child("EntityNameplate", true, false)
			if nameplate and nameplate.has_method("setup"):
				nameplate.setup(random_name, random_level)

			# 2. Рожицы
			if not emotion_paths.is_empty():
				_assign_random_emotions_to_npc(npc, emotion_paths)

 			# 3. Рандомный размер (Рост и Толщина)
			#var random_height = randf_range(0.7, 1.3) # Рост: от карлика до гиганта
			#var random_fatness = randf_range(0.8, 1.2) # Толщина
			#npc.scale = Vector3(random_fatness, random_height, random_fatness)

	print("[NPCFactory] Кнопка 2: Настройка имен, уровней и лиц завершена!")

func clear_all_factions() -> void:
	for child in get_children():
		child.free() # Мгновенное удаление старых узлов

# --- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ---
func _assign_random_emotions_to_npc(npc: Node3D, emotion_paths: Array[String]) -> void:
	var buckets := {
		"face_default": [],
		"face_talk": [],
		"face_surprise": [],
		"face_dead": [],
		"face_happy": [],
		"face_sad": [],
		"face_angry": [],
		"face_mmm": []
	}

	for path in emotion_paths:
		var file_name = path.get_file().to_lower()
		for key in buckets.keys():
			# Регистронезависимая проверка ключа (учитывая "Face_default" и "face_default")
			if key in file_name:
				buckets[key].append(path)
				break

	for key in buckets.keys():
		var available_textures: Array = buckets[key]
		if not available_textures.is_empty() and key in npc:
			var random_tex_path = available_textures.pick_random()
			var tex = load(random_tex_path) as Texture2D
			npc.set(key, tex)

	# Обновляем визуальное отображение лица прямо на Sprite3D
	var face_sprite = npc.find_child("Face", true, false)
	if face_sprite and "texture" in face_sprite and "face_default" in npc:
		face_sprite.texture = npc.face_default

func _load_names_from_txt(file_path: String) -> Array[String]:
	var names: Array[String] = []
	if file_path.is_empty() or not FileAccess.file_exists(file_path):
		return names
		
	var file = FileAccess.open(file_path, FileAccess.READ)
	while not file.eof_reached():
		var line = file.get_line().strip_edges()
		if not line.is_empty():
			names.append(line)
	file.close()
	return names

func _get_files_in_directory(dir_path: String, valid_exts: Array[String]) -> Array[String]:
	var file_list: Array[String] = []
	if dir_path.is_empty() or not DirAccess.dir_exists_absolute(dir_path):
		return file_list
		
	var dir = DirAccess.open(dir_path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and not file_name.ends_with(".import"):
				var ext = file_name.get_extension().to_lower()
				if ext in valid_exts:
					file_list.append(dir_path.path_join(file_name))
			file_name = dir.get_next()
		dir.list_dir_end()
	return file_list
