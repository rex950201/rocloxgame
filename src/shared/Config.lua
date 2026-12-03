--!strict

-- ModuleScript
-- 放置位置：ReplicatedStorage，名稱必須叫 "Config"
-- 所有數值集中在這裡，之後調整平衡只需要改這個檔案

local Types = require(script.Parent.Types)
local RunService = game:GetService("RunService")
type GameConfig = Types.GameConfig

local Config: GameConfig

local function validate(): ()
	local previousMaxXP: number? = nil
	for index, realm in ipairs(Config.Realms) do
		assert(
			realm.SuccessRate >= 0 and realm.SuccessRate <= 1,
			`Realms[{index}].SuccessRate 必須介於 0 和 1 之間`
		)
		if previousMaxXP ~= nil then
			assert(realm.MaxXP > previousMaxXP, `Realms[{index}].MaxXP 必須大於前一個境界`)
		end
		previousMaxXP = realm.MaxXP
	end
end

Config = {
	-- 陣營（key 是程式用的 ID，value 是顯示名稱）
	Factions = {
		Cultivator = "修仙者",
		Mage = "魔法師",
	},
	-- 境界列表（MaxXP = 該境界修為上限，SuccessRate = 突破成功率）
	Realms = {
		{ Name = "練氣", MaxXP = 100, SuccessRate = 1.0 },
		{ Name = "築基", MaxXP = 500, SuccessRate = 0.8 },
		{ Name = "金丹", MaxXP = 2000, SuccessRate = 0.6 },
		{ Name = "元嬰", MaxXP = 8000, SuccessRate = 0.4 },
		{ Name = "化神", MaxXP = 30000, SuccessRate = 0.25 }, -- 最後一個境界，暫時無法再突破
	},
	-- 打坐設定
	Meditation = {
		BaseXPPerSecond = 1, -- 每秒基礎修為
		OutsideZoneMultiplier = 0.2, -- 不在靈氣區時的倍率
		DefaultZoneMultiplier = 2, -- 靈氣區沒設定 QiMultiplier 屬性時的預設倍率
		MoveTolerance = 3, -- 移動超過幾 studs 就中斷打坐
	},
	Effects = {
		MeditationColor = Color3.fromRGB(120, 255, 200),
		BreakthroughColor = Color3.fromRGB(255, 225, 140),
		ParticleHighlightColor = Color3.new(1, 1, 1),
		ParticleTexture = "rbxasset://textures/particles/sparkles_main.dds",
	},
	-- 突破失敗時損失的修為比例
	BreakthroughFailLoss = 0.2,
	RemoteCooldowns = {
		ChooseFaction = 5,
		ToggleMeditate = 1,
		Breakthrough = 1,
	},
	Validate = validate,
}

if RunService:IsStudio() then
	Config.Validate()
end

return Config
