--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Types = require(ReplicatedStorage.Types)
local Remotes = require(ReplicatedStorage.Remotes)
type RemoteSet = Remotes.RemoteSet

local Config: Types.GameConfig = require(ReplicatedStorage.Config)
local DataService: Types.DataServiceAPI = require(ServerScriptService.DataService)
local RateLimiter: Types.RateLimiterAPI = require(ServerScriptService.RateLimiter)
local FactionService = require(ServerScriptService.FactionService)

type CultivationServiceAPI = {
	Init: (remoteEvents: RemoteSet) -> (),
}

local CultivationService = {} :: CultivationServiceAPI
local meditating: { [Player]: Vector3 } = {}

local function stopMeditating(player: Player, notifyEvent: RemoteEvent, reason: string?): ()
	if meditating[player] == nil then
		return
	end

	meditating[player] = nil
	player:SetAttribute("Meditating", false)
	if reason then
		notifyEvent:FireClient(player, reason)
	end
end

local function getQiMultiplier(position: Vector3): number
	local best = Config.Meditation.OutsideZoneMultiplier

	for _, zone in ipairs(CollectionService:GetTagged("SpiritZone")) do
		if zone:IsA("BasePart") then
			local relativePosition = zone.CFrame:PointToObjectSpace(position)
			local halfSize = zone.Size / 2
			if
				math.abs(relativePosition.X) <= halfSize.X
				and math.abs(relativePosition.Y) <= halfSize.Y
				and math.abs(relativePosition.Z) <= halfSize.Z
			then
				local attribute = zone:GetAttribute("QiMultiplier")
				local multiplier = if typeof(attribute) == "number"
					then attribute
					else Config.Meditation.DefaultZoneMultiplier
				best = math.max(best, multiplier)
			end
		end
	end

	return best
end

function CultivationService.Init(remoteEvents: RemoteSet): ()
	remoteEvents.ToggleMeditate.OnServerEvent:Connect(function(player: Player, on: unknown, ...: unknown)
		if not RateLimiter.Allow(player, "ToggleMeditate") then
			return
		end
		if select("#", ...) ~= 0 then
			warn("拒絕參數數量錯誤的 ToggleMeditate 請求：", player.Name)
			return
		end
		if typeof(on) ~= "boolean" then
			warn("拒絕參數型別錯誤的 ToggleMeditate 請求：", player.Name)
			return
		end

		local data = DataService.Get(player)
		if not data or data.Faction ~= "Cultivator" then
			return
		end

		if on then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
				return
			end

			local realm = Config.Realms[data.Realm]
			if not realm then
				warn("無效的境界索引：", data.Realm)
				return
			end
			if data.XP >= realm.MaxXP then
				remoteEvents.Notify:FireClient(player, "修為已達瓶頸，請嘗試突破！")
				return
			end

			meditating[player] = root.Position
			player:SetAttribute("Meditating", true)
		else
			stopMeditating(player, remoteEvents.Notify)
		end
	end)

	remoteEvents.Breakthrough.OnServerEvent:Connect(function(player: Player, ...: unknown)
		if not RateLimiter.Allow(player, "Breakthrough") then
			return
		end
		if select("#", ...) ~= 0 then
			warn("拒絕參數數量錯誤的 Breakthrough 請求：", player.Name)
			return
		end

		local data = DataService.Get(player)
		if not data or data.Faction ~= "Cultivator" then
			return
		end

		local realm = Config.Realms[data.Realm]
		if not realm then
			warn("無效的境界索引：", data.Realm)
			return
		end
		if data.Realm >= #Config.Realms then
			remoteEvents.Notify:FireClient(player, "你已達到目前的最高境界")
			return
		end
		if data.XP < realm.MaxXP then
			remoteEvents.Notify:FireClient(player, "修為不足，無法突破")
			return
		end

		stopMeditating(player, remoteEvents.Notify)

		local nextRealm = Config.Realms[data.Realm + 1]
		if not nextRealm then
			warn("缺少下一個境界設定：", data.Realm + 1)
			return
		end

		if math.random() <= realm.SuccessRate then
			data.Realm += 1
			data.XP = 0
			FactionService.SyncAttributes(player)
			remoteEvents.Notify:FireClient(player, "突破成功！你已晉升為「" .. nextRealm.Name .. "」")
			DataService.Save(player)
		else
			data.XP = math.floor(data.XP * (1 - Config.BreakthroughFailLoss))
			FactionService.SyncAttributes(player)
			remoteEvents.Notify:FireClient(player, "突破失敗，損失了部分修為...")
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)

			for player, startPosition in pairs(meditating) do
				local data = DataService.Get(player)
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local realm = if data then Config.Realms[data.Realm] else nil

				if not data or not root or not root:IsA("BasePart") or not realm then
					stopMeditating(player, remoteEvents.Notify)
				elseif (root.Position - startPosition).Magnitude > Config.Meditation.MoveTolerance then
					stopMeditating(player, remoteEvents.Notify, "你移動了，打坐中斷")
				else
					local gain = Config.Meditation.BaseXPPerSecond * getQiMultiplier(root.Position)
					data.XP = math.min(data.XP + gain, realm.MaxXP)
					FactionService.SyncAttributes(player)

					if data.XP >= realm.MaxXP then
						stopMeditating(player, remoteEvents.Notify, "修為已達瓶頸，請嘗試突破！")
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		meditating[player] = nil
	end)
end

return CultivationService
