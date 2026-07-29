extends PanelContainer

# Какая страница сейчас изучается (1, 2 или 3). Автоматически синхронизируется с табом.
var current_page_num: int = 1
# Какая именно сторона сейчас активна для изучения ("left" или "right")
var current_side: String = "left"

# Массив для сохранения изученных страниц (чтобы шкала стояла на 100%)
var learned_pages: Array = []

# База данных заклинаний
const BOOK_DATA = {
	"rookie_chronicles": {
		1: {
			"left": """« О Г Н Е Н Н Ы Й   Ш А Р   
[ Ш К О Л А   Р А З Р У Ш Е Н И Я ]

Сгусток первородного пламени, сотканный из 
чистой магической энергии стихий. 
Заклинатель концентрирует потоки маны в 
своих ладонях, придавая им форму оранжевой 
пылающей сферы.

Для успешного сотворения требуется 
первый уровень. Код: B1. 
Чтобы изучить, удерживайте F. »""",

			"right": """« Л Е Д Я Н О Й   Ш И П   
[ Ш К О Л А   Р А З Р У Ш Е Н И Я ]

Локальное понижение энтропии. Молекулярное 
замедление формирует острый кристалл льда, 
пробивающий физическую защиту врагов.

Для успешного сотворения требуется 
первый уровень. Код: B2. 
Чтобы изучить, удерживайте F. »"""
		},
		2: {
			"left": """« И С К Р А   
[ Ш К О Л А   Р А З Р У Ш Е Н И Я ]

Электрический импульс малой мощности. 
Дестабилизирует структуру противника и 
наносит урон молнией. Код: B3. »""",

			"right": """« С Ф Е Р А   С В Е Т А   
[ Ш К О Л А   И Л Л Ю З И Й ]

Фотонный сдвиг первого порядка. Освещает 
путь во тьме и ослепляет белые структуры 
на ближней дистанции. Код: B4. »"""
		},
		3: {
			"left": "РАЗВОРОТ 3 (ЛЕВОЕ ЗАКЛИНАНИЕ)\n\nОписание пятого заклинания свитка.",
			"right": "РАЗВОРОТ 3 (ПРАВОЕ ЗАКЛИНАНИЕ)\n\nОписание шестого заклинания свитка."
		}
	}
}

func _ready() -> void:
	# Связываем встроенные стрелочки левого таб-контейнера с нашей новой функцией
	var left_tab = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer")
	if left_tab:
		left_tab.tab_changed.connect(_on_left_tab_changed)
	reset_all_progress()
	_update_tab_locks() 

# Вызывается, когда игрок САМ листает левую страницу стрелочками интерфейса
func _on_left_tab_changed(tab_index: int) -> void:
	# Принудительно меняем текущий изучаемый разворот под ту вкладку, которую открыл игрок
	current_page_num = tab_index + 1
	
	# Проверяем, выучена ли левая страница этого разворота. Если нет — учим её, если да — переходим на правую.
	if not learned_pages.has(str(current_page_num) + "_left"):
		current_side = "left"
	else:
		current_side = "right"
		
	# Синхронизируем видимость правых листов в VBoxContainerRight
	_sync_tabs_and_view()


# Вызывается игроком при открытии книги на Е
func open_book(book_id: String) -> void:
	reset_all_progress()
	_update_current_study_target()
	
	if BOOK_DATA.has(book_id):
		var book = BOOK_DATA[book_id]
		
		# Заполнение текстов левых страниц
		var label_l1 = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page1/ContainerPg1Left/Label")
		if label_l1 and book.has(1): label_l1.text = book[1]["left"]
		var label_l2 = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page2/ContainerPg2Left/Label")
		if label_l2 and book.has(2): label_l2.text = book[2]["left"]
		var label_l3 = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page3/ContainerPg3Left/Label")
		if label_l3 and book.has(3): label_l3.text = book[3]["left"]
		
		# Заполнение текстов правых страниц
		var label_r1 = get_node_or_null("PanelRight/VBoxContainerRight/Page1Right1/ContainerPg1Right/Label")
		if label_r1 and book.has(1): label_r1.text = book[1]["right"]
		var label_r2 = get_node_or_null("PanelRight/VBoxContainerRight/Page2Right2/ContainerPg2Right/Label")
		if label_r2 and book.has(2): label_r2.text = book[2]["right"]
		var label_r3 = get_node_or_null("PanelRight/VBoxContainerRight/Page3Right3/ContainerPg3Right/Label")
		if label_r3 and book.has(3): label_r3.text = book[3]["right"]
		_update_tab_locks() 

# Умная функция, которая сама определяет, что мы сейчас должны учить по порядку
func _update_current_study_target() -> void:
	# Проверяем последовательно каждый разворот (1, 2, 3)
	for page in range(1, 4):
		if not learned_pages.has(str(page) + "_left"):
			current_page_num = page
			current_side = "left"
			_sync_tabs_and_view()
			return
		if not learned_pages.has(str(page) + "_right"):
			current_page_num = page
			current_side = "right"
			_sync_tabs_and_view()
			return
			
	# Если вообще всё выучено, стопорим на последней странице
	current_page_num = 3
	current_side = "right"
	_sync_tabs_and_view()

# Физически перелистывает контейнеры на нужный разворот
func _sync_tabs_and_view() -> void:
	var left_tab = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer")
	if left_tab: left_tab.current_tab = current_page_num - 1
	
	var page1 = get_node_or_null("PanelRight/VBoxContainerRight/Page1Right1")
	var page2 = get_node_or_null("PanelRight/VBoxContainerRight/Page2Right2")
	var page3 = get_node_or_null("PanelRight/VBoxContainerRight/Page3Right3")
	
	if page1: page1.visible = (current_page_num == 1)
	if page2: page2.visible = (current_page_num == 2)
	if page3: page3.visible = (current_page_num == 3)

# Сброс всех шкал прогресса (кроме уже изученных страниц)
func reset_all_progress() -> void:
	var bar_l1 = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page1/ContainerPg1Left/ReadingProgressBar1Left")
	if bar_l1 and not learned_pages.has("1_left"): bar_l1.value = 0.0
	var bar_l2 = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page2/ContainerPg2Left/ReadingProgressBar2Left")
	if bar_l2 and not learned_pages.has("2_left"): bar_l2.value = 0.0
	var bar_l3 = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page3/ContainerPg3Left/ReadingProgressBar3Left")
	if bar_l3 and not learned_pages.has("3_left"): bar_l3.value = 0.0
	
	var bar_r1 = get_node_or_null("PanelRight/VBoxContainerRight/Page1Right1/ContainerPg1Right/ReadingProgressBar1Right")
	if bar_r1 and not learned_pages.has("1_right"): bar_r1.value = 0.0
	var bar_r2 = get_node_or_null("PanelRight/VBoxContainerRight/Page2Right2/ContainerPg2Right/ReadingProgressBar2Right")
	if bar_r2 and not learned_pages.has("2_right"): bar_r2.value = 0.0
	var bar_r3 = get_node_or_null("PanelRight/VBoxContainerRight/Page3Right3/ContainerPg3Right/ReadingProgressBar3Right")
	if bar_r3 and not learned_pages.has("3_right"): bar_r3.value = 0.0

# Функция получения активного прогресс-бара по прямым ссылкам
func get_current_progress_bar() -> ProgressBar:
	if current_side == "left":
		if current_page_num == 1: return get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page1/ContainerPg1Left/ReadingProgressBar1Left")
		if current_page_num == 2: return get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page2/ContainerPg2Left/ReadingProgressBar2Left")
		if current_page_num == 3: return get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer/Page3/ContainerPg3Left/ReadingProgressBar3Left")
	else:
		if current_page_num == 1: return get_node_or_null("PanelRight/VBoxContainerRight/Page1Right1/ContainerPg1Right/ReadingProgressBar1Right")
		if current_page_num == 2: return get_node_or_null("PanelRight/VBoxContainerRight/Page2Right2/ContainerPg2Right/ReadingProgressBar2Right")
		if current_page_num == 3: return get_node_or_null("PanelRight/VBoxContainerRight/Page3Right3/ContainerPg3Right/ReadingProgressBar3Right")
	return null

# Функция, которая жестко контролирует доступ к разворотам по правилам ЛитRPG
func _update_tab_locks() -> void:
	var left_tab = get_node_or_null("PanelLeft/VBoxContainerLeft/TabContainer")
	if not left_tab: return
	
	# Проверяем, пройдена ли вся книга полностью (выучена ли последняя 3 страница справа)
	var is_book_fully_completed = learned_pages.has("3_right")
	
	if is_book_fully_completed:
		# Если книга пройдена на 100% — полностью разблокируем ВСЕ вкладки для чтения
		left_tab.set_tab_disabled(0, false)
		left_tab.set_tab_disabled(1, false)
		left_tab.set_tab_disabled(2, false)
	else:
		# --- ЛОГИКА ДЛЯ 1 РАЗВОР ОТА ---
		# Первая страница доступна всегда
		left_tab.set_tab_disabled(0, false) 
		
		# --- ЛОГИКА ДЛЯ 2 РАЗВОР ОТА ---
		# Вторая страница откроется только если на 1-м развороте выучена правая страница
		if learned_pages.has("1_right"):
			left_tab.set_tab_disabled(1, false)
		else:
			left_tab.set_tab_disabled(1, true)
			
		# --- ЛОГИКА ДЛЯ 3 РАЗВОР ОТА ---
		# Третья страница откроется только если на 2-м развороте выучена правая страница
		if learned_pages.has("2_right"):
			left_tab.set_tab_disabled(2, false)
		else:
			left_tab.set_tab_disabled(2, true)
