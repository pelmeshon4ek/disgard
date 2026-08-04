extends Control
class_name LeftUI

signal stat_upgrade_requested(stat_name: String)

# 1. Шапка профиля (вверху)
@onready var stats_display: RichTextLabel = %StatsDisplay

# 2. Основные статы и кнопки
@onready var class_label: Label = %ClassLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var points_label: Label = %PointsLabel

@onready var str_label: Label = %StrLabel
@onready var per_label: Label = %PerLabel
@onready var end_label: Label = %EndLabel
@onready var cha_label: Label = %ChaLabel
@onready var int_label: Label = %IntLabel
@onready var luk_label: Label = %LukLabel
@onready var agi_label: Label = %AgiLabel

@onready var str_button: Button = %StrButton
@onready var per_button: Button = %PerButton
@onready var end_button: Button = %EndButton
@onready var cha_button: Button = %ChaButton
@onready var int_button: Button = %IntButton
@onready var luk_button: Button = %LukButton
@onready var agi_button: Button = %AgiButton

@onready var scroll_container: ScrollContainer = $PanelContainer/MarginContainer/ScrollContainer

# 3. Достижения и Кошелек (внизу)
@onready var achievements_display: RichTextLabel = %AchievementsDisplay
@onready var wallet_display: RichTextLabel = %WalletDisplay

func _ready() -> void:
	_connect_btn(str_button, "str")
	_connect_btn(per_button, "per")
	_connect_btn(end_button, "end")
	_connect_btn(cha_button, "cha")
	_connect_btn(int_button, "int")
	_connect_btn(luk_button, "luk")
	_connect_btn(agi_button, "agi")

func _connect_btn(btn: Button, stat_name: String) -> void:
	if btn:
		btn.pressed.connect(func(): stat_upgrade_requested.emit(stat_name))

func update_stats_ui(data: Dictionary) -> void:
	# 1. ОЧЕНЬ КРУПНОЕ ИМЯ И ЗВАНИЕ
	if stats_display:
		stats_display.text = """[font_size=42][b] %s[/b][/font_size] [font_size=36](%d-й ур.)[/font_size]
[font_size=36][color=gray]Звание: [color=gold][%s][/color][/color][/font_size]
""" % [
			data.get("name", "???"),
			data.get("level", 1),
			data.get("title", "Первооткрыватель")
		]

	# 2. КЛАСС, ОПЫТ И СТАТЫ
	if class_label: class_label.text = "Класс: " + str(data.get("class", "Предвестник"))
	if points_label: points_label.text = "Свободных очков: " + str(data.get("free_points", 0))
	
	# 🎯 ОБНОВЛЕНИЕ ПОЛОСЫ ОПЫТА (EXP BAR)
	if exp_bar and data.has("exp") and data.has("max_exp"):
		var cur_exp = data.get("exp", 0)
		var max_exp_val = max(data.get("max_exp", 100), 1) # Защита от деления на 0
		
		exp_bar.max_value = max_exp_val
		exp_bar.value = cur_exp
		exp_bar.show_percentage = true # Включаем % на полоске
		
		# Если внутри ExpBar есть текст-ярлык для вывода точных цифр
		var exp_label = exp_bar.get_node_or_null("ExpLabel") as Label
		if exp_label:
			var percent = int((float(cur_exp) / float(max_exp_val)) * 100.0)
			exp_label.text = "%d / %d (%d%%)" % [cur_exp, max_exp_val, percent]
			
		exp_bar.queue_redraw() # Заставляем UI мгновенно перерисовать цветную полоску

	if str_label: str_label.text = "Сила: " + str(data.get("str", 1))
	if per_label: per_label.text = "Восприятие: " + str(data.get("per", 1))
	if end_label: end_label.text = "Выносливость: " + str(data.get("end", 1))
	if cha_label: cha_label.text = "Харизма: " + str(data.get("cha", 1))
	if int_label: int_label.text = "Интеллект: " + str(data.get("int", 1))
	if luk_label: luk_label.text = "Удача: " + str(data.get("luk", 1))
	if agi_label: agi_label.text = "Ловкость: " + str(data.get("agi", 1))

	# 3. ДОСТИЖЕНИЯ
	if achievements_display and data.has("achievements"):
		var ach_list: Array = data["achievements"]
		if ach_list.is_empty():
			achievements_display.visible = false
		else:
			achievements_display.visible = true
			var text_builder: String = "\n[font_size=32][color=gold][b]🏆 ДОСТИЖЕНИЯ[/b][/color][/font_size]\n"
			for ach in ach_list:
				text_builder += """[font_size=34][color=orange]• %s[/color][/font_size]
[font_size=29][i][color=gray]%s[/color][/i][/font_size]
[font_size=29][color=lime]Бонус: %s[/color][/font_size]
""" % [ach["title"], ach["description"], ach["bonus_text"]]
			achievements_display.text = text_builder

	# 4. ВТОРОСТЕПЕННЫЕ СТАТЫ И КОШЕЛЕК
	if wallet_display:
		wallet_display.text = """
[font_size=35][color=yellow][b] ВТОРОСТЕПЕННЫЕ ПАРАМЕТРЫ[/b][/color]
• Регенерация HP: [color=green]%.1f / сек[/color]
• Базовый урон: [color=red]%d[/color]

[color=gold][b] КОШЕЛЕК[/b][/color]
🟡 [b]%d[/b] Золота  ⚪ [b]%d[/b] Серебра  🟤 [b]%d[/b] Медь[/font_size]
""" % [
			data.get("hp_regen", 0.5), data.get("base_damage", 10),
			data.get("gold", 12), data.get("silver", 45), data.get("copper", 80)
		]

	# Кнопки +
	var has_points = data.get("free_points", 0) > 0
	for btn in [str_button, per_button, end_button, cha_button, int_button, luk_button, agi_button]:
		if btn: btn.visible = has_points

func scroll_menu(up: bool) -> void:
	if scroll_container:
		scroll_container.scroll_vertical += -45 if up else 45
