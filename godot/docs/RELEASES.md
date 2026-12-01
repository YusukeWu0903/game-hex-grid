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
