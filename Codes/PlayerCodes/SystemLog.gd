extends Node

# Сигнал, который испускается при добавлении любого сообщения
signal message_logged(formatted_bbcode: String)

# Максимальное количество сообщений в истории (для полной вкладки логов)
const MAX_HISTORY_SIZE: int = 50

# Массив для хранения истории всех логов
var history: Array[Dictionary] = []

# Хелпер для получения текущего времени из TimeManager
func _get_timestamp() -> String:
	# Если в проекте есть TimeManager (Autoload)
	if Engine.has_singleton("TimeManager") or get_node_or_null("/root/TimeManager"):
		var tm = get_node("/root/TimeManager")
		return "%02d:%02d" % [tm.hour, tm.minute]
	return "00:00"

# Главный метод добавления записи в лог
func add_entry(text: String, category: String = "INFO") -> void:
	var timestamp = _get_timestamp()
	var formatted_bbcode: String = ""
	
	match category.to_upper():
		"SYSTEM": # Системные события (Уровни, ачивки, квесты)
			formatted_bbcode = "[color=gray][%s][/color] [color=gold][b]🏆 [СИСТЕМА]:[/b] %s[/color]" % [timestamp, text]
			
		"COMBAT": # Боевые события (Урон, убийства)
			formatted_bbcode = "[color=gray][%s][/color] [color=ff5555][b]⚔️ [БОЙ]:[/b] %s[/color]" % [timestamp, text]
			
		"ACHIEVEMENT": # Особые достижения
			formatted_bbcode = "[color=gray][%s][/color] [color=orange][b]🌟 [ДОСТИЖЕНИЕ]:[/b] %s[/color]" % [timestamp, text]
			
		_: # Обычные инфо-сообщения / Дебаг
			formatted_bbcode = "[color=gray][%s][/color] [color=cyan][INFO]: %s[/color]" % [timestamp, text]

	# Сохраняем в историю
	var entry = {
		"timestamp": timestamp,
		"text": text,
		"category": category,
		"bbcode": formatted_bbcode
	}
	
	history.append(entry)
	if history.size() > MAX_HISTORY_SIZE:
		history.pop_front()
		
	# Выводим в обычную консоль Godot (чтобы не терять print)
	print("[LOG] ", text)
	
	# Оповещаем все UI-виджеты
	message_logged.emit(formatted_bbcode)

# Быстрые методы-хелперы для удобного вызова из любого места:
func log_system(text: String) -> void:
	add_entry(text, "SYSTEM")

func log_combat(text: String) -> void:
	add_entry(text, "COMBAT")

func log_info(text: String) -> void:
	add_entry(text, "INFO")
	
func log_achievement(text: String) -> void:
	add_entry(text, "ACHIEVEMENT")

# Получить весь лог единым BBCode текстом (для окна характеристик)
func get_full_history_bbcode() -> String:
	var full_text: String = ""
	for entry in history:
		full_text += entry["bbcode"] + "\n"
	return full_text
