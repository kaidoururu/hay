extends Node
## Автозагрузка-логгер (П.2, BUILD 3_1; синхронизация лога в Downloads —
## BUILD 3_2; починка дат и проверок на APK — BUILD 3_3). Аналог log_crash из pygame-версии (r20): на APK консоль
## бывает недоступна, поэтому отчёт сначала дописывается в
## crash_log.txt, потом печатается в консоль. Логгер — ПЕРВЫЙ в списке
## автозагрузок: метки ранних этапов старта попадают в лог даже при
## падении до запуска игры.

const LOG_PATH := "user://crash_log.txt"
const LOG_MAX_BYTES := 64 * 1024  # старые записи обрезаем, лог не разрастается
const LOG_KEEP_BYTES := 32 * 1024  # при обрезке оставляем свежую половину
const SYNC_NAME := "igla_crash_log.txt"

# Путь к Downloads вычисляем один раз; при неудаче записи попытки
# прекращаются: лог остаётся в user:// — это рабочее состояние.
var _sync_dir_path := ""
var _sync_probed := false
var _sync_failed := false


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
## Сбой сам синхронизирует копию лога в Downloads — отдельно вызывать
## не надо.
func error(text: String) -> void:
	_write("ОШИБКА: %s" % text)
	printerr("ОШИБКА: %s" % text)
	sync_to_downloads()


## Свежая копия crash_log.txt -> Downloads как igla_crash_log.txt.
## Каждая синхронизация ПЕРЕЗАПИСЫВАЕТ файл: в Downloads всегда самая
## свежая версия. user:// на Android — внутренняя папка приложения,
## обычный файл-менеджер туда не заглянет, поэтому копия нужна.
func sync_to_downloads() -> void:
	if _sync_failed or not FileAccess.file_exists(LOG_PATH):
		return
	var dir := _downloads_dir()
	if dir == "":
		_sync_fail("папка Downloads недоступна на этой платформе")
		return
	var src := FileAccess.open(LOG_PATH, FileAccess.READ)
	if src == null:
		_sync_fail("не удалось открыть %s для чтения" % LOG_PATH)
		return
	var text := src.get_as_text()
	src.close()
	var dst_path := dir.path_join(SYNC_NAME)
	var dst := FileAccess.open(dst_path, FileAccess.WRITE)
	if dst == null:
		_sync_fail("запись в %s не удалась (нужно разрешение WRITE_EXTERNAL_STORAGE, см. П.19)" % dst_path)
		return
	dst.store_string(text)
	dst.flush()
	dst.close()
	_write("синхронизация лога: копия записана в %s" % dst_path)


func _downloads_dir() -> String:
	if not _sync_probed:
		_sync_probed = true
		_sync_dir_path = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	return _sync_dir_path


## Причина неудачи — одна отметка в лог, дальше синхронизацию не пробуем.
func _sync_fail(reason: String) -> void:
	_sync_failed = true
	_write("синхронизация лога: %s — копия не записана, лог остаётся в user://" % reason)


func _stamp() -> String:
	# get_datetime_dict_from_system, а не get_time_dict_from_system:
	# у последнего нет day/month/year — в блоке лога были пустые даты.
	var d := Time.get_datetime_dict_from_system()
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
