--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type RemoteSet = {
	ChooseFaction: RemoteEvent,
	ToggleMeditate: RemoteEvent,
	Breakthrough: RemoteEvent,
	Notify: RemoteEvent,
}

type RemotesAPI = {
	CreateServer: () -> RemoteSet,
	WaitForServer: () -> RemoteSet,
}

local FOLDER_NAME = "RemoteEvents"

local function getOrCreateFolder(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing then
		if not existing:IsA("Folder") then
			error(`ReplicatedStorage.{FOLDER_NAME} must be a Folder`)
		end
		return existing
	end

	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = ReplicatedStorage
	return folder
end

local function waitForFolder(): Folder
	local instance = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	if not instance:IsA("Folder") then
		error(`ReplicatedStorage.{FOLDER_NAME} must be a Folder`)
	end
	return instance
end

local function getOrCreateRemote(folder: Folder, name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing then
		if not existing:IsA("RemoteEvent") then
			error(`ReplicatedStorage.{FOLDER_NAME}.{name} must be a RemoteEvent`)
		end
		return existing
	end

	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local function waitForRemote(folder: Folder, name: string): RemoteEvent
	local instance = folder:WaitForChild(name)
	if not instance:IsA("RemoteEvent") then
		error(`ReplicatedStorage.{FOLDER_NAME}.{name} must be a RemoteEvent`)
	end
	return instance
end

local function createServer(): RemoteSet
	local folder = getOrCreateFolder()
	return {
		ChooseFaction = getOrCreateRemote(folder, "ChooseFaction"),
		ToggleMeditate = getOrCreateRemote(folder, "ToggleMeditate"),
		Breakthrough = getOrCreateRemote(folder, "Breakthrough"),
		Notify = getOrCreateRemote(folder, "Notify"),
	}
end

local function waitForServer(): RemoteSet
	local folder = waitForFolder()
	return {
		ChooseFaction = waitForRemote(folder, "ChooseFaction"),
		ToggleMeditate = waitForRemote(folder, "ToggleMeditate"),
		Breakthrough = waitForRemote(folder, "Breakthrough"),
		Notify = waitForRemote(folder, "Notify"),
	}
end

local Remotes: RemotesAPI = {
	CreateServer = createServer,
	WaitForServer = waitForServer,
}

return Remotes
