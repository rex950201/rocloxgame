--!strict

-- Script（一般 Script，不是 LocalScript）
-- 僅負責載入服務、初始化 RemoteEvent 與玩家生命週期。

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Types = require(ReplicatedStorage.Types)
local DataService: Types.DataServiceAPI = require(ServerScriptService.DataService)
local RateLimiter: Types.RateLimiterAPI = require(ServerScriptService.RateLimiter)
local FactionService = require(ServerScriptService.FactionService)
local CultivationService = require(ServerScriptService.CultivationService)
local SpawnService = require(ServerScriptService.SpawnService)
local Remotes = require(ReplicatedStorage.Remotes)

local function onPlayerAdded(player: Player): ()
	local data = DataService.Load(player)
	if not data then
		return
	end

	FactionService.SyncAttributes(player)
	player:SetAttribute("Meditating", false)
	player:SetAttribute("Loaded", true)
	SpawnService.InitializePlayer(player)
end

local function initialize(): ()
	local remoteEvents = Remotes.CreateServer()
	FactionService.Init(remoteEvents)
	CultivationService.Init(remoteEvents)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		RateLimiter.Forget(player)
		DataService.Release(player)
	end)
end

initialize()
