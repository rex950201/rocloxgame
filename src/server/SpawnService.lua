--!strict

local ServerScriptService = game:GetService("ServerScriptService")
local Types = require(game:GetService("ReplicatedStorage").Types)
local DataService: Types.DataServiceAPI = require(ServerScriptService.DataService)

type SpawnServiceAPI = {
	TeleportToSpawn: (player: Player) -> (),
	InitializePlayer: (player: Player) -> (),
}

local SpawnService = {} :: SpawnServiceAPI

function SpawnService.TeleportToSpawn(player: Player): ()
	local data = DataService.Get(player)
	if not data or data.Faction == "" then
		return
	end

	local character = player.Character
	local spawnPart = workspace:FindFirstChild(data.Faction .. "Spawn")
	if character and spawnPart and spawnPart:IsA("BasePart") then
		character:PivotTo(spawnPart.CFrame + Vector3.new(0, 5, 0))
	end
end

function SpawnService.InitializePlayer(player: Player): ()
	player.CharacterAdded:Connect(function()
		task.wait()
		SpawnService.TeleportToSpawn(player)
	end)

	if player.Character then
		SpawnService.TeleportToSpawn(player)
	end
end

return SpawnService
