--!strict

-- ModuleScript
-- 放置位置：ServerScriptService，名稱必須叫 "DataService"
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Types = require(ReplicatedStorage.Types)
local Config: Types.GameConfig = require(ReplicatedStorage.Config)
local ProfileStoreModule = require(ServerScriptService.ServerPackages.profilestore)

type PlayerData = Types.PlayerData
type DataServiceAPI = Types.DataServiceAPI
type Profile<T> = ProfileStoreModule.Profile<T>

local CURRENT_DATA_VERSION = 1
local LEGACY_STORE = DataStoreService:GetDataStore("PlayerData_v1")
local PROFILE_TEMPLATE: PlayerData = {
	Faction = "", -- 空字串代表還沒選陣營
	Realm = 1, -- 境界索引（對應 Config.Realms）
	XP = 0, -- 目前修為
	Version = 0,
}
local PROFILE_STORE = ProfileStoreModule.New("PlayerDataProfiles_v1", PROFILE_TEMPLATE)

local DataService = {} :: DataServiceAPI
local cache: { [Player]: PlayerData } = {}
local activeProfiles: { [Player]: Profile<PlayerData> } = {}

type StartSessionAsync = (typeof(PROFILE_STORE), string, { Cancel: () -> boolean }) -> Profile<PlayerData>?

local function keyOf(player: Player): string
	return "Player_" .. player.UserId
end

local function startProfileSession(player: Player): Profile<PlayerData>?
	-- ProfileStore 1.0.3 supports Cancel at runtime, but omits it from its exported parameter type.
	local startSessionAsync = PROFILE_STORE.StartSessionAsync :: StartSessionAsync
	return startSessionAsync(PROFILE_STORE, keyOf(player), {
		Cancel = function(): boolean
			return player.Parent ~= Players
		end,
	})
end

local function normalizeData(rawData: unknown): PlayerData
	local data: PlayerData = {
		Faction = PROFILE_TEMPLATE.Faction,
		Realm = PROFILE_TEMPLATE.Realm,
		XP = PROFILE_TEMPLATE.XP,
		Version = CURRENT_DATA_VERSION,
	}

	if typeof(rawData) ~= "table" then
		return data
	end

	local storedValues = rawData :: { [string]: unknown }
	for key, value in storedValues do
		data[key] = value
	end

	local faction: unknown = data.Faction
	if faction ~= "" and faction ~= "Cultivator" and faction ~= "Mage" then
		data.Faction = PROFILE_TEMPLATE.Faction
	end

	local realm: unknown = data.Realm
	if typeof(realm) ~= "number" or realm % 1 ~= 0 or realm < 1 or realm > #Config.Realms then
		data.Realm = PROFILE_TEMPLATE.Realm
	end

	local xp: unknown = data.XP
	if typeof(xp) ~= "number" then
		data.XP = PROFILE_TEMPLATE.XP
	end

	return data
end

local function migrateVersionZero(player: Player, profile: Profile<PlayerData>): (boolean, string?)
	local ok, legacyData = pcall(function(): unknown
		return LEGACY_STORE:GetAsync(keyOf(player))
	end)

	if not ok then
		return false, "讀取舊版資料失敗：" .. tostring(legacyData)
	end
	if not profile:IsActive() then
		return false, "讀取舊版資料時 session 已結束"
	end

	if legacyData ~= nil then
		local data = normalizeData(legacyData)
		for key, value in data do
			if key ~= "Version" then
				profile.Data[key] = value
			end
		end
	end

	profile.Data.Version = CURRENT_DATA_VERSION
	return true, nil
end

local function migrateProfile(player: Player, profile: Profile<PlayerData>): (boolean, string?)
	local version: unknown = profile.Data.Version
	if version == nil then
		version = 0
	end
	if typeof(version) ~= "number" or version % 1 ~= 0 or version < 0 then
		return false, "存檔版本欄位無效"
	end
	if version > CURRENT_DATA_VERSION then
		return false, "存檔版本較新，請更新遊戲伺服器"
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	version = profile.Data.Version

	while version < CURRENT_DATA_VERSION do
		if version == 0 then
			local ok, err = migrateVersionZero(player, profile)
			if not ok then
				return false, err
			end
		else
			return false, "找不到存檔版本 " .. tostring(version) .. " 的遷移函式"
		end
		version = profile.Data.Version
	end

	return true, nil
end

local function clearProfile(player: Player, profile: Profile<PlayerData>): ()
	if activeProfiles[player] ~= profile then
		return
	end

	activeProfiles[player] = nil
	cache[player] = nil
	if player.Parent == Players then
		player:Kick("資料連線已中斷，請重新加入遊戲")
	end
end

function DataService.Load(player: Player): PlayerData?
	local existingData = cache[player]
	if existingData then
		return existingData
	end

	local ok, profile = pcall(function()
		return startProfileSession(player)
	end)
	if not ok then
		warn("載入玩家資料失敗：", player.Name, profile)
		if player.Parent == Players then
			player:Kick("資料載入失敗，請重新加入遊戲")
		end
		return nil
	end
	if not profile then
		if player.Parent ~= Players then
			return nil
		end
		warn("無法取得玩家資料 session：", player.Name)
		if player.Parent == Players then
			player:Kick("資料載入失敗，請重新加入遊戲")
		end
		return nil
	end

	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end

	activeProfiles[player] = profile
	profile.OnSessionEnd:Connect(function()
		clearProfile(player, profile)
	end)

	if not profile:IsActive() then
		return nil
	end

	local migrated, migrationError = migrateProfile(player, profile)
	if not profile:IsActive() then
		return nil
	end
	if not migrated then
		warn("玩家資料遷移失敗：", player.Name, migrationError)
		DataService.Release(player)
		if player.Parent == Players then
			player:Kick("資料遷移失敗，請聯絡遊戲管理員")
		end
		return nil
	end

	local data = normalizeData(profile.Data)
	for key, value in data do
		profile.Data[key] = value
	end
	cache[player] = profile.Data
	return cache[player]
end

function DataService.Get(player: Player): PlayerData?
	return cache[player]
end

function DataService.Save(player: Player): ()
	local profile = activeProfiles[player]
	if not profile or not profile:IsActive() then
		return
	end

	local ok, err = pcall(function()
		profile:Save()
	end)
	if not ok then
		warn("儲存資料失敗：", player.Name, err)
	end
end

function DataService.Release(player: Player): ()
	local profile = activeProfiles[player]
	if not profile then
		cache[player] = nil
		return
	end

	activeProfiles[player] = nil
	cache[player] = nil
	if profile:IsActive() then
		profile:EndSession()
	end
end

task.spawn(function()
	while true do
		task.wait(60)
		for player in activeProfiles do
			DataService.Save(player)
		end
	end
end)

game:BindToClose(function()
	for player in activeProfiles do
		DataService.Release(player)
	end
end)

return DataService
