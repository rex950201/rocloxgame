-- LocalScript
-- 放置位置：StarterPlayer > StarterPlayerScripts
-- 不需要修改伺服器：監聽玩家 Attribute（Meditating / Realm）來觸發特效

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer

--------------------------------------------------------------------
-- 設定區
--------------------------------------------------------------------
-- 打坐動畫：在 Animation Editor 做好並發佈後，把 ID 填在這裡
-- 例如 "rbxassetid://123456789"。留空代表不播放動畫。
-- 注意：動畫必須由「你自己或你的群組」發佈，遊戲才能使用。
local MEDITATE_ANIMATION_ID = ""

local QI_COLOR = Color3.fromRGB(120, 255, 200) -- 靈氣顏色
local BREAKTHROUGH_COLOR = Color3.fromRGB(255, 225, 140) -- 突破顏色
local PARTICLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds" -- Roblox 內建貼圖

--------------------------------------------------------------------
-- 小工具
--------------------------------------------------------------------
local function getRoot(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function tween(obj, time, props, style)
	local t =
		TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

--------------------------------------------------------------------
-- 打坐特效
--------------------------------------------------------------------
local meditateEffects = {} -- [Player] = { attachment, light }

local function startMeditateEffect(player)
	if meditateEffects[player] then
		return
	end
	local root = getRoot(player)
	if not root then
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "MeditateFX"
	attachment.Position = Vector3.new(0, -1, 0)
	attachment.Parent = root

	-- 靈氣由外往內匯聚
	local qi = Instance.new("ParticleEmitter")
	qi.Texture = PARTICLE_TEXTURE
	qi.Color = ColorSequence.new(QI_COLOR)
	qi.LightEmission = 1
	qi.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.5, 0.6),
		NumberSequenceKeypoint.new(1, 0),
	})
	qi.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	qi.Lifetime = NumberRange.new(1.2, 1.8)
	qi.Rate = 25
	qi.Speed = NumberRange.new(4, 6)
	qi.Shape = Enum.ParticleEmitterShape.Sphere
	qi.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	qi.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	qi.Size = qi.Size
	qi.Parent = attachment

	-- 向上飄的細小光點
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = PARTICLE_TEXTURE
	motes.Color = ColorSequence.new(Color3.new(1, 1, 1), QI_COLOR)
	motes.LightEmission = 1
	motes.Size = NumberSequence.new(0.25, 0)
	motes.Transparency = NumberSequence.new(0.2, 1)
	motes.Lifetime = NumberRange.new(1.5, 2.5)
	motes.Rate = 8
	motes.Speed = NumberRange.new(1, 2)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Acceleration = Vector3.new(0, 2, 0)
	motes.Parent = attachment

	-- 柔和發光
	local light = Instance.new("PointLight")
	light.Color = QI_COLOR
	light.Range = 14
	light.Brightness = 0
	light.Parent = root
	tween(light, 1, { Brightness = 1.5 })

	meditateEffects[player] = { attachment = attachment, light = light, qi = qi, motes = motes }
end

local function stopMeditateEffect(player)
	local fx = meditateEffects[player]
	if not fx then
		return
	end
	meditateEffects[player] = nil

	-- 停止發射，讓現有粒子自然消散後再清除
	fx.qi.Enabled = false
	fx.motes.Enabled = false
	tween(fx.light, 0.8, { Brightness = 0 })
	Debris:AddItem(fx.attachment, 3)
	Debris:AddItem(fx.light, 1)
end

-- 打坐動畫（只有本機玩家播放自己的，Roblox 會自動同步給其他人）
local meditateTrack = nil
local function setMeditateAnimation(on)
	if MEDITATE_ANIMATION_ID == "" then
		return
	end

	if on then
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return
		end

		local anim = Instance.new("Animation")
		anim.AnimationId = MEDITATE_ANIMATION_ID
		meditateTrack = animator:LoadAnimation(anim)
		meditateTrack.Looped = true
		meditateTrack.Priority = Enum.AnimationPriority.Action
		meditateTrack:Play(0.3)
	elseif meditateTrack then
		meditateTrack:Stop(0.3)
		meditateTrack = nil
	end
end

--------------------------------------------------------------------
-- 突破成功特效
--------------------------------------------------------------------
local function screenFlash()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.4
	cc.Parent = Lighting
	local t = tween(cc, 1.2, { Brightness = 0 })
	t.Completed:Connect(function()
		cc:Destroy()
	end)
end

local function playBreakthroughEffect(player)
	local root = getRoot(player)
	if not root then
		return
	end

	local basePos = root.Position - Vector3.new(0, 2.8, 0) -- 大約是腳底位置

	-- 1) 擴散光環（貼地圓盤）
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = BREAKTHROUGH_COLOR
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(basePos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = 0.2
	ring.Parent = workspace
	tween(ring, 1.2, { Size = Vector3.new(0.3, 40, 40), Transparency = 1 })
	Debris:AddItem(ring, 1.5)

	-- 2) 光柱沖天
	local pillar = Instance.new("Part")
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Material = Enum.Material.Neon
	pillar.Color = BREAKTHROUGH_COLOR
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CastShadow = false
	pillar.Size = Vector3.new(120, 6, 6)
	pillar.CFrame = CFrame.new(basePos + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Transparency = 0.3
	pillar.Parent = workspace
	tween(pillar, 1.6, { Size = Vector3.new(120, 0.5, 0.5), Transparency = 1 })
	Debris:AddItem(pillar, 1.8)

	-- 3) 爆開的光點
	local burstPart = Instance.new("Part")
	burstPart.Anchored = true
	burstPart.CanCollide = false
	burstPart.CanQuery = false
	burstPart.Transparency = 1
	burstPart.Size = Vector3.one
	burstPart.Position = root.Position
	burstPart.Parent = workspace

	local burst = Instance.new("ParticleEmitter")
	burst.Texture = PARTICLE_TEXTURE
	burst.Color = ColorSequence.new(Color3.new(1, 1, 1), BREAKTHROUGH_COLOR)
	burst.LightEmission = 1
	burst.Size = NumberSequence.new(1, 0)
	burst.Transparency = NumberSequence.new(0, 1)
	burst.Lifetime = NumberRange.new(1, 2)
	burst.Speed = NumberRange.new(15, 30)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Drag = 3
	burst.Rate = 0
	burst.Parent = burstPart
	burst:Emit(80)
	Debris:AddItem(burstPart, 3)

	-- 4) 瞬間強光
	local flash = Instance.new("PointLight")
	flash.Color = BREAKTHROUGH_COLOR
	flash.Range = 30
	flash.Brightness = 6
	flash.Parent = root
	tween(flash, 1.2, { Brightness = 0 })
	Debris:AddItem(flash, 1.3)

	-- 只有自己的畫面會閃
	if player == localPlayer then
		screenFlash()
	end
end

--------------------------------------------------------------------
-- 綁定每位玩家
--------------------------------------------------------------------
local lastRealm = {} -- [Player] = 上一次的境界

local function bindPlayer(player)
	lastRealm[player] = player:GetAttribute("Realm")

	player:GetAttributeChangedSignal("Meditating"):Connect(function()
		local on = player:GetAttribute("Meditating") == true
		if on then
			startMeditateEffect(player)
		else
			stopMeditateEffect(player)
		end
		if player == localPlayer then
			setMeditateAnimation(on)
		end
	end)

	player:GetAttributeChangedSignal("Realm"):Connect(function()
		local newRealm = player:GetAttribute("Realm")
		local old = lastRealm[player]
		lastRealm[player] = newRealm
		-- 只有「境界變高」才播放（第一次載入資料不會觸發）
		if old and newRealm and newRealm > old then
			playBreakthroughEffect(player)
		end
	end)

	-- 角色重生時清掉舊特效狀態
	player.CharacterRemoving:Connect(function()
		meditateEffects[player] = nil
		if player == localPlayer then
			meditateTrack = nil
		end
	end)
end

for _, p in ipairs(Players:GetPlayers()) do
	bindPlayer(p)
end
Players.PlayerAdded:Connect(bindPlayer)

Players.PlayerRemoving:Connect(function(p)
	meditateEffects[p] = nil
	lastRealm[p] = nil
end)
