class_name LocalizationManagerImpl
extends Node

signal locale_changed(locale: String)

static var _instance: LocalizationManagerImpl

var _current_locale: String = "en"
var _locales: Array[String] = ["en", "hi", "sa", "ta", "bn"]
var _translations: Dictionary = {}
var _font_fallbacks: Dictionary = {
	"en": "res://assets/fonts/NotoSans-Regular.ttf",
	"hi": "res://assets/fonts/NotoSansDevanagari-Regular.ttf",
	"sa": "res://assets/fonts/NotoSansDevanagari-Regular.ttf",
	"ta": "res://assets/fonts/NotoSansTamil-Regular.ttf",
	"bn": "res://assets/fonts/NotoSansBengali-Regular.ttf"
}
var _rtl_locales: Array[String] = []

func _enter_tree():
	_instance = self

func _ready():
	_load_translations()

func _load_translations():
	# Load from data/localization/{locale}.json
	# For now, use CSV or JSON from data/dialogue and data/lore
	pass

static func get_instance() -> LocalizationManagerImpl:
	return _instance

func set_locale(locale: String) -> bool:
	if locale not in _locales:
		return false
	
	_current_locale = locale
	ProjectSettings.set_setting("locale/fallback", locale)
	
	# Update font
	var font_path = _font_fallbacks.get(locale, _font_fallbacks["en"])
	var font = ResourceLoader.load(font_path)
	if font:
		var theme = Theme.new()
		theme.set_default_font(font)
		# Apply to all Control nodes would need a more complex system

	locale_changed.emit(locale)
	return true

func get_locale() -> String:
	return _current_locale

func get_available_locales() -> Array[String]:
	return _locales.duplicate()

func translate(key: String, locale: String = "") -> String:
	var target_locale = locale if locale != "" else _current_locale
	
	# Check translations cache
	if _translations.has(target_locale):
		var locale_data = _translations[target_locale]
		if locale_data.has(key):
			return locale_data[key]
	
	# Fallback to English
	if target_locale != "en" and _translations.has("en"):
		if _translations["en"].has(key):
			return _translations["en"][key]
	
	# Fallback to key
	return key

func translate_plural(key: String, count: int, locale: String = "") -> String:
	var target_locale = locale if locale != "" else _current_locale
	
	# Simple plural rules (would be more complex in practice)
	var plural_key = key + (".plural" if count != 1 else "")
	return translate(plural_key, target_locale)

func translate_format(key: String, args: Array[Variant], locale: String = "") -> String:
	var text = translate(key, locale)
	for i in range(args.size()):
		text = text.replace("{%d}" % i, str(args[i]))
	return text

func get_font_for_locale(locale: String) -> String:
	return _font_fallbacks.get(locale, _font_fallbacks["en"])

func is_rtl(locale: String = "") -> bool:
	var target_locale = locale if locale != "" else _current_locale
	return target_locale in _rtl_locales

func load_translation_file(locale: String, path: String) -> bool:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	
	var content = file.get_as_text()
	var result = JSON.parse_string(content)
	if result.error != Error.OK:
		push_error("LocalizationManager: Failed to parse %s: %s" % [path, result.error])
		return false
	
	_translations[locale] = result.value
	return true

func get_save_data() -> Dictionary:
	return {
		"locale": _current_locale
	}

func load_save_data(data: Dictionary):
	var locale = data.get("locale", "en")
	set_locale(locale)
