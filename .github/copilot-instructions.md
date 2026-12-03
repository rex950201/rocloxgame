# Copilot 專案指引

- 開始前先讀 `TODO.md`，一次只做第一個未完成任務；完成後更新勾選與完成說明。
- `🧑 手動` 項目需要開發者在 Roblox Studio 操作，不要假裝以程式碼完成。
- 遊戲數值由伺服器計算與修改；客戶端只發出請求和顯示結果。驗證所有 RemoteEvent 參數的型別、範圍與玩家狀態，高頻請求須加冷卻。
- 數值集中在 `src/shared/Config`，避免魔術數字。
- 使用 Luau；新檔案加 `--!strict`，公開函式標註型別。模組、伺服器腳本與客戶端腳本分別使用 `Name.lua`、`Name.server.lua`、`Name.client.lua`。
- 使用 `task.wait()`、`task.spawn()`、`task.delay()`，不要使用已棄用的 API；不確定時查 Roblox 官方文件。
- 修改現有檔案前先讀內容與呼叫關係，避免不必要的整檔重寫。需求不明確時，先將問題記錄在 `TODO.md` 的「待確認問題」。
- 完成後確認 Luau 型別診斷，若已安裝則執行 `stylua src`，並在對應任務補上完成說明與測試方式。
