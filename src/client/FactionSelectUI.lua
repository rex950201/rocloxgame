--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Types)
type FactionId = Types.FactionId
local Config: Types.GameConfig = require(ReplicatedStorage.Config)
local UIHelper = require(script.Parent.UIHelper)

local FactionSelectUI = {}

function FactionSelectUI.Init(gui: ScreenGui, player: Player, chooseFactionEvent: RemoteEvent): ()
	local factionFrame = UIHelper.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(10, 10, 15),
		BackgroundTransparency = 0.15,
		Visible = false,
	}, gui) :: Frame

	UIHelper.make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 80),
		Position = UDim2.fromScale(0, 0.12),
		BackgroundTransparency = 1,
		Text = "選擇你的道路（選擇後無法更改）",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 36,
		Font = Enum.Font.GothamBold,
	}, factionFrame)

	local function makeFactionButton(factionId: FactionId, desc: string, color: Color3, xScale: number): ()
		local button = UIHelper.make("TextButton", {
			Size = UDim2.fromOffset(300, 260),
			Position = UDim2.new(xScale, -150, 0.5, -130),
			BackgroundColor3 = color,
			Text = Config.Factions[factionId] .. "\n\n" .. desc,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 24,
			TextWrapped = true,
			Font = Enum.Font.GothamBold,
		}, factionFrame) :: TextButton
		UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 12) }, button)

		button.MouseButton1Click:Connect(function()
			chooseFactionEvent:FireServer(factionId)
		end)
	end

	makeFactionButton("Cultivator", "打坐修練\n突破境界", Color3.fromRGB(60, 140, 110), 0.35)
	makeFactionButton("Mage", "魔法熟練\n魔力儲量", Color3.fromRGB(110, 70, 170), 0.65)

	local function refresh(): ()
		factionFrame.Visible = player:GetAttribute("Faction") == ""
	end

	player:GetAttributeChangedSignal("Faction"):Connect(refresh)
	refresh()
end

return FactionSelectUI
