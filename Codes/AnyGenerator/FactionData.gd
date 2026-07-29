class_name FactionData
extends Resource

@export var faction_name: String = "Новая Фракция"

@export_group("Уровни (LitRPG)")
@export_range(1, 100) var min_level: int = 1
@export_range(1, 100) var max_level: int = 10

@export_group("Настройки Спавна")
@export var spawn_count: int = 5

@export_group("Пути к Ресурсам (Папки и Файлы)")
## Выбери папку, где лежат .tscn сцены моделей тела/одежды
@export_dir var models_folder: String = ""

## Выбери папку с текстурами лиц (.png / .jpg)
@export_dir var emotions_folder: String = ""

## Выбери .txt файл со списком имён (каждое имя с новой строки)
@export_file("*.txt") var names_file: String = ""
