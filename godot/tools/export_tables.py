"""Validate designer XLSX tables and atomically export the runtime catalog.
Python standard library only; the game never opens XLSX files.
"""
import argparse
import json
import math
import os
from pathlib import Path
import re
import shutil
import zipfile
import xml.etree.ElementTree as ET

SCHEMA = {
    '地圖連接':['id','名稱','關卡','出發地圖','入口Q','入口R','抵達地圖','出口Q','出口R','動作','轉移時點'],
    '聲音':['id','名稱','類型','資源路徑','音量修正dB'],
    '戰鬥規則':['id','命中下限（%）','命中上限（%）','暴擊下限（%）','暴擊上限（%）','暴擊傷害倍率'],
    '地形規則':['id','移動成本'],
    '職業戰術':['id','普攻名稱','敵方策略','敵方立繪'],
    '角色美術':['id','整備對話立繪','清單頭像','原畫朝向'],
    '城鎮情報': ['id','名稱','區段ID','關卡ID'],
    '戰役任務': ['id', '名稱', '地圖ID', '勝利條件', '前置關卡', '出戰上限', '敵人ID', '敵軍等級', '目標期限（回合）', '寶箱座標', '寶物ID', 'q', 'r', '抵達角色ID', '首通物品ID', '首通數量', '任務情報','候選角色','必出角色','保護角色','敗北條件','目標半徑','難度'],
    '戰役據點':['id','模型','世界X','世界Z','連接據點'],
    '劇情區段': ['id','名稱','說明','配樂代號（空白延續）'],
    '關卡流程': ['id','名稱','地圖ID','寶箱座標','寶物ID','出戰上限'],
    '劇情事件': ['id','關卡ID','觸發','回合','角色ID','q','r','半徑','區段ID'],
    '劇情台詞': ['id','區段ID','順序','說話者','立繪','位置','台詞'],
    '成長': ['id','HP百分點','MP百分點','物攻百分點','魔攻百分點','物防百分點','魔防百分點'],
    '等級': ['id','等級','累積經驗'],
    '經驗獎勵': ['id','經驗'],
    '職業': ['id','名稱','移動力','最大MP','最小射程','最大射程','傷害類型','物防','魔防','技能ID','普攻威力','敵方普攻威力','普攻MP','基礎命中率（%）','基礎閃避率（%）','基礎暴擊率（%）'],
    '技能': ['id','名稱','最小射程','最大射程','MP消耗','威力','傷害類型','半徑','效果','防守加成','命中修正（百分點）','暴擊修正（百分點）'],
    '角色': ['id','名稱','職業ID','最大HP'],
    '敵人': ['id','名稱','職業ID','最大HP','掉落表ID'],
    '裝備': ['id','名稱','欄位','可用職業','攻擊','魔攻','物防','魔防','HP加成','MP加成','命中修正（百分點）','閃避修正（百分點）','暴擊修正（百分點）'],
    '道具': ['id','名稱','回復HP','回復MP','使用距離'],
    '掉落': ['表ID','物品ID','機率','最少數量','最多數量'],
    '寶箱': ['id','名稱','掉落表ID'],
    '初始背包': ['物品ID','數量'],
    '初始裝備': ['角色ID','欄位','裝備ID'],
}
NS = {'s':'http://schemas.openxmlformats.org/spreadsheetml/2006/main'}
class TableError(ValueError): pass

def read_xlsx(path):
    result = {}
    with zipfile.ZipFile(path) as z:
        if sum(i.file_size for i in z.infolist()) > 32*1024*1024:
            raise TableError('活頁簿解壓後超過 32 MB')
        strings = []
        if 'xl/sharedStrings.xml' in z.namelist():
            strings = [''.join(t.itertext()) for t in ET.fromstring(z.read('xl/sharedStrings.xml')).findall('s:si',NS)]
        rel = {r.attrib['Id']:r.attrib['Target'] for r in ET.fromstring(z.read('xl/_rels/workbook.xml.rels'))}
        for sheet in ET.fromstring(z.read('xl/workbook.xml')).findall('s:sheets/s:sheet',NS):
            name = sheet.attrib['name']
            if name not in SCHEMA: continue
            target = rel[sheet.attrib['{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id']]
            target = target.lstrip('/') if target.startswith('/') else 'xl/'+target
            rows = {}
            for row in ET.fromstring(z.read(target)).findall('s:sheetData/s:row',NS):
                values = {}
                for cell in row.findall('s:c',NS):
                    address = cell.attrib['r']
                    letters = re.match('[A-Z]+',address).group()
                    col = 0
                    for letter in letters: col = col*26+ord(letter)-64
                    if cell.find('s:f',NS) is not None:
                        raise TableError(f'{name}!{address}：請使用設定值，不接受公式；可貼上為值後匯出')
                    v = cell.find('s:v',NS)
                    raw = v.text if v is not None else ''
                    kind = cell.attrib.get('t','n')
                    if kind=='s': value = strings[int(raw)]
                    elif kind=='inlineStr': value = ''.join(cell.find('s:is',NS).itertext())
                    elif kind in ('str','e'): value = raw
                    elif raw: value = float(raw)
                    else: value = ''
                    values[col-1] = value
                rows[int(row.attrib['r'])] = values
            columns = {label:i for i,label in rows.get(1,{}).items() if label}
            if len(columns)!=len(rows.get(1,{})) or set(columns)!=set(SCHEMA[name]):
                raise TableError(f'{name} 第 1 列：欄位缺少、重複或無法辨識，應包含 {SCHEMA[name]}')
            result[name] = [(n,[values.get(columns[key],'') for key in SCHEMA[name]]) for n,values in rows.items() if n>1 and any(v!='' for v in values.values())]
    missing = set(SCHEMA)-set(result)
    if missing: raise TableError('缺少工作表：'+','.join(sorted(missing)))
    return result

def compile_tables(tables):
    d = {'jobs':{},'roster':[],'enemies':{},'equipment':{},'items':{},'loot_tables':{},'chest_tables':{},'starter_inventory':{},'default_loadouts':{}}
    d['progression'] = {'growth':{},'thresholds':[], 'rewards':{}}
    d['dialogue_events'] = []
    d['dialogues'] = {}
    d['dialogue_sections'] = {}
    d['chapter_rules'] = {}
    d['campaign'] = {}
    d['landmarks'] = {}
    d['town_intel'] = {}
    d['audio'] = {}
    d['map_links'] = {}
    levels = {}
    skills = {}
    tactics = {}
    d['character_art'] = {}
    d['terrain_costs'] = {}
    loc = {}
    def fail(sheet,row,text): raise TableError(f'{sheet} 第 {row} 列：{text}')
    def number(v,s,r,lo=0,hi=999,integer=True):
        if isinstance(v,bool) or not isinstance(v,(int,float)) or not math.isfinite(v) or not lo<=v<=hi or (integer and int(v)!=v): fail(s,r,f'數值 {v!r} 必須為 {lo}–{hi}'+(' 的整數' if integer else ''))
        return int(v) if integer else float(v)
    def identity(v,s,r):
        if not isinstance(v,str) or not re.fullmatch('[a-z][a-z0-9_]{0,79}',v): fail(s,r,f'ID {v!r} 無效（小寫英文、數字、底線）')
        return v
    for sheet in SCHEMA:
        for row,values in tables[sheet]:
            if len(values)!=len(SCHEMA[sheet]): fail(sheet,row,'欄位數錯誤')
            v = dict(zip(SCHEMA[sheet],values))
            id = identity(values[0],sheet,row)
            if sheet not in ('掉落','初始裝備'):
                if (sheet,id) in loc: fail(sheet,row,'ID 重複：'+id)
                loc[sheet,id] = row
            if '名稱' in v and (not isinstance(v['名稱'],str) or not v['名稱'].strip()): fail(sheet,row,'名稱不可空白')
            n = lambda key,lo=0,hi=999: number(v[key],sheet,row,lo,hi)
            if sheet=='地圖連接':
                if v['動作']!='休息' or v['轉移時點']!='下次我方回合開始': fail(sheet,row,'未知轉移規則')
                level=identity(v['關卡'],sheet,row)
                endpoints=[]
                for label,q,r in [('出發地圖','入口Q','入口R'),('抵達地圖','出口Q','出口R')]:
                    map_id=identity(v[label],sheet,row)
                    path=Path(__file__).resolve().parents[1]/'data/maps'/(map_id+'.json')
                    if not path.is_file(): fail(sheet,row,'找不到地圖 '+map_id)
                    terrain=json.loads(path.read_text(encoding='utf8'))
                    x,y=n(q,-24,24),n(r,-24,24)
                    key=f'{x},{y},{-x-y}'
                    tile=terrain['terrains'].get(key,None if terrain.get('explicitFootprint') else 'PLAIN')
                    if max(abs(x),abs(y),abs(x+y))>terrain['radius'] or tile in [None,'WATER','MOUNTAIN']: fail(sheet,row,'洞口必須位於可走格 '+key)
                    endpoints.append((map_id,key))
                (source,entry),(dest,exit_cell)=endpoints
                links=d['map_links'].setdefault(level,{}).setdefault(source,{})
                if entry in links: fail(sheet,row,'入口座標重複')
                links[entry]={'name':v['名稱'],'map':dest,'cell':exit_cell}
            elif sheet=='聲音':
                kind=v['類型']
                path=v['資源路徑']
                ext={'music':'ogg','sfx':'wav'}.get(kind)
                if not ext or not isinstance(path,str) or not re.fullmatch(fr'res://assets/audio/{kind}/[a-z0-9_]+[.]{ext}',path):
                    fail(sheet,row,'音訊類型或路徑錯誤')
                if not (Path(__file__).resolve().parents[1]/path[6:]).is_file(): fail(sheet,row,'找不到音檔')
                d['audio'][id]={'kind':kind,'path':path,'gain_db':n('音量修正dB',-60,0)}
            elif sheet=='戰鬥規則':
                if id!='standard': fail(sheet,row,'戰鬥規則 ID 應為 standard')
                rules=dict(hit_min=n('命中下限（%）',0,100),hit_max=n('命中上限（%）',0,100),crit_min=n('暴擊下限（%）',0,100),crit_max=n('暴擊上限（%）',0,100),crit_multiplier=number(v['暴擊傷害倍率'],sheet,row,1,10,False))
                if rules['hit_min']>rules['hit_max'] or rules['crit_min']>rules['crit_max']: fail(sheet,row,'下限不可大於上限')
                d['combat_rules']=rules
            elif sheet=='角色美術':
                if v['原畫朝向'] not in ('LEFT','RIGHT'): fail(sheet,row,'朝向須為 LEFT 或 RIGHT')
                art={'facing':v['原畫朝向']}
                for field,key in [('整備對話立繪','portrait'),('清單頭像','face')]:
                    path=v[field]
                    if not isinstance(path,str) or not re.fullmatch(r'assets/(?:[a-z0-9_]+/)+[a-z0-9_-]+[.](?:webp|png)',path) or not (Path(__file__).resolve().parents[1]/path).is_file():
                        fail(sheet,row,'找不到圖檔：'+str(path))
                    art[key]='res://'+path
                d['character_art'][id]=art
            elif sheet=='地形規則':
                cost=n('移動成本',-1,99)
                if cost==0: fail(sheet,row,'移動成本應為正整數或 -1')
                d['terrain_costs'][id.upper()]=cost
            elif sheet=='職業戰術':
                if not isinstance(v['普攻名稱'],str) or not v['普攻名稱'].strip() or v['敵方策略'] not in ('normal','prefer_skill','guard_on_miss'):
                    fail(sheet,row,'普攻名稱或敵方策略無效')
                portrait=identity(v['敵方立繪'],sheet,row)
                if not (Path(__file__).resolve().parents[1]/'assets/portraits'/f'{portrait}.png').is_file(): fail(sheet,row,'敵方立繪不存在')
                tactics[id]={'enemy_portrait':portrait,'attack_name':v['普攻名稱'],'ai_policy':v['敵方策略']}
            elif sheet=='城鎮情報':
                d['town_intel'][id] = dict(name=v['名稱'],section=identity(v['區段ID'],sheet,row),mission=identity(v['關卡ID'],sheet,row))
            elif sheet=='戰役據點':
                if v['模型'] not in ('town','tower','ruin','bridge','outpost'): fail(sheet,row,'未知據點模型')
                d['landmarks'][id]=dict(model=v['模型'],x=number(v['世界X'],sheet,row,-11,11,False),z=number(v['世界Z'],sheet,row,-7,7,False),links=v['連接據點'].split(',') if v['連接據點'] else [])
            elif sheet=='戰役任務':
                objectives={'全滅敵軍':'ANNIHILATION','取得寶物並全滅敵軍':'CHEST_AND_ALL','指定角色抵達':'REACH'}
                if v['難度'] not in ('入門','標準','進階','高難度'): fail(sheet,row,'難度請使用下拉選單的分級')
                if v['敗北條件']!='我方全滅': fail(sheet,row,'敗北條件須為我方全滅；另可指定保護角色')
                if v['勝利條件'] not in objectives: fail(sheet,row,'戰役勝利條件無效')
                mid=identity(v['地圖ID'],sheet,row)
                mp=Path(__file__).resolve().parents[1]/'data/maps'/f'{mid}.json'
                if not mp.is_file(): fail(sheet,row,'戰役地圖不存在')
                enemies=str(v['敵人ID']).split(',')
                try: enemy_levels=[int(x) for x in str(v['敵軍等級']).split(',')]
                except ValueError: fail(sheet,row,'敵軍等級須為逗號分隔整數')
                if len(enemy_levels)!=len(enemies) or any(x<1 or x>20 for x in enemy_levels): fail(sheet,row,'敵軍等級與數量不符或超出 1–20')
                q=n('q',-24,24);r=n('r',-24,24)
                d['campaign'][id]=dict(name=v['名稱'],map_id=mid,win=objectives[v['勝利條件']],difficulty=v['難度'],previous=v['前置關卡'],deploy_limit=n('出戰上限',1,5),enemies=enemies,enemy_levels=enemy_levels,turn_limit=n('目標期限（回合）',1,999) if v['目標期限（回合）']!='' else 0,chest=v['寶箱座標'],treasure=v['寶物ID'],goal=[q,r,-q-r],goal_unit=v['抵達角色ID'],reward=v['首通物品ID'],reward_count=n('首通數量',1,99),brief=v['任務情報'],goal_radius=n('目標半徑',0,6),loss='PLAYER_DEATH')
                for key,col in [('pool','候選角色'),('required','必出角色'),('protected','保護角色')]:
                    d['campaign'][id][key]=v[col].split(',') if v[col] else []
            elif sheet=='劇情區段':
                if not isinstance(v['說明'],str): fail(sheet,row,'說明須為文字')
                music=v['配樂代號（空白延續）']
                if music not in ('','silent') and d['audio'].get(music,{}).get('kind')!='music':fail(sheet,row,'配樂代號無效')
                d['dialogue_sections'][id]={'name':v['名稱'],'description':v['說明'],'music':music}
            elif sheet=='關卡流程':
                mid=identity(v['地圖ID'],sheet,row)
                map_path=Path(__file__).resolve().parents[1]/'data/maps'/f'{mid}.json'
                if not map_path.is_file(): fail(sheet,row,'找不到流程地圖')
                map_data=json.loads(map_path.read_text(encoding='utf8'))
                if v['寶箱座標'] not in map_data.get('chests',{}): fail(sheet,row,'指定寶箱不在地圖內')
                d['chapter_rules'][id]={'name':v['名稱'],'map_id':mid,'chest':v['寶箱座標'],'treasure':v['寶物ID'],'deploy_limit':n('出戰上限',1,5)}
            elif sheet=='劇情事件':
                if v['觸發'] not in ('INTRO','START','TURN','AREA','CHEST','VICTORY','DEFEAT','OUTRO'): fail(sheet,row,'觸發必須是 INTRO、START、TURN、AREA、CHEST、VICTORY、DEFEAT、OUTRO')
                d['dialogue_events'].append(dict(id=id,level_id=identity(v['關卡ID'],sheet,row),trigger=v['觸發'],turn=n('回合',1,999),actor=v['角色ID'],q=n('q',-24,24),r=n('r',-24,24),radius=n('半徑',0,24),script_id=identity(v['區段ID'],sheet,row)))
            elif sheet=='劇情台詞':
                sid=identity(v['區段ID'],sheet,row)
                if v['位置'] not in ('LEFT','RIGHT'): fail(sheet,row,'位置必須是 LEFT 或 RIGHT')
                if not isinstance(v['台詞'],str) or not 1<=len(v['台詞'])<=160: fail(sheet,row,'每句台詞須為 1–160 字，長文請拆句')
                if not isinstance(v['說話者'],str) or len(v['說話者'])>24: fail(sheet,row,'說話者至多 24 字；空白為旁白')
                portrait=v['立繪']
                if portrait:
                    identity(portrait,sheet,row)
                    if portrait not in d['character_art'] and not (Path(__file__).resolve().parents[1]/'assets/portraits'/f'{portrait}.png').is_file(): fail(sheet,row,'找不到已採用立繪：'+portrait)
                d['dialogues'].setdefault(sid,[]).append(dict(id=id,section=sid,order=n('順序',1,999),speaker=v['說話者'],portrait=portrait,side=v['位置'],text=v['台詞']))
            elif sheet=='成長':
                d['progression']['growth'][id] = {field:n(key,0,1000) for field,key in zip(['max_hp','max_mp','attack_bonus','magic_bonus','defense','resistance'],SCHEMA[sheet][1:])}
            elif sheet=='等級':
                lv=n('等級',1,20)
                if lv in levels: fail(sheet,row,'等級重複')
                levels[lv]=n('累積經驗',0,999999)
            elif sheet=='經驗獎勵': d['progression']['rewards'][id]=n('經驗',0,9999)
            elif sheet=='職業':
                d['jobs'][id]={'accuracy':n('基礎命中率（%）',0,100),'evasion':n('基礎閃避率（%）',0,100),'critical':n('基礎暴擊率（%）',0,100),'name':v['名稱'],'movement':n('移動力',1,12),'max_mp':n('最大MP'),'range_min':n('最小射程',0,12),'range_max':n('最大射程',1,12),'damage_type':v['傷害類型'],'defense':n('物防',0,100),'resistance':n('魔防',0,100),'skill_id':v['技能ID'],'attack_damage':n('普攻威力',1,100),'enemy_damage':n('敵方普攻威力',1,100),'attack_mp_cost':n('普攻MP',0,100)}
            elif sheet=='技能':
                skills[id]={'accuracy':n('命中修正（百分點）',-100,100),'critical':n('暴擊修正（百分點）',-100,100),'id':id,'name':v['名稱'],'range_min':n('最小射程',0,12),'range_max':n('最大射程',0,12),'mp_cost':n('MP消耗'),'damage':n('威力',0,100),'damage_type':v['傷害類型'],'radius':n('半徑',0,3),'effect':v['效果'],'guard':n('防守加成',0,100)}
            elif sheet in ('角色','敵人'):
                entry={'id':id,'name':v['名稱'],'job':v['職業ID'],'max_hp':n('最大HP',1,999)}
                if sheet=='角色': d['roster'].append(entry)
                else:
                    entry['loot_table']=v['掉落表ID']
                    d['enemies'][id]=entry
            elif sheet=='裝備':
                d['equipment'][id]={'accuracy':n('命中修正（百分點）',-100,100),'evasion':n('閃避修正（百分點）',-100,100),'critical':n('暴擊修正（百分點）',-100,100),'name':v['名稱'],'slot':v['欄位'],'jobs':str(v['可用職業']).split('|'),'attack':n('攻擊',0,100),'magic':n('魔攻',0,100),'defense':n('物防',0,100),'resistance':n('魔防',0,100),'hp':n('HP加成'),'mp':n('MP加成')}
            elif sheet=='道具':
                d['items'][id]={'name':v['名稱'],'hp':n('回復HP'),'mp':n('回復MP'),'range':n('使用距離',0,1)}
                if n('回復HP')+n('回復MP')==0: fail(sheet,row,'道具至少回復一種資源')
            elif sheet=='掉落':
                entry={'item':v['物品ID'],'chance':number(v['機率'],sheet,row,0,1,False),'min':n('最少數量',1,99),'max':n('最多數量',1,99)}
                if entry['min']>entry['max']: fail(sheet,row,'最少數量大於最多數量')
                d['loot_tables'].setdefault(id,[]).append(entry)
            elif sheet=='寶箱': d['chest_tables'][id]={'name':v['名稱'],'loot_table':v['掉落表ID']}
            elif sheet=='初始背包': d['starter_inventory'][id]=n('數量',0,999)
            else:
                gear=d['default_loadouts'].setdefault(id,{})
                if v['欄位'] in gear: fail(sheet,row,'角色裝備欄位重複')
                gear[v['欄位']]=v['裝備ID']
    def ref(value,collection,s,r):
        if value not in collection: fail(s,r,'未知引用：'+str(value))
    if 'combat_rules' not in d: raise TableError('缺少戰鬥規則 standard')
    if set(tactics)!=set(d['jobs']): raise TableError('職業戰術須涵蓋每個職業')
    if set(d['map_links'])-set(d['campaign']): raise TableError('地圖連接引用未知關卡')
    if set(d['character_art'])!={actor['id'] for actor in d['roster']}: raise TableError('角色美術須涵蓋每名角色')
    if not {'PLAIN','FOREST','SWAMP','HILLS','MOUNTAIN','WATER'}<=set(d['terrain_costs']): raise TableError('地形規則缺少內建地形')
    for id,job in d['jobs'].items():
        job.update(tactics[id])
        row=loc['職業',id]
        sid=job.pop('skill_id');ref(sid,skills,'職業',row);job['skill']=skills[sid]
        if job['range_min']>job['range_max'] or job['damage_type'] not in ('physical','magic'): fail('職業',row,'射程或傷害類型無效')
    for id,skill in skills.items():
        if skill['range_min']>skill['range_max'] or skill['damage_type'] not in ('physical','magic') or skill['effect'] not in ('damage','guard'): fail('技能',loc['技能',id],'射程、傷害類型或效果無效')
        if skill['effect']=='damage' and skill['damage']<1: fail('技能',loc['技能',id],'傷害技能威力必須為正值')
        if skill['effect']=='guard' and (skill['guard']<1 or skill['radius']!=0): fail('技能',loc['技能',id],'防守加成須為正且半徑為零')
    for sheet,entries in [('角色',d['roster']),('敵人',list(d['enemies'].values()))]:
        for row in entries:
            ref(row['job'],d['jobs'],sheet,loc[sheet,row['id']])
            if sheet=='敵人':ref(row['loot_table'],d['loot_tables'],sheet,loc[sheet,row['id']])
    for id,item in d['equipment'].items():
        if item['slot'] not in ('weapon','armor','accessory'):fail('裝備',loc['裝備',id],'欄位無效')
        for job in item['jobs']:ref(job,d['jobs'],'裝備',loc['裝備',id])
    all_items=set(d['equipment'])|set(d['items'])
    if set(d['equipment'])&set(d['items']): raise TableError('裝備與道具 ID 不可重複')
    for row,v in tables['掉落']:ref(v[1],all_items,'掉落',row)
    for row,v in tables['初始背包']:ref(v[0],all_items,'初始背包',row)
    for row,v in tables['寶箱']:ref(v[2],d['loot_tables'],'寶箱',row)
    roster={r['id']:r for r in d['roster']};used={}
    for row,v in tables['初始裝備']:
        id,slot,item_id=v;ref(id,roster,'初始裝備',row);ref(item_id,d['equipment'],'初始裝備',row)
        gear=d['equipment'][item_id]
        if gear['slot']!=slot or roster[id]['job'] not in gear['jobs']:fail('初始裝備',row,'職業或裝備欄位不符')
        used[item_id]=used.get(item_id,0)+1
        if used[item_id]>d['starter_inventory'].get(item_id,0):fail('初始裝備',row,'裝備數量超過初始背包')
    for required,collection in [('swordsman',d['jobs']),('archer',d['jobs']),('mage',d['jobs']),('knight',d['jobs']),('wooden',d['chest_tables'])]:
        if required not in collection: raise TableError('缺少遊戲必要 ID：'+required)
    if set(levels)!=set(range(1,21)) or levels.get(1)!=0: raise TableError('等級表必須完整包含 1–20 級；1 級累積經驗為 0')
    if any(levels[i]>=levels[i+1] for i in range(1,20)): raise TableError('累積經驗必須逐級遞增')
    if set(d['progression']['growth'])!=set(d['jobs']): raise TableError('成長表必須涵蓋每個職業，且不可有未知職業')
    if set(d['progression']['rewards'])!={'participation','kill'}: raise TableError('經驗獎勵必須包含 participation 與 kill')
    d['progression']['thresholds']=[levels[i] for i in range(1,21)]
    if len(d['dialogue_events'])>128: raise TableError('劇情事件上限為 128')
    for sid,lines in d['dialogues'].items():
        if sid not in d['dialogue_sections']: raise TableError('台詞引用未知區段：'+sid)
        if len(lines)>128 or len({line['order'] for line in lines})!=len(lines): raise TableError('每段劇本上限 128 句且順序不可重複：'+sid)
        lines.sort(key=lambda line:line['order'])
    for event in d['dialogue_events']:
        ref(event['script_id'],d['dialogues'],'劇情事件',loc['劇情事件',event['id']])
        if event['actor']: ref(event['actor'],roster,'劇情事件',loc['劇情事件',event['id']])
        if abs(event['q']+event['r'])>24: raise TableError('劇情區域超出半徑 24')
    for sid in d['dialogue_sections']:
        if not d['dialogues'].get(sid): raise TableError('劇情區段沒有台詞：'+sid)
    for cid,chapter in d['chapter_rules'].items():
        if chapter['treasure'] not in d['equipment']: raise TableError('任務寶物必須為非消耗裝備')
        map_data=json.loads((Path(__file__).resolve().parents[1]/'data/maps'/f"{chapter['map_id']}.json").read_text(encoding='utf8'))
        chest=d['chest_tables'].get(map_data['chests'][chapter['chest']],{})
        if not any(r['item']==chapter['treasure'] and r['chance']==1 and r['min']>=1 for r in d['loot_tables'].get(chest.get('loot_table'),[])): raise TableError('任務寶箱必須必定掉落寶物')
        events=[event for event in d['dialogue_events'] if event['level_id']==cid]
        if not {'INTRO','CHEST','DEFEAT','OUTRO'}<={event['trigger'] for event in events}: raise TableError('關卡流程缺少開場、開箱、失敗或結尾事件')
        if not any(event['trigger']=='CHEST' and f"{event['q']},{event['r']},{-event['q']-event['r']}"==chapter['chest'] for event in events): raise TableError('開箱事件必須對應任務寶箱')
    for cid,node in d['campaign'].items():
        row=loc['戰役任務',cid]
        pool=node['pool']
        mandatory=set(node['required']+node['protected'])
        if node['loss']!='PLAYER_DEATH' or not set(pool)<=set(roster) or not mandatory<=set(pool): fail('戰役任務',row,'敗北規則或角色清單無效')
        if any(len(node[k])!=len(set(node[k])) for k in ('pool','required','protected')) or not len(mandatory)<=node['deploy_limit']<=len(pool): fail('戰役任務',row,'名單重複或出戰上限錯誤')
        if cid in d['chapter_rules']: fail('戰役任務',row,'戰役 ID 不得與自由關卡相同')
        if node['previous']: ref(node['previous'],d['campaign'],'戰役任務',row)
        ref(node['reward'],{**d['items'],**d['equipment']},'戰役任務',row)
        for enemy in node['enemies']: ref(enemy,d['enemies'],'戰役任務',row)
        mp=json.loads((Path(__file__).resolve().parents[1]/'data/maps'/f"{node['map_id']}.json").read_text(encoding='utf8'))
        if list(mp['spawnPoints'].values()).count('PLAYER')<node['deploy_limit'] or list(mp['spawnPoints'].values()).count('ENEMY')<len(node['enemies']): fail('戰役任務',row,'出生格不足')
        triggers={e['trigger'] for e in d['dialogue_events'] if e['level_id']==cid}
        if not {'INTRO','OUTRO','DEFEAT'}<=triggers: fail('戰役任務',row,'缺少開場、結尾或失敗劇情')
        if node['win']=='REACH':
            ref(node['goal_unit'],roster,'戰役任務',row)
            key=','.join(map(str,node['goal']))
            if max(abs(x) for x in node['goal'])>mp['radius'] or (mp.get('explicitFootprint') and key not in mp['terrains']) or mp['terrains'].get(key,'PLAIN') in ('MOUNTAIN','WATER'): fail('戰役任務',row,'撤離目標必須是可走格')
            if node['goal_unit'] not in mandatory: fail('戰役任務',row,'必出人數超過上限')
        if node['win']=='CHEST_AND_ALL':
            ref(node['treasure'],d['equipment'],'戰役任務',row)
            chest=d['chest_tables'].get(mp.get('chests',{}).get(node['chest']),{})
            if not any(x['item']==node['treasure'] and x['chance']==1 and x['min']>=1 for x in d['loot_tables'].get(chest.get('loot_table'),[])): fail('戰役任務',row,'任務寶箱必須保證取得寶物')
            if not any(e['level_id']==cid and e['trigger']=='CHEST' and f"{e['q']},{e['r']},{-e['q']-e['r']}"==node['chest'] for e in d['dialogue_events']): fail('戰役任務',row,'缺少對應寶箱劇情')
        seen=set();cursor=cid
        while cursor:
            if cursor in seen: fail('戰役任務',row,'前置關卡形成循環')
            seen.add(cursor);cursor=d['campaign'][cursor]['previous']
    if set(d['landmarks'])!=set(d['campaign'])|{'town'}: raise TableError('每個戰役任務與城鎮都需要據點')
    for lid,point in d['landmarks'].items():
        for destination in point['links']: ref(destination,d['landmarks'],'戰役據點',loc['戰役據點',lid])
    for tid,report in d['town_intel'].items():
        ref(report['section'],d['dialogues'],'城鎮情報',loc['城鎮情報',tid])
        ref(report['mission'],d['campaign'],'城鎮情報',loc['城鎮情報',tid])
    return d

def export(source,destination,check_only=False):
    data=compile_tables(read_xlsx(source))
    # Preserve built-in map/level references before replacing the valid runtime data.
    root=Path(__file__).resolve().parents[1]
    baseline=json.loads((root/'data/catalog.json').read_text(encoding='utf-8'))
    for key in ('jobs','enemies','items','equipment','chest_tables','campaign','town_intel'):
        missing=set(baseline.get(key,{}))-set(data[key])
        if missing:raise TableError(f'{key}：請保留既有 ID（舊存檔可能引用）：{sorted(missing)}')
    if not {r['id'] for r in baseline['roster']} <= {r['id'] for r in data['roster']}:raise TableError('請保留既有角色 ID')
    if not check_only:
        destination=Path(destination);temp=destination.with_suffix('.json.tmp')
        temp.write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
        if destination.exists(): shutil.copy2(destination,str(destination)+'.bak')
        os.replace(temp,destination)
    return data

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    root=Path(__file__).resolve().parents[1]
    parser.add_argument('--input',type=Path,default=root/'data/tables/GameData.xlsx')
    parser.add_argument('--output',type=Path,default=root/'data/catalog.json')
    parser.add_argument('--check',action='store_true')
    args=parser.parse_args()
    try:
        data=export(args.input,args.output,args.check)
        print(f'Validated {len(data["jobs"])} jobs, {len(data["equipment"])} equipment, {len(data["items"])} items. '+('Check only.' if args.check else 'JSON exported. Restart game to load.'))
    except (TableError,OSError,ValueError,KeyError,zipfile.BadZipFile,ET.ParseError) as exc:
        parser.exit(1,str(exc)+'\n')
