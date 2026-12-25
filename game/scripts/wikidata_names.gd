class_name WikidataNames
extends RefCounted
## Real names for the made-up players (PlaceholderSquads), only when whoever plays asks for them
## (NamesMenu): fetched from Wikidata (wikidata.org, CC0) on their own computer and kept in
## user://names.json. Nothing of it is in the game's files. Only names are replaced: ratings, looks,
## numbers and ids stay the made-up player's, so team sheets keep working. Wikidata doesn't have
## every squad complete or up to date: whoever is left over keeps his made-up name.

const URL := "https://query.wikidata.org/sparql?format=json&query="
const HEADERS := ["User-Agent: FootballGameNamesImport/1.0", "Accept: application/sparql-results+json"]
const SAVE := "user://names.json"
const SIGNED_WITHIN := 5  # years: a stay without an end that began before that has probably ended
const OLDEST := 41
const LONGEST := 40  # letters in a name
## Wikidata's playing positions -> the line he's put in; anyone else goes where there's room.
const LINES := {
	"Q201330": "GK",
	"Q336286": "DF", "Q268258": "DF", "Q90173132": "DF",
	"Q193592": "MF", "Q6008848": "MF", "Q18691898": "MF", "Q90326494": "MF", "Q8025128": "MF",
	"Q280658": "FW", "Q2365414": "FW", "Q9731197": "FW", "Q6037916": "FW", "Q11681748": "FW", "Q1369558": "FW",
}

static var path := SAVE  # tests point it elsewhere


## Everyone Wikidata has at one of the league's clubs now: no end to his stay there, and no later club.
static func query(year: int) -> String:
	var clubs := Team.league().filter(func(d): return d.has("wikidata")).map(func(d): return "wd:" + d.wikidata)
	return """SELECT ?club ?p ?name ?links ?pos WHERE {
VALUES ?club {%s}
?p p:P54 ?st; wikibase:sitelinks ?links; wdt:P569 ?born. ?st ps:P54 ?club; pq:P580 ?from.
FILTER(YEAR(?from) >= %d && YEAR(?born) >= %d)
FILTER NOT EXISTS {?st pq:P582 ?until} FILTER NOT EXISTS {?p wdt:P570 ?died} FILTER NOT EXISTS {?p wdt:P21 wd:Q6581072}
FILTER NOT EXISTS {?p p:P54 ?later. ?later ps:P54 ?other; pq:P580 ?then. ?other wdt:P118 []. FILTER(?then > ?from)}
OPTIONAL {?p wdt:P413 ?pos}
OPTIONAL {?p rdfs:label ?en. FILTER(LANG(?en) = "en")}
OPTIONAL {?p rdfs:label ?mul. FILTER(LANG(?mul) = "mul")}
OPTIONAL {?p rdfs:label ?nl. FILTER(LANG(?nl) = "nl")}
BIND(STR(COALESCE(?en, ?mul, ?nl)) AS ?name) FILTER(BOUND(?name))
}""" % [" ".join(clubs), year - SIGNED_WITHIN, year - OLDEST]


## Wikidata's answer to query() -> {club: [{name, line ("" unknown), links}]}, the best known (in the most
## Wikipedias) first. {} when it isn't an answer.
static func read(text: String) -> Dictionary:
	var json := JSON.new()  # not JSON.parse_string: a bad answer is expected here, not an error to print
	if json.parse(text) != OK or not json.data is Dictionary or not json.data.get("results") is Dictionary \
			or not json.data.results.get("bindings") is Array:
		return {}
	var club_of := {}
	for d in Team.league():
		if d.has("wikidata"):
			club_of[d.wikidata] = d.name
	var men := {}  # club -> {his Wikidata id: him}
	for row in json.data.results.bindings:
		if not row is Dictionary:
			continue
		var club: String = club_of.get(_value(row, "club").get_file(), "")
		var name := _clean(_value(row, "name"))
		var who := _value(row, "p").get_file()
		if club == "" or name == "" or who == "":
			continue
		var man: Dictionary = men.get_or_add(club, {}).get_or_add(who, {"name": name, "line": "", "links": int(_value(row, "links"))})
		if man.line == "":  # with several positions, the first one known
			man.line = LINES.get(_value(row, "pos").get_file(), "")
	var out := {}
	for club in men:
		out[club] = men[club].values()
		out[club].sort_custom(func(a, b): return a.links > b.links if a.links != b.links else a.name < b.name)
	return out


## Who gets whose name: {club: {id: [name, full name]}}. Each man goes to the best player of his
## line still free; those without a known line, or with no room in it, to any outfield player left.
static func share_out(men: Dictionary, squads: Dictionary) -> Dictionary:
	var out := {}
	for club in men:
		if not squads.has(club):
			continue
		var free: Array = squads[club].duplicate()
		var given := {}
		var waiting := []
		for man in men[club]:
			var slots := free.filter(func(e): return ResultSim.line(e) == man.line)
			if slots.is_empty():
				if man.line != "GK":
					waiting.append(man)
				continue
			given[slots[0].id] = man.name
			free.erase(slots[0])
		for man in waiting:
			var slots := free.filter(func(e): return ResultSim.line(e) != "GK")
			if slots.is_empty():
				break
			given[slots[0].id] = man.name
			free.erase(slots[0])
		var used := {}  # a club's names are told apart by a season's bans and scorers
		for e in free:
			used[e.name] = true
		var named := {}
		for id in given:
			var short := _short(given[id])
			if used.has(short):
				short = given[id]
			while used.has(short):
				short += " II"
			used[short] = true
			named[str(id)] = [short, given[id]]
		out[club] = named
	return out


## An answer from Wikidata put on the players and kept. How many got a name; 0: nothing changed.
static func import_answer(text: String) -> int:
	var names := share_out(read(text), PlaceholderSquads.made_up())
	var count := 0
	for club in names:
		count += names[club].size()
	if count == 0:
		return 0
	var before := PlaceholderSquads.all()
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return 0
	f.store_string(JSON.stringify({"source": "wikidata.org, CC0", "date": Time.get_date_string_from_system(), "clubs": names}, "\t"))
	f.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return 0
	_changed(before)
	return count


## Back to the made-up names.
static func forget() -> void:
	if not FileAccess.file_exists(path):
		return
	var before := PlaceholderSquads.all()
	DirAccess.remove_absolute(path)
	_changed(before)


## [how many players have an imported name, the date of the import], or [0, ""].
static func status() -> Array:
	var d := _load()
	var count := 0
	for club in d.get("clubs", {}):
		count += d.clubs[club].size()
	return [count, str(d.get("date", ""))]


## `squads` with the imported names on them.
static func put_on(squads: Dictionary) -> Dictionary:
	var clubs: Dictionary = _load().get("clubs", {})
	for club in squads:
		var names: Dictionary = clubs.get(club, {})
		for e in squads[club]:
			var n = names.get(str(e.id))
			if n is Array and n.size() == 2:
				e.name = str(n[0])
				e.full_name = str(n[1])
	return squads


static func _load() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or not json.data.get("clubs") is Dictionary:
		return {}
	for club in json.data.clubs:
		if not json.data.clubs[club] is Dictionary:
			return {}
	return json.data


## The names are others than in `before`: the simulator reads them again, and the saved cups and
## seasons, which know players by name (bans, injuries, scorers), get the new ones.
static func _changed(before: Dictionary) -> void:
	ResultSim.forget_squads()
	var after := PlaceholderSquads.all()
	var renamed := {}  # club -> {old name: new name}
	for club in before:
		renamed[club] = {}
		for i in before[club].size():
			renamed[club][before[club][i].name] = after[club][i].name
	for slot in range(1, SaveGame.SLOTS + 1):
		var c := SaveGame.load_slot(slot)
		if c:
			c.rename_players(renamed)
			SaveGame.save(slot, c)


static func _value(row: Dictionary, key: String) -> String:
	return str(row[key].get("value", "")) if row.get(key) is Dictionary else ""


static func _clean(name: String) -> String:
	name = name.strip_escapes().strip_edges()
	return name if name.length() <= LONGEST and not (name.begins_with("Q") and name.substr(1).is_valid_int()) else ""


## On the pitch he's known by everything after his first name.
static func _short(name: String) -> String:
	var parts := name.split(" ", false, 1)
	return parts[1] if parts.size() == 2 else name
