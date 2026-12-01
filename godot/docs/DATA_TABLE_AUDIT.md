# 遊戲內容與資料表串接盤點（2026-11-28）

企劃來源為 data/tables/GameData.xlsx，tools/export_tables.py 驗證並匯出 data/catalog.json，Godot 由 core/catalog.gd 載入。地圖格資料另存 data/maps/*.json。以下依實際讀取端盤點；「部分」表示仍有改企劃時必須修改腳本的情況。

| 系統 | 目前資料來源與讀取端 | 尚在程式內的部分 |
|---|---|---|
| 角色、職業、敵軍 | 角色／敵人／職業表 → catalog、battle_session | 內建演習的出戰名單與敵人組合在 data_store.gd |
| 攻擊、技能、AI | 職業／技能／職業戰術表 → catalog.action、battle_session.enemy_plan／commit_enemy | 傷害公式、AI 目標排序與可執行的策略種類由 battle_rules.gd 實作 |
| 裝備、整備、編隊 | 裝備、初始裝備、角色表 → party_store、preparation、equipment_page；玩家編隊預設存玩家資料 | 圖集中裝備索引在 equipment_art.gd，屬性顯示名稱在 preparation.gd |
| 道具、掉落、寶箱 | 道具、初始背包、掉落、寶箱表 → battle_session；寶箱格位在地圖 JSON | 道具效果執行、結算和回溯狀態機由程式實作 |
| 等級、成長、經驗 | 成長、等級、經驗獎勵表 → progression、party_store | 20 級上限也寫在 progression、party_store 及匯出驗證，無法只改等級表擴充 |
| 關卡與勝敗 | 戰役任務、關卡流程、地圖 JSON → campaign、data_store、mission_rules、chapter_flow | 內建演習、遠征和劇情演示的組成 |
| 戰役、城鎮、情報 | 任務前置、簡報、首通獎勵與情報對應來自戰役任務／城鎮情報表 | campaign_hub.gd 的章名、城鎮名及設施操作 |
| 地圖、移動、編輯器 | 地圖 JSON 提供地形、部署格與寶箱；地形規則表提供可通行性與移動成本，尋路與 AI 共用 hex_rules | map_generator.gd 的生成比例、雜訊門檻、群落和部署規則；編輯器與繪圖端仍有內建地形清單與樣式 |
| 劇情與對話 | 劇情事件、劇情區段、劇情台詞表 → core/story_dialogue.gd、chapter_flow、ui/story_dialogue.gd | 段落背板尚未成為表欄，對話速度及轉場參數在 UI |
| 頭像與立繪 | 角色美術表 → equipment_art、裝備／編隊、對話。可改主角與隊友立繪路徑、清單頭像、原畫朝向 | 戰鬥演出、HUD 與勝利畫面有各自的取圖路徑；敵方對話保有傳統素材命名 |
| 回合、HUD、結算、設定與音效 | 實際戰果、經驗、獎勵取戰鬥狀態與上述資料表；玩家偏好持久保存 | phase_banner 的回合名稱與配色、動畫時間、game_audio 的音效參數、preferences 的預設值與介面文案 |
| 存檔、回溯、續戰 | 玩家狀態、每回合快照與存檔版本由 battle_save、battle_session、party_store 保存 | 序列化、相容性檢查和還原流程屬程式行為 |

本次變更將地形成本、職業普攻名稱與敵方行為選擇、八人整備及對話美術新增至 Excel 三張資料表。新增來源仍由同一個匯出器驗證，路徑缺檔、角色或職業覆蓋不完整會中止匯出。已逐表比較原有工作表儲存格內容，並比較原有 JSON 欄位值。驗證範圍涵蓋表格測試、地形、AI、裝備頁及對話；此盤點並非每一行常數的動態執行覆蓋證明。

## 2026-11-30 戰役與地圖

「戰役任務」新增候選角色、必出角色、保護角色、敗北條件與目標半徑。「戰役據點」提供世界 X、Z、模型與連接據點，世界地圖由同一份匯出資料建立旗幟、地標與道路。角色與據點引用在匯出時驗證。

地圖 JSON 的 explicitFootprint 設為 true 時，terrains 的每個鍵代表一個實際六角格，平原也要填 PLAIN。省略此設定的既有地圖仍以完整半徑為界。編輯器的填色、棋盤、小地圖、Tab 概覽與尋路使用相同邊界。

戰役任務工作表依欄名匯出。每列代表一個關卡目標，「目標期限（回合）」留白表示不限時，填 10 表示第 10 輪結束仍可成功。指定角色抵達使用 q、r 和目標半徑，半徑 0 代表指定格。難度為玩家可讀分級。職業、成長、技能與職業戰術分別維護騎士與重裝衛士；敵方立繪欄可引用現有資源。
