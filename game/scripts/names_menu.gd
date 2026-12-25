class_name NamesMenu
extends Control
## The Player names page of the settings: they're made up; "Import real names" fetches real ones from
## Wikidata over them (WikidataNames), after which "Back to made-up names" undoes it. Esc / B breaks
## off a fetch, or closes. Nothing is fetched until it's asked for here.

var _text := UiText.label("", 20, MenuFrame.GREY, 0)
var _list := MenuList.new()
var _http := HTTPRequest.new()
var _busy := false
var _news := ""  # how the last import went


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	_list.chosen.connect(_choose)
	_text.position = Vector2(MenuFrame.LEFT, 290)
	_text.size = Vector2(1000, 0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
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


## An event while shown. False when it closes the page.
func handle(event: InputEvent) -> bool:
	if MenuFrame.is_back(event):
		if _busy:
			_http.cancel_request()
			_busy = false
			_news = "Stopped. The names are as they were."
			_refresh()
			return true
		visible = false
		return false
	if not _busy:
		_list.handle(event)
	return true


func _choose(id: String) -> void:
	if id == "import":
		var query := WikidataNames.query(Time.get_date_dict_from_system().year)
		_busy = _http.request(WikidataNames.URL + query.uri_encode(), WikidataNames.HEADERS) == OK
		_news = "" if _busy else "Couldn't start the import."
	else:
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
			+ "so some clubs get only a few names. Saved cups and seasons get the new names too."])
	if _news != "":  # how it went comes first
		_text.text = _news + "\n\n" + _text.text
	var rows := [MenuList.go("import", "Fetching the names..." if _busy else "Import again" if now[0] > 0 else "Import real names")]
	if now[0] > 0 and not _busy:
		rows.append(MenuList.link("forget", "Back to made-up names"))
	_list.fill(Vector2(MenuFrame.LEFT, 112), 560.0, rows)
