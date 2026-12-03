-- ModuleScript
-- 放置位置：ReplicatedStorage，名稱必須叫 "Config"
-- 所有數值集中在這裡，之後調整平衡只需要改這個檔案

local Config = {}

-- 陣營（key 是程式用的 ID，value 是顯示名稱）
Config.Factions = {
	Cultivator = "修仙者",
	Mage = "魔法師",
}

-- 境界列表（MaxXP = 該境界修為上限，SuccessRate = 突破成功率）
Config.Realms = {
	{ Name = "練氣", MaxXP = 100, SuccessRate = 1.0 },
	{ Name = "築基", MaxXP = 500, SuccessRate = 0.8 },
	{ Name = "金丹", MaxXP = 2000, SuccessRate = 0.6 },
	{ Name = "元嬰", MaxXP = 8000, SuccessRate = 0.4 },
	{ Name = "化神", MaxXP = 30000, SuccessRate = 0.25 }, -- 最後一個境界，暫時無法再突破
}

-- 打坐設定
Config.Meditation = {
	BaseXPPerSecond = 1, -- 每秒基礎修為
	OutsideZoneMultiplier = 0.2, -- 不在靈氣區時的倍率
	DefaultZoneMultiplier = 2, -- 靈氣區沒設定 QiMultiplier 屬性時的預設倍率
	MoveTolerance = 3, -- 移動超過幾 studs 就中斷打坐
}

-- 突破失敗時損失的修為比例
Config.BreakthroughFailLoss = 0.2

return Config
