class_name NamesMenu
extends Control
## The players' names, over the title screen (N): they're made up; Space / A fetches real ones from
## Wikidata over them (WikidataNames), after which R / Y puts the made-up ones back. Esc / B closes
## (and breaks off a fetch). Nothing is fetched until it's asked for here.

var _text := UiText.label("", 22, Color.WHITE)
var _hint := UiText.label("", 16, Color(0.75, 0.75, 0.75))
var _http := HTTPRequest.new()
var _busy := false
var _news := ""  # how the last import went


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color(0.02, 0.06, 0.05, 0.94)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var heading := UiText.label("PLAYER NAMES", 40, Color(1, 0.85, 0.2))
	heading.position = Vector2(60, 24)
	add_child(heading)
	_text.position = Vector2(60, 130)
	_text.size = Vector2(1160, 0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	_hint.position = Vector2(60, 670)
	add_child(_hint)
	_http.timeout = 60.0
	_http.body_size_limit = 8 * 1024 * 1024
	_http.use_threads = true
	_http.request_completed.connect(_fetched)
	add_child(_http)
	visible = false


func open() -> void:
	_news = ""
	visible = true
	_refresh()


## A key or gamepad press while shown.
func handle(event: InputEvent) -> void:
	var code: Key = event.physical_keycode if event is InputEventKey else KEY_NONE
	var pad: int = event.button_index if event is InputEventJoypadButton else -1
	if code == KEY_ESCAPE or pad == JOY_BUTTON_B:
		_http.cancel_request()
		_busy = false
		visible = false
	elif _busy:
		return
	elif code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or pad == JOY_BUTTON_A:
		var query := WikidataNames.query(Time.get_date_dict_from_system().year)
		_busy = _http.request(WikidataNames.URL + query.uri_encode(), WikidataNames.HEADERS) == OK
		_news = "" if _busy else "Couldn't start the import."
		_refresh()
	elif (code == KEY_R or pad == JOY_BUTTON_Y) and WikidataNames.status()[0] > 0:
		WikidataNames.forget()
		_news = "The made-up names are back."
		_refresh()


func _fetched(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_news = "No answer from Wikidata. Are you online? The names are as they were."
	elif code != 200:
		_news = "Wikidata can't help right now (%d). Try again later; the names are as they were." % code
	else:
		var count := WikidataNames.import_answer(body.get_string_from_utf8())
		_news = "Done: %d players have a real name." % count if count > 0 else "No names in Wikidata's answer. The names are as they were."
	_refresh()


func _refresh() -> void:
	var now := WikidataNames.status()
	_text.text = "\n\n".join([
		"Now: %s." % ("made-up names" if now[0] == 0 else "%d names from Wikidata (%s), the other players made up" % now),
		"The game comes with made-up players. You can put the names of real ones over them, from Wikidata, a free "
			+ "encyclopedia's database (wikidata.org, CC0). This needs the internet, and stays on this computer.",
		"Only the names change: the ratings and looks stay made up. Wikidata isn't complete or always up to date, "
			+ "so some clubs get only a few names. Saved cups and seasons get the new names too.",
		"Fetching the names..." if _busy else _news])
	var keys := [["ESC / B", "stop" if _busy else "back"]]
	if not _busy:
		if now[0] > 0:
			keys.push_front(["R / Y", "made-up names"])
		keys.push_front(["SPACE / A", "import again" if now[0] > 0 else "import real names"])
	_hint.text = UiText.hint(keys)
