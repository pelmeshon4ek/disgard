extends Node
class_name MagicManager

# Ссылки на игрока и UI
@onready var player: CharacterBody3D = get_parent()
@onready var glitch_console_label: Label = get_node_or_null("../HUD/UI_Root/SpellBookMenu/VBoxContainer/TabContainer/Digital Glitch/VBoxContainer/GlitchConsoleLabel") as Label

# Настройки ввода
var current_code_string: String = ""
const MAX_CODE_LENGTH: int = 16 

# --- ОБРАБОТКА ВВОДА С КЛАВИАТУРЫ / ИНТЕРФЕЙСА ---
func process_magic_input(action_name: String) -> void:
	match action_name:
		"code_1": _add_digit("1")
		"code_2": _add_digit("2")
		"code_3": _add_digit("3")
		"code_4": _add_digit("4")
		"code_5": _add_digit("5") # ☀️ Свет
		"code_6": _add_digit("6") # 🌑 Тьма / Кровь
		"code_7": _add_digit("7") # ⚡ Энергия
		"code_8": _add_digit("8") # 🌌 Пустота
		"code_space": _add_digit(" ") 
		"code_enter": _execute_code()
		"code_backspace": _remove_last_digit()

# 🛑 СТРОГАЯ ФИЗИЧЕСКАЯ БЛОКИРОВКА ПО БЛОКАМ (2 / 4 / 4)
func _add_digit(digit: String) -> void:
	var blocks = current_code_string.split(" ")

	# --- 1. ПРАВИЛА ДЛЯ ПРОБЕЛА ---
	if digit == " ":
		# Нельзя ставить пробел самым первым
		if current_code_string.is_empty():
			return
		# Нельзя ставить два пробела подряд
		if current_code_string.ends_with(" "):
			return
		# Нельзя создавать больше 3 блоков (максимум 2 пробела)
		if blocks.size() >= 3:
			return
		# Блок формы ОБЯЗАН содержать ровно 2 цифры перед пробелом! (Нельзя сделать '4 ')
		if blocks.size() == 1 and blocks[0].length() < 2:
			return

	# --- 2. ПРАВИЛА ДЛЯ ЦИФР (1, 2, 3, 4) ---
	else:
		# 1-Й БЛОК (ФОРМА): Ровно 2 цифры! (например, 41)
		if blocks.size() == 1:
			if blocks[0].length() >= 2:
				return # 🛑 БЛОКИРУЕМ! Пока не нажмут пробел, 3-я цифра не напечатается!
		
		# 2-Й БЛОК (СТИХИЯ): Максимум 4 цифры! (например, 1111)
		elif blocks.size() == 2:
			if blocks[1].length() >= 4:
				return # 🛑 БЛОКИРУЕМ! 5-я цифра не напечатается!
		
		# 3-Й БЛОК (МОДИФИКАТОР): Максимум 4 цифры!
		elif blocks.size() == 3:
			if blocks[2].length() >= 4:
				return # 🛑 БЛОКИРУЕМ!
		
		else:
			return

	# Если все проверки пройдены — символу разрешено появиться!
	current_code_string += digit
	_update_console_ui()

func _remove_last_digit() -> void:
	if current_code_string.length() > 0:
		current_code_string = current_code_string.substr(0, current_code_string.length() - 1)
		_update_console_ui()

func _update_console_ui() -> void:
	if glitch_console_label:
		glitch_console_label.text = "ВВОД: " + current_code_string + "_"
	
	# Передаем набранный текст в главную 3D панель MagicMenu
	if player and player.get("magic_menu") != null and player.magic_menu:
		player.magic_menu.update_console_text(current_code_string)

func cast_spell_by_code(code_string: String) -> void:
	current_code_string = code_string
	_execute_code()

# --- ЯДРО ВЫПОЛНЕНИЯ (ДЕЛЕГИРОВАНИЕ) ---
func _execute_code() -> void:
	var clean_code = current_code_string.strip_edges()
	if clean_code.is_empty(): return

	# 2. Процедурный каст
	if SpellParser.execute_procedural(clean_code, player, self):
		_finish_cast()
	else:
		print("МЕНЕДЖЕР: Ошибка каста! Мана не потрачена, хотбар не забит.")
		reset_input()
		
func _finish_cast() -> void:
	var spell_to_save = current_code_string.strip_edges()
	
	if player and player.get("magic_hotbar") != null:
		print("МЕНЕДЖЕР: Отправляем заклинание '%s' в хотбар..." % spell_to_save)
		player.magic_hotbar.add_spell_to_hotbar(spell_to_save)
	else:
		print("ОШИБКА: Менеджер магии не увидел magic_hotbar у игрока!")
	
	current_code_string = ""
	_update_console_ui()

func reset_input() -> void:
	current_code_string = ""
	_update_console_ui()
