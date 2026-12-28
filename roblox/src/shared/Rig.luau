-- Helpers for hero and enemy models. The models themselves are real Roblox avatars
-- dressed in catalog items (server/Catalog.luau + shared/HeroLooks.luau).
local Config = require(script.Parent.Config)
local Props = require(script.Parent.Props)

local Rig = {}

-- Roblox's standard R15 idle and walk, used when an animation pack can't be loaded
Rig.DEFAULT_IDLE = "rbxassetid://507766388"
Rig.DEFAULT_WALK = "rbxassetid://507777826"

local GOLD = Color3.fromRGB(232, 185, 60)

function Rig.hex(s: any, fallback: Color3?): Color3
	if typeof(s) == "Color3" then return s end
	if type(s) == "string" and s:sub(1, 1) == "#" and #s >= 7 then
		local ok, c = pcall(Color3.fromHex, s:sub(1, 7))
		if ok then return c end
	end
	if s == "gold" then return GOLD end
	return fallback or Color3.fromRGB(128, 128, 128)
end

-- how far the model's root sits above the ground
function Rig.lift(model: Model): number
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	return (hum and hum.HipHeight or 2) + (root and root.Size.Y / 2 or 1)
end

local function tidy(model: Model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = p.Name == "HumanoidRootPart" or p.Parent == model
			p.Massless = true
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
		root.Transparency = 1
		model.PrimaryPart = root
	end
	model:SetAttribute("Lift", Rig.lift(model))
end

-- glowing ring under a hero in its rarity colour; sparkles for Mythic and up
function Rig.finishHero(model: Model, hero: any)
	tidy(model)
	local root = model.PrimaryPart
	if not root then return end
	local rar = Config.Rarities[hero.rarity] or Config.Rarities[1]
	local lift = Rig.lift(model)
	local ring = Instance.new("Part")
	ring.Name = "RarityRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.12, 4.4, 4.4)
	ring.Material = Enum.Material.Neon
	ring.Color = rar.color
	ring.Transparency = 0.45
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.Massless = true
	ring.CastShadow = false
	ring.CFrame = root.CFrame * CFrame.new(0, -lift + 0.08, 0) * CFrame.Angles(0, 0, math.rad(90))
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = ring
	w.Parent = ring
	ring.Parent = model
	if hero.rarity >= 4 then
		local glow = Instance.new("PointLight")
		glow.Color = rar.color
		glow.Range = 8
		glow.Brightness = 1.2
		glow.Parent = ring
	end
	if hero.rarity >= 5 then
		local torso = model:FindFirstChild("UpperTorso")
		if torso then
			local e = Instance.new("ParticleEmitter")
			e.Name = "Aura"
			e.Color = ColorSequence.new(rar.color)
			e.LightEmission = 1
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(0.8, 1.4)
			e.Speed = NumberRange.new(0.6, 1.6)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Rate = hero.rarity >= 6 and 18 or 9
			e.Parent = torso
		end
	end
	Props.add(model, hero)
	model:SetAttribute("HeroId", hero.id)
end

-- evolved heroes glow gold with rising sparks
function Rig.evolveGlow(model: Model, hero: any)
	local torso = model:FindFirstChild("UpperTorso") or model.PrimaryPart
	if not torso or torso:FindFirstChild("EvoAura") then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = "EvoAura"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 214, 10), Rig.hex(hero.look and hero.look.accent, Color3.fromRGB(255, 120, 40)))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(2, 4)
	e.Acceleration = Vector3.new(0, 4, 0)
	e.SpreadAngle = Vector2.new(35, 35)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 22
	e.Parent = torso
	local l = Instance.new("PointLight")
	l.Name = "EvoLight"
	l.Color = Color3.fromRGB(255, 214, 10)
	l.Range = 10
	l.Brightness = 1.6
	l.Parent = torso
	Props.evolve(model, hero)
end

-- health bar over an enemy's head
function Rig.finishEnemy(model: Model, kind: string, e: any)
	tidy(model)
	local head = model:FindFirstChild("Head") :: BasePart?
	if not head then return end
	local s = e.size or 1
	local bb = Instance.new("BillboardGui")
	bb.Name = "HP"
	bb.Size = UDim2.new(3 * s, 0, 0.35, 0)
	bb.StudsOffset = Vector3.new(0, 1.6 * s, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 140
	bb.Adornee = head
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BorderSizePixel = 0
	bg.Parent = bb
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = kind == "boss" and Color3.fromRGB(220, 60, 255) or Color3.fromRGB(80, 230, 90)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	bb.Parent = head
	if kind == "boss" then
		local root = model.PrimaryPart
		if root then
			local l = Instance.new("PointLight")
			l.Color = e.eye or Color3.fromRGB(255, 60, 60)
			l.Range = 14
			l.Brightness = 2
			l.Parent = root
		end
	end
end

-- play one of the model's looping animations ("IdleAnim" or "WalkAnim")
function Rig.play(model: Model, which: string, speed: number?): AnimationTrack?
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local id = model:GetAttribute(which)
	if type(id) ~= "string" or id == "" then return nil end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(function()
		return (animator :: Animator):LoadAnimation(anim)
	end)
	if not ok or not track then return nil end
	track.Looped = true
	track:Play(0.2, 1, speed or 1)
	return track
end

-- quick punch / swing when a hero attacks
function Rig.attack(model: Model)
	local part = model:FindFirstChild("RightUpperArm")
	local motor = part and part:FindFirstChild("RightShoulder")
	if not (motor and motor:IsA("Motor6D")) then return end
	if model:GetAttribute("Swinging") then return end
	model:SetAttribute("Swinging", true)
	local cur = motor.C0
	motor.C0 = cur * CFrame.Angles(math.rad(70), 0, 0)
	task.delay(0.14, function()
		if motor.Parent then motor.C0 = cur end
		model:SetAttribute("Swinging", nil)
	end)
end

return Rig
