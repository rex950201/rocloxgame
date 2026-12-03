# 修仙 vs 魔法師｜Roblox 遊戲開發待辦事項

> 本文件給 **GitHub Copilot（Agent 模式）** 與開發者共同使用。
> 工作流程：VS Code 編輯程式碼 → Rojo 同步到 Roblox Studio → 在 Studio 測試。

---

## 0. 給 Copilot 的工作規則（每次開始前先讀）

1. **一次只做一個任務**。從下方清單由上到下找第一個未勾選 `[ ]` 的任務，完成後把它改成 `[x]`，再回報結果。
2. 標記 `🧑 手動` 的任務是需要人在 Roblox Studio 操作的（蓋地圖、做動畫、上傳資產），**Copilot 不要嘗試用程式碼假裝完成**，只需要寫好說明或預留接口，然後跳過。
3. **伺服器權威**：所有數值（傷害、修為、掉落、背包、貨幣）一律由伺服器計算與修改。客戶端只能「發出請求」與「顯示結果」。
4. **驗證所有 RemoteEvent 參數**：檢查型別、範圍、玩家狀態；對高頻請求加上冷卻（rate limit）。
5. **數值集中在 `src/shared/Config`**（或 `src/shared/Config/` 資料夾拆分），程式碼裡不要寫死魔術數字。
6. 使用 **Luau**，新檔案開頭加 `--!strict`；公開函式要有型別標註。
7. 檔案命名：
   - 模組：`Name.lua`（ModuleScript）
   - 伺服器腳本：`Name.server.lua`
   - 客戶端腳本：`Name.client.lua`
8. 不要使用 `wait()`、`spawn()`、`delay()`，改用 `task.wait()`、`task.spawn()`、`task.delay()`。
9. 不要使用已棄用的 API；不確定時查 Roblox 官方文件（create.roblox.com/docs）。
10. 每個任務完成後：
    - 確認沒有 Luau 型別錯誤（Luau LSP 無紅線）
    - 執行 `stylua src`（若已安裝）
    - 在任務下方簡短寫「完成說明」與「如何測試」
11. 修改現有檔案前先閱讀它的內容與呼叫關係，**不要重寫整個檔案**，除非任務明確要求。
12. 遇到需求不明確時，**先在本文件最下方「待確認問題」新增一條**，而不是自己亂猜。

---

## 1. 遊戲概要

| 項目 | 內容 |
|---|---|
| 類型 | RPG、陣營對抗 |
| 陣營 | 修仙者（Cultivator）、魔法師（Mage） |
| 地圖 | 一張大地圖：左邊修仙者領地、右邊魔法師領地、中央中立區（可 PvP） |
| 修仙者成長 | 打坐修練累積修為 → 突破境界 |
| 魔法師成長 | 魔法熟練度（依屬性分開）＋ 魔力儲量 |
| PvE | 領地野怪（掉素材與寶物）、中立區區域 Boss、中立區隨機世界 Boss |

### 核心循環
領地刷怪 → 拿素材 → 強化自己 → 去中立區挑戰 / PvP → 獲得稀有資源 → 回領地強化

---

## 2. 專案結構（目標）

```
.
├─ default.project.json        # Rojo 專案檔
├─ aftman.toml / rokit.toml    # 工具版本（Rojo、StyLua、Selene）
├─ stylua.toml
├─ selene.toml
├─ TODO.md                     # 本文件
├─ .github/
│  └─ copilot-instructions.md  # 內容可直接引用第 0 節規則
└─ src/
   ├─ shared/   → ReplicatedStorage        （Config、型別、共用工具）
   ├─ server/   → ServerScriptService      （服務、資料、戰鬥判定）
   └─ client/   → StarterPlayer/StarterPlayerScripts（UI、特效、輸入）
```

### 目前已有的檔案（由 Claude 先前產出）及搬移位置

| 原檔名 | 放到 | 在 Studio 內名稱 |
|---|---|---|
| `Config.lua` | `src/shared/Config.lua` | `ReplicatedStorage.Config` |
| `DataService.lua` | `src/server/DataService.lua` | `ServerScriptService.DataService` |
| `GameServer.server.lua` | `src/server/GameServer.server.lua` | `ServerScriptService.GameServer` |
| `ClientUI.client.lua` | `src/client/ClientUI.client.lua` | `StarterPlayerScripts.ClientUI` |
| `EffectsClient.client.lua` | `src/client/EffectsClient.client.lua` | `StarterPlayerScripts.EffectsClient` |

> 這些腳本之間用 `ReplicatedStorage:WaitForChild("Config")`、`ServerScriptService:WaitForChild("DataService")` 互相引用，
> 所以 `default.project.json` 要把資料夾**直接**對應到服務（不要多包一層資料夾）。

---

## 3. 階段 0：環境建置（🧑 手動，由開發者完成）

- [x] 0.1 安裝 [VS Code](https://code.visualstudio.com/) 與 Git，建立 GitHub 儲存庫
  - 完成說明：已確認 VS Code 1.149.0、Git CLI 可用，且 GitHub 遠端儲存庫可連線。
  - 如何測試：執行 `code --version`、`git --version` 與 `git ls-remote origin HEAD`。
- [x] 0.2 安裝 VS Code 擴充：**GitHub Copilot**、**GitHub Copilot Chat**、**Rojo**、**Luau Language Server**（Roblox Luau LSP）、**StyLua**、**Selene**
  - 完成說明：開發者已確認所需 VS Code 擴充安裝完成。
  - 如何測試：在 VS Code 擴充面板確認上述擴充已安裝並啟用。
- [x] 0.3 安裝工具管理器 **Rokit**（或 Aftman），並加入 Rojo、StyLua、Selene
  - 完成說明：已安裝 Rokit 1.2.0，並在專案建立 `rokit.toml`；專案工具為 Rojo 7.7.1、StyLua 2.6.0、Selene 0.33.0。
  - 如何測試：在專案根目錄執行 `rokit install`，再執行 `rojo --version`、`stylua --version`、`selene --version`。
- [x] 0.4 在 Roblox Studio 安裝 **Rojo 外掛**（Creator Store 搜尋 Rojo，版本需與 CLI 主版本相符）
  - 完成說明：開發者已確認 Rojo 外掛安裝完成。
  - 如何測試：在 Roblox Studio 的 Plugins 管理介面確認 Rojo 外掛已安裝，並確認版本與 Rojo CLI 主版本相符。
- [x] 0.5 Studio → Game Settings → Security：開啟 **Enable Studio Access to API Services**（DataStore 測試用）
  - 完成說明：開發者已確認目標 Experience 的 API Services 設定完成。
  - 如何測試：在目標 Experience 的 Studio Game Settings → Security 確認設定狀態；僅建議在測試環境啟用 DataStore 測試。
- [x] 0.6 Studio → Game Settings → Security：開啟 **Allow HTTP Requests**（僅在之後需要時）
  - 完成說明：開發者已確認 HTTP Requests 設定完成。
  - 如何測試：在 Roblox Studio Game Settings → Security 確認設定狀態；只有遊戲需要 `HttpService` 時才應保持啟用。
- [x] 0.7 新建 Studio 空白場景並存成 `place.rbxl`（地圖、地形、燈光等放在這個檔案裡，**不由 Rojo 管理**）
  - 完成說明：開發者已確認空白場景已建立並存為 `place.rbxl`。
  - 如何測試：在 Roblox Studio 開啟專案根目錄的 `place.rbxl`，確認場景內容。

---

## 4. 階段 1：專案骨架（Copilot 可做）

- [x] 1.1 建立 `default.project.json`，要求：
  - `ReplicatedStorage` → `src/shared`
  - `ServerScriptService` → `src/server`
  - `StarterPlayer/StarterPlayerScripts` → `src/client`
  - 以上節點皆設 `"$ignoreUnknownInstances": true`，避免 Rojo 刪掉 Studio 裡手動放的東西
  - `Workspace` **不要**由 Rojo 接管（只保留空的節點並 `$ignoreUnknownInstances: true`）
  - 專案名稱：`XiuxianVsMage`
  - 完成說明：已建立 Rojo 專案映射；`Workspace` 保持空節點並忽略未識別實例，其他服務映射至指定的 `src` 資料夾。
  - 如何測試：在專案根目錄執行 `python -m json.tool default.project.json` 確認 JSON 格式有效，再執行 `rojo sourcemap default.project.json --output sourcemap.json` 確認 Rojo 可解析映射。
- [x] 1.2 建立 `rokit.toml`（或 `aftman.toml`）、`stylua.toml`、`selene.toml`、`.gitignore`（忽略 `sourcemap.json`、`*.rbxl.lock`、`*.rbxlx.lock`）
  - 完成說明：沿用階段 0 已建立的 `rokit.toml`（Rojo、StyLua、Selene），新增 StyLua、Selene 設定及指定的 Git 忽略規則。
  - 如何測試：在專案根目錄執行 `rokit install`、`stylua --check src` 與 `selene src`；新增 `sourcemap.json`、`place.rbxl.lock`、`place.rbxlx.lock` 後用 `git check-ignore` 確認會被忽略。
- [x] 1.3 建立 `src/shared`、`src/server`、`src/client` 資料夾，並把第 2 節列出的 5 個既有檔案放進對應位置
  - 完成說明：已從連線中的 Roblox Studio 讀取五個既有腳本，並依照目標專案結構建立三個資料夾與對應檔案；Studio 中的來源未修改。
  - 如何測試：執行 `rojo sourcemap default.project.json --output sourcemap.json`，檢查 sourcemap 中五個腳本位於指定服務下；再執行 `stylua --check src` 與 `selene src`。
- [x] 1.4 建立 `.github/copilot-instructions.md`，內容為第 0 節規則的精簡版
  - 完成說明：已建立 Copilot 專案指引，整理任務順序、伺服器權威、Remote 驗證、Luau 規範與測試要求。
  - 如何測試：確認 `.github/copilot-instructions.md` 存在，並檢查內容涵蓋第 0 節核心規則。
- [x] 1.5 在 `README.md` 寫上啟動流程：
  1. `rojo serve`
  2. Studio 開啟 `place.rbxl` → Rojo 外掛按 Connect
  3. 產生 Luau LSP 用的 `rojo sourcemap default.project.json --output sourcemap.json`
  - 完成說明：已在 README 加入啟動 Rojo、Studio 連線及產生 sourcemap 的步驟。
  - 如何測試：依 README 步驟在專案根目錄執行命令，並在 Roblox Studio 透過 Rojo 外掛連線。
- [x] 1.6 🧑 手動驗證：連線後，Studio 內能看到 5 個腳本出現在正確位置，且進入 Play 不報錯
  - 完成說明：Studio 內已確認 5 個腳本位於指定服務下；開發者確認進入 Play 後沒有錯誤。
  - 如何測試：連線 Rojo 後確認 `ReplicatedStorage.Config`、`ServerScriptService.DataService`、`ServerScriptService.GameServer`、`StarterPlayerScripts.ClientUI`、`StarterPlayerScripts.EffectsClient`，進入 Play 並檢查 Output。

---

## 5. 階段 2：整理與強化既有程式（Copilot 可做）

> 對象是先前產出的 5 個檔案。目標是改成可長期維護、可擴充。

- [x] 2.1 **所有檔案加上 `--!strict` 並補齊型別**
  - 在 `src/shared/Types.lua` 定義 `PlayerData`、`RealmConfig`、`FactionId` 等型別
  - 完成說明：五個既有 Luau 檔案皆已啟用 strict 並補上型別；新增共用型別模組定義玩家資料、境界、陣營、設定與資料服務介面。
  - 如何測試：Luau 診斷無錯誤；`stylua --check src`、`selene src` 與 `rojo sourcemap default.project.json --output sourcemap.json` 均通過。
- [x] 2.2 **RemoteEvent 集中管理**
  - 新增 `src/shared/Remotes.lua`，統一建立與取得 Remote（伺服器建立、客戶端等待）
  - 取代目前在 `GameServer` 內手動建立的做法
  - 完成說明：新增 Remotes 模組集中建立與等待 RemoteEvent，伺服器建立端及客戶端取得端均改用模組介面。
  - 如何測試：執行 Luau 診斷、`stylua --check src`、`selene src` 與 `rojo sourcemap default.project.json --output sourcemap.json`。
- [x] 2.3 **為所有 `OnServerEvent` 加上冷卻與參數驗證**
  - 新增 `src/server/RateLimiter.lua`（每位玩家每個 Remote 的最小間隔）
  - 完成說明：新增逐玩家、逐 Remote 的冷卻限制；驗證請求參數數量、型別、陣營 ID 與玩家狀態。冷卻秒數集中於 Config：ChooseFaction 5 秒、ToggleMeditate 1 秒、Breakthrough 1 秒。
  - 如何測試：Luau 診斷無錯誤；`stylua --check src`、`selene src` 與 `rojo sourcemap default.project.json --output sourcemap.json` 均通過。
- [x] 2.4 **把 `GameServer.server.lua` 拆成服務模組**
  - `FactionService.lua`、`CultivationService.lua`（打坐＋突破）、`SpawnService.lua`
  - `GameServer.server.lua` 只負責載入與初始化
  - 完成說明：已拆出陣營、打坐／突破與出生點服務；GameServer 僅負責載入資料、初始化服務與連接玩家生命週期。
  - 如何測試：Luau 診斷無錯誤；`stylua --check src`、`selene src` 與 `rojo sourcemap default.project.json --output sourcemap.json` 均通過。
- [x] 2.5 **資料存檔強化**
  - 目前 `DataService` 使用 `SetAsync`，有「多伺服器同時寫入覆蓋」的風險
  - 改用 **ProfileStore（或 ProfileService）** 以取得 session lock；以 Wally 或直接放入 `src/server/Packages` 皆可
  - 資料加上 `Version` 欄位與遷移（migration）函式
  - 保持對外介面 `Load / Get / Save / Release` 不變，其他腳本不需修改
  - 完成說明：以 Wally 安裝 ProfileStore 1.0.3，將新資料存入獨立的 `PlayerDataProfiles_v1` store；保留 `PlayerData_v1` 為唯讀遷移來源，完成 Version 0→1 遷移、未來版本保護、session 結束與錯誤處理；DataService 對外介面不變。
  - 如何測試：`wally install`、Luau 診斷、`stylua --check src`、`selene src`、`rojo sourcemap default.project.json --output sourcemap.json` 均通過。實際 DataStore 舊檔遷移與跨伺服器 session lock 尚未在已發布測試 place 驗證。
- [x] 2.6 **客戶端 UI 拆分**
  - `ClientUI.client.lua` 拆成 `FactionSelectUI`、`CultivationHUD`、`NotifyUI` 三個模組
  - 抽出共用的 `UIHelper.make()`
  - 完成說明：`ClientUI.client.lua` 保留載入與初始化；陣營選擇、修練 HUD、通知各自移至獨立 ModuleScript，所有 UI 建立共用 `UIHelper.make()`。
  - 如何測試：Luau 診斷無錯誤；`stylua --check src`、`selene src`、`rojo sourcemap default.project.json --output sourcemap.json` 均通過。尚未在 Roblox Studio Play 模式進行視覺與互動測試。
- [x] 2.7 清理 `EffectsClient.client.lua`
  - 移除多餘/重複的程式（例如 `qi.Size = qi.Size`）
  - 特效顏色、貼圖 ID 移到 `Config.Effects`
  - 完成說明：移除重複的 `qi.Size` 賦值；冥想色、突破色、粒子高光色與粒子貼圖集中至 `Config.Effects`，並補上共用型別。
  - 如何測試：Luau 診斷無錯誤；`stylua --check src`、`selene src`、`rojo sourcemap default.project.json --output sourcemap.json` 均通過。尚未在 Roblox Studio Play 模式目視檢查特效。
- [x] 2.8 在 `Config` 加上數值驗證函式（開發時檢查 `Realms` 是否遞增、成功率是否 0~1）
  - 完成說明：新增 `Config.Validate()`，檢查各境界 `MaxXP` 嚴格遞增、`SuccessRate` 落在 0 到 1（含）之間；Studio 載入 Config 時自動執行。
  - 如何測試：Luau 診斷無錯誤；`stylua --check src`、`selene src`、`rojo sourcemap default.project.json --output sourcemap.json` 均通過。Studio Edit 執行驗證，確認 0/1 通過、-0.01/1.01 與不遞增 MaxXP 被拒絕，並還原測試值。

**完成標準**：行為與拆分前完全相同（選陣營 → 打坐 → 突破 → 特效），Luau LSP 無錯誤。

---

## 6. 階段 3：修仙者成長（Copilot 可做 + 🧑 手動）

- [ ] 3.1 **離線修練收益**
  - 玩家資料記錄 `LastLogout` 時間
  - 重新上線時依離線秒數計算修為，上限為 `Config.Meditation.OfflineCapSeconds`（預設 8 小時）、倍率為 `Config.Meditation.OfflineMultiplier`（預設 0.1）
  - 上線時以通知顯示獲得多少修為
- [ ] 3.2 **突破需要材料**
  - 在 `Config.Realms` 每個境界加入 `BreakthroughCost = { itemId = amount }`
  - 突破前檢查並扣除材料（依賴階段 6 的背包，若尚未完成就先寫成介面並預設通過）
- [ ] 3.3 **突破失敗保底機制**：連續失敗 N 次後，下次成功率提高（Config 可調）
- [ ] 3.4 **境界影響屬性**：每個境界提供 `MaxHealth`、`AttackMultiplier`、`MoveSpeedBonus`，突破成功後套用到角色
- [ ] 3.5 **突破特效補完**：失敗時的特效（灰色煙霧＋閃電）加到 `EffectsClient`
- [ ] 3.6 🧑 手動：製作打坐動畫並發佈，填入 `MEDITATE_ANIMATION_ID`（可改放到 `Config.Effects`）
- [ ] 3.7 🧑 手動：在地圖上放置多個 `SpiritZone`（Tag）靈氣區，並設定不同 `QiMultiplier`

---

## 7. 階段 4：修仙者戰鬥（Copilot 可做 + 🧑 手動）

- [ ] 4.1 建立**技能框架**（陣營共用）
  - `src/shared/Skills/` 放技能定義（ID、冷卻、消耗、傷害係數、射程）
  - `src/server/CombatService.lua`：技能施放請求 → 驗證冷卻/消耗/距離 → 計算傷害 → 套用
  - `src/server/DamageService.lua`：統一傷害公式（攻擊力、防禦、境界差距修正、PvP 修正）
- [ ] 4.2 技能 1：**劍氣斬**（前方扇形近戰，使用 Raycast 或 `GetPartBoundsInBox`）
- [ ] 4.3 技能 2：**御劍飛行衝刺**（短距離位移，伺服器檢查位移合理性）
- [ ] 4.4 技能 3：**護體靈罩**（吸收傷害的護盾，持續時間 + 冷卻）
- [ ] 4.5 客戶端：技能快捷列（數字鍵 1~4 與手機按鈕）、冷卻顯示
- [ ] 4.6 命中特效與受擊回饋（粒子、鏡頭輕微震動、傷害數字）
- [ ] 4.7 🧑 手動：揮劍、衝刺動畫與音效

---

## 8. 階段 5：魔法師成長與戰鬥（Copilot 可做 + 🧑 手動）

> 魔法師有兩條獨立成長線：**魔法熟練度**（依屬性）與**魔力儲量**（MaxMana）。

- [ ] 5.1 資料結構：`Mage = { Proficiency = { Fire=0, Ice=0, Lightning=0 }, MaxMana = 100, Mana = 100 }`
- [ ] 5.2 `ManaService`：魔力消耗、自然回復（脫戰加速）、客戶端魔力條
- [ ] 5.3 `ProficiencyService`：施放某屬性魔法 → 增加該屬性熟練度；熟練度等級影響傷害與冷卻；達門檻解鎖進階魔法
- [ ] 5.4 魔力儲量成長方式：
  - 冥想（站定回復，並少量增加 MaxMana 的經驗）
  - 魔力藥水（消耗品，依賴階段 6）
  - 特殊素材（依賴階段 6）
- [ ] 5.5 技能：**火球術**（投射物）、**冰霜新星**（範圍緩速）、**雷擊**（鎖定落雷）
- [ ] 5.6 組合技：火＋雷、冰＋雷等（兩屬性熟練度都達標時解鎖）
- [ ] 5.7 魔法師專屬 HUD（魔力條、熟練度面板）
- [ ] 5.8 🧑 手動：施法動畫、魔法音效與自訂貼圖

**完成標準**：魔法師能獨立遊玩並成長，且與修仙者在相同等級時整體戰力接近（見階段 11）。

---

## 9. 階段 6：物品、背包與野怪（Copilot 可做 + 🧑 手動）

- [ ] 6.1 `src/shared/Items.lua`：物品定義（ID、名稱、類型、稀有度、堆疊上限、所屬陣營標籤）
- [ ] 6.2 `InventoryService`（伺服器）：新增/移除/查詢；資料存進玩家存檔；客戶端只能收到唯讀的同步結果
- [ ] 6.3 背包 UI（格子、稀有度顏色、點擊使用）
- [ ] 6.4 `MobService`：
  - 從 `Workspace.MobSpawns` 資料夾內的 Part 讀取刷新點（Attribute：`MobId`、`Faction`、`MaxAlive`、`RespawnTime`）
  - 玩家靠近才生成（距離範圍刷新），離開後回收
  - 簡單 AI：巡邏 → 偵測 → 追擊 → 攻擊 → 返回
- [ ] 6.5 掉落表（`src/shared/DropTables.lua`）：機率、數量範圍；修仙者領地掉靈草、靈石；魔法師領地掉魔晶、魔法粉塵
- [ ] 6.6 掉落物拾取（自動拾取或按鍵拾取，伺服器驗證距離）
- [ ] 6.7 🧑 手動：野怪模型、動畫、刷新點擺放

---

## 10. 階段 7：地圖、出生點與中立區 PvP（Copilot 可做 + 🧑 手動）

- [ ] 7.1 🧑 手動：蓋大地圖——左（修仙者領地）、右（魔法師領地）、中（中立區）
- [ ] 7.2 `ZoneService`：用 Tag（`SafeZone`、`NeutralZone`、`CultivatorTerritory`、`MageTerritory`）判斷玩家所在區域，並同步到玩家 Attribute `CurrentZone`
- [ ] 7.3 PvP 規則（伺服器判定）：
  - 只有在 `NeutralZone` 才能傷害其他玩家
  - 領地內敵對陣營玩家可選擇是否允許 PvP（Config 開關，預設關閉）
  - 同陣營不可互傷
- [ ] 7.4 PvP 公平性：
  - 等級/境界差距傷害修正
  - 新手保護期（Config，預設 10 分鐘，進入中立區前提示）
  - 死亡懲罰上限（掉少量素材，不掉裝備）
  - 死亡後重生冷卻與重生點
- [ ] 7.5 區域進出提示 UI（「進入中立區：PvP 開啟」）
- [ ] 7.6 陣營人數平衡：進入畫面顯示雙方在線人數；人少一方獲得經驗加成（Config 可調）

---

## 11. 階段 8：區域 Boss（Copilot 可做 + 🧑 手動）

- [ ] 8.1 `BossService`（框架）：Boss 定義（血量、階段、技能、掉落表）
- [ ] 8.2 區域 Boss：中立區固定點定時刷新（預設 20 分鐘），刷新前 1 分鐘全服公告
- [ ] 8.3 Boss 傷害統計：依貢獻度分配掉落（至少 5% 貢獻才有獎勵）
- [ ] 8.4 Boss 血量條 UI（螢幕上方）
- [ ] 8.5 Boss 技能：範圍預警（地面紅圈）→ 傷害，讓玩家有機會閃避
- [ ] 8.6 🧑 手動：Boss 模型、動畫、場景

---

## 12. 階段 9：世界 Boss（Copilot 可做 + 🧑 手動）

- [ ] 9.1 在中立區預先定義多個候選生成點，每隔隨機時間（Config：例如 60~120 分鐘）選一個生成
- [ ] 9.2 全服廣播（`MessagingService` 或單伺服器聊天通知）：Boss 出現與位置提示（方位、地圖標記）
- [ ] 9.3 雙方陣營的**合作或搶奪**機制：
  - 對 Boss 造成傷害最高的陣營獲得額外獎勵
  - 最後一擊者獲得稀有掉落
  - 兩陣營可在中立區 PvP 互相爭奪
- [ ] 9.4 世界 Boss 專屬稀有掉落與限時全服 Buff（勝利陣營）
- [ ] 9.5 Boss 存在時間上限，超時消失並公告

---

## 13. 階段 10：新手體驗與介面（Copilot 可做 + 🧑 手動）

- [ ] 10.1 新手教學流程（前 30 分鐘）：選陣營 → 第一次打坐/施法 → 打第一隻怪 → 第一次突破/解鎖第一個技能
- [ ] 10.2 任務/引導箭頭系統（簡易版：目前目標文字＋方向指示）
- [ ] 10.3 設定介面（音量、特效品質、PvP 提示開關）
- [ ] 10.4 手機版 UI 適配（按鈕大小、技能鍵位置）
- [ ] 10.5 載入畫面與陣營選擇畫面美化
- [ ] 10.6 🧑 手動：音樂、UI 美術、圖示

---

## 14. 階段 11：平衡、測試與上線（Copilot 可做 + 🧑 手動）

- [ ] 11.1 建立**管理者測試指令**（僅開發者帳號）：加修為、設定境界、加物品、生成 Boss、重置資料
- [ ] 11.2 平衡表：新增 `docs/BALANCE.md`，列出各境界/熟練度對應的 HP、攻擊、TTK（擊殺時間）目標，並讓 Config 與其對應
- [ ] 11.3 檢查修仙者與魔法師在同等投入時間下的戰力差距（避免掛機流過強或魔法師前期太弱）
- [ ] 11.4 效能檢查：野怪/Boss 數量、粒子數量、Remote 頻率；加入物件池
- [ ] 11.5 安全檢查：列出所有 Remote 與驗證邏輯，確認沒有任何「客戶端能直接改數值」的路徑
- [ ] 11.6 資料遷移與備份測試（舊版存檔載入新版不出錯）
- [ ] 11.7 🧑 手動：邀請朋友內測，收集回饋
- [ ] 11.8 🧑 手動：設定遊戲圖示、縮圖、說明文字，發佈並開放

---

## 15. 給 Copilot 的常用提示詞（複製使用）

**開始下一個任務：**
> 請閱讀 `TODO.md` 的「0. 給 Copilot 的工作規則」，然後找出第一個尚未完成且不是 🧑 手動的任務，列出你的實作計畫（要新增/修改哪些檔案），等我確認後再開始。

**執行指定任務：**
> 請執行 `TODO.md` 的任務 2.4。完成後把該項改成 `[x]`，並在任務下方寫上完成說明與測試方式。

**檢查現況：**
> 請檢查 `src` 內所有程式碼是否符合 `TODO.md` 第 0 節規則，列出違規之處（不要修改）。

---

## 16. 待確認問題（Copilot 遇到不明確需求時填寫）

- （目前沒有）
