-- Script（一般 Script，不是 LocalScript）
-- 放置位置：ServerScriptService，名稱隨意（例如 "GameServer"）
-- 所有數值判定都在伺服器端，客戶端只負責「發出請求」與「顯示」

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local DataService = require(ServerScriptService:WaitForChild("DataService"))

--------------------------------------------------------------------
-- 建立 RemoteEvent
--------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function newEvent(name)
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = remotes
	return e
end

local chooseFactionEvent = newEvent("ChooseFaction") -- client -> server
local meditateEvent = newEvent("ToggleMeditate") -- client -> server
local breakthroughEvent = newEvent("Breakthrough") -- client -> server
local notifyEvent = newEvent("Notify") -- server -> client

--------------------------------------------------------------------
-- 同步資料到玩家屬性（客戶端讀 Attribute 來更新 UI）
--------------------------------------------------------------------
local function syncAttributes(player)
	local data = DataService.Get(player)
	if not data then
		return
	end

	local realm = Config.Realms[data.Realm]
	player:SetAttribute("Faction", data.Faction)
	player:SetAttribute("Realm", data.Realm)
	player:SetAttribute("RealmName", realm.Name)
	player:SetAttribute("XP", math.floor(data.XP))
	player:SetAttribute("MaxXP", realm.MaxXP)
end

local function notify(player, text)
	notifyEvent:FireClient(player, text)
end

--------------------------------------------------------------------
-- 傳送到陣營出生點
-- 在 Workspace 放兩個 Part：名稱 "CultivatorSpawn" 與 "MageSpawn"
--------------------------------------------------------------------
local function teleportToSpawn(player)
	local data = DataService.Get(player)
	if not data or data.Faction == "" then
		return
	end

	local character = player.Character
	local spawnPart = workspace:FindFirstChild(data.Faction .. "Spawn")
	if character and spawnPart then
		character:PivotTo(spawnPart.CFrame + Vector3.new(0, 5, 0))
	end
end

--------------------------------------------------------------------
-- 打坐系統
--------------------------------------------------------------------
local meditating = {} -- [Player] = 開始打坐時的位置

local function stopMeditating(player, reason)
	if meditating[player] == nil then
		return
	end
	meditating[player] = nil
	player:SetAttribute("Meditating", false)
	if reason then
		notify(player, reason)
	end
end

-- 檢查位置是否在「靈氣區」內，回傳倍率
-- 靈氣區 = 有 "SpiritZone" 標籤的 Part，可用 QiMultiplier 屬性設定倍率
local function getQiMultiplier(position)
	local best = Config.Meditation.OutsideZoneMultiplier

	for _, zone in ipairs(CollectionService:GetTagged("SpiritZone")) do
		if zone:IsA("BasePart") then
			local rel = zone.CFrame:PointToObjectSpace(position)
			local half = zone.Size / 2
			if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then
				local m = zone:GetAttribute("QiMultiplier") or Config.Meditation.DefaultZoneMultiplier
				best = math.max(best, m)
			end
		end
	end

	return best
end

meditateEvent.OnServerEvent:Connect(function(player, on)
	local data = DataService.Get(player)
	if not data or data.Faction ~= "Cultivator" then
		return
	end

	if on == true then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end

		local maxXP = Config.Realms[data.Realm].MaxXP
		if data.XP >= maxXP then
			notify(player, "修為已達瓶頸，請嘗試突破！")
			return
		end

		meditating[player] = root.Position
		player:SetAttribute("Meditating", true)
	else
		stopMeditating(player)
	end
end)

-- 每秒結算一次打坐收益
task.spawn(function()
	while true do
		task.wait(1)

		for player, startPos in pairs(meditating) do
			local data = DataService.Get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")

			if not data or not root then
				stopMeditating(player)
			elseif (root.Position - startPos).Magnitude > Config.Meditation.MoveTolerance then
				stopMeditating(player, "你移動了，打坐中斷")
			else
				local maxXP = Config.Realms[data.Realm].MaxXP
				local gain = Config.Meditation.BaseXPPerSecond * getQiMultiplier(root.Position)
				data.XP = math.min(data.XP + gain, maxXP)
				syncAttributes(player)

				if data.XP >= maxXP then
					stopMeditating(player, "修為已達瓶頸，請嘗試突破！")
				end
			end
		end
	end
end)

--------------------------------------------------------------------
-- 突破系統
--------------------------------------------------------------------
breakthroughEvent.OnServerEvent:Connect(function(player)
	local data = DataService.Get(player)
	if not data or data.Faction ~= "Cultivator" then
		return
	end

	local realm = Config.Realms[data.Realm]

	if data.Realm >= #Config.Realms then
		notify(player, "你已達到目前的最高境界")
		return
	end
	if data.XP < realm.MaxXP then
		notify(player, "修為不足，無法突破")
		return
	end

	stopMeditating(player)

	-- TODO：之後在這裡加上材料消耗（例如築基丹）與渡劫戰鬥
	if math.random() <= realm.SuccessRate then
		data.Realm += 1
		data.XP = 0
		syncAttributes(player)
		notify(player, "突破成功！你已晉升為「" .. Config.Realms[data.Realm].Name .. "」")
		DataService.Save(player)
	else
		data.XP = math.floor(data.XP * (1 - Config.BreakthroughFailLoss))
		syncAttributes(player)
		notify(player, "突破失敗，損失了部分修為...")
	end
end)

--------------------------------------------------------------------
-- 陣營選擇
--------------------------------------------------------------------
chooseFactionEvent.OnServerEvent:Connect(function(player, factionId)
	if typeof(factionId) ~= "string" or Config.Factions[factionId] == nil then
		return
	end

	local data = DataService.Get(player)
	if not data or data.Faction ~= "" then
		return
	end -- 已經選過就不能再選

	data.Faction = factionId
	syncAttributes(player)
	teleportToSpawn(player)
	DataService.Save(player)

	notify(player, "你加入了「" .. Config.Factions[factionId] .. "」陣營")
end)

--------------------------------------------------------------------
-- 玩家進出
--------------------------------------------------------------------
local function onPlayerAdded(player)
	local data = DataService.Load(player)
	if not data then
		return
	end

	syncAttributes(player)
	player:SetAttribute("Meditating", false)
	player:SetAttribute("Loaded", true) -- 客戶端等這個再顯示 UI

	player.CharacterAdded:Connect(function()
		task.wait() -- 等角色載入完成
		teleportToSpawn(player)
	end)
	if player.Character then
		teleportToSpawn(player)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	meditating[player] = nil
	DataService.Release(player)
end)
