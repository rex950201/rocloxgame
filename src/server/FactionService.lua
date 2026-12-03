--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Types = require(ReplicatedStorage.Types)
local Remotes = require(ReplicatedStorage.Remotes)
type FactionId = Types.FactionId
type RemoteSet = Remotes.RemoteSet

local Config: Types.GameConfig = require(ReplicatedStorage.Config)
local DataService: Types.DataServiceAPI = require(ServerScriptService.DataService)
local RateLimiter: Types.RateLimiterAPI = require(ServerScriptService.RateLimiter)
local SpawnService = require(ServerScriptService.SpawnService)

type FactionServiceAPI = {
	SyncAttributes: (player: Player) -> (),
	Init: (remoteEvents: RemoteSet) -> (),
}

local FactionService = {} :: FactionServiceAPI

function FactionService.SyncAttributes(player: Player): ()
	local data = DataService.Get(player)
	if not data then
		return
	end

	local realm = Config.Realms[data.Realm]
	if not realm then
		warn("無效的境界索引：", data.Realm)
		return
	end

	player:SetAttribute("Faction", data.Faction)
	player:SetAttribute("Realm", data.Realm)
	player:SetAttribute("RealmName", realm.Name)
	player:SetAttribute("XP", math.floor(data.XP))
	player:SetAttribute("MaxXP", realm.MaxXP)
end

function FactionService.Init(remoteEvents: RemoteSet): ()
	remoteEvents.ChooseFaction.OnServerEvent:Connect(function(player: Player, factionId: unknown, ...: unknown)
		if not RateLimiter.Allow(player, "ChooseFaction") then
			return
		end
		if select("#", ...) ~= 0 then
			warn("拒絕參數數量錯誤的 ChooseFaction 請求：", player.Name)
			return
		end
		if typeof(factionId) ~= "string" or (factionId ~= "Cultivator" and factionId ~= "Mage") then
			warn("拒絕陣營 ID 無效的 ChooseFaction 請求：", player.Name)
			return
		end

		local factionIdTyped: FactionId = factionId
		local data = DataService.Get(player)
		if not data or data.Faction ~= "" then
			return
		end

		data.Faction = factionIdTyped
		FactionService.SyncAttributes(player)
		SpawnService.TeleportToSpawn(player)
		DataService.Save(player)
		remoteEvents.Notify:FireClient(player, "你加入了「" .. Config.Factions[factionIdTyped] .. "」陣營")
	end)
end

return FactionService
