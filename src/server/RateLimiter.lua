--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Types)
type ClientRemoteName = Types.ClientRemoteName
type RateLimiterAPI = Types.RateLimiterAPI

local Config: Types.GameConfig = require(ReplicatedStorage.Config)
local lastRequestAt: { [Player]: { [ClientRemoteName]: number } } = {}

local RateLimiter = {} :: RateLimiterAPI

function RateLimiter.Allow(player: Player, remoteName: ClientRemoteName): boolean
	local cooldown = Config.RemoteCooldowns[remoteName]
	local now = os.clock()
	local playerRequests = lastRequestAt[player]

	if not playerRequests then
		playerRequests = {}
		lastRequestAt[player] = playerRequests
	end

	local previousRequestAt = playerRequests[remoteName]
	if previousRequestAt and now - previousRequestAt < cooldown then
		return false
	end

	playerRequests[remoteName] = now
	return true
end

function RateLimiter.Forget(player: Player): ()
	lastRequestAt[player] = nil
end

return RateLimiter
