# Windows test releases

## 2026-11-28 — visual preparation, game commit a64abd4

[Download Windows x64 ZIP](https://drive.google.com/file/d/12pF78zIwR7TdCA91P7deQFUqiFBoVQZv/view?usp=drivesdk)

`HexTactics-Windows-x64-20261128-a64abd4.zip`, 63,375,062 bytes.

SHA-256: `1b1f331cdd6d649b67b03277fcf8dc20582cbf0ecbf4931352362cc945d297c1`.

Illustrated equipment slots, individual spare items, bounded paging, inventory and formation portraits, unified legacy preparation entry, matching battle-item and loot illustrations. Details and limits in [VISUAL_PREPARATION.md](VISUAL_PREPARATION.md).

148 source checks, 107 exported-PCK checks passed. Drive metadata matches name/parent/size; full ZIP readback matches SHA-256. Current-task build and download copies removed after verification. Evidence retained at `D:/Codex/visualizations/2026-11-28/hex-equipment-visual`. User visual acceptance pending.

## 2026-11-28 — game commit 2155350

[Download Windows x64 ZIP](https://drive.google.com/file/d/1RCHPFf3WnKzaHMwn8rSwN8i0_1yRUYw_/view?usp=drivesdk)

File: `HexTactics-Windows-x64-20261128-2155350.zip` (62,137,043 bytes).

SHA-256: `4af21e313a99bb7aaaebdfa1dc85b5ea5178d362c16c67b5620cb7e0dd6ed60f`.

Includes latest dialogue reading tools, dark translucent dialogue and thigh-up portraits, squad capacity dimming, movement undo via right-click/Esc, exhausted-unit shading and two-page victory results. Dialogue branching, voices, CG/background tables and layered animated portraits remain outside this build.

Exported PCK checks: dialogue 28, squad/mission 32, chapter 56, victory 29; total 145 passed. Cloud metadata readback confirms name, parent and size. Full cloud ZIP readback matches SHA-256; archive includes executable, PCK, launcher, README and license notices. User visual acceptance remains separate from automated verification.

Extract the complete ZIP and run `Play_HexTactics.cmd`. Save data is stored in `preview_user_data`; back up saves before moving them between builds.

Evidence: `D:/Codex/visualizations/2026-11-28/hex-windows-drive`. Delivery copies are cleaned locally after verified Drive upload. Previous cloud versions are retained.

## 2026-11-30 — db65201

[Windows x64 整備與對話試玩版](https://drive.google.com/file/d/1Q4xGE3JcLDjdaN04ep454SG54_gD3b72/view)。解壓縮後執行 Play_HexTactics.cmd。此版早於琳恩支線。

ZIP 69,949,580 bytes，完整下載 SHA-256 `02f33304934017d82c1b23b3a48a08c6773db5b224d9f2e62c0105bd0b96bfa9`。匯出 PCK 通過整備 38 項與劇情 16 項檢查。已清理本次本機交付副本，日誌位於 D:/Codex/visualizations/2026-11-30/hex-preparation。

## 2026-11-30 — 河谷送信 e166d73

[Windows x64 試玩版](https://drive.google.com/file/d/1yJdaHwZPJTM-GokR7Kl8uyj54W8nkcix/view)。ZIP 69,952,252 bytes，Drive 完整回讀 SHA-256 630410ba58cffe52943b381f443c180a891cd405381f13cdd2b20ecae8e9d2f2。發行版啟動、匯出 PCK 戰役 87 項檢查通過。新地圖 217 格，西側部署至東岸驛站的測試路線移動成本為 25 或 36。已清理本機交付副本。證據 D:/Codex/visualizations/2026-11-30/hex-escort。

## 2026-11-30 — 六角戰棋 0a668d4

[Windows x64 試玩版](https://drive.google.com/file/d/1MNtPyHGc0zxFwIS9BE-DYMnp_Im1pMY8/view)。輪末勝利、選填目標期限、q/r 格標、機動騎士與重裝衛士、黑幕固定置中從右揭字、勝利右鍵翻頁與戰場右鍵巡覽。發行版啟動正常，匯出 PCK 驗證戰役 95、存檔 52、任務 67、RPG 54 項。Drive ZIP 69,954,828 bytes，完整回讀 SHA-256 b5957c8ad0008f74ae3466945f40c86776ee15722dd378e42086b68d166a2e05，已清理本次本機交付副本。截圖和日誌 D:/Codex/visualizations/2026-11-30/hex-final-ui。

## 2026-11-30 — 六角戰棋 84f60e9

[Windows x64 試玩版](https://drive.google.com/file/d/13GZ9SkypBKPPTQ7FKYIP_iooM6wBhl5s/view)。命中、閃避、暴擊、角色頁、範圍逐人判定、棋盤與對決演出。企劃規格 docs/GAME_SPEC.md，工作表 data/tables/GameData.xlsx。匯出 PCK 通過機率、存檔、整備和 RPG 測試，Drive ZIP 69,963,701 bytes，完整回讀 SHA-256 e112a6d04a1dff74a3c7ab083a223393753a033df858371b73d5d93d0728dbea。本次交付副本已清理，實際畫面及日誌 D:/Codex/visualizations/2026-11-30/hex-combat-final。

## 2026-12-01 — 六角戰棋 9704451

[作品集直接遊玩](https://my-portfolio-omega-beryl-98.vercel.app/open/hex-grid) · [Windows x64 ZIP](https://github.com/YusukeWu0903/game-hex-grid/releases/download/preview-20261201-9704451/HexTactics-Windows-x64-20261201-9704451.zip) · [私人 Drive 備份](https://drive.google.com/file/d/13TKRjAQxBrZVJe0GmQCoiq5TfSJ4wCXP/view)。

遊戲發布分支 ff85970，作品集 main aeb0b4e。從作品集點進世界地圖，正式 PCK 的 SHA-256 為 06b25802131c6c751ce7c2f546b3d375138ad9296afd2e9da84ca9bcafc74b0e，與本機匯出相同。Windows 啟動成功，匯出 PCK 409 項檢查通過。ZIP 69,968,054 bytes，SHA-256 為 42716c4566601e0eac479d7d7113b509126965dff4da4ea97becf79a2edeb29b，GitHub 端摘要及 Drive 掛載檔案雜湊相同。Drive 連接器已核對檔名、父資料夾和大小；私人雲端獨立下載中斷，保留本機交付包。驗收檔案 D:/Codex/visualizations/2026-12-01/hex-portfolio-9704451/checks/。

## 2026-12-01 — 角色整備與聲音試玩版 a3989e5

[Windows x64 試玩 ZIP](https://drive.google.com/file/d/1zwdibGXVJjYC3ae6aEYkDX3yjm4523dA/view?usp=drivesdk)。70,759,987 bytes，Google Drive 獨立完整回讀 SHA-256 為 d0a655bf39825d48333a6a51a6349cd35a313457e766aad9323297f106f54764。確認檔名、父資料夾、內容與大小後已清除本次本機發行包及回讀副本。

角色與裝備共用立繪定位，行囊藥水效果、戰場角色詳情、命中預覽與系統音量已接入。GameData.xlsx 管理三首循環曲、十個短音與劇情區段配樂。匯出 PCK 的角色／音訊 36 項、戰鬥機率 409 項通過，Windows EXE 啟動成功。整備 71、關卡流程 56、出戰／任務 32、劇情 63、兩張地圖實際操作 85 項通過。RTX 3060、1440×900 移動鏡頭中位數 16.67 ms、P95 16.80 ms，與上次同機測量相同。本機 Web 匯出在 Chromium 首次點擊後 AudioContext 進入 running，無瀏覽器錯誤。本次交付為私人試玩檔。實機截圖與驗證紀錄 D:/Codex/visualizations/2026-12-01/hex-status-audio/。

## 2026-12-01 — 雷昂騎馬長槍立繪 · 74371ea

[Windows x64 ZIP](https://drive.google.com/file/d/1bSdBDNGS7PfGTJjXi8OcH5A3TrFdlzjV/view) · 72,136,739 bytes · SHA-256 EF4DDCC3EE92DA93B60E2E65A28A9F3C3AF1ACF2F0B59482363EF46268F657D6

已驗證原生 EXE 啟動、匯出 PCK 的裝備、對話及戰鬥立繪與頭像，以及 Drive 下載檔雜湊。雷昂沿用既有配裝，布蘭保留原戰鬥立繪。

## 2026-12-01 六角戰棋 · 護送琳恩與命中明細 · 49f76a2

[Windows x64 ZIP](https://drive.google.com/file/d/1PiEhCY_kNUu65h7TMsqfZ8rcE9lT_jPx/view) · 72,141,405 bytes · Drive 完整回讀 SHA-256 6471B233A856720C262724B4B13A0994E8767B369C0C17F5672D391D6687B29F。

Play_Lynn_Escort.cmd 以獨立試玩存檔直達護送關。兩條路逐格可走；河岸 25 格成本 25、林間 31 格成本 38。攻擊與技能預覽可按住 Shift 檢視命中明細。機率回歸 409 項通過，匯出 PCK 已驗證部署及攻擊預覽，原生 EXE 啟動成功。山洞連接規格位於 docs/MAP_CONNECTIONS.md，未實裝。畫面與驗證紀錄 D:/Codex/visualizations/2026-12-01/lynn-routes/。

## 2026-12-01 六角戰棋 · 河谷石窟試玩 · 834850e

[Windows x64 試玩 ZIP](https://drive.google.com/file/d/1Ob3qO7Q6vwcjW6qKGjyD6DRiNcBQk_vx/view) · 72,147,712 bytes · Drive 完整回讀 SHA-256 01A47FCFA20669FDF0BDA7C27F00038C412FAFC009914328D7809A7E1BF47212。

護送關的兩組雙向洞口由 Excel 地圖連接表維護。在洞口休息後，下次我方階段才轉移該單位；Tab 可切回地表。洞內目前作為通道。匯出 PCK 驗證第一回合休息、完整敵方 AI 行動、第二回合琳恩單人進洞、切回地表選取隊員。原生 Windows EXE 啟動通過。山洞轉移、阻擋、來回、存讀檔與回溯測試通過；一般存檔 52、戰役 95、任務 67 項通過。截圖與紀錄 D:/Codex/visualizations/2026-12-01/cave-playtest/。

## 2026-12-01 六角戰棋 · 戰場切角方鍵 · c67bb82

[Windows x64 試玩 ZIP](https://drive.google.com/file/d/1_ElCgn0PanAkxaL-OI_PLTAu0Vo4ph7p/view) · 72,175,980 bytes · Drive 完整回讀 SHA-256 88289A5E8618F06483516F04B162503E748E8AEEB3A1D62E65F8A8368E03DF22。

四鍵上半弧、焦點框與指標、角色肖像與 HP/MP、回合牌、外圍控制與小地圖底板改版。四鍵 UI 66 項通過。匯出 PCK 實測護送關休息、進洞、戰況切層與操作地表隊員。原生 EXE 能啟動；headless 定幀退出時報告背景音樂 Ogg 播放資源未完全釋放，詳見 native-repeat 紀錄。實機截圖及紀錄 D:/Codex/visualizations/2026-12-01/battle-hud/。

## 2026-12-02 六角戰棋 · 移動落點預覽 · 0353012

[Windows x64 試玩 ZIP](https://drive.google.com/file/d/1FUbIx48RwtUNFm02b-YPY0wpAy552bQR/view) · 72,177,604 bytes · Drive 完整回讀 SHA-256 FB1BB5241506010571D22FF1846CCC8F908087323FA31C238319C029646F3206。

移動前依假設佔位計算同圖各敵軍移動後普攻威脅，格邊顯示人數，Shift 展開名稱及射程。已驗證騰出原格、阻路、地形、最短射程、MP、不同地圖和唯讀試算；匯出 PCK 的護送關實機截圖與紀錄在 D:/Codex/visualizations/2026-12-02/landing-preview/。Windows 定幀退出仍有背景音訊資源警告。DriveFS 空間錯誤後改由連接器上傳並核對。

## 2026-12-02 六角戰棋 · 邊境世界地圖與酒館

[西歐酒館 Windows x64 · 3ec1ff1](https://drive.google.com/file/d/14K_N1AtaAG7-cOqYQs7tCh-YNE-3IZ8z/view) · 73,479,795 bytes · SHA-256 1E10DACFD2F9861E18E568BFE6EE14F22F81986ED9B8C10121E374821EE59CEE。

[世界地圖中間版 · 3d6d353](https://drive.google.com/file/d/1_k2CHA_JZ74ZAgtj24Rq-GEVKeomvjP4/view) · SHA-256 5A513FF6C78692E4D3606875D7C7D8FC5DCF899A0B057039219D3C303F5F7DE6。兩份皆已核對雲端下載檔。世界地圖據點、建築、情報標題與傳聞列改用切角名牌，酒館選單與對話共用西歐旅店畫面。匯出 PCK 32 項通過，截圖位於 D:/Codex/visualizations/2026-12-02/world-hud/。初次測試使用編輯器存檔並寫入編隊檢查點，隊伍檔與測試前備份雜湊相同。已加入隔離測試路徑檢查並重新驗證。

## 2026-12-02 六角戰棋 · 道具、角色狀態與城鎮返回

[Windows x64 · 5e07964](https://drive.google.com/file/d/1m1JN2l_ILJodxl4H0dah_22qr0su3yL9/view) · 73,479,787 bytes · SHA-256 2DA5832AAD826FB442752029D751ACD62813839B70A4E7EB90E4DED7F00FE8DD。

[城鎮返回與道具修正中間版 · 8e21d4d](https://drive.google.com/file/d/141NFtxj8yFRkglIm3LnsSxjwfDVw5w-4/view) · 73,479,893 bytes · SHA-256 27F15084D76ED8963AA54E03D850E721C9FE212BDB0DC777156B8796D258B88C。

兩份 ZIP 皆已從 Drive 下載驗證 SHA-256。最新版匯出 PCK 通過 11 項道具與角色狀態檢查、34 項世界地圖檢查，Windows 啟動測試通過。狀態頁可用 ×、右鍵或 Esc 關閉並接續所選角色行動。證據位於 D:/Codex/visualizations/2026-12-02/item-handoff/。

## 2026-12-02 六角戰棋 · 邊境城鎮 Windows 試玩版

[下載 HexTactics-Windows-x64-20261202-15f918e.zip](https://drive.google.com/file/d/1IYYtXg9ppPS8FOTp944ceGsf9pV_tq7e/view?usp=drivesdk) · 73,990,593 bytes · SHA-256 86F85DBCEFBA9E5B080F08E3EE43B825C81291DB3C1364C3185EB12689FD4F88。

main 遊戲版本 15f918e，包含駐地插畫、系統選單、情報手札與重置視角按鈕修正。匯出 PCK 通過世界地圖 38 項、戰場道具 11 項測試，Windows EXE 啟動成功。Drive 已核對目錄、名稱、大小與下載檔 SHA-256。本次打包目錄及 ZIP 副本已清理，保留 D:/Codex/visualizations/2026-12-02/town-release/ 截圖與紀錄。

## 2026-12-02 六角戰棋 · 標題選單與出戰編成

[下載 HexTactics-Windows-x64-20261202-0c01a41.zip](https://drive.google.com/file/d/1SbYJZzD8HuKKMD-uhtFCeJ8FI64uoE1w/view?usp=drivesdk) · 76,448,939 bytes · SHA-256 40523184B83B1DD1412774AC376669DB170525A82ACEB1F862E3E216E50B9ACD。

main 遊戲提交 0c01a41。匯出 PCK 通過標題存檔 23 項、出戰編成 43 項、戰場道具 11 項檢查。原生 Windows 執行檔啟動成功，護送捷徑抵達 campaign_lynn 的 INTRO。已驗證 Drive 目錄、名稱、大小及下載檔 SHA-256。實機截圖與測試紀錄保留於 D:/Codex/visualizations/2026-12-02/title-sortie-release/。
