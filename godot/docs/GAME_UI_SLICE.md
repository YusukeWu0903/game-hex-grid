# 全畫面遊戲整備介面試作 — 2026-11-27

## 已實作與驗收範圍

沿用既有手繪風城鎮，世界地圖與城鎮填滿遊戲畫布；舊側欄與常駐設定列在此模式隱藏。底部隊伍、行囊、情報、城鎮、接續、系統圖示具有短標籤、提示與鍵盤焦點。駐地與酒館使用建築旁的圖示與浮動選單。隊伍以立繪、角色名單、能力及裝備欄呈現，直接使用 PartyStore 的裝備驗證與保存；行囊讀取真實持有量，情報手札只讀已取得的對話資料。

Esc 關閉目前視窗或開啟系統選單；覆蓋視窗隔離背景滑鼠滾輪與鍵盤焦點。設定沿用既有音效、音量、減少動態及戰鬥演出保存管線。接續圖示依結尾、戰前劇情、戰鬥存檔順序恢復流程。編輯器與戰場仍使用既有介面，本輪不宣稱完成整套戰鬥 UI 或 Tab 總覽。

地圖換成全畫面後，原戰場在解除隱藏時會重新排版，因此修正 HexBoard 在自動定位期間跟隨尺寸重算目標；未變更戰鬥規則。

## 開源資源與授權

- Theme Assist 2.5.0，來源 https://store.godotengine.org/asset/undiscovered-entertainment/theme-assist/ ，下載 `/download/7503/`，MIT，Copyright 2026 Keranik。原始碼完整保留於 `addons/theme_assist/`，未啟用編輯器插件、未套用其全域主題或視窗解析度管理；實際使用 TaJuice 的 hover、focus、press 行為，關閉其額外音效，沿用本作音效及減少動態設定。包含的字型保留 SIL OFL，詳見 LICENSE、NOTICE、fonts/OFL.txt。
- Theme Assist zip SHA256: 738e882b5138f84e73c7078425906d6aadb4362ad1fdb0ffc305a533c7907b92
- Kenney UI Pack – Adventure 1.0，官方 https://kenney.nl/assets/ui-pack-adventure ，官方直連此次回傳 HTML，因此改用作者本人於 https://opengameart.org/content/ui-pack-adventure 發布的下載檔。CC0，保留原 License.txt。專案只取用 6 張 UI PNG，其他素材留於專案外研究目錄。
- Kenney zip SHA256: 982e8ab66842509ee9214f9c2038e594cbe029f19d1dc177fecaad3b41a67ed3
- 命令 SVG 圖示為本作新增的向量圖形，並非 Kenney 包中的職業或裝備素材。

## 驗證與限制

Theme Assist 在 Godot 4.6.3 的隔離專案匯入成功，展示頁回報 PLAYGROUND_OK，但示範程式退出時有 ObjectDB 殘留警告；不能據此宣稱全套元件皆穩定。遊戲採用部分另有原生 UI 與生命週期回歸。

新測試 tests/test_game_hub_ui.gd 使用實際 GUI 事件驗證開啟指令、Esc、焦點限制、滾輪阻隔、裝備落盤、情報內容與設定同步。tests/test_world_map_ui.gd 更新駐地浮動選單流程。Run_Tests.ps1 包含新測試。

本輪為本機使用者驗收候選，未部署 Vercel 或公開 Release。回退標籤 before-game-ui-20261127。全部截圖、下載來源、測試與 Windows 預覽置於 D:/Codex/visualizations/2026-11-27/hex-game-ui/；舊版圖為 before-town.png。

## 最終驗證結果

37 套回歸、2,498 項檢查全通過，其中新遊戲整備介面 46 項、世界地圖 32 項。已檢視 1440×900 及 1100×720 實機圖，舊版同場景圖保留於專案外。

RTX 3060／Godot 4.6.3 原生城鎮：閒置 P95 16.956 ms、平移 P95 16.947 ms；往返 20 次後節點增量 0，Godot 靜態記憶體 95.883 MiB，增量 0.00245 MiB（不代表整體程序 RSS）。原有效能測試重用，未額外啟用每幀 3D 渲染。

匯出 Windows release 二進位分別以 headless 與原生視窗啟動 120 幀，退出 0。該模板禁止路徑覆寫，因此外部截圖腳本不能直接套到 release；改以同版本完整 Godot 載入匯出的 PCK 完成城鎮截圖與授權檔存在檢查，回報 EXPORT_UI_OK、無錯誤。這些驗證區別記錄，不把 PCK 截圖宣稱為 release 二進位腳本測試。

本輪未驗證 Web、實體手把或其他硬體。使用者視覺驗收尚待進行。
