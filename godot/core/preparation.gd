extends RefCounted
const Catalog=preload("res://core/catalog.gd")
const Progression=preload("res://core/progression.gd")
const Mission=preload("res://core/mission_rules.gd")
const STATS={"max_hp":"HP","max_mp":"MP","attack_bonus":"物攻加成","magic_bonus":"魔攻加成","defense":"物防","resistance":"魔防"}
static func unit(party, id: String, gear: Dictionary) -> Dictionary:
 var result=Catalog.player(id,Vector3i.ZERO)
 if result.is_empty():return result
 Progression.apply(result,Progression.level_for(int(party.progression.get(id,0))))
 Catalog.equip_unit(result,gear)
 return result
static func holders(party, item: String) -> Array:
 var result=[]
 for id in party.loadouts:
  if party.loadouts[id].values().has(item):result.append(id)
 return result
static func available(party, item: String, excluding: String = "") -> int:
 var used=0
 for id in party.loadouts:
  if id!=excluding:used+=party.loadouts[id].values().count(item)
 return maxi(0,int(party.inventory.get(item,0))-used)
static func gear_errors(party, id: String, gear: Dictionary) -> Array[String]:
 var errors: Array[String]=[]
 var actor=Catalog.player(id,Vector3i.ZERO)
 if actor.is_empty():return ["未知角色。"]
 for slot in gear:
  var item=Catalog.data().equipment.get(gear[slot],{})
  if item.is_empty() or item.slot!=slot or not item.jobs.has(actor.job):errors.append("職業或裝備欄位不符。")
  elif available(party,gear[slot],id)<1:errors.append("%s 已被其他角色裝備；請先卸下。" % item.name)
 return errors
static func preview(party, id: String, gear: Dictionary) -> Dictionary:
 return {"current":unit(party,id,party.loadouts.get(id,{})),"candidate":unit(party,id,gear),"errors":gear_errors(party,id,gear)}
static func preset_errors(config: Dictionary, ids: Array) -> Array[String]:
 var errors=Mission.selection_errors(config,ids)
 for id in ids:
  if not config.playerIds.has(id):errors.append("本關不可出戰："+Catalog.player(id,Vector3i.ZERO).get("name",str(id)))
 return errors
static func category(id: String) -> String:
 return str(Catalog.data().equipment[id].slot) if Catalog.data().equipment.has(id) else "item"
static func description(id: String) -> String:
 var data=Catalog.data()
 if data.equipment.has(id):
  var e=data.equipment[id]
  var jobs=[]
  for job in e.jobs:jobs.append(data.jobs[job].name)
  var bonuses=[]
  var labels={"attack":"物攻","magic":"魔攻","defense":"物防","resistance":"魔防","hp":"HP","mp":"MP","accuracy":"命中（百分點）","evasion":"閃避（百分點）","critical":"暴擊（百分點）"}
  for stat in labels:
   if int(e[stat])!=0:bonuses.append("%s %+d" % [labels[stat],e[stat]])
  return "／".join(jobs)+("\n"+" · ".join(bonuses) if not bonuses.is_empty() else "")

 var item=data.items.get(id,{})
 return "恢復 HP %d／MP %d\n戰中對自己或相鄰友軍使用，消耗一次行動。" % [item.get("hp",0),item.get("mp",0)]
