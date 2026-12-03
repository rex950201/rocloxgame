-- ModuleScript
-- 放置位置：ServerScriptService，名稱必須叫 "DataService"
-- 簡易版 DataStore。正式上線前建議換成 ProfileService / ProfileStore（可防止資料覆蓋與複製）

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local store = DataStoreService:GetDataStore("PlayerData_v1")

local DEFAULT_DATA = {
	Faction = "", -- 空字串代表還沒選陣營
	Realm = 1, -- 境界索引（對應 Config.Realms）
	XP = 0, -- 目前修為
}

local DataService = {}
local cache = {} -- [Player] = data

local function keyOf(player)
	return "Player_" .. player.UserId
end

function DataService.Load(player)
	local ok, data = pcall(function()
		return store:GetAsync(keyOf(player))
	end)

	if not ok then
		warn("讀取資料失敗：", player.Name, data)
		-- 讀取失敗時不要給預設資料，否則會覆蓋掉玩家的舊存檔
		player:Kick("資料讀取失敗，請重新加入遊戲")
		return nil
	end

	data = data or {}
	for k, v in pairs(DEFAULT_DATA) do
		if data[k] == nil then
			data[k] = v
		end
	end

	cache[player] = data
	return data
end

function DataService.Get(player)
	return cache[player]
end

function DataService.Save(player)
	local data = cache[player]
	if not data then
		return
	end

	local ok, err = pcall(function()
		store:SetAsync(keyOf(player), data)
	end)
	if not ok then
		warn("儲存資料失敗：", player.Name, err)
	end
end

function DataService.Release(player)
	DataService.Save(player)
	cache[player] = nil
end

-- 每 60 秒自動存檔
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			DataService.Save(player)
		end
	end
end)

-- 伺服器關閉時存檔
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		DataService.Save(player)
	end
end)

return DataService
