extends Node
## Заглушка каркаса с логгером (П.2, BUILD 3_1; копия лога в Downloads —
## BUILD 3_2; починка проверок на APK — BUILD 3_3). Геймплея ещё нет:
## сцена показывает BUILD. Сбой запуска не закрывает игру молча: сбой
## пишется в crash_log.txt (Logger.error) и синхронизируется в
## Downloads, на экране — подсказка, где искать лог.
##
## BUILD 3_3: в экспортированном APK FileAccess.file_exists("res://…")
## не находит ресурсы (PCK хранит их иначе) — проверки переведены на
## ResourceLoader.exists(), подсчёт WAV заменён списком имён: в PCK
## импортированные файлы лежат как *.wav.remap.

const BUILD := "3_3 починка запуска на APK"

# Ожидаемые звуки в assets/sounds (копия sounds/ из корня, 17 файлов).
const WAV_NAMES := [
	"antidote", "bandage", "bite", "close_panel", "clover", "compass",
	"dig", "energy", "error", "fanfare", "open_panel", "pick_antidote",
	"pick_bandage", "poison", "sell", "stone", "ui_tick",
]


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
## «Ошибка, смотри crash_log.txt». Ресурсы проверяем через
## ResourceLoader.exists(): работает и в редакторе, и в PCK.
func _prechecks() -> bool:
	if not ResourceLoader.exists("res://scenes/main.tscn"):
		Logger.error("запуск: нет главной сцены res://scenes/main.tscn")
		return false
	for wname in WAV_NAMES:
		var path := "res://assets/sounds/%s.wav" % wname
		if not ResourceLoader.exists(path):
			Logger.error("запуск: нет звука %s" % path)
			return false
	Logger.stage("проверки запуска: %d WAV на месте" % WAV_NAMES.size())
	return true
