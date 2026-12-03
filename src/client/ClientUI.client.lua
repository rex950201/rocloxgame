-- LocalScript
-- 放置位置：StarterPlayer > StarterPlayerScripts
-- 用程式碼直接建立 UI，不需要在 Studio 手動拉介面（之後可以換成你自己設計的美術）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local chooseFactionEvent = remotes:WaitForChild("ChooseFaction")
local meditateEvent = remotes:WaitForChild("ToggleMeditate")
local breakthroughEvent = remotes:WaitForChild("Breakthrough")
local notifyEvent = remotes:WaitForChild("Notify")

-- 等伺服器載入完資料
while not player:GetAttribute("Loaded") do
	task.wait(0.2)
end

--------------------------------------------------------------------
-- 小工具
--------------------------------------------------------------------
local function make(className, props, parent)
	local obj = Instance.new(className)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local gui = make("ScreenGui", {
	Name = "MainGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
}, player:WaitForChild("PlayerGui"))

--------------------------------------------------------------------
-- 通知文字
--------------------------------------------------------------------
local notifyLabel = make("TextLabel", {
	Size = UDim2.fromOffset(500, 40),
	Position = UDim2.new(0.5, -250, 0, 80),
	BackgroundColor3 = Color3.fromRGB(20, 20, 20),
	BackgroundTransparency = 0.3,
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 22,
	Font = Enum.Font.GothamMedium,
	Text = "",
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, notifyLabel)

local notifyId = 0
notifyEvent.OnClientEvent:Connect(function(text)
	notifyId += 1
	local myId = notifyId
	notifyLabel.Text = text
	notifyLabel.Visible = true
	task.delay(3, function()
		if myId == notifyId then
			notifyLabel.Visible = false
		end
	end)
end)

--------------------------------------------------------------------
-- 陣營選擇畫面
--------------------------------------------------------------------
local factionFrame = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 10, 15),
	BackgroundTransparency = 0.15,
	Visible = false,
}, gui)

make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 80),
	Position = UDim2.fromScale(0, 0.12),
	BackgroundTransparency = 1,
	Text = "選擇你的道路（選擇後無法更改）",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 36,
	Font = Enum.Font.GothamBold,
}, factionFrame)

local function makeFactionButton(factionId, desc, color, xScale)
	local btn = make("TextButton", {
		Size = UDim2.fromOffset(300, 260),
		Position = UDim2.new(xScale, -150, 0.5, -130),
		BackgroundColor3 = color,
		Text = Config.Factions[factionId] .. "\n\n" .. desc,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 24,
		TextWrapped = true,
		Font = Enum.Font.GothamBold,
	}, factionFrame)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, btn)

	btn.MouseButton1Click:Connect(function()
		chooseFactionEvent:FireServer(factionId)
	end)
end

makeFactionButton("Cultivator", "打坐修練\n突破境界", Color3.fromRGB(60, 140, 110), 0.35)
makeFactionButton("Mage", "魔法熟練\n魔力儲量", Color3.fromRGB(110, 70, 170), 0.65)

--------------------------------------------------------------------
-- 修練 HUD（只有修仙者看得到）
--------------------------------------------------------------------
local hud = make("Frame", {
	Size = UDim2.fromOffset(420, 130),
	Position = UDim2.new(0.5, -210, 1, -160),
	BackgroundColor3 = Color3.fromRGB(20, 25, 25),
	BackgroundTransparency = 0.2,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, hud)

local realmLabel = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 30),
	Position = UDim2.fromOffset(0, 6),
	BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(255, 230, 150),
	TextSize = 24,
	Font = Enum.Font.GothamBold,
	Text = "",
}, hud)

local barBg = make("Frame", {
	Size = UDim2.new(1, -40, 0, 22),
	Position = UDim2.fromOffset(20, 42),
	BackgroundColor3 = Color3.fromRGB(50, 50, 50),
}, hud)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, barBg)

local barFill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Color3.fromRGB(90, 220, 170),
}, barBg)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, barFill)

local xpLabel = make("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 16,
	Font = Enum.Font.GothamMedium,
	Text = "",
	ZIndex = 2,
}, barBg)

local meditateBtn = make("TextButton", {
	Size = UDim2.fromOffset(180, 40),
	Position = UDim2.fromOffset(20, 76),
	BackgroundColor3 = Color3.fromRGB(70, 130, 180),
	Text = "打坐",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 20,
	Font = Enum.Font.GothamBold,
}, hud)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, meditateBtn)

local breakBtn = make("TextButton", {
	Size = UDim2.fromOffset(180, 40),
	Position = UDim2.fromOffset(220, 76),
	BackgroundColor3 = Color3.fromRGB(200, 120, 60),
	Text = "突破",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 20,
	Font = Enum.Font.GothamBold,
}, hud)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, breakBtn)

meditateBtn.MouseButton1Click:Connect(function()
	local isOn = player:GetAttribute("Meditating") == true
	meditateEvent:FireServer(not isOn)
end)

breakBtn.MouseButton1Click:Connect(function()
	breakthroughEvent:FireServer()
end)

--------------------------------------------------------------------
-- 依照屬性更新 UI
--------------------------------------------------------------------
local function refresh()
	local faction = player:GetAttribute("Faction")

	factionFrame.Visible = (faction == "")
	hud.Visible = (faction == "Cultivator")

	if faction == "Cultivator" then
		local xp = player:GetAttribute("XP") or 0
		local maxXP = player:GetAttribute("MaxXP") or 1
		local ratio = math.clamp(xp / maxXP, 0, 1)

		realmLabel.Text = "境界：" .. (player:GetAttribute("RealmName") or "")
		xpLabel.Text = string.format("%d / %d", xp, maxXP)
		TweenService:Create(barFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(ratio, 1) }):Play()

		meditateBtn.Text = (player:GetAttribute("Meditating") == true) and "停止打坐" or "打坐"
		breakBtn.Visible = true
	end
end

for _, attr in ipairs({ "Faction", "Realm", "RealmName", "XP", "MaxXP", "Meditating" }) do
	player:GetAttributeChangedSignal(attr):Connect(refresh)
end
refresh()
