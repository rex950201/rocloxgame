--!strict

local TweenService = game:GetService("TweenService")

local UIHelper = require(script.Parent.UIHelper)

local CultivationHUD = {}

function CultivationHUD.Init(
	gui: ScreenGui,
	player: Player,
	meditateEvent: RemoteEvent,
	breakthroughEvent: RemoteEvent
): ()
	local hud = UIHelper.make("Frame", {
		Size = UDim2.fromOffset(420, 130),
		Position = UDim2.new(0.5, -210, 1, -160),
		BackgroundColor3 = Color3.fromRGB(20, 25, 25),
		BackgroundTransparency = 0.2,
		Visible = false,
	}, gui) :: Frame
	UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 10) }, hud)

	local realmLabel = UIHelper.make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 6),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(255, 230, 150),
		TextSize = 24,
		Font = Enum.Font.GothamBold,
		Text = "",
	}, hud) :: TextLabel

	local barBg = UIHelper.make("Frame", {
		Size = UDim2.new(1, -40, 0, 22),
		Position = UDim2.fromOffset(20, 42),
		BackgroundColor3 = Color3.fromRGB(50, 50, 50),
	}, hud) :: Frame
	UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 6) }, barBg)

	local barFill = UIHelper.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(90, 220, 170),
	}, barBg) :: Frame
	UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 6) }, barFill)

	local xpLabel = UIHelper.make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 16,
		Font = Enum.Font.GothamMedium,
		Text = "",
		ZIndex = 2,
	}, barBg) :: TextLabel

	local meditateBtn = UIHelper.make("TextButton", {
		Size = UDim2.fromOffset(180, 40),
		Position = UDim2.fromOffset(20, 76),
		BackgroundColor3 = Color3.fromRGB(70, 130, 180),
		Text = "打坐",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 20,
		Font = Enum.Font.GothamBold,
	}, hud) :: TextButton
	UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 8) }, meditateBtn)

	local breakBtn = UIHelper.make("TextButton", {
		Size = UDim2.fromOffset(180, 40),
		Position = UDim2.fromOffset(220, 76),
		BackgroundColor3 = Color3.fromRGB(200, 120, 60),
		Text = "突破",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 20,
		Font = Enum.Font.GothamBold,
	}, hud) :: TextButton
	UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 8) }, breakBtn)

	meditateBtn.MouseButton1Click:Connect(function()
		local isOn = player:GetAttribute("Meditating") == true
		meditateEvent:FireServer(not isOn)
	end)

	breakBtn.MouseButton1Click:Connect(function()
		breakthroughEvent:FireServer()
	end)

	local function refresh(): ()
		local faction = player:GetAttribute("Faction")
		hud.Visible = faction == "Cultivator"

		if faction == "Cultivator" then
			local xpAttribute = player:GetAttribute("XP")
			local maxXPAttribute = player:GetAttribute("MaxXP")
			local xp = if typeof(xpAttribute) == "number" then xpAttribute else 0
			local maxXP = if typeof(maxXPAttribute) == "number" then maxXPAttribute else 1
			local ratio = math.clamp(xp / maxXP, 0, 1)

			local realmName = player:GetAttribute("RealmName")
			realmLabel.Text = "境界：" .. (if typeof(realmName) == "string" then realmName else "")
			xpLabel.Text = string.format("%d / %d", xp, maxXP)
			TweenService:Create(barFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(ratio, 1) }):Play()

			meditateBtn.Text = (player:GetAttribute("Meditating") == true) and "停止打坐" or "打坐"
			breakBtn.Visible = true
		end
	end

	for _, attribute in ipairs({ "Faction", "Realm", "RealmName", "XP", "MaxXP", "Meditating" }) do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()
end

return CultivationHUD
