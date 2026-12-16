extends RefCounted

const MODES = ["Practice","Easy","Normal","Hard","Extreme","Nightmare"]
const EXITS = {"Front":["Alarm"],"Car":["Garage","Shutter"],"Tunnel":["Hatch"],"Gate":["Shed","Dynamo"]}
const HARD = {"Front":"Fusebox","Car":"Workshop","Tunnel":"Library","Gate":"Well"}
var world = JSON.parse_string(FileAccess.get_file_as_string("res://data/ashwick.json"))
var installed = {}
var unlocked = {}
var day = 1
var level = 2
var session_seed = 0
var deck = []

func code(site):
	return str(1000 + abs(hash(str(session_seed)+site)) % 9000)

func needs(site):
	var result = []
	for item in world.needs[site]:
		if not installed.has(item):
			result.append(item)
	return result

func requires_code(site):
	return site in ["Safe","Front"] and not unlocked.has(site)

func ready(site):
	return needs(site).is_empty() and not requires_code(site)

func blocking(site):
	if EXITS.has(site):
		var dependencies = EXITS[site].duplicate()
		if level >= 3: dependencies.append(HARD[site])
		if level >= 4: dependencies.append("Safe")
		for lock in dependencies:
			if not ready(lock): return lock
	return ""

func solve(site, digits):
	if not requires_code(site) or not needs(site).is_empty() or code(site)!=digits:
		return false
	unlocked[site] = true
	return true

func advance():
	if day >= (6 if ready("Memorial") else 5): return false
	day += 1
	return true

func reachable(layout):
	if not layout is Array or layout.size()!=world.locks.size():return false
	var unique={}
	for id in layout:
		if id=="":continue
		if id not in world.items or unique.has(id):return false
		unique[id]=true
	if unique.size()!=world.items.size():return false
	var found = {}
	var before = -1
	while found.size() != before:
		before = found.size()
		for i in layout.size():
			if layout[i]=="" or found.has(layout[i]): continue
			var accessible = true
			for site in world.locks[i]:
				for item in world.needs[site]:
					if not found.has(item): accessible=false
			if accessible: found[layout[i]]=true
	return found.size()==world.items.size()

func deal(number):
	session_seed=number
	var rng = RandomNumberGenerator.new()
	rng.seed=number
	deck = world.items.duplicate()
	while deck.size()<world.locks.size(): deck.append("")
	for trial in 512:
		for i in range(deck.size()-1,0,-1):
			var j = rng.randi_range(0,i)
			var swap=deck[i]
			deck[i]=deck[j]
			deck[j]=swap
		# Every important cache contains an item, with its own prerequisites.
		for slot in [7,41,42,43]:
			if deck[slot]=="":
				for j in deck.size():
					if j not in [7,41,42,43] and deck[j]!="":
						deck[slot]=deck[j]
						deck[j]=""
						break
		if reachable(deck): return true
	push_error("Invalid Ashwick layout")
	return false

func snapshot():
	return {"seed":session_seed,"level":level,"day":day,"installed":installed,"codes":unlocked,"layout":deck.duplicate()}

func restore(record):
	if not record is Dictionary:return false
	for key in ["seed","level","day","installed","codes"]:
		if not record.has(key): return false
	if not record.installed is Dictionary or not record.codes is Dictionary:return false
	if typeof(record.seed) not in [TYPE_INT,TYPE_FLOAT] or typeof(record.level) not in [TYPE_INT,TYPE_FLOAT] or typeof(record.day) not in [TYPE_INT,TYPE_FLOAT]:return false
	if int(record.day) not in range(1,7) or int(record.level) not in range(6):return false
	level=int(record.level)
	day=int(record.day)
	installed=record.installed.duplicate()
	unlocked=record.codes.duplicate()
	session_seed=int(record.seed)
	var previous_layout=record.get("layout",[])
	if reachable(previous_layout):
		deck=previous_layout.duplicate()
		return true
	return deal(session_seed)
