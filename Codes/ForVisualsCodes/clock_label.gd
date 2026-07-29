# clock_label.gd
extends Label

func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() and has_node("/root/TimeManager"):
		var day_name = TimeManager.get_day_of_week_string()
		
		# Форматируем текст в три строки с помощью \n
		# %d:%02d убирает ноль перед часом (будет 8:00, а не 08:00)
		text = "День %d\n%s\n%d:%02d" % [
			TimeManager.day,
			day_name,
			TimeManager.hour,
			TimeManager.minute
		]
