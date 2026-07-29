# time_manager.gd
extends Node

# Сигналы, чтобы другие объекты могли узнать о смене времени
signal minute_changed(m: int)
signal hour_changed(h: int)
signal day_changed(d: int)

# Константа: длительность реальных суток в секундах (1200 секунд = 20 минут)
const REAL_DAY_DURATION_SECS: float = 1200.0
# Сколько игровых минут проходит за 1 реальную секунду
const GAME_MINUTES_PER_REAL_SECOND: float = 1440.0 / REAL_DAY_DURATION_SECS

# Текущие показатели времени
var day: int = 1
var hour: int = 8      # Начнем игру в 8 утра
var minute: int = 0

var days_of_week: Array = ["Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота", "Воскресенье"]

var _minute_accumulator: float = 0.0

func _process(delta: float) -> void:
	# 1. Логика автоматического тика времени
	_minute_accumulator += delta * GAME_MINUTES_PER_REAL_SECOND
	if _minute_accumulator >= 1.0:
		var mins_to_add = int(_minute_accumulator)
		_minute_accumulator -= mins_to_add
		_add_minutes(mins_to_add)

	# 2. Логика перемотки времени стрелочками для тестов
	if Input.is_action_just_pressed("ui_up"): # Стрелочка Вверх
		_add_minutes(30) # Перематываем на 30 минут вперед
		_print_time_debug("Перемотка вперед (+30 мин)")
		
	if Input.is_action_just_pressed("ui_down"): # Стрелочка Вниз
		_add_minutes(-30) # Перематываем на 30 минут назад
		_print_time_debug("Перемотка назад (-30 мин)")

# Функция безопасного добавления минут (и перехода часов/дней)
func _add_minutes(amount: int) -> void:
	minute += amount
	
	# Обработка переполнения минут вперед
	while minute >= 60:
		minute -= 60
		_add_hours(1)
	
	# Обработка переполнения минут назад (для перемотки)
	while minute < 0:
		minute += 60
		_add_hours(-1)
		
	minute_changed.emit(minute)

# Функция добавления часов
func _add_hours(amount: int) -> void:
	hour += amount
	
	while hour >= 24:
		hour -= 24
		_add_days(1)
		
	while hour < 0:
		hour += 24
		_add_days(-1)
		
	hour_changed.emit(hour)

# Функция добавления дней
func _add_days(amount: int) -> void:
	day += amount
	if day < 1:
		day = 1 # Не даем уйти в нулевой или отрицательный день
	day_changed.emit(day)
	_print_time_debug("Новый день!")

# Получить текущий день недели текстом
func get_day_of_week_string() -> String:
	# Индекс дня недели (от 0 до 6)
	var index = (day - 1) % 7
	return days_of_week[index]

# Вывод времени в консоль для проверки
func _print_time_debug(message: String = "") -> void:
	var formatted_time = "%02d:%02d" % [hour, minute]
	var day_name = get_day_of_week_string()
	print(message, " [День ", day, " (", day_name, ") - ", formatted_time, "]")
