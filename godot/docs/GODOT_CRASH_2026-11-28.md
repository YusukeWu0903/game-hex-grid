# Godot Windows 原生崩潰調查

## 已確認的時間線（台北時間）

- 2026-11-28 15:45:28.279：本聊天執行 `D:/Project/Godot_v4.6.3-stable_win64_console.exe --headless --path . --script res://ui/rpg_ui.gd --check-only --log-file D:/Codex/visualizations/2026-11-28/hex-equipment-visual/parse.log`。
- 15:45:40.164：工具回報 `CrashHandlerException: Program crashed with signal 11`，版本 `4.6.3.stable.official.7d41c59c4`。15 層原生 backtrace 均缺除錯符號；工具 session 61252 仍在執行。當時沒有追蹤此 session 到結束，這是執行流程的缺漏。
- 15:48:25：使用者提供的錯誤視窗截圖檔案時間。視窗為 `Godot_v4.6.3-stable_win64.exe`，指令位址 `0x00007FF6A37EBF94` 嘗試讀取 `0x58`。這是截圖時間，不是已確認的崩潰起始時間。
- 同日後續 RPG UI 測試、匯出與匯出 PCK 測試成功；因此不可把該視窗直接歸因於匯出。調查當下未見存活 Godot/WerFault 程序，預定的 parse.log 不存在。

證據來自本聊天原始工具紀錄及 D 槽測試日誌。對應的流程是無畫面的腳本檢查，不是遊戲試玩。截圖與此崩潰高度吻合，但沒有當時 PID 或 dump，無法唯一證明兩者為同一個程序。

## 根因與限制

檢查前正在修正 `ui/rpg_ui.gd` 的縮排及 preload/load 使用；修正後語法檢查成功。但腳本當時的解析錯誤與原生存取違例之間尚無最小重現或符號化呼叫堆疊，不能宣稱縮排或 preload 導致崩潰，也不能宣稱引擎錯誤已修復。`0x58` 讀取位址本身不足以定位函式。其他聊天已查過 Application/WER/Reliability 與常見 dump 位置，未取得對應紀錄。

## 已加入的防護

`tools/Invoke-GodotGuarded.ps1`（PowerShell 7）直接啟動真正的引擎，避免 console wrapper 額外一層程序；以程序繼承的 Windows error mode 抑制系統 fault 對話框，啟動後立刻還原父程序模式。沒有改登錄檔、全域 WER、顯示卡或遠端登入設定。

每次保留命令、PID、起訖時間、退出碼、超時狀態及 stdout/stderr。到期結束僅該次啟動的程序樹。測試預設上限 300 秒，匯出 600 秒；背景語法檢查也必須走此工具。這是防止無人值守工作卡住的措施，不保證攔截引擎自行實作的所有對話框。

Windows 行為參考：[Error Mode](https://learn.microsoft.com/en-us/windows/win32/debug/error-mode)、[GetErrorMode](https://learn.microsoft.com/en-us/windows/desktop/api/errhandlingapi/nf-errhandlingapi-geterrormode)。

## 驗證與後續定位

驗證紀錄位於 `D:/Codex/visualizations/2026-11-28/hex-godot-crash/`：正常輸出/錯誤輸出、退出碼 7、1 秒限時終止、目前 rpg_ui.gd 語法檢查成功；hex_rules 79 項通過。子程序回報 error mode 3，父程序前後均為 3。第一次驗證錯把父程序預設模式假設為 0，已改成比較實際前後值。由於目前父程序原本已有抑制旗標，不能宣稱旗標本身就是當時問題的解方；限時與可追查紀錄才是新增的主要防護。

另誤以 headless 啟動需等待 `RenderingServer.frame_post_draw` 的 RPG UI 畫面測試，沒有完成；工具在 60 秒正常終止該次程序。這不是新增的原生崩潰，也不是畫面測試通過。未故意製造原生存取違例，亦未重現遠端登入受阻的情境。

若再出現 native crash，先保存本工具的程序紀錄與輸出，停止同類批次，再在隔離副本縮小重現；取得匹配版本的符號與程序傾印後才能判斷引擎位置。不要直接在使用者桌面無限重試，也不要以後續測試成功取代根因調查。
