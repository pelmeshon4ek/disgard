extends Node
class_name MagicManager

# Ссылки на игрока и UI
@onready var player: CharacterBody3D = get_parent()
@onready var glitch_console_label: Label = $"../HUD/UI_Root/SpellBookMenu/VBoxContainer/TabContainer/Digital Glitch/VBoxContainer/GlitchConsoleLabel"

# Настройки ввода
var current_code_string: String = ""
const MAX_CODE_LENGTH: int = 16 # Увеличили лимит под пробелы и длинные цепочки

# --- ОБРАБОТКА ВВОДА С КЛАВИАТУРЫ / ИНТЕРФЕЙСА ---
func process_magic_input(action_name: String) -> void:
	match action_name:
		"code_1": _add_digit("1")
		"code_2": _add_digit("2")
		"code_3": _add_digit("3")
		"code_4": _add_digit("4")
		"code_space": _add_digit(" ") # Поддержка пробела для грамматики спеллов
		"code_enter": _execute_code()
		"code_backspace": _remove_last_digit()

func _add_digit(digit: String) -> void:
	# Запрещаем ставить пробел самым первым символом или два пробела подряд
	if digit == " ":
		if current_code_string.is_empty() or current_code_string.ends_with(" "):
			return

	if current_code_string.length() < MAX_CODE_LENGTH:
		current_code_string += digit
		_update_console_ui()

func _remove_last_digit() -> void:
	if current_code_string.length() > 0:
		current_code_string = current_code_string.substr(0, current_code_string.length() - 1)
		_update_console_ui()

func _update_console_ui() -> void:
	if glitch_console_label:
		glitch_console_label.text = "ВВОД: " + current_code_string + "_"

func cast_spell_by_code(code_string: String) -> void:
	current_code_string = code_string
	_execute_code()

# --- ЯДРО ВЫПОЛНЕНИЯ (ДЕЛЕГИРОВАНИЕ) ---
func _execute_code() -> void:
	var clean_code = current_code_string.strip_edges()
	if clean_code.is_empty(): return

	# 1. Проверяем особые рецепты
	if SpecialRecipes.execute_recipe(clean_code, player, self):
		_finish_cast()
		return

	# 2. Процедурный каст: если сработал успешно (true) — сохраняем в хотбар
	if SpellParser.execute_procedural(clean_code, player, self):
		_finish_cast()
	else:
		# Если ошибка ввода или нет маны — ПРОСТО СБРАСЫВАЕМ ВВОД без сохранения в хотбар!
		print("МЕНЕДЖЕР: Ошибка каста! Мана не потрачена, хотбар не забит.")
		reset_input()
		
func _finish_cast() -> void:
	# Сохраняем код заклинания ДО того, как очистим строку
	var spell_to_save = current_code_string.strip_edges()
	
	# Проверяем наличие переменной magic_hotbar прямо у игрока
	if player and player.get("magic_hotbar") != null:
		print("МЕНЕДЖЕР: Отправляем заклинание '%s' в хотбар..." % spell_to_save)
		player.magic_hotbar.add_spell_to_hotbar(spell_to_save)
	else:
		print("ОШИБКА: Менеджер магии не увидел magic_hotbar у игрока!")
	
	# Сбрасываем строку ввода
	current_code_string = ""
	_update_console_ui()

func reset_input() -> void:
	current_code_string = ""
	_update_console_ui()
