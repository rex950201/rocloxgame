--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Remotes = require(ReplicatedStorage.Remotes)
local remoteEvents = Remotes.WaitForServer()

while not player:GetAttribute("Loaded") do
	task.wait(0.2)
end

local UIHelper = require(script.Parent.UIHelper)
local FactionSelectUI = require(script.Parent.FactionSelectUI)
local CultivationHUD = require(script.Parent.CultivationHUD)
local NotifyUI = require(script.Parent.NotifyUI)

local gui = UIHelper.make("ScreenGui", {
	Name = "MainGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
}, player:WaitForChild("PlayerGui")) :: ScreenGui

NotifyUI.Init(gui, remoteEvents.Notify)
FactionSelectUI.Init(gui, player, remoteEvents.ChooseFaction)
CultivationHUD.Init(gui, player, remoteEvents.ToggleMeditate, remoteEvents.Breakthrough)
