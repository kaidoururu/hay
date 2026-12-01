extends Node
## Заглушка каркаса с логгером (П.2, BUILD 3_1; копия лога в Downloads —
## BUILD 3_2). Геймплея ещё нет: сцена показывает BUILD. Сбой запуска не
## закрывает игру молча: сбой пишется в crash_log.txt (Logger.error) и
## синхронизируется в Downloads, на экране — подсказка, где искать лог.

const BUILD := "3_2 лог в Downloads"

# Ожидаемое число звуков в assets/sounds (копия sounds/ из корня).
const WAV_COUNT := 17


func _ready() -> void:
	Logger.stage("сцена готова")
	if _prechecks():
		$VersionLabel.text = (
			"Игла в стоге сена\nBUILD: %s\nЗаглушка порта на Godot 4" % BUILD
		)
		# При нормальном старте лог уже в Downloads — без ожидания APK.
		Logger.sync_to_downloads()
	else:
		# Не молчаливое закрытие: показываем, где искать отчёт о сбое.
		$VersionLabel.visible = false
		$ErrorLabel.visible = true


## Проверки условий запуска — аналог try/except вокруг Game().run()
## в main.py pygame-версии. Каждая ошибка — в лог; на экран выводится
## «Ошибка, смотри crash_log.txt».
func _prechecks() -> bool:
	if not FileAccess.file_exists("res://scenes/main.tscn"):
		Logger.error("запуск: нет главной сцены res://scenes/main.tscn")
		return false
	if not DirAccess.dir_exists_absolute("res://assets/sounds"):
		Logger.error("запуск: нет папки звуков res://assets/sounds")
		return false
	var count := 0
	var dir := DirAccess.open("res://assets/sounds")
	if dir != null:
		dir.list_dir_begin()
		var name := dir.get_next()
		while name != "":
			if not dir.current_is_dir() and name.ends_with(".wav"):
				count += 1
			name = dir.get_next()
		dir.list_dir_end()
	if count != WAV_COUNT:
		Logger.error(
			"запуск: в assets/sounds %d WAV вместо %d" % [count, WAV_COUNT]
		)
		return false
	Logger.stage("проверки запуска: %d WAV на месте" % count)
	return true
