extends RefCounted
const Party=preload("res://core/party_store.gd")
const FILES=["party.json","chapter_entry.json","battle.json"]

static func occupied(directory:String) -> bool:
	for file in FILES:
		if FileAccess.file_exists(directory.path_join(file)):return true
	return false

static func slots(base:String) -> Array:
	var result=[]
	if occupied(base):result.append({"name":"既有戰役","directory":base,"used":true})
	var folder=base.path_join("campaigns")
	var numbers:Array[int]=[1,2,3]
	if DirAccess.dir_exists_absolute(folder):
		for entry in DirAccess.get_directories_at(folder):
			if not entry.begins_with("slot_"):continue
			var suffix=entry.trim_prefix("slot_")
			var n=suffix.to_int()
			if n>0 and str(n)==suffix and n not in numbers:numbers.append(n)
	numbers.sort()
	var vacancy=false
	for n in numbers:
		var directory=folder.path_join("slot_%d"%n)
		var used=occupied(directory)
		result.append({"name":"戰役 %02d"%n,"directory":directory,"used":used})
		vacancy=vacancy or not used
	if not vacancy:
		var n=numbers.back()+1
		result.append({"name":"戰役 %02d"%n,"directory":folder.path_join("slot_%d"%n),"used":false})
	return result

static func create(directory:String) -> String:
	if occupied(directory):return "此槽位已有進度，請選擇空槽。"
	var fresh=Party.new(directory.path_join("party.json"))
	return fresh.save_payload(fresh.inventory,fresh.loadouts,fresh.settled_ids)

static func summary(directory:String) -> String:
	var party=Party.new(directory.path_join("party.json"))
	if not party.error.is_empty():return party.error
	var state="世界地圖"
	if not party.pending_ending.is_empty():state="結尾劇情"
	elif FileAccess.file_exists(directory.path_join("chapter_entry.json")):state="戰前進度"
	elif FileAccess.file_exists(directory.path_join("battle.json")):state="戰鬥存檔"
	return "%s　·　已完成 %d 關" % [state,party.campaign.values().filter(func(row):return row.get("completed",false)).size()]
