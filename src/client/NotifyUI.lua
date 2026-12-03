--!strict

local UIHelper = require(script.Parent.UIHelper)

local NotifyUI = {}

function NotifyUI.Init(gui: ScreenGui, notifyEvent: RemoteEvent): ()
	local notifyLabel = UIHelper.make("TextLabel", {
		Size = UDim2.fromOffset(500, 40),
		Position = UDim2.new(0.5, -250, 0, 80),
		BackgroundColor3 = Color3.fromRGB(20, 20, 20),
		BackgroundTransparency = 0.3,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 22,
		Font = Enum.Font.GothamMedium,
		Text = "",
		Visible = false,
	}, gui) :: TextLabel
	UIHelper.make("UICorner", { CornerRadius = UDim.new(0, 8) }, notifyLabel)

	local notifyId = 0
	notifyEvent.OnClientEvent:Connect(function(text: string)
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
end

return NotifyUI
