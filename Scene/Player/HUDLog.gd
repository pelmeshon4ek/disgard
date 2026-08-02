extends Control

@onready var log_text: RichTextLabel = $LogText

# Лимит строк на игровом экране
const MAX_HUD_MESSAGES: int = 2
var current_hud_messages: Array[String] = []

# Абсолютное время первого/последнего сообщения в игровых минутах
var last_message_total_minutes: int = -1
const TIMEOUT_MINUTES: int = 30

func _ready() -> void:
	if log_text:
		log_text.text = ""
		log_text.fit_content = false
	
	SystemLog.message_logged.connect(_on_message_logged)
	
	# Подключаемся к TimeManager (с поддержкой любого регистра имени)
	var tm = _get_time_manager()
	if tm and tm.has_signal("minute_changed"):
		tm.minute_changed.connect(_on_minute_changed)
	
	_load_last_messages()

# Хелпер для получения TimeManager
func _get_time_manager() -> Node:
	var tm = get_node_or_null("/root/TimeManager")
	if not tm:
		tm = get_node_or_null("/root/time_manager")
	return tm

# Считаем точные суммарные минуты с начала игры по часам
func _get_current_total_minutes() -> int:
	var tm = _get_time_manager()
	if tm:
		return (tm.day * 1440) + (tm.hour * 60) + tm.minute
	return 0

func _on_message_logged(formatted_bbcode: String) -> void:
	# Фиксируем точное время получения по часам
	last_message_total_minutes = _get_current_total_minutes()
	visible = true
	
	current_hud_messages.append(formatted_bbcode)
	if current_hud_messages.size() > MAX_HUD_MESSAGES:
		current_hud_messages.pop_front()
		
	_render_hud()

func _on_minute_changed(_m: int) -> void:
	_check_timeout()

# Проверяем, не прошло ли 30 минут по часам
func _check_timeout() -> void:
	if current_hud_messages.is_empty() or not visible or last_message_total_minutes == -1:
		return
		
	var current_total = _get_current_total_minutes()
	var elapsed_minutes = current_total - last_message_total_minutes
	
	# Если прошло 30 или более игровых минут по часам — скрываем!
	if elapsed_minutes >= TIMEOUT_MINUTES:
		_clear_and_hide_hud()

func _clear_and_hide_hud() -> void:
	current_hud_messages.clear()
	last_message_total_minutes = -1
	if log_text:
		log_text.text = ""
	visible = false

func _render_hud() -> void:
	if not log_text: return
	var full_text: String = ""
	for msg in current_hud_messages:
		full_text += msg + "\n"
	log_text.text = full_text

func _load_last_messages() -> void:
	current_hud_messages.clear()
	var history = SystemLog.history
	var start_idx = max(0, history.size() - MAX_HUD_MESSAGES)
	for i in range(start_idx, history.size()):
		current_hud_messages.append(history[i]["bbcode"])
		
	if current_hud_messages.is_empty():
		visible = false
	else:
		last_message_total_minutes = _get_current_total_minutes()
		_render_hud()
