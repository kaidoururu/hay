extends Node
## Автозагрузка-логгер (П.2, BUILD 3_1).
## Аналог log_crash из pygame-версии (r20): на APK консоль бывает
## недоступна, поэтому отчёт сначала дописывается в crash_log.txt,
## потом печатается в консоль. Логгер — ПЕРВЫЙ в списке автозагрузок:
## метки ранних этапов старта попадают в лог даже при падении до
## запуска игры.

const LOG_PATH := "user://crash_log.txt"
const LOG_MAX_BYTES := 64 * 1024  # старые записи обрезаем, лог не разрастается
const LOG_KEEP_BYTES := 32 * 1024  # при обрезке оставляем свежую половину


func _ready() -> void:
	# Метки ранних этапов: что успело выполниться до сбоя — видно в логе.
	stage("логгер запущен")
	stage("движок %s, платформа %s" % [_version(), OS.get_name()])


## Обычная запись: этап старта или заметка.
func log(text: String) -> void:
	_write(text)


## Отметка этапа старта: окно, шрифты, звуки, сохранение, поле, UI,
## подогрев кэшей — порядок как в game_core.__init__ pygame-версии.
## Падение между двумя stage() сразу указывает на этап.
func stage(name: String) -> void:
	_write("этап: %s — ok" % name)


## Сбой: в лог и в консоль (консоль — вторая очередь, как в r20).
func error(text: String) -> void:
	_write("ОШИБКА: %s" % text)
	printerr("ОШИБКА: %s" % text)


func _stamp() -> String:
	var d := Time.get_time_dict_from_system()
	return "%02d.%02d.%04d %02d:%02d:%02d" % [
		d.day, d.month, d.year, d.hour, d.minute, d.second,
	]


func _version() -> String:
	var v := Engine.get_version_info()
	return "%d.%d.%d" % [v.major, v.minor, v.patch]


func _write(text: String) -> void:
	var block := "===== %s =====\n%s\n\n" % [_stamp(), text]
	var old := ""
	if FileAccess.file_exists(LOG_PATH):
		var fr := FileAccess.open(LOG_PATH, FileAccess.READ)
		if fr != null:
			old = fr.get_as_text()
	if old.length() > LOG_MAX_BYTES:
		old = old.substr(old.length() - LOG_KEEP_BYTES)
	var fw := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if fw == null:
		# Файл не открылся (на APK такое бывает) — страховка в консоль.
		printerr(block)
		return
	fw.store_string(old + block)
	# Принудительный сброс на диск: падение не теряет свежий блок.
	fw.flush()
	fw.close()
