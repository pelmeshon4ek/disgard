class_name CityEventResource
extends Resource

@export var event_name: String = "Молитва в Храме"     ## Название мероприятия
@export_range(0, 23, 1) var start_hour: int = 12       ## Час начала (0-23)
@export_range(0, 59, 1) var start_minute: int = 0      ## Минута начала (0-59)
@export var duration_minutes: int = 60                 ## Длительность в минутах
@export var target_station_name: String = "GUILD"      ## Имя станции (например, GUILD, MARKET или Station_10)
@export var npc_action: String = "PRAYING"             ## Анимация/действие (PRAYING, SHOPPING, DRINKING)
